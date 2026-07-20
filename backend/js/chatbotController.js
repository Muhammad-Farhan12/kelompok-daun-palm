const express = require('express');
const { GoogleGenerativeAI } = require('@google/generative-ai');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { getBulanIniRange, getShuPoolUntukBulan, getProduksiPerAnggota } = require('./koperasiHelper');

const router = express.Router();
const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);
const geminiModel = genAI.getGenerativeModel({ model: 'gemini-2.5-flash' });

// ── Helper: ambil context data panen pemilik ─────────────────────────────
async function getPemilikContext(ownerId) {
  const { data: lahanList } = await supabase
    .from('lahan').select('*').eq('pemilik_id', ownerId).eq('is_active', true);

  if (!lahanList || lahanList.length === 0) {
    return { lahanList: [], sesiList: [], hargaAktif: null };
  }

  const lahanIds = lahanList.map(l => l.id);
  const tgMulai = new Date();
  tgMulai.setMonth(tgMulai.getMonth() - 3);

  const { data: sesiList } = await supabase
    .from('sesi_panen')
    .select('lahan_id, tanggal_panen, berat_bersih_kg, nilai_jual, total_luas_ha, upah_mandor')
    .in('lahan_id', lahanIds)
    .gte('tanggal_panen', tgMulai.toISOString().split('T')[0])
    .order('tanggal_panen', { ascending: false });

  const today = new Date().toISOString().split('T')[0];
  const { data: hargaAktif } = await supabase
    .from('harga_tbs')
    .select('harga_per_kg')
    .lte('berlaku_dari', today)
    .or(`berlaku_sampai.is.null,berlaku_sampai.gte.${today}`)
    .order('berlaku_dari', { ascending: false })
    .limit(1).maybeSingle();

  return { lahanList, sesiList: sesiList || [], hargaAktif };
}

// ── Helper: posisi Pemilik di koperasi (kontribusi, rank, estimasi SHU) — FR-064 ─────
async function getKoperasiContextForOwner(ownerId) {
  const bulanIni = getBulanIniRange();
  const [{ list, totalKg }, shuPool] = await Promise.all([
    getProduksiPerAnggota(bulanIni.start, bulanIni.end),
    getShuPoolUntukBulan(bulanIni.start),
  ]);

  const totalAnggota = list.length;
  const idx = list.findIndex(m => m.pemilik_id === ownerId);
  const saya = idx >= 0 ? list[idx] : null;

  return {
    kontribusiPersen: saya ? saya.kontribusi_persen : 0,
    posisiRank: idx >= 0 ? idx + 1 : null,
    totalAnggota,
    totalKoperasiKg: totalKg,
    estimasiShuRp: saya && shuPool > 0 ? Number(((saya.kontribusi_persen / 100) * shuPool).toFixed(2)) : 0,
    shuPoolBulanIni: shuPool,
  };
}

// ── Helper: build system prompt ──────────────────────────────────────────
function buildSystemPrompt(fullName, ctx, koperasiCtx) {
  const { lahanList, sesiList, hargaAktif } = ctx;

  const totalPanen3Bulan = sesiList.reduce((sum, s) => sum + (parseFloat(s.berat_bersih_kg) || 0), 0);
  const totalNilai3Bulan = sesiList.reduce((sum, s) => sum + (parseFloat(s.nilai_jual) || 0), 0);
  const totalUpahMandor3Bulan = sesiList.reduce((sum, s) => sum + (parseFloat(s.upah_mandor) || 0), 0);

  const lahanInfo = lahanList.map(l => {
    const usiaLabel = l.tahun_tanam ? `pohon ${new Date().getFullYear() - l.tahun_tanam} tahun` : 'lahan kosong, belum ditanam';
    const sesiLahan = sesiList.filter(s => s.lahan_id === l.id);
    const totalHaLahan = sesiLahan.reduce((sum, s) => sum + (parseFloat(s.total_luas_ha) || 0), 0);
    return `- ${l.nama}: ${l.luas_ha} ha, ${usiaLabel}, ${totalHaLahan.toFixed(1)} ha dipanen 3 bulan terakhir`;
  }).join('\n') || '- Belum ada data lahan';

  const harga = hargaAktif?.harga_per_kg
    ? `Rp ${parseInt(hargaAktif.harga_per_kg).toLocaleString('id')}/kg`
    : 'belum diset';

  return `Kamu adalah asisten koperasi sawit digital untuk ${fullName}.
Jawab dalam bahasa Indonesia yang ramah, singkat, dan selalu berbasis data yang diberikan.
Jangan jawab pertanyaan di luar konteks perkebunan sawit atau data milik pengguna ini.
Jika data tidak cukup untuk menjawab, katakan dengan jujur dan minta pengguna menunggu data lebih banyak.

Sistem upah menggunakan model BORONGAN PER HEKTARE (bukan per kg):
- Upah pekerja = porsi ancak (ha) yang dikerjakan × tarif/ha
- Upah mandor = total luas ancak semua pekerja (ha) × tarif mandor/ha
- Harga TBS/kg HANYA dipakai untuk hitung nilai jual, terpisah dari upah.

DATA PANEN AKTUAL (3 bulan terakhir):
- Total panen: ${(totalPanen3Bulan / 1000).toFixed(2)} ton TBS
- Total nilai jual: Rp ${Math.round(totalNilai3Bulan).toLocaleString('id')}
- Total upah mandor: Rp ${Math.round(totalUpahMandor3Bulan).toLocaleString('id')}
- Jumlah sesi panen tercatat: ${sesiList.length}

INFO LAHAN:
${lahanInfo}

HARGA TERKINI:
- Harga TBS dari PT: ${harga}

POSISI DI KOPERASI (bulan berjalan):
- Kontribusi: ${koperasiCtx.kontribusiPersen.toFixed(1)}% dari total produksi koperasi
- Peringkat: ${koperasiCtx.posisiRank ? `#${koperasiCtx.posisiRank} dari ${koperasiCtx.totalAnggota} anggota` : 'belum ada data panen bulan ini'}
- Estimasi SHU bulan ini: Rp ${Math.round(koperasiCtx.estimasiShuRp).toLocaleString('id')} (SIMULASI, nilai final ditetapkan di RAT)

Gunakan data di atas untuk rekomendasi spesifik terkait produksi, penjualan panen, dan posisi keanggotaan koperasi.`;
}

// ── Helper: context status sertifikat koperasi untuk chatbot Admin ───────
async function getAdminSertifikatContext() {
  const { data: lahanList } = await supabase.from('lahan_dengan_status_sertifikat').select('*');
  const rows = lahanList || [];

  const totalHa = rows.reduce((sum, l) => sum + (parseFloat(l.luas_ha) || 0), 0);

  const countBy = (field, value) => rows.filter(l => l[field] === value).length;
  const jenisCount = {
    SHM: countBy('jenis_sertifikat', 'SHM'),
    HGU: countBy('jenis_sertifikat', 'HGU'),
    SKT: countBy('jenis_sertifikat', 'SKT'),
    Girik: countBy('jenis_sertifikat', 'Girik'),
    AJB: countBy('jenis_sertifikat', 'AJB'),
    'Belum ada': countBy('jenis_sertifikat', 'Belum ada'),
  };

  const verifikasiCount = {
    verified: countBy('status_verifikasi', 'verified'),
    pending: countBy('status_verifikasi', 'pending'),
    perlu_perbaikan: countBy('status_verifikasi', 'perlu_perbaikan'),
    ditolak: countBy('status_verifikasi', 'ditolak'),
  };

  const { data: alerts } = await supabase.from('alert_sertifikat').select('jenis_alert').eq('ditangani', false);
  const alertCount = {};
  (alerts || []).forEach(a => { alertCount[a.jenis_alert] = (alertCount[a.jenis_alert] || 0) + 1; });

  const lima_tahun_lagi = new Date();
  lima_tahun_lagi.setFullYear(lima_tahun_lagi.getFullYear() + 5);
  const batasTanggal = lima_tahun_lagi.toISOString().split('T')[0];
  const layakBankPsr = rows.filter(l =>
    l.status_verifikasi === 'verified' &&
    ['SHM', 'HGU'].includes(l.jenis_sertifikat) &&
    (l.jenis_sertifikat !== 'HGU' || (l.masa_berlaku_sampai && l.masa_berlaku_sampai > batasTanggal)) &&
    l.punya_stdb && l.jumlah_alert_aktif === 0
  );
  const luasLayak = layakBankPsr.reduce((sum, l) => sum + (parseFloat(l.luas_ha) || 0), 0);

  return {
    totalLahan: rows.length, totalHa, jenisCount, verifikasiCount, alertCount,
    jumlahLayakBankPsr: layakBankPsr.length, luasLayak,
  };
}

function buildAdminSystemPrompt(fullName, ctx) {
  const { totalLahan, totalHa, jenisCount, verifikasiCount, alertCount, jumlahLayakBankPsr, luasLayak } = ctx;

  const alertLines = Object.entries(alertCount).map(([jenis, jumlah]) => `- ${jenis}: ${jumlah} lahan`).join('\n') || '- Tidak ada alert aktif';

  return `Kamu adalah asisten AI koperasi sawit digital untuk Admin/PT bernama ${fullName}.
Jawab dalam bahasa Indonesia yang ringkas, profesional, dan selalu berbasis data yang diberikan.
Fokus jawabanmu pada legalitas lahan, verifikasi sertifikat, dan kelayakan program kredit bank/PSR BPDPKS.
Jika data tidak cukup untuk menjawab, katakan dengan jujur.

STATUS SERTIFIKAT ANGGOTA KOPERASI:

Total lahan terdaftar: ${totalLahan} lahan (${totalHa.toFixed(1)} ha)

Distribusi jenis sertifikat:
- SHM: ${jenisCount.SHM} lahan
- HGU: ${jenisCount.HGU} lahan
- SKT/Girik: ${jenisCount.SKT + jenisCount.Girik} lahan (perlu bantuan pengurusan ke SHM)
- AJB/Belum ada: ${jenisCount.AJB + jenisCount['Belum ada']} lahan

Status verifikasi:
- Verified: ${verifikasiCount.verified} lahan
- Pending: ${verifikasiCount.pending} lahan (antre verifikasi admin)
- Perlu perbaikan: ${verifikasiCount.perlu_perbaikan} lahan
- Ditolak: ${verifikasiCount.ditolak} lahan

Alert aktif (per jenis):
${alertLines}

Lahan yang layak program kredit bank/PSR BPDPKS: ${jumlahLayakBankPsr} lahan (${luasLayak.toFixed(1)} ha)
Estimasi subsidi PSR (Rp 60 juta/ha replanting) kalau semua diajukan: Rp ${Math.round(luasLayak * 60_000_000).toLocaleString('id')}

Berikan rekomendasi kebijakan konkret berdasarkan data di atas kalau diminta
(mis. prioritas bantu lahan HGU akan expired, fasilitasi STDB kolektif, dsb).`;
}

// ── POST /api/chatbot/message ────────────────────────────────────────────
router.post('/message', auth, role('owner', 'admin'), async (req, res) => {
  try {
    const { message } = req.body;
    if (!message || message.trim() === '') {
      return res.status(400).json({ error: 'Pesan tidak boleh kosong' });
    }

    const { data: userRow } = await supabase
      .from('users').select('full_name').eq('id', req.user.userId).single();

    let systemPrompt;
    if (req.user.role === 'admin') {
      const ctx = await getAdminSertifikatContext();
      systemPrompt = buildAdminSystemPrompt(userRow?.full_name || 'Admin', ctx);
    } else {
      const [ctx, koperasiCtx] = await Promise.all([
        getPemilikContext(req.user.userId),
        getKoperasiContextForOwner(req.user.userId),
      ]);
      systemPrompt = buildSystemPrompt(userRow?.full_name || 'Pemilik Kebun', ctx, koperasiCtx);
    }

    const chat = geminiModel.startChat({
      systemInstruction: { parts: [{ text: systemPrompt }] },
      generationConfig: { maxOutputTokens: 1024, temperature: 0.7 },
    });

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

module.exports = router;
