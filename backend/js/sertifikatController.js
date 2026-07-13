const express = require('express');
const multer = require('multer');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { uploadDokumen, getSignedUrl, deleteDokumen } = require('./storageService');

const router = express.Router();
const upload = multer({ limits: { fileSize: 10 * 1024 * 1024 } }); // 10MB, memory storage

async function assertOwnsLahan(lahanId, ownerId) {
  const { data, error } = await supabase.from('lahan').select('pemilik_id').eq('id', lahanId).single();
  if (error || !data) {
    throw Object.assign(new Error('Lahan tidak ditemukan'), { statusCode: 404 });
  }
  if (data.pemilik_id !== ownerId) {
    throw Object.assign(new Error('Forbidden'), { statusCode: 403 });
  }
}

// ── Dokumen Sertifikat ───────────────────────────────────────────────────
// POST /api/lahan/:id/dokumen — Owner: upload scan/foto dokumen (multipart, field "file")
router.post('/:id/dokumen', auth, role('owner'), upload.single('file'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertOwnsLahan(lahanId, req.user.userId);

    if (!req.file) return res.status(400).json({ error: 'File wajib diupload' });
    const { jenis_dokumen, catatan } = req.body;
    if (!jenis_dokumen) return res.status(400).json({ error: 'jenis_dokumen wajib diisi' });

    const storagePath = await uploadDokumen(lahanId, jenis_dokumen, req.file);

    const { data, error } = await supabase
      .from('dokumen_sertifikat')
      .insert({
        lahan_id: lahanId,
        jenis_dokumen,
        nama_file: req.file.originalname,
        storage_path: storagePath,
        ukuran_kb: Math.ceil(req.file.size / 1024),
        mime_type: req.file.mimetype,
        uploaded_by: req.user.userId,
        catatan: catatan || null,
      })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// GET /api/lahan/:id/dokumen — Owner & Admin: daftar dokumen + signed URL preview
router.get('/:id/dokumen', auth, role('owner', 'admin'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    if (req.user.role === 'owner') await assertOwnsLahan(lahanId, req.user.userId);

    const { data, error } = await supabase
      .from('dokumen_sertifikat')
      .select('*')
      .eq('lahan_id', lahanId)
      .order('uploaded_at', { ascending: false });
    if (error) throw error;

    const withUrl = await Promise.all((data || []).map(async (d) => ({
      ...d,
      signed_url: await getSignedUrl(d.storage_path).catch(() => null),
    })));
    res.json(withUrl);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

// DELETE /api/lahan/:id/dokumen/:dokId — Owner: hapus dokumen yang salah upload
// (hanya boleh sebelum verified, supaya jejak verifikasi tidak hilang)
router.delete('/:id/dokumen/:dokId', auth, role('owner'), async (req, res) => {
  try {
    const { id, dokId } = req.params;
    await assertOwnsLahan(id, req.user.userId);

    const { data: lahanRow } = await supabase.from('lahan').select('status_verifikasi').eq('id', id).single();
    if (lahanRow?.status_verifikasi === 'verified') {
      return res.status(400).json({ error: 'Dokumen lahan yang sudah terverifikasi tidak bisa dihapus' });
    }

    const { data: dok, error: findErr } = await supabase
      .from('dokumen_sertifikat').select('*').eq('id', dokId).eq('lahan_id', id).single();
    if (findErr || !dok) return res.status(404).json({ error: 'Dokumen tidak ditemukan' });

    await deleteDokumen(dok.storage_path).catch(() => {});
    const { error } = await supabase.from('dokumen_sertifikat').delete().eq('id', dokId);
    if (error) throw error;
    res.json({ success: true });
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// ── Riwayat Kepemilikan ──────────────────────────────────────────────────
// POST /api/lahan/:id/riwayat — Owner: catat pengalihan (warisan/jual-beli/hibah)
// Lahan otomatis terkunci (tidak layak kredit/PSR) sampai admin memvalidasi (FR-S33).
router.post('/:id/riwayat', auth, role('owner'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    await assertOwnsLahan(lahanId, req.user.userId);

    const {
      pemilik_sebelumnya, pemilik_sekarang, jenis_pengalihan,
      tanggal_pengalihan, nomor_akta, notaris, catatan,
    } = req.body;

    const { data, error } = await supabase
      .from('riwayat_kepemilikan')
      .insert({
        lahan_id: lahanId, pemilik_sebelumnya, pemilik_sekarang,
        pemilik_id_baru: req.user.userId, jenis_pengalihan,
        tanggal_pengalihan, nomor_akta, notaris, catatan,
      })
      .select().single();
    if (error) throw error;

    await supabase.from('lahan').update({ riwayat_terkunci: true }).eq('id', lahanId);
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 400).json({ error: err.message });
  }
});

// GET /api/lahan/:id/riwayat — Owner & Admin: daftar riwayat kepemilikan
router.get('/:id/riwayat', auth, role('owner', 'admin'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    if (req.user.role === 'owner') await assertOwnsLahan(lahanId, req.user.userId);

    const { data, error } = await supabase
      .from('riwayat_kepemilikan')
      .select('*')
      .eq('lahan_id', lahanId)
      .order('tanggal_pengalihan', { ascending: false });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(err.statusCode || 500).json({ error: err.message });
  }
});

module.exports = router;
