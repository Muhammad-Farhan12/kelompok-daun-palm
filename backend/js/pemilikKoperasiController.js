const express = require('express');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const {
  getBulanIniRange,
  getShuPoolUntukBulan,
  getProduksiPerAnggota,
  getTrenKontribusiAnggota,
} = require('./koperasiHelper');

const router = express.Router();

// GET /api/pemilik/koperasi-summary — posisi kontribusi Pemilik di koperasi + estimasi SHU (FR-KP01-KP06)
// Privasi (DC-07/FR-KP06): hanya kirim rank & rata-rata agregat, TIDAK PERNAH kirim daftar/detail anggota lain.
router.get('/koperasi-summary', auth, role('owner'), async (req, res) => {
  try {
    const bulanIni = getBulanIniRange();
    const [{ list, totalKg }, shuPool, trenKontribusi3Bulan] = await Promise.all([
      getProduksiPerAnggota(bulanIni.start, bulanIni.end),
      getShuPoolUntukBulan(bulanIni.start),
      getTrenKontribusiAnggota(req.user.userId, 3),
    ]);

    const totalAnggota = list.length;
    const posisiIdx = list.findIndex(m => m.pemilik_id === req.user.userId);
    const saya = posisiIdx >= 0 ? list[posisiIdx] : null;
    const kontribusiSayaKg = saya ? saya.total_kg : 0;
    const kontribusiPersen = saya ? saya.kontribusi_persen : 0;
    const rataRataAnggotaKg = totalAnggota > 0 ? totalKg / totalAnggota : 0;
    const selisihDariRataRataPersen = rataRataAnggotaKg > 0
      ? Number((((kontribusiSayaKg - rataRataAnggotaKg) / rataRataAnggotaKg) * 100).toFixed(2))
      : 0;
    const estimasiShuRp = shuPool > 0 ? Number(((kontribusiPersen / 100) * shuPool).toFixed(2)) : 0;

    res.json({
      kontribusi_saya_kg: kontribusiSayaKg,
      total_koperasi_kg: totalKg,
      kontribusi_persen: kontribusiPersen,
      rata_rata_anggota_kg: Number(rataRataAnggotaKg.toFixed(2)),
      selisih_dari_rata_rata_persen: selisihDariRataRataPersen,
      posisi_rank: posisiIdx >= 0 ? posisiIdx + 1 : null,
      total_anggota: totalAnggota,
      estimasi_shu_rp: estimasiShuRp,
      shu_pool_bulan_ini: shuPool,
      tren_kontribusi_3bulan: trenKontribusi3Bulan,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
