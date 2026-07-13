// Logika bersama modul Agronomi (prediksi cuaca, status pemupukan), dipakai oleh
// agronomyController.js dan backend/db/seed_agronomi_dummy.js.

// Prediksi sederhana "rata-rata + tren ringan" dari N hari data aktual terakhir —
// bukan model ML, cukup untuk kebutuhan dummy/demo (lihat catatan di PRD FR-S* lama
// soal integrasi BMKG yang di luar scope MVP).
function predictWeather(actualRows, startDate, days = 7, rng = Math.random) {
  if (!actualRows.length) return [];
  const last = actualRows.slice(-7);
  const avg = (key) => last.reduce((s, r) => s + Number(r[key] || 0), 0) / last.length;
  const avgSuhu = avg('suhu_celsius');
  const avgCurah = avg('curah_hujan_mm');
  const avgKelembapan = avg('kelembapan_persen');
  const modeKondisi = Object.entries(
    last.reduce((acc, r) => ((acc[r.kondisi] = (acc[r.kondisi] || 0) + 1), acc), {})
  ).sort((a, b) => b[1] - a[1])[0][0];

  const preds = [];
  for (let i = 1; i <= days; i++) {
    const d = new Date(startDate);
    d.setDate(d.getDate() + i);
    const jitter = () => (rng() - 0.5) * 2;
    preds.push({
      tanggal: d.toISOString().split('T')[0],
      suhu_celsius: +(avgSuhu + jitter()).toFixed(1),
      curah_hujan_mm: Math.max(0, +(avgCurah + jitter() * 5).toFixed(1)),
      kelembapan_persen: Math.min(99, +(avgKelembapan + jitter()).toFixed(2)),
      kondisi: modeKondisi,
      sumber: 'prediksi',
    });
  }
  return preds;
}

// Status keterlambatan pemupukan — sama persis dengan logika view `lahan_status_pemupukan`
// di schema.sql, diduplikasi di sini supaya bisa dipakai tanpa query DB tambahan
// (mis. saat baru insert record pemupukan) dan untuk unit test.
function statusPemupukan(tanggalPemupukanTerakhir, intervalHari, today = new Date()) {
  if (!tanggalPemupukanTerakhir) return 'belum_pernah';
  const last = new Date(tanggalPemupukanTerakhir);
  const hari = Math.floor((today - last) / (1000 * 60 * 60 * 24));
  if (hari > intervalHari) return 'terlambat';
  if (hari > intervalHari - 14) return 'perlu_segera';
  return 'aman';
}

module.exports = { predictWeather, statusPemupukan };
