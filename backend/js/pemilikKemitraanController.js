// Pemilik — Modul Manajemen Kemitraan Formal (Fase 2.1, docs/PRD-fase2.md §1, FR-M05/M06/M09)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');

const router = express.Router();

// GET /api/pemilik/keanggotaan — profil keanggotaan sendiri + kontrak terbaru (FR-M09)
router.get('/keanggotaan', auth, role('owner'), async (req, res) => {
  try {
    const { data: keanggotaan, error } = await supabase
      .from('keanggotaan').select('*').eq('pemilik_id', req.user.userId).maybeSingle();
    if (error) throw error;
    if (!keanggotaan) return res.status(404).json({ error: 'Data keanggotaan belum tersedia' });

    const { data: kontrakTerbaru } = await supabase
      .from('kontrak_keanggotaan')
      .select('*')
      .eq('keanggotaan_id', keanggotaan.id)
      .order('created_at', { ascending: false })
      .limit(1)
      .maybeSingle();

    res.json({ ...keanggotaan, kontrak_terbaru: kontrakTerbaru || null });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/pemilik/keanggotaan/kontrak/:kontrak_id/setujui — setujui kontrak (FR-M05 + FR-M06)
router.post('/keanggotaan/kontrak/:kontrak_id/setujui', auth, role('owner'), async (req, res) => {
  try {
    const kontrakId = Number(req.params.kontrak_id);
    const { data: kontrak, error } = await supabase
      .from('kontrak_keanggotaan')
      .select('*, keanggotaan:keanggotaan_id(id, pemilik_id)')
      .eq('id', kontrakId)
      .single();
    if (error || !kontrak) return res.status(404).json({ error: 'Kontrak tidak ditemukan' });
    if (kontrak.keanggotaan.pemilik_id !== req.user.userId) {
      return res.status(403).json({ error: 'Kontrak ini bukan milik Anda' });
    }
    if (kontrak.status !== 'menunggu_ttd') {
      return res.status(400).json({ error: 'Kontrak ini sudah diproses sebelumnya' });
    }

    // e-signature sederhana: checkbox + timestamp + device info — BUKAN PKI/tanda
    // tangan digital resmi (lihat catatan kolom bukti_persetujuan di schema.sql).
    const bukti = JSON.stringify({
      disetujui_at: new Date().toISOString(),
      device: req.headers['user-agent'] || null,
    });

    const { data: updatedKontrak, error: kontrakErr } = await supabase
      .from('kontrak_keanggotaan')
      .update({ status: 'disetujui', disetujui_at: new Date().toISOString(), bukti_persetujuan: bukti })
      .eq('id', kontrakId)
      .select().single();
    if (kontrakErr) throw kontrakErr;

    const { data: updatedKeanggotaan, error: keanggotaanErr } = await supabase
      .from('keanggotaan')
      .update({ status: 'aktif' })
      .eq('id', kontrak.keanggotaan.id)
      .select().single();
    if (keanggotaanErr) throw keanggotaanErr;

    res.json({ kontrak: updatedKontrak, keanggotaan: updatedKeanggotaan });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/pemilik/keanggotaan/kontrak/:kontrak_id/tolak — tolak kontrak
router.post('/keanggotaan/kontrak/:kontrak_id/tolak', auth, role('owner'), async (req, res) => {
  try {
    const kontrakId = Number(req.params.kontrak_id);
    const { data: kontrak, error } = await supabase
      .from('kontrak_keanggotaan')
      .select('*, keanggotaan:keanggotaan_id(pemilik_id)')
      .eq('id', kontrakId)
      .single();
    if (error || !kontrak) return res.status(404).json({ error: 'Kontrak tidak ditemukan' });
    if (kontrak.keanggotaan.pemilik_id !== req.user.userId) {
      return res.status(403).json({ error: 'Kontrak ini bukan milik Anda' });
    }
    if (kontrak.status !== 'menunggu_ttd') {
      return res.status(400).json({ error: 'Kontrak ini sudah diproses sebelumnya' });
    }

    const { data: updated, error: updateErr } = await supabase
      .from('kontrak_keanggotaan')
      .update({ status: 'ditolak' })
      .eq('id', kontrakId)
      .select().single();
    if (updateErr) throw updateErr;

    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

module.exports = router;
