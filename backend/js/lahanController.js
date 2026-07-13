const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');

const router = express.Router();

// GET /api/lahan — Owner: lahan miliknya. Mandor: lahan yang di-assign & disetujui.
// Admin: SEMUA lahan (dipakai untuk input data historis / testing).
router.get('/', auth, async (req, res) => {
  try {
    if (req.user.role === 'owner') {
      const { data, error } = await supabase
        .from('lahan')
        .select('*')
        .eq('pemilik_id', req.user.userId)
        .eq('is_active', true)
        .order('created_at', { ascending: false });
      if (error) throw error;
      return res.json(data);
    }

    if (req.user.role === 'mandor') {
      const { data, error } = await supabase
        .from('lahan_mandor')
        .select('lahan:lahan_id(*)')
        .eq('mandor_id', req.user.userId)
        .eq('status', 'approved');
      if (error) throw error;
      return res.json((data || []).map(row => row.lahan).filter(Boolean));
    }

    if (req.user.role === 'admin') {
      const { data, error } = await supabase
        .from('lahan')
        .select('*, pemilik:pemilik_id(username, full_name)')
        .eq('is_active', true)
        .order('created_at', { ascending: false });
      if (error) throw error;
      return res.json(data);
    }

    res.status(403).json({ error: 'Forbidden' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/lahan/:id/mandors — Owner & Admin: daftar mandor yang di-assign & disetujui ke lahan ini
router.get('/:id/mandors', auth, role('owner', 'admin'), async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('lahan_mandor')
      .select('*, mandor:mandor_id(id, username, full_name)')
      .eq('lahan_id', req.params.id)
      .eq('status', 'approved');
    if (error) throw error;
    res.json((data || []).map(row => row.mandor).filter(Boolean));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Field sertifikat — mengubahnya membatalkan verifikasi yang sudah ada (FR-S06):
// admin harus verifikasi ulang tiap kali data sertifikat berubah.
const SERTIFIKAT_FIELDS = [
  'nomor_sertifikat', 'jenis_sertifikat', 'nama_pemilik_sertifikat',
  'tanggal_terbit', 'masa_berlaku_sampai', 'punya_stdb', 'nomor_stdb',
  'koordinat_lat', 'koordinat_lng',
];

// Lahan kosong belum punya umur pohon; lahan yang sudah ditanam wajib punya tahun_tanam.
// Dilempar sebagai error 400 (bukan cuma mengandalkan CHECK constraint DB) supaya
// pesannya jelas untuk ditampilkan di form Flutter.
function validateStatusLahan(statusLahan, tahunTanam) {
  if (statusLahan === 'kosong' && tahunTanam) {
    throw Object.assign(new Error('Lahan kosong tidak boleh punya tahun tanam'), { statusCode: 400 });
  }
  if (statusLahan === 'ditanam' && !tahunTanam) {
    throw Object.assign(new Error('Tahun tanam wajib diisi untuk lahan yang sudah ditanam'), { statusCode: 400 });
  }
}

// POST /api/lahan — Owner: tambah lahan baru
router.post('/', auth, role('owner'), async (req, res) => {
  try {
    const {
      nama, kode, luas_ha, target_panen_kg_per_bulan, lokasi_desa,
      status_lahan, tahun_tanam,
      nomor_sertifikat, jenis_sertifikat, nama_pemilik_sertifikat,
      tanggal_terbit, masa_berlaku_sampai, punya_stdb, nomor_stdb,
      koordinat_lat, koordinat_lng,
    } = req.body;

    const statusLahanFinal = status_lahan || 'ditanam';
    const tahunTanamFinal = statusLahanFinal === 'kosong' ? null : tahun_tanam;
    validateStatusLahan(statusLahanFinal, tahunTanamFinal);

    const { data, error } = await supabase
      .from('lahan')
      .insert({
        pemilik_id: req.user.userId,
        nama, kode, luas_ha,
        status_lahan: statusLahanFinal,
        tahun_tanam: tahunTanamFinal,
        target_panen_kg_per_bulan, lokasi_desa,
        nomor_sertifikat: nomor_sertifikat || null,
        jenis_sertifikat: jenis_sertifikat || 'Belum ada',
        nama_pemilik_sertifikat: nama_pemilik_sertifikat || null,
        tanggal_terbit: tanggal_terbit || null,
        masa_berlaku_sampai: masa_berlaku_sampai || null,
        punya_stdb: punya_stdb || false,
        nomor_stdb: nomor_stdb || null,
        koordinat_lat: koordinat_lat ?? null,
        koordinat_lng: koordinat_lng ?? null,
      })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// PATCH /api/lahan/:id — Owner: lengkapi/ubah data lahan (luas, sertifikat, tahun tanam, dll)
router.patch('/:id', auth, role('owner'), async (req, res) => {
  try {
    const { id } = req.params;
    const {
      nama, kode, luas_ha, target_panen_kg_per_bulan, lokasi_desa,
      status_lahan, tahun_tanam,
      nomor_sertifikat, jenis_sertifikat, nama_pemilik_sertifikat,
      tanggal_terbit, masa_berlaku_sampai, punya_stdb, nomor_stdb,
      koordinat_lat, koordinat_lng,
    } = req.body;

    const { data: existing, error: findErr } = await supabase
      .from('lahan').select('pemilik_id, status_lahan, tahun_tanam').eq('id', id).single();
    if (findErr || !existing) return res.status(404).json({ error: 'Lahan tidak ditemukan' });
    if (existing.pemilik_id !== req.user.userId) return res.status(403).json({ error: 'Forbidden' });

    const updates = {};
    if (nama !== undefined) updates.nama = nama;
    if (kode !== undefined) updates.kode = kode;
    if (luas_ha !== undefined) updates.luas_ha = luas_ha;
    if (target_panen_kg_per_bulan !== undefined) updates.target_panen_kg_per_bulan = target_panen_kg_per_bulan;
    if (lokasi_desa !== undefined) updates.lokasi_desa = lokasi_desa;
    if (nomor_sertifikat !== undefined) updates.nomor_sertifikat = nomor_sertifikat || null;
    if (jenis_sertifikat !== undefined) updates.jenis_sertifikat = jenis_sertifikat;
    if (nama_pemilik_sertifikat !== undefined) updates.nama_pemilik_sertifikat = nama_pemilik_sertifikat || null;
    if (tanggal_terbit !== undefined) updates.tanggal_terbit = tanggal_terbit || null;
    if (masa_berlaku_sampai !== undefined) updates.masa_berlaku_sampai = masa_berlaku_sampai || null;
    if (punya_stdb !== undefined) updates.punya_stdb = punya_stdb;
    if (nomor_stdb !== undefined) updates.nomor_stdb = nomor_stdb || null;
    if (koordinat_lat !== undefined) updates.koordinat_lat = koordinat_lat;
    if (koordinat_lng !== undefined) updates.koordinat_lng = koordinat_lng;

    if (status_lahan !== undefined || tahun_tanam !== undefined) {
      const statusLahanFinal = status_lahan !== undefined ? status_lahan : existing.status_lahan;
      const tahunTanamFinal = statusLahanFinal === 'kosong'
        ? null
        : (tahun_tanam !== undefined ? tahun_tanam : existing.tahun_tanam);
      validateStatusLahan(statusLahanFinal, tahunTanamFinal);
      updates.status_lahan = statusLahanFinal;
      updates.tahun_tanam = tahunTanamFinal;
    }

    const sertifikatDiubah = SERTIFIKAT_FIELDS.some(f => req.body[f] !== undefined);
    if (sertifikatDiubah) {
      updates.status_verifikasi = 'pending';
      updates.verifikasi_catatan = null;
      updates.verified_by = null;
      updates.verified_at = null;
    }

    const { data, error } = await supabase
      .from('lahan').update(updates).eq('id', id).select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// POST /api/lahan/:id/assign-mandor — Owner: assign mandor (by username) ke lahan
router.post('/:id/assign-mandor', auth, role('owner'), async (req, res) => {
  try {
    const { id } = req.params;
    const { mandor_username } = req.body;

    const { data: lahanRow, error: lahanErr } = await supabase
      .from('lahan').select('pemilik_id').eq('id', id).single();
    if (lahanErr || !lahanRow) return res.status(404).json({ error: 'Lahan tidak ditemukan' });
    if (lahanRow.pemilik_id !== req.user.userId) return res.status(403).json({ error: 'Forbidden' });

    const { data: mandorUser, error: mandorErr } = await supabase
      .from('users').select('id, role').eq('username', mandor_username).single();
    if (mandorErr || !mandorUser || mandorUser.role !== 'mandor') {
      return res.status(404).json({ error: 'Akun mandor tidak ditemukan' });
    }

    const { data, error } = await supabase
      .from('lahan_mandor')
      .upsert({ lahan_id: id, mandor_id: mandorUser.id, status: 'approved' }, { onConflict: 'lahan_id,mandor_id' })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

module.exports = router;
