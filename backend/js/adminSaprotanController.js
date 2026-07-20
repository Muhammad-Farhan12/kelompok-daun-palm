// Admin — Modul Peningkatan Kapasitas & Saprotan (Fase 2.4, docs/PRD-fase2.md §4)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { buatJadwalCicilan } = require('./saprotanHelper');
const { toCsv, sendCsv } = require('./csvHelper');

const router = express.Router();

// ── Inventaris Saprotan (FR-SAP01, FR-SAP02) ────────────────────────────
router.post('/saprotan', auth, role('admin'), async (req, res) => {
  try {
    const { nama_item, kategori, satuan, harga_per_satuan, stok_minimum_alert } = req.body;
    if (!nama_item || !kategori || !satuan || harga_per_satuan == null) {
      return res.status(400).json({ error: 'nama_item, kategori, satuan, dan harga_per_satuan wajib diisi' });
    }
    const { data, error } = await supabase
      .from('inventaris_saprotan')
      .insert({ nama_item, kategori, satuan, harga_per_satuan, stok_minimum_alert: stok_minimum_alert || 0 })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

router.get('/saprotan', auth, role('admin'), async (req, res) => {
  try {
    const { data, error } = await supabase.from('inventaris_saprotan').select('*').order('nama_item');
    if (error) throw error;
    const withAlert = (data || []).map(item => ({
      ...item,
      perlu_restock: Number(item.stok_saat_ini) <= Number(item.stok_minimum_alert || 0),
    }));
    res.json(withAlert);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/saprotan/:id/restock', auth, role('admin'), async (req, res) => {
  try {
    const itemId = Number(req.params.id);
    const { jumlah, tanggal } = req.body;
    if (!jumlah || Number(jumlah) <= 0) return res.status(400).json({ error: 'jumlah wajib > 0' });

    const { data: item, error } = await supabase.from('inventaris_saprotan').select('*').eq('id', itemId).single();
    if (error || !item) return res.status(404).json({ error: 'Item tidak ditemukan' });

    await supabase.from('mutasi_saprotan').insert({
      item_id: itemId, tipe: 'masuk', jumlah, tanggal: tanggal || new Date().toISOString().split('T')[0],
      dicatat_oleh: req.user.userId,
    });

    const { data: updated, error: updateErr } = await supabase
      .from('inventaris_saprotan')
      .update({ stok_saat_ini: Number(item.stok_saat_ini) + Number(jumlah) })
      .eq('id', itemId).select().single();
    if (updateErr) throw updateErr;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ── Pengajuan Pinjaman (FR-SAP04-09, FR-SAP14, FR-SAP15) ────────────────
// GET /api/admin/pinjaman/ekspor HARUS didaftarkan sebelum '/pinjaman/:id' (Express match urutan).
router.get('/pinjaman/ekspor', auth, role('admin'), async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('pengajuan_pinjaman').select('*, pemilik:pemilik_id(full_name), item:item_id(nama_item)')
      .order('created_at', { ascending: false });
    if (error) throw error;
    const csv = toCsv(data || [], [
      { label: 'Nama Anggota', value: r => r.pemilik?.full_name || '-' },
      { label: 'Jenis', value: r => r.jenis },
      { label: 'Item', value: r => r.item?.nama_item || '-' },
      { label: 'Nilai (Rp)', value: r => r.nilai_rupiah },
      { label: 'Jumlah Cicilan', value: r => r.jumlah_cicilan },
      { label: 'Status', value: r => r.status },
    ]);
    sendCsv(res, 'laporan-pinjaman.csv', csv);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/pinjaman', auth, role('admin'), async (req, res) => {
  try {
    let query = supabase
      .from('pengajuan_pinjaman').select('*, pemilik:pemilik_id(full_name), item:item_id(nama_item, satuan)')
      .order('created_at', { ascending: false });
    if (req.query.status) query = query.eq('status', req.query.status);
    const { data, error } = await query;
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/pinjaman/:id — detail + estimasi kapasitas bayar (FR-SAP04, referensi bukan syarat kaku)
router.get('/pinjaman/:id', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { data: pinjaman, error } = await supabase
      .from('pengajuan_pinjaman').select('*, pemilik:pemilik_id(full_name), item:item_id(nama_item, satuan, stok_saat_ini)')
      .eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pengajuan tidak ditemukan' });

    const { data: cicilan } = await supabase.from('cicilan_pinjaman').select('*').eq('pinjaman_id', id).order('cicilan_ke');

    const enamBulanLalu = new Date();
    enamBulanLalu.setMonth(enamBulanLalu.getMonth() - 6);
    const startDate = enamBulanLalu.toISOString().split('T')[0];
    const { data: lahanList } = await supabase.from('lahan').select('id').eq('pemilik_id', pinjaman.pemilik_id);
    const lahanIds = (lahanList || []).map(l => l.id);
    let totalKg6Bulan = 0;
    if (lahanIds.length > 0) {
      const { data: sesi } = await supabase
        .from('sesi_panen').select('berat_bersih_kg').in('lahan_id', lahanIds).gte('tanggal_panen', startDate);
      totalKg6Bulan = (sesi || []).reduce((s, x) => s + Number(x.berat_bersih_kg || 0), 0);
    }
    const { data: hargaTerkini } = await supabase
      .from('harga_tbs').select('harga_per_kg').order('berlaku_dari', { ascending: false }).limit(1).maybeSingle();
    const estimasiKapasitasBayar = Math.round(totalKg6Bulan * Number(hargaTerkini?.harga_per_kg || 0));

    res.json({ ...pinjaman, cicilan: cicilan || [], estimasi_kapasitas_bayar: estimasiKapasitasBayar });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/admin/pinjaman/:id/setujui — saprotan: setujui & salurkan sekaligus (FR-SAP06/07/08).
// modal_tunai: hanya setujui, penyaluran dicatat terpisah lewat /salurkan (FR-SAP09).
router.post('/pinjaman/:id/setujui', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { jumlah_cicilan, catatan_admin } = req.body;
    if (!jumlah_cicilan || Number(jumlah_cicilan) < 1) {
      return res.status(400).json({ error: 'jumlah_cicilan wajib diisi (dalam tahun buku SHU, minimal 1)' });
    }

    const { data: pinjaman, error } = await supabase.from('pengajuan_pinjaman').select('*').eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pengajuan tidak ditemukan' });
    if (pinjaman.status !== 'diajukan') {
      return res.status(400).json({ error: 'Hanya pengajuan berstatus diajukan yang bisa disetujui' });
    }

    if (pinjaman.jenis === 'saprotan') {
      const { data: item, error: itemErr } = await supabase.from('inventaris_saprotan').select('*').eq('id', pinjaman.item_id).single();
      if (itemErr || !item) return res.status(404).json({ error: 'Item saprotan tidak ditemukan' });
      // FR-SAP07: validasi stok saat approve (bukan saat pengajuan dibuat) — cegah race condition
      if (Number(item.stok_saat_ini) < Number(pinjaman.jumlah_diminta)) {
        return res.status(400).json({ error: `Stok tidak cukup (tersedia ${item.stok_saat_ini} ${item.satuan})` });
      }

      await supabase.from('mutasi_saprotan').insert({
        item_id: pinjaman.item_id, tipe: 'keluar', jumlah: pinjaman.jumlah_diminta,
        pemilik_id: pinjaman.pemilik_id, pengajuan_pinjaman_id: id,
        tanggal: new Date().toISOString().split('T')[0], dicatat_oleh: req.user.userId,
      });
      await supabase.from('inventaris_saprotan')
        .update({ stok_saat_ini: Number(item.stok_saat_ini) - Number(pinjaman.jumlah_diminta) })
        .eq('id', pinjaman.item_id);
    }

    const statusBaru = pinjaman.jenis === 'saprotan' ? 'disalurkan' : 'disetujui';
    const { data: updated, error: updateErr } = await supabase
      .from('pengajuan_pinjaman')
      .update({ status: statusBaru, jumlah_cicilan, catatan_admin, disetujui_oleh: req.user.userId })
      .eq('id', id).select().single();
    if (updateErr) throw updateErr;

    // Jadwal cicilan dibuat begitu barang/dana benar-benar tersalurkan (FR-SAP08) —
    // untuk saprotan itu sekarang juga, untuk modal_tunai baru saat /salurkan dipanggil.
    if (statusBaru === 'disalurkan') await buatJadwalCicilan(updated, jumlah_cicilan);

    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/pinjaman/:id/tolak
router.post('/pinjaman/:id/tolak', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { catatan_admin } = req.body;
    const { data: pinjaman, error } = await supabase.from('pengajuan_pinjaman').select('*').eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pengajuan tidak ditemukan' });
    if (pinjaman.status !== 'diajukan') return res.status(400).json({ error: 'Hanya pengajuan berstatus diajukan yang bisa ditolak' });

    const { data: updated, error: updateErr } = await supabase
      .from('pengajuan_pinjaman')
      .update({ status: 'ditolak', catatan_admin, disetujui_oleh: req.user.userId })
      .eq('id', id).select().single();
    if (updateErr) throw updateErr;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/pinjaman/:id/salurkan — modal tunai: catat transfer manual + buat jadwal cicilan (FR-SAP09)
router.post('/pinjaman/:id/salurkan', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { data: pinjaman, error } = await supabase.from('pengajuan_pinjaman').select('*').eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pengajuan tidak ditemukan' });
    if (pinjaman.jenis !== 'modal_tunai') return res.status(400).json({ error: 'Endpoint ini hanya untuk pinjaman modal_tunai' });
    if (pinjaman.status !== 'disetujui') return res.status(400).json({ error: 'Pinjaman harus disetujui dulu sebelum disalurkan' });

    const { data: updated, error: updateErr } = await supabase
      .from('pengajuan_pinjaman').update({ status: 'disalurkan' }).eq('id', id).select().single();
    if (updateErr) throw updateErr;

    await buatJadwalCicilan(updated, pinjaman.jumlah_cicilan);
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/pinjaman/:id/macet — tandai macet manual, tindak lanjut di luar sistem (FR-SAP14)
router.post('/pinjaman/:id/macet', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { data: pinjaman, error } = await supabase.from('pengajuan_pinjaman').select('*').eq('id', id).single();
    if (error || !pinjaman) return res.status(404).json({ error: 'Pengajuan tidak ditemukan' });

    const { data: updated, error: updateErr } = await supabase
      .from('pengajuan_pinjaman').update({ status: 'macet' }).eq('id', id).select().single();
    if (updateErr) throw updateErr;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

module.exports = router;
