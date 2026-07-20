// Admin — Modul Pemberdayaan Ekonomi & Keuangan: Simpanan Anggota + SHU Final (Fase 2.3, docs/PRD-fase2.md §3)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { getSaldoSimpanan, getRasioShu, getKontribusiPanenTahun, getPartisipasiSimpananTahun } = require('./shuHelper');
const { hitungMarginKolektifTahun } = require('./distribusiHelper');
const { potongCicilanDariShu } = require('./saprotanHelper');
const { toCsv, sendCsv } = require('./csvHelper');

const router = express.Router();

// ── Simpanan Anggota (FR-E01) ──────────────────────────────────────────
// POST /api/admin/simpanan — catat setor/tarik manual per transaksi
router.post('/simpanan', auth, role('admin'), async (req, res) => {
  try {
    const { pemilik_id, jenis, tipe_transaksi, jumlah, tanggal, keterangan } = req.body;
    if (!pemilik_id || !jenis || !tipe_transaksi || !jumlah || !tanggal) {
      return res.status(400).json({ error: 'pemilik_id, jenis, tipe_transaksi, jumlah, dan tanggal wajib diisi' });
    }
    if (!['pokok', 'wajib', 'sukarela'].includes(jenis)) return res.status(400).json({ error: 'Jenis simpanan tidak valid' });
    if (!['setor', 'tarik'].includes(tipe_transaksi)) return res.status(400).json({ error: 'Tipe transaksi tidak valid' });
    if (Number(jumlah) <= 0) return res.status(400).json({ error: 'Jumlah harus lebih besar dari 0' });

    if (tipe_transaksi === 'tarik') {
      const saldo = await getSaldoSimpanan(pemilik_id);
      if (saldo[jenis] < Number(jumlah)) {
        return res.status(400).json({ error: `Saldo simpanan ${jenis} tidak cukup (saldo saat ini: ${saldo[jenis]})` });
      }
    }

    const { data, error } = await supabase
      .from('simpanan_anggota')
      .insert({ pemilik_id, jenis, tipe_transaksi, jumlah, tanggal, keterangan, dicatat_oleh: req.user.userId })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/admin/simpanan/:pemilik_id — saldo & riwayat 1 anggota
router.get('/simpanan/:pemilik_id', auth, role('admin'), async (req, res) => {
  try {
    const pemilikId = Number(req.params.pemilik_id);
    const [{ data: riwayat }, saldo] = await Promise.all([
      supabase.from('simpanan_anggota').select('*').eq('pemilik_id', pemilikId).order('tanggal', { ascending: false }),
      getSaldoSimpanan(pemilikId),
    ]);
    res.json({ riwayat: riwayat || [], saldo });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ── SHU Final (FR-E04-E13) ──────────────────────────────────────────────
// POST /api/admin/shu/hitung — tutup buku tahunan, generate draft shu_final semua anggota aktif
router.post('/shu/hitung', auth, role('admin'), async (req, res) => {
  try {
    const { tahun_buku, biaya_operasional } = req.body;
    if (!tahun_buku) return res.status(400).json({ error: 'tahun_buku wajib diisi' });
    const biayaOps = Number(biaya_operasional) || 0;

    const { data: sudahDisahkan } = await supabase
      .from('shu_final').select('id').eq('tahun_buku', tahun_buku).neq('status_pembayaran', 'draft').limit(1);
    if (sudahDisahkan && sudahDisahkan.length > 0) {
      return res.status(400).json({ error: `SHU tahun ${tahun_buku} sudah disahkan, tidak bisa dihitung ulang` });
    }

    const { data: anggotaAktif, error: anggotaErr } = await supabase
      .from('keanggotaan').select('pemilik_id').eq('status', 'aktif');
    if (anggotaErr) throw anggotaErr;
    if (!anggotaAktif || anggotaAktif.length === 0) {
      return res.status(400).json({ error: 'Tidak ada anggota aktif untuk dihitung SHU-nya' });
    }

    const [kgPerPemilik, simpananPerPemilik, rasio, marginKolektif] = await Promise.all([
      getKontribusiPanenTahun(tahun_buku),
      getPartisipasiSimpananTahun(tahun_buku),
      getRasioShu(),
      hitungMarginKolektifTahun(tahun_buku),
    ]);

    const totalShuPoolTahunan = Math.max(0, Math.round(marginKolektif - biayaOps));
    const totalKgKoperasi = [...kgPerPemilik.values()].reduce((a, b) => a + b, 0);
    const totalSimpananKoperasi = [...simpananPerPemilik.values()].reduce((a, b) => a + Math.max(0, b), 0);

    const rows = anggotaAktif.map(a => {
      const pemilikId = a.pemilik_id;
      const kg = kgPerPemilik.get(pemilikId) || 0;
      const simpanan = Math.max(0, simpananPerPemilik.get(pemilikId) || 0);

      const persenKontribusiPanen = totalKgKoperasi > 0 ? (kg / totalKgKoperasi) * 100 : 0;
      const persenPartisipasiSimpanan = totalSimpananKoperasi > 0 ? (simpanan / totalSimpananKoperasi) * 100 : 0;

      // Edge case §3.4: total simpanan koperasi = 0 → 100% SHU dari komponen kontribusi panen.
      const poolPanenEfektif = totalSimpananKoperasi > 0 ? totalShuPoolTahunan * (rasio.panen / 100) : totalShuPoolTahunan;
      const poolSimpananEfektif = totalSimpananKoperasi > 0 ? totalShuPoolTahunan * (rasio.simpanan / 100) : 0;

      const shuDariPanen = Math.round(poolPanenEfektif * (persenKontribusiPanen / 100));
      const shuDariSimpanan = Math.round(poolSimpananEfektif * (persenPartisipasiSimpanan / 100));

      return {
        tahun_buku,
        pemilik_id: pemilikId,
        total_kg_kontribusi: Number(kg.toFixed(2)),
        persen_kontribusi_panen: Number(persenKontribusiPanen.toFixed(3)),
        total_simpanan_tahun_ini: Math.round(simpanan),
        persen_partisipasi_simpanan: Number(persenPartisipasiSimpanan.toFixed(3)),
        total_shu_pool_tahunan: totalShuPoolTahunan,
        shu_dari_panen: shuDariPanen,
        shu_dari_simpanan: shuDariSimpanan,
        potongan_cicilan_pinjaman: 0, // dipotong oleh Modul Saprotan (§4.3 FR-SAP12) setelah baris ini tersimpan
        shu_final_diterima: shuDariPanen + shuDariSimpanan,
        status_pembayaran: 'draft',
      };
    });

    // Hapus draft lama tahun ini kalau re-run sebelum disahkan — supaya idempoten (FR-E04).
    await supabase.from('shu_final').delete().eq('tahun_buku', tahun_buku).eq('status_pembayaran', 'draft');

    const { data: inserted, error: insertErr } = await supabase.from('shu_final').insert(rows).select();
    if (insertErr) throw insertErr;

    // FR-SAP12 (§4.3): potong cicilan pinjaman jatuh tempo tahun ini dari SHU tiap anggota,
    // baru sekarang bisa jalan karena butuh shu_final.id (shu_final_id_sumber) yang baru dibuat.
    const hasilAkhir = [];
    for (const row of inserted) {
      const shuSebelumPotongan = Number(row.shu_dari_panen) + Number(row.shu_dari_simpanan);
      const potongan = await potongCicilanDariShu(row.pemilik_id, tahun_buku, shuSebelumPotongan, row.id);
      if (potongan > 0) {
        const { data: updatedRow, error: updateErr } = await supabase
          .from('shu_final')
          .update({ potongan_cicilan_pinjaman: potongan, shu_final_diterima: shuSebelumPotongan - potongan })
          .eq('id', row.id).select().single();
        if (updateErr) throw updateErr;
        hasilAkhir.push(updatedRow);
      } else {
        hasilAkhir.push(row);
      }
    }

    res.json({ tahun_buku, total_shu_pool_tahunan: totalShuPoolTahunan, jumlah_anggota: hasilAkhir.length, hasil: hasilAkhir });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/admin/shu?tahun_buku= — daftar hasil hitung untuk direview (FR-E08)
router.get('/shu', auth, role('admin'), async (req, res) => {
  try {
    let query = supabase.from('shu_final').select('*, pemilik:pemilik_id(full_name)').order('shu_final_diterima', { ascending: false });
    if (req.query.tahun_buku) query = query.eq('tahun_buku', Number(req.query.tahun_buku));
    const { data, error } = await query;
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// PATCH /api/admin/shu/:id — koreksi manual sebelum sahkan, catatan wajib (FR-E08)
router.patch('/shu/:id', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { shu_dari_panen, shu_dari_simpanan, catatan_koreksi } = req.body;
    if (!catatan_koreksi) return res.status(400).json({ error: 'Catatan koreksi wajib diisi' });

    const { data: existing, error: findErr } = await supabase.from('shu_final').select('*').eq('id', id).single();
    if (findErr || !existing) return res.status(404).json({ error: 'Data SHU tidak ditemukan' });
    if (existing.status_pembayaran !== 'draft') {
      return res.status(400).json({ error: 'Hanya SHU berstatus draft yang bisa dikoreksi' });
    }

    const shuPanen = shu_dari_panen != null ? Number(shu_dari_panen) : Number(existing.shu_dari_panen);
    const shuSimpanan = shu_dari_simpanan != null ? Number(shu_dari_simpanan) : Number(existing.shu_dari_simpanan);
    const shuFinalDiterima = shuPanen + shuSimpanan - Number(existing.potongan_cicilan_pinjaman || 0);

    const { data: updated, error: updateErr } = await supabase
      .from('shu_final')
      .update({ shu_dari_panen: shuPanen, shu_dari_simpanan: shuSimpanan, shu_final_diterima: shuFinalDiterima, catatan_koreksi })
      .eq('id', id).select().single();
    if (updateErr) throw updateErr;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/shu/sahkan — sahkan hasil RAT, kunci semua baris draft tahun itu (FR-E09)
router.post('/shu/sahkan', auth, role('admin'), async (req, res) => {
  try {
    const { tahun_buku } = req.body;
    if (!tahun_buku) return res.status(400).json({ error: 'tahun_buku wajib diisi' });

    const { data: draftRows } = await supabase
      .from('shu_final').select('id').eq('tahun_buku', tahun_buku).eq('status_pembayaran', 'draft');
    if (!draftRows || draftRows.length === 0) {
      return res.status(400).json({ error: `Tidak ada draft SHU tahun ${tahun_buku} untuk disahkan` });
    }

    const { data: updated, error } = await supabase
      .from('shu_final').update({ status_pembayaran: 'disahkan_rat' })
      .eq('tahun_buku', tahun_buku).eq('status_pembayaran', 'draft').select();
    if (error) throw error;
    res.json({ tahun_buku, jumlah_disahkan: updated.length });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/shu/:id/bayar — catat pembayaran SHU aktual per anggota (FR-E10)
router.post('/shu/:id/bayar', auth, role('admin'), async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { tanggal_dibayar } = req.body;

    const { data: existing, error: findErr } = await supabase.from('shu_final').select('*').eq('id', id).single();
    if (findErr || !existing) return res.status(404).json({ error: 'Data SHU tidak ditemukan' });
    if (existing.status_pembayaran !== 'disahkan_rat') {
      return res.status(400).json({ error: 'SHU harus disahkan RAT dulu sebelum dibayar' });
    }

    const { data: updated, error } = await supabase
      .from('shu_final')
      .update({ status_pembayaran: 'dibayar', tanggal_dibayar: tanggal_dibayar || new Date().toISOString().split('T')[0] })
      .eq('id', id).select().single();
    if (error) throw error;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/admin/shu/ekspor?tahun_buku= — laporan distribusi SHU untuk RAT (FR-E12)
router.get('/shu/ekspor', auth, role('admin'), async (req, res) => {
  try {
    const tahunBuku = Number(req.query.tahun_buku) || new Date().getFullYear();
    const { data, error } = await supabase
      .from('shu_final').select('*, pemilik:pemilik_id(full_name)').eq('tahun_buku', tahunBuku);
    if (error) throw error;

    const csv = toCsv(data || [], [
      { label: 'Nama Anggota', value: r => r.pemilik?.full_name || '-' },
      { label: 'Kontribusi Panen (kg)', value: r => r.total_kg_kontribusi },
      { label: 'Kontribusi Panen (%)', value: r => r.persen_kontribusi_panen },
      { label: 'Simpanan Tahun Ini', value: r => r.total_simpanan_tahun_ini },
      { label: 'Partisipasi Simpanan (%)', value: r => r.persen_partisipasi_simpanan },
      { label: 'SHU dari Panen', value: r => r.shu_dari_panen },
      { label: 'SHU dari Simpanan', value: r => r.shu_dari_simpanan },
      { label: 'Potongan Cicilan', value: r => r.potongan_cicilan_pinjaman },
      { label: 'SHU Final Diterima', value: r => r.shu_final_diterima },
      { label: 'Status', value: r => r.status_pembayaran },
    ]);
    sendCsv(res, `laporan-shu-${tahunBuku}.csv`, csv);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
