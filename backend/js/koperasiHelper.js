// Helper agregasi Dashboard Koperasi (Admin) & Card Status Koperasi (Pemilik) — PRD v2.2 §6.9-6.10
// Dipakai bersama oleh adminKoperasiController, pemilikKoperasiController, dan chatbotController.
const supabase = require('../db/database');
const { getPeriodBuckets } = require('./periodHelper');

// Rentang bulan berjalan (kalender), dipakai sebagai basis "bulan ini" di seluruh modul koperasi.
function getBulanIniRange() {
  const [bucket] = getPeriodBuckets('monthly', 1);
  return { start: bucket.periodStart, end: bucket.periodEnd, label: bucket.label };
}

// koperasi_config.berlaku_bulan selalu disimpan sebagai tanggal 1 bulan tsb (lihat schema).
async function getShuPoolUntukBulan(berlakuBulan) {
  const { data } = await supabase
    .from('koperasi_config')
    .select('monthly_shu_pool')
    .eq('berlaku_bulan', berlakuBulan)
    .maybeSingle();
  return data ? Number(data.monthly_shu_pool) : 0;
}

// Agregasi berat_bersih_kg & nilai_jual per anggota (pemilik lahan) dalam rentang [start, end] inklusif.
async function getProduksiPerAnggota(start, end) {
  const [{ data: sesi }, { data: lahanList }] = await Promise.all([
    supabase
      .from('sesi_panen')
      .select('lahan_id, berat_bersih_kg, nilai_jual')
      .gte('tanggal_panen', start)
      .lte('tanggal_panen', end),
    supabase.from('lahan').select('id, pemilik_id'),
  ]);

  const lahanToPemilik = new Map((lahanList || []).map(l => [l.id, l.pemilik_id]));
  const kgPerPemilik = new Map();
  let totalNilaiJual = 0;

  for (const s of sesi || []) {
    totalNilaiJual += Number(s.nilai_jual || 0);
    const pemilikId = lahanToPemilik.get(s.lahan_id);
    if (!pemilikId) continue;
    kgPerPemilik.set(pemilikId, (kgPerPemilik.get(pemilikId) || 0) + Number(s.berat_bersih_kg || 0));
  }

  const pemilikIds = [...kgPerPemilik.keys()];
  let namaMap = new Map();
  if (pemilikIds.length > 0) {
    const { data: users } = await supabase.from('users').select('id, full_name').in('id', pemilikIds);
    namaMap = new Map((users || []).map(u => [u.id, u.full_name]));
  }

  const totalKg = [...kgPerPemilik.values()].reduce((a, b) => a + b, 0);
  const list = pemilikIds
    .map(pemilikId => {
      const kg = kgPerPemilik.get(pemilikId);
      return {
        pemilik_id: pemilikId,
        nama: namaMap.get(pemilikId) || '-',
        total_kg: Number(kg.toFixed(2)),
        kontribusi_persen: totalKg > 0 ? Number(((kg / totalKg) * 100).toFixed(2)) : 0,
      };
    })
    .sort((a, b) => b.total_kg - a.total_kg);

  return { list, totalKg: Number(totalKg.toFixed(2)), totalNilaiJual };
}

// Tren total produksi koperasi N bulan terakhir (ton), dibulatkan 3-12 bulan (FR-K03).
async function getTrenProduksiKoperasi(jumlahBulan) {
  const n = Math.min(Math.max(jumlahBulan || 6, 3), 12);
  const buckets = getPeriodBuckets('monthly', n);
  const { data } = await supabase
    .from('sesi_panen')
    .select('tanggal_panen, berat_bersih_kg')
    .gte('tanggal_panen', buckets[0].periodStart);

  return buckets.map(b => {
    const totalKg = (data || [])
      .filter(s => s.tanggal_panen >= b.periodStart && s.tanggal_panen <= b.periodEnd)
      .reduce((s, x) => s + Number(x.berat_bersih_kg || 0), 0);
    return { bulan: b.label, total_ton: Number((totalKg / 1000).toFixed(2)) };
  });
}

// Tren kontribusi satu anggota N bulan terakhir (kg) — dipakai Card Status Koperasi (FR-KP04).
async function getTrenKontribusiAnggota(pemilikId, jumlahBulan) {
  const buckets = getPeriodBuckets('monthly', jumlahBulan);
  const { data: lahanList } = await supabase.from('lahan').select('id').eq('pemilik_id', pemilikId);
  const lahanIds = (lahanList || []).map(l => l.id);
  if (lahanIds.length === 0) return buckets.map(() => 0);

  const { data } = await supabase
    .from('sesi_panen')
    .select('tanggal_panen, berat_bersih_kg')
    .in('lahan_id', lahanIds)
    .gte('tanggal_panen', buckets[0].periodStart);

  return buckets.map(b => {
    const totalKg = (data || [])
      .filter(s => s.tanggal_panen >= b.periodStart && s.tanggal_panen <= b.periodEnd)
      .reduce((s, x) => s + Number(x.berat_bersih_kg || 0), 0);
    return Number(totalKg.toFixed(2));
  });
}

// Anggota yang produksi bulan ini turun >thresholdPersen dari rata-rata 3 bulan sebelumnya (FR-K05).
async function getAnggotaTurun(thresholdPersen) {
  const buckets = getPeriodBuckets('monthly', 4); // [bulan-3, bulan-2, bulan-1, bulan ini]
  const bulanIni = buckets[3];
  const tigaBulanLalu = buckets.slice(0, 3);

  const [{ list: produksiIni }, { data: sesiLalu }, { data: lahanList }] = await Promise.all([
    getProduksiPerAnggota(bulanIni.periodStart, bulanIni.periodEnd),
    supabase
      .from('sesi_panen')
      .select('lahan_id, berat_bersih_kg')
      .gte('tanggal_panen', tigaBulanLalu[0].periodStart)
      .lte('tanggal_panen', tigaBulanLalu[2].periodEnd),
    supabase.from('lahan').select('id, pemilik_id'),
  ]);

  const lahanToPemilik = new Map((lahanList || []).map(l => [l.id, l.pemilik_id]));
  const kgLaluPerPemilik = new Map();
  for (const s of sesiLalu || []) {
    const pemilikId = lahanToPemilik.get(s.lahan_id);
    if (!pemilikId) continue;
    kgLaluPerPemilik.set(pemilikId, (kgLaluPerPemilik.get(pemilikId) || 0) + Number(s.berat_bersih_kg || 0));
  }

  const hasil = [];
  for (const anggota of produksiIni) {
    const rataRata = (kgLaluPerPemilik.get(anggota.pemilik_id) || 0) / 3;
    if (rataRata <= 0) continue;
    const penurunanPersen = ((rataRata - anggota.total_kg) / rataRata) * 100;
    if (penurunanPersen > thresholdPersen) {
      hasil.push({
        pemilik_id: anggota.pemilik_id,
        nama: anggota.nama,
        penurunan_persen: Number(penurunanPersen.toFixed(2)),
      });
    }
  }
  return hasil.sort((a, b) => b.penurunan_persen - a.penurunan_persen);
}

module.exports = {
  getBulanIniRange,
  getShuPoolUntukBulan,
  getProduksiPerAnggota,
  getTrenProduksiKoperasi,
  getTrenKontribusiAnggota,
  getAnggotaTurun,
};
