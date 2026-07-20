// Pemilik — Modul Pemberdayaan Ekonomi & Keuangan: Simpanan Saya + SHU Saya (Fase 2.3, docs/PRD-fase2.md §3)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { getSaldoSimpanan } = require('./shuHelper');

const router = express.Router();

// GET /api/pemilik/simpanan — saldo & riwayat simpanan sendiri (FR-E02)
router.get('/simpanan', auth, role('owner'), async (req, res) => {
  try {
    const [{ data: riwayat }, saldo] = await Promise.all([
      supabase.from('simpanan_anggota').select('*').eq('pemilik_id', req.user.userId).order('tanggal', { ascending: false }),
      getSaldoSimpanan(req.user.userId),
    ]);
    res.json({ riwayat: riwayat || [], saldo });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pemilik/shu — laporan SHU final sendiri, semua tahun buku (FR-E11)
router.get('/shu', auth, role('owner'), async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('shu_final').select('*').eq('pemilik_id', req.user.userId).order('tahun_buku', { ascending: false });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
