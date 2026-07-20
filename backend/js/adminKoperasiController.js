const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const {
  getBulanIniRange,
  getShuPoolUntukBulan,
  getProduksiPerAnggota,
  getTrenProduksiKoperasi,
  getTrenKontribusiAnggota,
  getAnggotaTurun,
} = require('./koperasiHelper');
const { toCsv, sendCsv } = require('./csvHelper');

const router = express.Router();

// Cache in-memory 5 menit hanya untuk rentang default (bulan berjalan) — FR-K04/NFR-08/DC-09.
const CACHE_TTL_MS = 5 * 60 * 1000;
let statsCache = null; // { data, expiresAt }

function toDateStr(d) {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

// null = pakai default bulan berjalan (bisa di-cache). Selain itu = rentang custom (FR-K10).
function resolveRentangKustom(query) {
  if (query.start && query.end) return { start: query.start, end: query.end };
  if (!query.periode || query.periode === 'bulan_ini') return null;

  const now = new Date();
  if (query.periode === 'hari_ini') {
    const s = toDateStr(now);
    return { start: s, end: s };
  }
  if (query.periode === 'minggu_ini') {
    const dow = now.getDay() === 0 ? 7 : now.getDay(); // Senin=1..Minggu=7
    const monday = new Date(now);
    monday.setDate(now.getDate() - (dow - 1));
    return { start: toDateStr(monday), end: toDateStr(now) };
  }
  return null;
}

// GET /api/admin/koperasi-stats — agregasi produksi seluruh anggota koperasi (FR-K01-K05, K10)
// Query opsional: ?bulan_tren=3..12 (default 6), ?periode=hari_ini|minggu_ini|bulan_ini, ?start=&end=
router.get('/koperasi-stats', auth, role('admin'), async (req, res) => {
  try {
    const bulanIni = getBulanIniRange();
    const rentangKustom = resolveRentangKustom(req.query);
    const rentang = rentangKustom || bulanIni;
    const useCache = !rentangKustom;

    if (useCache && statsCache && statsCache.expiresAt > Date.now()) {
      return res.json(statsCache.data);
    }

    const [produksi, trenProduksi, anggotaTurun] = await Promise.all([
      getProduksiPerAnggota(rentang.start, rentang.end),
      getTrenProduksiKoperasi(Number(req.query.bulan_tren) || 6),
      getAnggotaTurun(30),
    ]);

    let ringkasan;
    if (!rentangKustom) {
      const { data: viewRow, error } = await supabase
        .from('v_koperasi_stats_bulan_ini').select('*').single();
      if (error) throw error;
      ringkasan = {
        total_anggota_aktif: viewRow.total_anggota_aktif,
        total_lahan_tersertifikat: viewRow.total_lahan_tersertifikat,
        total_luas_ha: Number(viewRow.total_luas_ha),
        total_panen_ton: Number(viewRow.total_panen_ton),
        total_nilai_jual: Number(viewRow.total_nilai_jual),
        shu_pool_bulan_ini: Number(viewRow.shu_pool_bulan_ini || 0),
      };
    } else {
      const [{ data: lahanVerified }, { count: totalAnggotaAktif }] = await Promise.all([
        supabase.from('lahan').select('id, pemilik_id, luas_ha')
          .eq('status_verifikasi', 'verified').eq('is_active', true),
        // v8 (docs/PRD-fase2.md §1): anggota aktif = keanggotaan.status='aktif', bukan lagi
        // "punya lahan verified" — dua hal terpisah sejak Modul Kemitraan Formal ada.
        supabase.from('keanggotaan').select('id', { count: 'exact', head: true }).eq('status', 'aktif'),
      ]);
      ringkasan = {
        total_anggota_aktif: totalAnggotaAktif || 0,
        total_lahan_tersertifikat: (lahanVerified || []).length,
        total_luas_ha: Number((lahanVerified || []).reduce((s, l) => s + Number(l.luas_ha || 0), 0).toFixed(2)),
        total_panen_ton: Number((produksi.totalKg / 1000).toFixed(2)),
        total_nilai_jual: produksi.totalNilaiJual,
        shu_pool_bulan_ini: await getShuPoolUntukBulan(bulanIni.start),
      };
    }

    const data = {
      periode: rentang,
      ...ringkasan,
      top_5_kontributor: produksi.list.slice(0, 5),
      tren_produksi: trenProduksi,
      anggota_turun: anggotaTurun,
    };

    if (useCache) statsCache = { data, expiresAt: Date.now() + CACHE_TTL_MS };
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// PUT /api/admin/koperasi-config — set MONTHLY_SHU_POOL bulanan (FR-K07) + opsional
// rasio alokasi SHU final (Fase 2.3 §3.2 — default 60/40 kalau tidak pernah di-set)
router.put('/koperasi-config', auth, role('admin'), async (req, res) => {
  try {
    const {
      monthly_shu_pool, berlaku_bulan, catatan,
      rasio_shu_dari_panen_persen, rasio_shu_dari_simpanan_persen,
    } = req.body;
    if (monthly_shu_pool == null || Number(monthly_shu_pool) < 0) {
      return res.status(400).json({ error: 'monthly_shu_pool wajib diisi dan tidak boleh negatif' });
    }
    if (!berlaku_bulan) {
      return res.status(400).json({ error: 'berlaku_bulan wajib diisi (format YYYY-MM-01)' });
    }
    if (
      rasio_shu_dari_panen_persen != null && rasio_shu_dari_simpanan_persen != null &&
      Number(rasio_shu_dari_panen_persen) + Number(rasio_shu_dari_simpanan_persen) !== 100
    ) {
      return res.status(400).json({ error: 'Rasio SHU dari panen + simpanan harus totalnya 100%' });
    }

    const payload = { monthly_shu_pool, berlaku_bulan, catatan: catatan || null, set_oleh: req.user.userId };
    if (rasio_shu_dari_panen_persen != null) payload.rasio_shu_dari_panen_persen = rasio_shu_dari_panen_persen;
    if (rasio_shu_dari_simpanan_persen != null) payload.rasio_shu_dari_simpanan_persen = rasio_shu_dari_simpanan_persen;

    const { data, error } = await supabase
      .from('koperasi_config')
      .upsert(payload, { onConflict: 'berlaku_bulan' })
      .select().single();
    if (error) throw error;

    statsCache = null; // invalidate — SHU pool berubah, jangan sajikan angka lama
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/admin/anggota-detail/:pemilik_id — detail per lahan anggota, read-only (FR-K06)
router.get('/anggota-detail/:pemilik_id', auth, role('admin'), async (req, res) => {
  try {
    const pemilikId = Number(req.params.pemilik_id);
    const { data: user } = await supabase
      .from('users').select('id, full_name, role').eq('id', pemilikId).single();
    if (!user || user.role !== 'owner') {
      return res.status(404).json({ error: 'Anggota tidak ditemukan' });
    }

    const { data: lahanList } = await supabase
      .from('lahan')
      .select('id, nama, kode, luas_ha, status_verifikasi')
      .eq('pemilik_id', pemilikId);
    const lahanIds = (lahanList || []).map(l => l.id);

    const bulanIni = getBulanIniRange();
    let sesiBulanIni = [];
    if (lahanIds.length > 0) {
      const { data } = await supabase
        .from('sesi_panen')
        .select('lahan_id, berat_bersih_kg, nilai_jual')
        .in('lahan_id', lahanIds)
        .gte('tanggal_panen', bulanIni.start)
        .lte('tanggal_panen', bulanIni.end);
      sesiBulanIni = data || [];
    }

    const perLahan = (lahanList || []).map(l => {
      const sesiLahan = sesiBulanIni.filter(s => s.lahan_id === l.id);
      return {
        lahan_id: l.id,
        nama: l.nama,
        kode: l.kode,
        luas_ha: Number(l.luas_ha),
        status_verifikasi: l.status_verifikasi,
        total_kg_bulan_ini: Number(sesiLahan.reduce((s, x) => s + Number(x.berat_bersih_kg || 0), 0).toFixed(2)),
        total_nilai_jual_bulan_ini: sesiLahan.reduce((s, x) => s + Number(x.nilai_jual || 0), 0),
      };
    });

    const trenKontribusi3Bulan = await getTrenKontribusiAnggota(pemilikId, 3);

    res.json({
      pemilik_id: pemilikId,
      nama: user.full_name,
      lahan: perLahan,
      total_kg_bulan_ini: Number(perLahan.reduce((s, l) => s + l.total_kg_bulan_ini, 0).toFixed(2)),
      tren_kontribusi_3bulan: trenKontribusi3Bulan,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/koperasi-ekspor — laporan bulanan: total produksi, top kontributor, estimasi SHU
router.get('/koperasi-ekspor', auth, role('admin'), async (req, res) => {
  try {
    const bulanIni = getBulanIniRange();
    const [{ list: produksiAnggota, totalKg, totalNilaiJual }, shuPool] = await Promise.all([
      getProduksiPerAnggota(bulanIni.start, bulanIni.end),
      getShuPoolUntukBulan(bulanIni.start),
    ]);

    const rows = produksiAnggota.map(a => ({
      ...a,
      estimasi_shu_rp: shuPool > 0 ? Number(((a.kontribusi_persen / 100) * shuPool).toFixed(2)) : 0,
    }));

    const csv = toCsv(rows, [
      { label: 'Nama Anggota', value: r => r.nama },
      { label: 'Total Produksi (kg)', value: r => r.total_kg },
      { label: 'Kontribusi (%)', value: r => r.kontribusi_persen },
      { label: 'Estimasi SHU (Rp)', value: r => r.estimasi_shu_rp },
    ]);

    const ringkasan =
      `Laporan Koperasi ${bulanIni.label}\n` +
      `Total Produksi (ton),${(totalKg / 1000).toFixed(2)}\n` +
      `Total Nilai Jual (Rp),${totalNilaiJual}\n` +
      `SHU Pool Bulan Ini (Rp),${shuPool}\n\n`;

    sendCsv(res, `laporan-koperasi-${bulanIni.label.replace(' ', '-')}.csv`, ringkasan + csv);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
