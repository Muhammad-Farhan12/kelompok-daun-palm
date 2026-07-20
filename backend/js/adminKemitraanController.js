// Admin — Modul Manajemen Kemitraan Formal (Fase 2.1, docs/PRD-fase2.md §1, FR-M02/M03/M04/M07/M10)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { TEMPLATE_KONTRAK_VERSI, TEMPLATE_KONTRAK_ISI, generateNomorAnggota } = require('./kemitraanHelper');

const router = express.Router();

const STATUS_VALID = ['pending', 'aktif', 'nonaktif', 'keluar'];
const KELAS_VALID = ['biasa', 'pengurus', 'kehormatan'];

// GET /api/admin/kemitraan?status=pending&search=budi — daftar calon/anggota (FR-M02)
router.get('/kemitraan', auth, role('admin'), async (req, res) => {
  try {
    let query = supabase
      .from('keanggotaan')
      .select('*, pemilik:pemilik_id(id, full_name, username)')
      .order('created_at', { ascending: false });
    if (req.query.status) query = query.eq('status', req.query.status);

    const { data, error } = await query;
    if (error) throw error;

    const search = (req.query.search || '').toLowerCase().trim();
    const list = search
      ? (data || []).filter(k => (k.pemilik?.full_name || '').toLowerCase().includes(search))
      : (data || []);
    res.json(list);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/kemitraan/:pemilik_id — detail calon/anggota + lahan + riwayat kontrak
router.get('/kemitraan/:pemilik_id', auth, role('admin'), async (req, res) => {
  try {
    const pemilikId = Number(req.params.pemilik_id);
    const { data: keanggotaan, error } = await supabase
      .from('keanggotaan')
      .select('*, pemilik:pemilik_id(id, full_name, username)')
      .eq('pemilik_id', pemilikId)
      .single();
    if (error || !keanggotaan) return res.status(404).json({ error: 'Data keanggotaan tidak ditemukan' });

    const [{ data: lahanList }, { data: kontrakList }] = await Promise.all([
      supabase.from('lahan').select('id, nama, kode, luas_ha, status_verifikasi').eq('pemilik_id', pemilikId),
      supabase.from('kontrak_keanggotaan').select('*').eq('keanggotaan_id', keanggotaan.id)
        .order('created_at', { ascending: false }),
    ]);

    res.json({ ...keanggotaan, lahan: lahanList || [], kontrak: kontrakList || [] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/admin/kemitraan/:pemilik_id/setujui — approve pendaftaran (FR-M03 + FR-M04)
router.post('/kemitraan/:pemilik_id/setujui', auth, role('admin'), async (req, res) => {
  try {
    const pemilikId = Number(req.params.pemilik_id);
    const { data: keanggotaan, error } = await supabase
      .from('keanggotaan').select('*').eq('pemilik_id', pemilikId).single();
    if (error || !keanggotaan) return res.status(404).json({ error: 'Data keanggotaan tidak ditemukan' });
    if (keanggotaan.status !== 'pending') {
      return res.status(400).json({ error: 'Hanya calon anggota berstatus pending yang bisa disetujui' });
    }

    const nomorAnggota = await generateNomorAnggota();
    const { data: updatedKeanggotaan, error: updateErr } = await supabase
      .from('keanggotaan')
      .update({
        nomor_anggota: nomorAnggota,
        tanggal_bergabung: new Date().toISOString().split('T')[0],
        disetujui_oleh: req.user.userId,
      })
      .eq('id', keanggotaan.id)
      .select().single();
    if (updateErr) throw updateErr;

    const { data: kontrak, error: kontrakErr } = await supabase
      .from('kontrak_keanggotaan')
      .insert({
        keanggotaan_id: keanggotaan.id,
        versi_template: TEMPLATE_KONTRAK_VERSI,
        isi_kontrak_snapshot: TEMPLATE_KONTRAK_ISI,
      })
      .select().single();
    if (kontrakErr) throw kontrakErr;

    res.json({ keanggotaan: updatedKeanggotaan, kontrak });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// PATCH /api/admin/kemitraan/:pemilik_id/status — ubah status/kelas anggota (FR-M07, FR-M10)
router.patch('/kemitraan/:pemilik_id/status', auth, role('admin'), async (req, res) => {
  try {
    const pemilikId = Number(req.params.pemilik_id);
    const { status, alasan_keluar, catatan_admin, kelas_anggota } = req.body;

    const { data: keanggotaan, error } = await supabase
      .from('keanggotaan').select('*').eq('pemilik_id', pemilikId).single();
    if (error || !keanggotaan) return res.status(404).json({ error: 'Data keanggotaan tidak ditemukan' });

    const update = {};
    if (status !== undefined) {
      if (!STATUS_VALID.includes(status)) return res.status(400).json({ error: 'Status tidak valid' });
      const perluAlasan = status === 'nonaktif' || status === 'keluar';
      if (perluAlasan && !alasan_keluar) {
        return res.status(400).json({ error: 'Alasan wajib diisi untuk status nonaktif/keluar' });
      }
      update.status = status;
      update.alasan_keluar = perluAlasan ? alasan_keluar : null;
      update.tanggal_keluar = status === 'keluar' ? new Date().toISOString().split('T')[0] : null;
    }
    if (kelas_anggota !== undefined) {
      if (!KELAS_VALID.includes(kelas_anggota)) return res.status(400).json({ error: 'Kelas anggota tidak valid' });
      update.kelas_anggota = kelas_anggota;
    }
    if (catatan_admin !== undefined) update.catatan_admin = catatan_admin;

    if (Object.keys(update).length === 0) {
      return res.status(400).json({ error: 'Tidak ada perubahan yang dikirim' });
    }

    const { data: updated, error: updateErr } = await supabase
      .from('keanggotaan').update(update).eq('id', keanggotaan.id).select().single();
    if (updateErr) throw updateErr;

    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

module.exports = router;
