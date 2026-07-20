// Pemilik — Modul Peningkatan Kapasitas & Saprotan (Fase 2.4, docs/PRD-fase2.md §4)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { alokasikanPembayaranMandiri } = require('./saprotanHelper');

const router = express.Router();

// GET /api/pemilik/saprotan — daftar item + harga (referensi saat ajukan pinjaman)
router.get('/saprotan', auth, role('owner'), async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('inventaris_saprotan')
      .select('id, nama_item, kategori, satuan, harga_per_satuan, stok_saat_ini')
      .order('nama_item');
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/pemilik/pinjaman — ajukan pinjaman modal tunai/saprotan (FR-SAP03)
router.post('/pinjaman', auth, role('owner'), async (req, res) => {
  try {
    const { jenis, item_id, jumlah_diminta, tujuan } = req.body;
    if (!jenis || !jumlah_diminta) return res.status(400).json({ error: 'jenis dan jumlah_diminta wajib diisi' });
    if (!['modal_tunai', 'saprotan'].includes(jenis)) return res.status(400).json({ error: 'Jenis tidak valid' });
    if (jenis === 'saprotan' && !item_id) return res.status(400).json({ error: 'item_id wajib diisi untuk jenis saprotan' });
    if (Number(jumlah_diminta) <= 0) return res.status(400).json({ error: 'jumlah_diminta harus lebih besar dari 0' });

    let nilaiRupiah = Number(jumlah_diminta);
    if (jenis === 'saprotan') {
      const { data: item, error: itemErr } = await supabase
        .from('inventaris_saprotan').select('harga_per_satuan').eq('id', item_id).single();
      if (itemErr || !item) return res.status(404).json({ error: 'Item saprotan tidak ditemukan' });
      nilaiRupiah = Number(jumlah_diminta) * Number(item.harga_per_satuan);
    }

    const { data, error } = await supabase
      .from('pengajuan_pinjaman')
      .insert({
        pemilik_id: req.user.userId, jenis, item_id: jenis === 'saprotan' ? item_id : null,
        jumlah_diminta, nilai_rupiah: Math.round(nilaiRupiah), tujuan,
      })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/pemilik/pinjaman — daftar pinjaman sendiri (FR-SAP10)
router.get('/pinjaman', auth, role('owner'), async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('pengajuan_pinjaman').select('*, item:item_id(nama_item, satuan)')
      .eq('pemilik_id', req.user.userId).order('created_at', { ascending: false });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pemilik/pinjaman/:id — detail + jadwal cicilan + riwayat bayar mandiri (FR-SAP10, FR-SAP18)
router.get('/pinjaman/:id', auth, role('owner'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { data: pinjaman, error } = await supabase
      .from('pengajuan_pinjaman').select('*, item:item_id(nama_item, satuan)').eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pinjaman tidak ditemukan' });
    if (pinjaman.pemilik_id !== req.user.userId) return res.status(403).json({ error: 'Pinjaman ini bukan milik Anda' });

    const [{ data: cicilan }, { data: pembayaranMandiri }] = await Promise.all([
      supabase.from('cicilan_pinjaman').select('*').eq('pinjaman_id', id).order('cicilan_ke'),
      supabase.from('pembayaran_mandiri_pinjaman').select('*').eq('pinjaman_id', id).order('tanggal', { ascending: false }),
    ]);
    res.json({ ...pinjaman, cicilan: cicilan || [], pembayaran_mandiri: pembayaranMandiri || [] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/pemilik/pinjaman/:id/bayar-mandiri — cicilan sukarela dari uang panen harian sendiri (FR-SAP16/17)
router.post('/pinjaman/:id/bayar-mandiri', auth, role('owner'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { jumlah, tanggal, keterangan } = req.body;
    if (!jumlah || Number(jumlah) <= 0) return res.status(400).json({ error: 'jumlah wajib > 0' });
    if (!tanggal) return res.status(400).json({ error: 'tanggal wajib diisi' });

    const { data: pinjaman, error } = await supabase.from('pengajuan_pinjaman').select('*').eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pinjaman tidak ditemukan' });
    if (pinjaman.pemilik_id !== req.user.userId) return res.status(403).json({ error: 'Pinjaman ini bukan milik Anda' });
    if (pinjaman.status !== 'disalurkan') {
      return res.status(400).json({ error: 'Pinjaman ini tidak sedang aktif berjalan' });
    }

    const { data: pembayaran, error: bayarErr } = await supabase
      .from('pembayaran_mandiri_pinjaman')
      .insert({ pinjaman_id: id, jumlah, tanggal, keterangan, dicatat_oleh: req.user.userId })
      .select().single();
    if (bayarErr) throw bayarErr;

    await alokasikanPembayaranMandiri(id, Number(jumlah));
    res.json(pembayaran);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

module.exports = router;
