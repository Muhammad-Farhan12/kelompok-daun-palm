// Generate + seed data dummy untuk modul Agronomi (cuaca, hama, pemupukan).
// Jalankan: node backend/db/seed_agronomi_dummy.js
// - Tulis CSV ke backend/db/dummy/{cuaca_harian,laporan_hama,pemupukan}.csv
// - Insert data yang sama ke Supabase (idempoten — aman dijalankan ulang)
//
// Prasyarat: migration_006_agronomi.sql (atau schema.sql v6) sudah dijalankan di Supabase.

require('dotenv').config({ path: require('path').join(__dirname, '../.env') });
const fs = require('fs');
const path = require('path');
const supabase = require('./database');
const { predictWeather } = require('../js/agronomyHelper');

const DUMMY_TAG = '[DUMMY]';
const OUT_DIR = path.join(__dirname, 'dummy');

// PRNG sederhana & deterministik (mulberry32) — supaya data dummy konsisten tiap di-generate ulang,
// tanpa nambah dependency baru untuk random seeding.
function mulberry32(seed) {
  return function () {
    seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function toDateStr(d) {
  return d.toISOString().split('T')[0];
}

function addDays(base, days) {
  const d = new Date(base);
  d.setDate(d.getDate() + days);
  return d;
}

const KONDISI_LIST = ['cerah', 'berawan', 'hujan_ringan', 'hujan_lebat', 'badai'];
const KONDISI_WEIGHT = [0.30, 0.35, 0.25, 0.08, 0.02];

function pickWeighted(rng, list, weights) {
  const r = rng();
  let acc = 0;
  for (let i = 0; i < list.length; i++) {
    acc += weights[i];
    if (r <= acc) return list[i];
  }
  return list[list.length - 1];
}

function buildCuacaUntukLahan(lahan, today) {
  const rng = mulberry32(1000 + lahan.id);
  const rows = [];

  // 30 hari terakhir: data aktual
  for (let i = 29; i >= 0; i--) {
    const tanggal = toDateStr(addDays(today, -i));
    const kondisi = pickWeighted(rng, KONDISI_LIST, KONDISI_WEIGHT);
    let curah, suhuBase;
    switch (kondisi) {
      case 'cerah': curah = rng() < 0.1 ? +(rng() * 2).toFixed(1) : 0; suhuBase = 30; break;
      case 'berawan': curah = rng() < 0.2 ? +(rng() * 4).toFixed(1) : 0; suhuBase = 28; break;
      case 'hujan_ringan': curah = +(5 + rng() * 15).toFixed(1); suhuBase = 26; break;
      case 'hujan_lebat': curah = +(20 + rng() * 60).toFixed(1); suhuBase = 24; break;
      default: curah = +(80 + rng() * 70).toFixed(1); suhuBase = 23; break; // badai
    }
    const suhu = +(suhuBase + (rng() * 4 - 2)).toFixed(1);
    const kelembapan = +(70 + (curah > 0 ? 15 : 0) + rng() * 10).toFixed(2);

    rows.push({
      lahan_id: lahan.id,
      tanggal,
      suhu_celsius: suhu,
      curah_hujan_mm: curah,
      kelembapan_persen: Math.min(kelembapan, 99),
      kondisi,
      sumber: 'aktual',
      dicatat_oleh: lahan.mandor_id || null,
    });
  }

  // Prediksi 7 hari ke depan — pakai logika yang sama dengan agronomyController.js
  const preds = predictWeather(rows, today, 7, rng);
  for (const p of preds) {
    rows.push({ lahan_id: lahan.id, dicatat_oleh: null, ...p });
  }

  return rows;
}

const JENIS_HAMA = ['ulat_api', 'tikus', 'kumbang_tanduk', 'tungau', 'babi_hutan'];
const TINGKAT = ['ringan', 'sedang', 'berat'];

function buildHamaUntukLahan(lahan, today) {
  const rng = mulberry32(2000 + lahan.id);
  const rows = [];
  const jumlahLaporan = 5;
  for (let i = 0; i < jumlahLaporan; i++) {
    const hariLalu = 10 + Math.floor(rng() * 80); // tersebar 10-90 hari ke belakang
    const tanggal = toDateStr(addDays(today, -hariLalu));
    const jenis = JENIS_HAMA[Math.floor(rng() * JENIS_HAMA.length)];
    const tingkat = TINGKAT[Math.floor(rng() * TINGKAT.length)];
    const status = hariLalu > 45 ? 'selesai' : hariLalu > 20 ? 'ditangani' : 'baru';
    rows.push({
      lahan_id: lahan.id,
      tanggal_laporan: tanggal,
      jenis_hama: jenis,
      tingkat_serangan: tingkat,
      area_terdampak_ha: +(0.3 + rng() * Math.min(2, lahan.luas_ha || 2)).toFixed(2),
      tindakan: tingkat === 'berat' ? 'Semprot pestisida + isolasi area' : 'Monitoring rutin',
      status,
      dilaporkan_oleh: lahan.mandor_id || null,
      catatan: `${DUMMY_TAG} data contoh untuk demo modul agronomi`,
    });
  }
  return rows.sort((a, b) => a.tanggal_laporan.localeCompare(b.tanggal_laporan));
}

const JENIS_PUPUK = ['npk', 'urea', 'npk', 'kcl'];

function buildPemupukanUntukLahan(lahan, today) {
  const luas = lahan.luas_ha || 2;
  // 3 riwayat pemupukan dengan interval ~120 hari, terakhir 140 hari lalu (sengaja > 120
  // supaya lahan_status_pemupukan menunjukkan status 'terlambat' — contoh kasus nyata).
  const jarakHari = [140, 260, 380];
  return jarakHari.map((hariLalu, idx) => ({
    lahan_id: lahan.id,
    tanggal_pemupukan: toDateStr(addDays(today, -hariLalu)),
    jenis_pupuk: JENIS_PUPUK[idx % JENIS_PUPUK.length],
    dosis_kg: +(luas * (180 + idx * 10)).toFixed(2),
    luas_diaplikasi_ha: luas,
    interval_rekomendasi_hari: 120,
    dilakukan_oleh: lahan.mandor_id || null,
    catatan: `${DUMMY_TAG} data contoh untuk demo modul agronomi`,
  }));
}

function toCsv(rows) {
  if (!rows.length) return '';
  const headers = Object.keys(rows[0]);
  const escape = (v) => {
    if (v === null || v === undefined) return '';
    const s = String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const lines = [headers.join(',')];
  for (const row of rows) lines.push(headers.map((h) => escape(row[h])).join(','));
  return lines.join('\n') + '\n';
}

async function main() {
  const today = new Date();
  today.setHours(0, 0, 0, 0);

  const { data: lahanList, error: lahanErr } = await supabase
    .from('lahan').select('id, luas_ha').eq('is_active', true);
  if (lahanErr) throw lahanErr;
  if (!lahanList || lahanList.length === 0) {
    console.error('Tidak ada lahan aktif — buat lahan dulu sebelum generate dummy agronomi.');
    process.exit(1);
  }

  // Ambil satu mandor per lahan (kalau ada) supaya dicatat_oleh/dilaporkan_oleh valid.
  for (const lahan of lahanList) {
    const { data: assign } = await supabase
      .from('lahan_mandor').select('mandor_id').eq('lahan_id', lahan.id).eq('status', 'approved').limit(1);
    lahan.mandor_id = assign && assign[0] ? assign[0].mandor_id : null;
  }

  let allCuaca = [], allHama = [], allPupuk = [];
  for (const lahan of lahanList) {
    allCuaca = allCuaca.concat(buildCuacaUntukLahan(lahan, today));
    allHama = allHama.concat(buildHamaUntukLahan(lahan, today));
    allPupuk = allPupuk.concat(buildPemupukanUntukLahan(lahan, today));
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  fs.writeFileSync(path.join(OUT_DIR, 'cuaca_harian.csv'), toCsv(allCuaca));
  fs.writeFileSync(path.join(OUT_DIR, 'laporan_hama.csv'), toCsv(allHama));
  fs.writeFileSync(path.join(OUT_DIR, 'pemupukan.csv'), toCsv(allPupuk));
  console.log(`CSV ditulis ke ${OUT_DIR} (${allCuaca.length} cuaca, ${allHama.length} hama, ${allPupuk.length} pemupukan)`);

  const { error: cuacaErr } = await supabase
    .from('cuaca_harian')
    .upsert(allCuaca, { onConflict: 'lahan_id,tanggal,sumber' });
  if (cuacaErr) throw cuacaErr;

  const lahanIds = lahanList.map((l) => l.id);
  await supabase.from('laporan_hama').delete().in('lahan_id', lahanIds).like('catatan', `${DUMMY_TAG}%`);
  const { error: hamaErr } = await supabase.from('laporan_hama').insert(allHama);
  if (hamaErr) throw hamaErr;

  await supabase.from('pemupukan').delete().in('lahan_id', lahanIds).like('catatan', `${DUMMY_TAG}%`);
  const { error: pupukErr } = await supabase.from('pemupukan').insert(allPupuk);
  if (pupukErr) throw pupukErr;

  console.log('Seed ke Supabase selesai.');
}

main().catch((err) => {
  console.error('[seed_agronomi_dummy] Error:', err.message || err);
  process.exit(1);
});
