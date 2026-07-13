const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { predictWeather, statusPemupukan } = require('./agronomyHelper');

const router = express.Router();

// Owner hanya boleh akses lahan miliknya; Mandor hanya lahan yang di-assign & approved;
// Admin bebas akses semua lahan (sama seperti pola akses di lahanController.js).
async function assertAksesLahan(lahanId, user) {
  if (user.role === 'admin') return;

  const { data: lahan, error } = await supabase.from('lahan').select('pemilik_id').eq('id', lahanId).single();
  if (error || !lahan) throw Object.assign(new Error('Lahan tidak ditemukan'), { statusCode: 404 });

  if (user.role === 'owner') {
    if (lahan.pemilik_id !== user.userId) throw Object.assign(new Error('Forbidden'), { statusCode: 403 });
    return;
  }

  if (user.role === 'mandor') {
    const { data: assign } = await supabase
      .from('lahan_mandor').select('id')
      .eq('lahan_id', lahanId).eq('mandor_id', user.userId).eq('status', 'approved')
      .maybeSingle();
    if (!assign) throw Object.assign(new Error('Forbidden'), { statusCode: 403 });
    return;
  }

  throw Object.assign(new Error('Forbidden'), { statusCode: 403 });
}

// ── Cuaca ────────────────────────────────────────────────────────────────
// POST /api/lahan/:id/cuaca — Owner/Mandor: catat cuaca aktual hari ini (atau tanggal tertentu)
router.post('/:id/cuaca', auth, role('owner', 'mandor'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const { tanggal, suhu_celsius, curah_hujan_mm, kelembapan_persen, kondisi } = req.body;
    const { data, error } = await supabase
      .from('cuaca_harian')
      .upsert({
        lahan_id: lahanId,
        tanggal: tanggal || new Date().toISOString().split('T')[0],
        suhu_celsius, curah_hujan_mm, kelembapan_persen, kondisi,
        sumber: 'aktual',
        dicatat_oleh: req.user.userId,
      }, { onConflict: 'lahan_id,tanggal,sumber' })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// GET /api/lahan/:id/cuaca — riwayat cuaca (default 30 hari terakhir). ?hari=N untuk ubah rentang
router.get('/:id/cuaca', auth, async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const hari = Math.min(parseInt(req.query.hari, 10) || 30, 180);
    const sejak = new Date();
    sejak.setDate(sejak.getDate() - hari);

    const { data, error } = await supabase
      .from('cuaca_harian')
      .select('*')
      .eq('lahan_id', lahanId)
      .gte('tanggal', sejak.toISOString().split('T')[0])
      .order('tanggal', { ascending: true });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

// GET /api/lahan/:id/cuaca/prediksi — prediksi 7 hari ke depan dari rata-rata 7 hari aktual
// terakhir (lihat agronomyHelper.js). Hasil disimpan (upsert sumber='prediksi') supaya
// konsisten kalau dipanggil ulang di hari yang sama.
router.get('/:id/cuaca/prediksi', auth, async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const { data: aktual, error: aktualErr } = await supabase
      .from('cuaca_harian')
      .select('tanggal, suhu_celsius, curah_hujan_mm, kelembapan_persen, kondisi')
      .eq('lahan_id', lahanId).eq('sumber', 'aktual')
      .order('tanggal', { ascending: true })
      .limit(30);
    if (aktualErr) throw aktualErr;

    if (!aktual || aktual.length === 0) {
      return res.status(400).json({ error: 'Belum ada data cuaca aktual untuk membuat prediksi' });
    }

    const preds = predictWeather(aktual, new Date(), 7);
    const rows = preds.map((p) => ({ lahan_id: lahanId, dicatat_oleh: null, ...p }));

    const { data, error } = await supabase
      .from('cuaca_harian')
      .upsert(rows, { onConflict: 'lahan_id,tanggal,sumber' })
      .select();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

// ── Hama ─────────────────────────────────────────────────────────────────
// POST /api/lahan/:id/hama — Owner/Mandor: lapor serangan hama baru
router.post('/:id/hama', auth, role('owner', 'mandor'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const { tanggal_laporan, jenis_hama, tingkat_serangan, area_terdampak_ha, tindakan, catatan } = req.body;
    const { data, error } = await supabase
      .from('laporan_hama')
      .insert({
        lahan_id: lahanId,
        tanggal_laporan: tanggal_laporan || new Date().toISOString().split('T')[0],
        jenis_hama, tingkat_serangan, area_terdampak_ha, tindakan, catatan,
        dilaporkan_oleh: req.user.userId,
      })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// GET /api/lahan/:id/hama — daftar laporan hama. ?status=baru|ditangani|selesai
router.get('/:id/hama', auth, async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    let query = supabase.from('laporan_hama').select('*').eq('lahan_id', lahanId)
      .order('tanggal_laporan', { ascending: false });
    if (req.query.status) query = query.eq('status', req.query.status);

    const { data, error } = await query;
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

// PATCH /api/lahan/:id/hama/:hamaId — Owner/Admin: update status penanganan
router.patch('/:id/hama/:hamaId', auth, role('owner', 'admin'), async (req, res) => {
  try {
    const { id: lahanId, hamaId } = req.params;
    await assertAksesLahan(lahanId, req.user);

    const { status, tindakan } = req.body;
    const updates = {};
    if (status !== undefined) updates.status = status;
    if (tindakan !== undefined) updates.tindakan = tindakan;

    const { data, error } = await supabase
      .from('laporan_hama').update(updates).eq('id', hamaId).eq('lahan_id', lahanId)
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// ── Pemupukan ────────────────────────────────────────────────────────────
// POST /api/lahan/:id/pemupukan — Owner/Mandor: catat pemupukan baru
router.post('/:id/pemupukan', auth, role('owner', 'mandor'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const {
      tanggal_pemupukan, jenis_pupuk, dosis_kg, luas_diaplikasi_ha,
      interval_rekomendasi_hari, catatan,
    } = req.body;

    const { data, error } = await supabase
      .from('pemupukan')
      .insert({
        lahan_id: lahanId,
        tanggal_pemupukan: tanggal_pemupukan || new Date().toISOString().split('T')[0],
        jenis_pupuk, dosis_kg, luas_diaplikasi_ha,
        interval_rekomendasi_hari: interval_rekomendasi_hari || 120,
        dilakukan_oleh: req.user.userId,
        catatan,
      })
      .select().single();
    if (error) throw error;
    res.json({ ...data, status_pemupukan: statusPemupukan(data.tanggal_pemupukan, data.interval_rekomendasi_hari) });
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// GET /api/lahan/:id/pemupukan — riwayat pemupukan
router.get('/:id/pemupukan', auth, async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const { data, error } = await supabase
      .from('pemupukan').select('*').eq('lahan_id', lahanId)
      .order('tanggal_pemupukan', { ascending: false });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

// GET /api/lahan/:id/pemupukan/status — status keterlambatan (aman/perlu_segera/terlambat/belum_pernah)
router.get('/:id/pemupukan/status', auth, async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertAksesLahan(lahanId, req.user);

    const { data, error } = await supabase
      .from('lahan_status_pemupukan').select('*').eq('lahan_id', lahanId).single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

module.exports = router;
