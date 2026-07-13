# ai-integration.md — Panduan Integrasi Gemini API

> Baca dokumen ini sebelum menyentuh file apapun yang berhubungan dengan
> AI chatbot, prediksi tren, atau panggilan ke Gemini API.
> Semua kode AI ada di `lib/core/services/ai_service.dart` (Flutter)
> dan `backend/js/chatbotController.js` (Node.js backend).
>
> **AI Provider**: Google Gemini 2.5 Flash
> **Alasan**: Free tier 1500 request/hari, cukup untuk MVP dan demo.

---

## 1. Arsitektur Integrasi

```
Flutter App (Pemilik Kebun)
      │
      │  POST /api/chatbot/message
      │  { message, history }
      ▼
Node.js Backend (Express)
      │
      │  POST https://generativelanguage.googleapis.com/...
      │  Authorization: x-goog-api-key: AIzaSy...
      ▼
Google Gemini API (gemini-2.5-flash)
      │
      │  response text
      ▼
Backend → Flutter
      │
      ▼
UI: pesan muncul di chat screen
```

**Kenapa lewat backend, bukan langsung dari Flutter?**

API key Gemini **tidak boleh ada di kode Flutter** — Flutter app bisa
di-decompile dan API key-nya dicuri. Semua panggilan ke Gemini harus
lewat backend Node.js yang API key-nya ada di `.env` server.

---

## 2. Setup

### 2.1 Dapat API Key

1. Buka `https://aistudio.google.com`
2. Klik **Get API Key** → **Create API key**
3. Copy key yang dimulai `AIzaSy...`

**Free tier Gemini API:**

| Limit | Nilai |
|---|---|
| Request per hari | 1.500 |
| Request per menit | 15 |
| Token per menit | 1 juta |
| Biaya | **Gratis** |

Cukup untuk MVP dengan puluhan pemilik kebun.

### 2.2 Isi `.env` Backend

```env
PORT=3000
JWT_SECRET=...
SUPABASE_URL=https://xxxx.supabase.co
SUPABASE_SERVICE_KEY=sb_secret_...
GEMINI_API_KEY=AIzaSy...
```

> **Jangan pernah tulis nilai key/secret asli di dokumen ini atau file manapun di
> `docs/`.** Nilai asli HANYA boleh ada di `backend/.env` (sudah di-`.gitignore`). Contoh
> di atas sengaja pakai placeholder.

### 2.3 Install SDK di Backend

```bash
cd backend
npm install @google/generative-ai
```

### 2.4 Verifikasi Key Aktif

```bash
curl "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=AIzaSy_xxx" \
  -H "Content-Type: application/json" \
  -d '{"contents":[{"parts":[{"text":"hi"}]}]}'
```

Response `{"candidates":[...]}` = key valid.

---

## 3. Backend — chatbotController.js (Lengkap)

```javascript
// backend/js/chatbotController.js
require('dotenv').config({ path: require('path').join(__dirname, '../.env') });
const express = require('express');
const { GoogleGenerativeAI } = require('@google/generative-ai');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const supabase = require('../db/database');

const router = express.Router();

// Init Gemini
const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);
const geminiModel = genAI.getGenerativeModel({ model: 'gemini-2.5-flash' });

// ── Helper: ambil context data panen pemilik dari Supabase ──────────────
async function getPemilikContext(pemilikId) {
  // Ambil semua lahan milik pemilik
  const { data: lahanList, error: lahanErr } = await supabase
    .from('lahan')
    .select('*')
    .eq('pemilik_id', pemilikId)
    .eq('is_active', true);

  if (lahanErr) throw lahanErr;
  if (!lahanList || lahanList.length === 0) {
    return { lahanList: [], sesiList: [], hargaAktif: null, tarifAktif: null };
  }

  // Ambil ringkasan panen 3 bulan terakhir
  const tgMulai = new Date();
  tgMulai.setMonth(tgMulai.getMonth() - 3);

  const { data: sesiList } = await supabase
    .from('sesi_panen')
    .select('lahan_id, tanggal_panen, berat_bersih_kg, nilai_jual, total_luas_ha, upah_mandor')
    .in('lahan_id', lahanList.map(l => l.id))
    .gte('tanggal_panen', tgMulai.toISOString().split('T')[0])
    .order('tanggal_panen', { ascending: false });

  // Ambil harga TBS aktif
  const today = new Date().toISOString().split('T')[0];
  const { data: hargaAktif } = await supabase
    .from('harga_tbs')
    .select('harga_per_kg')
    .lte('berlaku_dari', today)
    .or(`berlaku_sampai.is.null,berlaku_sampai.gte.${today}`)
    .order('berlaku_dari', { ascending: false })
    .limit(1)
    .maybeSingle();

  // Ambil tarif borongan global aktif
  const { data: tarifAktif } = await supabase
    .from('tarif_borongan')
    .select('tarif_pekerja_per_ha, tarif_mandor_per_ha')
    .is('lahan_id', null)
    .order('berlaku_dari', { ascending: false })
    .limit(1)
    .maybeSingle();

  return { lahanList, sesiList: sesiList || [], hargaAktif, tarifAktif };
}

// ── Helper: build system prompt ─────────────────────────────────────────
function buildSystemPrompt(pemilikNama, ctx) {
  const { lahanList, sesiList, hargaAktif, tarifAktif } = ctx;

  const totalPanen3Bulan = sesiList.reduce(
    (sum, s) => sum + (parseFloat(s.berat_bersih_kg) || 0), 0
  );
  const totalNilai3Bulan = sesiList.reduce(
    (sum, s) => sum + (parseFloat(s.nilai_jual) || 0), 0
  );

  const lahanInfo = lahanList.map(l => {
    const usia = new Date().getFullYear() - l.tahun_tanam;
    const sesiLahan = sesiList.filter(s => s.lahan_id === l.id);
    const totalHaLahan = sesiLahan.reduce(
      (sum, s) => sum + (parseFloat(s.total_luas_ha) || 0), 0
    );

    let fase = 'Puncak Produksi';
    if (usia < 3) fase = 'TIR';
    else if (usia < 8) fase = 'Berkembang';
    else if (usia < 21) fase = 'Puncak';
    else if (usia < 26) fase = 'Menurun';
    else fase = 'Zona Replanting';

    return `- ${l.nama}: ${l.luas_total_ha} ha, pohon ${usia} tahun (${fase}), ` +
           `${totalHaLahan.toFixed(1)} ha dipanen 3 bulan terakhir`;
  }).join('\n') || '- Belum ada data lahan';

  const harga = hargaAktif?.harga_per_kg
    ? `Rp ${parseInt(hargaAktif.harga_per_kg).toLocaleString('id')}/kg`
    : 'belum diset';

  const tarifPekerja = tarifAktif?.tarif_pekerja_per_ha
    ? `Rp ${parseInt(tarifAktif.tarif_pekerja_per_ha).toLocaleString('id')}/ha`
    : 'belum diset';

  const tarifMandor = tarifAktif?.tarif_mandor_per_ha
    ? `Rp ${parseInt(tarifAktif.tarif_mandor_per_ha).toLocaleString('id')}/ha`
    : 'belum diset';

  return `Kamu adalah asisten koperasi sawit digital untuk ${pemilikNama}.
Jawab dalam bahasa Indonesia yang ramah, singkat, dan selalu berbasis data yang diberikan.
Jangan jawab pertanyaan di luar konteks perkebunan sawit atau data milik pengguna ini.
Jika data tidak cukup untuk menjawab, katakan dengan jujur dan minta pengguna menunggu data lebih banyak.

DATA PANEN AKTUAL (3 bulan terakhir):
- Total panen: ${(totalPanen3Bulan / 1000).toFixed(2)} ton TBS
- Total nilai jual: Rp ${Math.round(totalNilai3Bulan).toLocaleString('id')}
- Jumlah sesi panen tercatat: ${sesiList.length}

INFO LAHAN:
${lahanInfo}

HARGA & TARIF TERKINI:
- Harga TBS dari PT: ${harga}
- Tarif borongan pekerja: ${tarifPekerja}
- Tarif mandor: ${tarifMandor}

Sistem upah menggunakan model BORONGAN PER HEKTARE (bukan per kg).
Upah pekerja = luas ancak yang dikerjakan (ha) × tarif/ha.`;
}

// ── POST /api/chatbot/message ────────────────────────────────────────────
router.post('/message', auth, role('owner'), async (req, res) => {
  try {
    const { message, history = [] } = req.body;

    if (!message || message.trim() === '') {
      return res.status(400).json({ error: 'Pesan tidak boleh kosong' });
    }

    // Ambil context data panen pemilik
    const ctx = await getPemilikContext(req.user.userId);
    const systemPrompt = buildSystemPrompt(
      req.user.fullName || 'Pemilik Kebun', ctx
    );

    // Bangun history untuk Gemini
    // Gemini pakai role 'user' dan 'model' (bukan 'assistant')
    const geminiHistory = history
      .slice(-10)
      .filter(h => h.content && h.content.trim() !== '')
      .map(h => ({
        role: h.role === 'assistant' ? 'model' : 'user',
        parts: [{ text: h.content }],
      }));

    // Buat chat session dengan system instruction
    const chat = geminiModel.startChat({
      history: geminiHistory,
      systemInstruction: {
        parts: [{ text: systemPrompt }],
      },
      generationConfig: {
        maxOutputTokens: 1024,
        temperature: 0.7,
      },
    });

    // Kirim pesan
    const result = await chat.sendMessage(message);
    const reply = result.response.text() ||
      'Maaf, saya tidak bisa menjawab sekarang. Silakan coba lagi.';

    res.json({ reply });

  } catch (err) {
    console.error('[ChatbotController] Error:', err.message);

    if (err.message?.includes('API_KEY_INVALID')) {
      return res.status(500).json({ error: 'API key Gemini tidak valid' });
    }
    if (err.status === 429 || err.message?.includes('quota')) {
      return res.status(429).json({
        error: 'Limit harian AI tercapai. Coba lagi besok atau upgrade plan.'
      });
    }
    if (err.message?.includes('SAFETY')) {
      return res.status(400).json({
        error: 'Pertanyaan tidak dapat diproses. Coba dengan kata-kata yang berbeda.'
      });
    }

    res.status(500).json({ error: 'Gagal menghubungi asisten AI' });
  }
});

// ── POST /api/chatbot/predict — Prediksi tren pendapatan ────────────────
router.post('/predict', auth, role('owner'), async (req, res) => {
  try {
    const ctx = await getPemilikContext(req.user.userId);
    const { sesiList, hargaAktif, tarifAktif } = ctx;

    if (!sesiList || sesiList.length < 3) {
      return res.json({
        prediksi: null,
        pesan: 'Data belum cukup untuk prediksi. Minimal 3 sesi panen diperlukan.'
      });
    }

    const prompt = `Analisis data panen sawit berikut dan berikan prediksi tren pendapatan.

Data historis ${sesiList.length} sesi panen (3 bulan terakhir):
${JSON.stringify(sesiList.slice(0, 20), null, 2)}

Harga TBS saat ini: Rp ${hargaAktif?.harga_per_kg || 'belum diset'}/kg
Tarif borongan pekerja: Rp ${tarifAktif?.tarif_pekerja_per_ha || 'belum diset'}/ha

Jawab HANYA dengan JSON berikut, tanpa penjelasan atau markdown:
{
  "tren": "naik",
  "persentase_perubahan": 8.5,
  "estimasi_pendapatan_bulan_depan": 52000000,
  "faktor_utama": "Produksi stabil dengan harga TBS yang meningkat",
  "rekomendasi": "Pertahankan jadwal panen rutin 14 hari"
}

Gunakan tren: "naik" | "turun" | "stabil"
estimasi_pendapatan_bulan_depan dalam Rupiah (angka bulat)`;

    const result = await geminiModel.generateContent(prompt);
    const text = result.response.text().trim();

    // Bersihkan markdown code block jika ada
    const clean = text.replace(/```json|```/g, '').trim();
    const jsonMatch = clean.match(/\{[\s\S]*\}/);

    if (!jsonMatch) {
      return res.status(500).json({ error: 'Gagal memparse prediksi AI' });
    }

    const prediksi = JSON.parse(jsonMatch[0]);
    res.json({ prediksi });

  } catch (err) {
    console.error('[ChatbotController] Predict error:', err.message);
    res.status(500).json({ error: 'Gagal membuat prediksi tren' });
  }
});

module.exports = router;
```

---

## 4. Flutter — ai_service.dart

```dart
// lib/core/services/ai_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class AiService {
  // Endpoint ke backend Node.js — BUKAN langsung ke Gemini
  // API key Gemini ada di backend, tidak di Flutter
  static const String _chatEndpoint = '$kBaseUrl/api/chatbot/message';
  static const String _predictEndpoint = '$kBaseUrl/api/chatbot/predict';

  // ── Kirim pesan ke AI chatbot ────────────────────────────────────────
  Future<String> sendMessage({
    required String message,
    required String token,
    List<Map<String, String>> history = const [],
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_chatEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': message,
          'history': history,
        }),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data['reply'] as String;
      } else if (response.statusCode == 429) {
        throw AiException(
          'Limit harian AI tercapai. Coba lagi besok.',
          isRateLimit: true,
        );
      } else {
        throw AiException(data['error'] ?? 'Error tidak diketahui');
      }
    } on AiException {
      rethrow;
    } catch (e) {
      debugPrint('[AiService] sendMessage error: $e');
      throw AiException('Gagal menghubungi asisten AI. Periksa koneksi.');
    }
  }

  // ── Ambil prediksi tren pendapatan ──────────────────────────────────
  Future<PrediksiTren?> getPrediksiTren({required String token}) async {
    try {
      final response = await http.post(
        Uri.parse(_predictEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['prediksi'] == null) return null;
        return PrediksiTren.fromJson(
          data['prediksi'] as Map<String, dynamic>
        );
      }
      return null;
    } catch (e) {
      debugPrint('[AiService] getPrediksiTren error: $e');
      return null;
    }
  }
}

// ── Data models ──────────────────────────────────────────────────────────
class PrediksiTren {
  final String tren;                 // 'naik' | 'turun' | 'stabil'
  final double persentasePerubahan;
  final double estimasiPendapatan;
  final String faktorUtama;
  final String rekomendasi;

  const PrediksiTren({
    required this.tren,
    required this.persentasePerubahan,
    required this.estimasiPendapatan,
    required this.faktorUtama,
    required this.rekomendasi,
  });

  factory PrediksiTren.fromJson(Map<String, dynamic> json) => PrediksiTren(
    tren: json['tren'] as String? ?? 'stabil',
    persentasePerubahan:
        (json['persentase_perubahan'] as num?)?.toDouble() ?? 0.0,
    estimasiPendapatan:
        (json['estimasi_pendapatan_bulan_depan'] as num?)?.toDouble() ?? 0.0,
    faktorUtama: json['faktor_utama'] as String? ?? '',
    rekomendasi: json['rekomendasi'] as String? ?? '',
  );

  bool get sedangNaik => tren == 'naik';
  bool get sedangTurun => tren == 'turun';
}

class AiException implements Exception {
  final String message;
  final bool isRateLimit;
  const AiException(this.message, {this.isRateLimit = false});
  @override
  String toString() => message;
}
```

---

## 5. Flutter — AiChatProvider

```dart
// lib/features/pemilik/providers/ai_chat_provider.dart
import 'package:flutter/foundation.dart';
import '../../../core/services/ai_service.dart';

class AiChatMessage {
  final String role;        // 'user' | 'assistant'
  final String content;
  final DateTime timestamp;
  final bool isLoading;

  const AiChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isLoading = false,
  });

  Map<String, String> toHistoryMap() => {
    'role': role,
    'content': content,
  };
}

class AiChatProvider extends ChangeNotifier {
  final AiService _aiService;
  final String _token;

  AiChatProvider({
    required AiService aiService,
    required String token,
  })  : _aiService = aiService,
        _token = token;

  final List<AiChatMessage> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;
  PrediksiTren? _prediksiTren;

  List<AiChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  PrediksiTren? get prediksiTren => _prediksiTren;
  bool get hasMessages => _messages.isNotEmpty;

  // Pertanyaan cepat sebagai chip di UI
  static const List<String> quickQuestions = [
    'Lahan mana yang paling menguntungkan bulan ini?',
    'Kapan estimasi panen berikutnya?',
    'Bagaimana tren panen saya 3 bulan ini?',
    'Berapa estimasi pendapatan bulan depan?',
    'Lahan mana yang perlu perhatian replanting?',
  ];

  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty || _isLoading) return;

    // Tambah pesan user
    _messages.add(AiChatMessage(
      role: 'user',
      content: message.trim(),
      timestamp: DateTime.now(),
    ));

    // Tambah placeholder loading AI
    _messages.add(AiChatMessage(
      role: 'assistant',
      content: '',
      timestamp: DateTime.now(),
      isLoading: true,
    ));

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Build history — exclude pesan terakhir (user baru) dan loading
      final history = _messages
          .where((m) => !m.isLoading)
          .take(_messages.length - 2)
          .map((m) => m.toHistoryMap())
          .toList();

      final reply = await _aiService.sendMessage(
        message: message.trim(),
        token: _token,
        history: history,
      );

      // Ganti loading placeholder dengan respons
      _messages.removeLast();
      _messages.add(AiChatMessage(
        role: 'assistant',
        content: reply,
        timestamp: DateTime.now(),
      ));

    } on AiException catch (e) {
      _messages.removeLast();
      _errorMessage = e.message;
      debugPrint('[AiChatProvider] AiException: ${e.message}');
    } catch (e) {
      _messages.removeLast();
      _errorMessage = 'Gagal menghubungi asisten AI.';
      debugPrint('[AiChatProvider] Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPrediksiTren() async {
    try {
      _prediksiTren = await _aiService.getPrediksiTren(token: _token);
      notifyListeners();
    } catch (e) {
      debugPrint('[AiChatProvider] loadPrediksiTren error: $e');
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearHistory() {
    _messages.clear();
    notifyListeners();
  }
}
```

---

## 6. Estimasi Biaya & Limit

### Free Tier Gemini API

| Limit | Nilai | Catatan |
|---|---|---|
| Request per hari | 1.500 | Reset tiap tengah malam UTC |
| Request per menit | 15 | Per key |
| Token per menit | 1.000.000 | Sangat besar |
| Biaya | **Gratis** | Tidak perlu kartu kredit |

### Estimasi Pemakaian MVP

Asumsi 20 pemilik kebun aktif, masing-masing 5 pesan/hari:

```
20 pemilik × 5 pesan = 100 request/hari
Limit: 1.500 request/hari

Sisa: 1.400 request/hari (aman untuk testing dan demo)
```

Jika sudah production dan butuh lebih: upgrade ke **Gemini API paid tier** di Google Cloud Console.

---

## 7. Rate Limiting di Backend

Pasang rate limiter agar tidak ada satu user menghabiskan quota:

```bash
npm install express-rate-limit
```

```javascript
// backend/js/server.js — tambahkan sebelum app.use('/api/chatbot', ...)
const rateLimit = require('express-rate-limit');

const chatbotLimiter = rateLimit({
  windowMs: 60 * 1000,   // per 1 menit
  max: 10,                // max 10 request per menit per IP
  message: {
    error: 'Terlalu banyak permintaan ke AI. Coba lagi dalam 1 menit.'
  },
  standardHeaders: true,
  legacyHeaders: false,
});

app.use('/api/chatbot', chatbotLimiter);
```

---

## 8. Error Handling

### Di Backend

| Error Gemini | HTTP Response | Pesan ke User |
|---|---|---|
| `API_KEY_INVALID` | 500 | "API key Gemini tidak valid" |
| `quota exceeded` / 429 | 429 | "Limit harian AI tercapai. Coba lagi besok." |
| `SAFETY` block | 400 | "Pertanyaan tidak dapat diproses." |
| Timeout | 500 | "Gagal menghubungi asisten AI" |

### Di Flutter

| Kondisi | Pesan ke User |
|---|---|
| 429 Rate Limit | "Limit harian AI tercapai. Coba lagi besok." |
| 401 Unauthorized | "Sesi login habis. Silakan login ulang." |
| Timeout > 30 detik | "Asisten AI tidak merespons. Periksa koneksi." |
| 500 Server Error | "Gagal menghubungi asisten AI." |
| Offline | Tampilkan pesan offline — fitur AI butuh internet |

> **Catatan**: Fitur AI **tidak perlu offline mode**. Tampilkan pesan yang
> jelas saat user offline dan coba akses AI chat.

---

## 9. Checklist Sebelum Demo / Deploy

- [ ] `GEMINI_API_KEY` sudah diisi di `.env` backend
- [ ] Key tidak ada di kode Flutter (tidak di `pubspec.yaml`, tidak hardcode)
- [ ] Package `@google/generative-ai` sudah ter-install (`npm install`)
- [ ] Rate limiting sudah dipasang di route `/api/chatbot`
- [ ] Test `/api/chatbot/message` via Thunder Client — dapat respons
- [ ] Test `/api/chatbot/predict` — dapat JSON prediksi
- [ ] Error handling 429 tampil dengan benar di Flutter
- [ ] System prompt tidak menyertakan data pemilik lain
- [ ] Test offline di emulator: matikan WiFi → buka AI chat → muncul pesan offline
- [ ] `.env` ada di `.gitignore` dan tidak ter-commit ke Git