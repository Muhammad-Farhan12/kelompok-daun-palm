// Helper Modul Pemberdayaan Ekonomi & Keuangan — Simpanan & SHU Final (Fase 2.3, docs/PRD-fase2.md §3)
const supabase = require('../db/database');

// Saldo TIDAK disimpan sebagai kolom — selalu SUM(setor) - SUM(tarik) per jenis (auditable,
// tidak ada risiko "drift"). Lihat catatan skema simpanan_anggota di schema.sql v10.
async function getSaldoSimpanan(pemilikId) {
  const { data, error } = await supabase
    .from('simpanan_anggota').select('jenis, tipe_transaksi, jumlah').eq('pemilik_id', pemilikId);
  if (error) throw error;
  const saldo = { pokok: 0, wajib: 0, sukarela: 0 };
  for (const row of data || []) {
    const tanda = row.tipe_transaksi === 'setor' ? 1 : -1;
    saldo[row.jenis] += tanda * Number(row.jumlah);
  }
  return saldo;
}

// Rasio alokasi SHU — dikonfirmasi 60/40 (panen/simpanan) sebagai default final (17 Jul 2026),
// dibaca dari baris koperasi_config terbaru (bukan per-bulan, tapi kolom ini memang ditumpangkan
// di tabel yang sama per desain PRD §3.2 — fallback 60/40 kalau belum pernah di-set).
async function getRasioShu() {
  const { data } = await supabase
    .from('koperasi_config')
    .select('rasio_shu_dari_panen_persen, rasio_shu_dari_simpanan_persen')
    .order('berlaku_bulan', { ascending: false })
    .limit(1)
    .maybeSingle();
  return {
    panen: data?.rasio_shu_dari_panen_persen != null ? Number(data.rasio_shu_dari_panen_persen) : 60,
    simpanan: data?.rasio_shu_dari_simpanan_persen != null ? Number(data.rasio_shu_dari_simpanan_persen) : 40,
  };
}

// Total kg kontribusi per anggota (pemilik lahan) dalam 1 tahun buku (FR-E05) — dari
// sesi_panen aktual, BUKAN estimasi.
async function getKontribusiPanenTahun(tahun) {
  const start = `${tahun}-01-01`;
  const end = `${tahun}-12-31`;
  const [{ data: sesi }, { data: lahanList }] = await Promise.all([
    supabase.from('sesi_panen').select('lahan_id, berat_bersih_kg').gte('tanggal_panen', start).lte('tanggal_panen', end),
    supabase.from('lahan').select('id, pemilik_id'),
  ]);
  const lahanToPemilik = new Map((lahanList || []).map(l => [l.id, l.pemilik_id]));
  const kgPerPemilik = new Map();
  for (const s of sesi || []) {
    const pemilikId = lahanToPemilik.get(s.lahan_id);
    if (!pemilikId) continue;
    kgPerPemilik.set(pemilikId, (kgPerPemilik.get(pemilikId) || 0) + Number(s.berat_bersih_kg || 0));
  }
  return kgPerPemilik;
}

// Total simpanan (semua jenis, setor-tarik) per anggota dalam 1 tahun buku (FR-E06).
async function getPartisipasiSimpananTahun(tahun) {
  const start = `${tahun}-01-01`;
  const end = `${tahun}-12-31`;
  const { data } = await supabase
    .from('simpanan_anggota').select('pemilik_id, tipe_transaksi, jumlah').gte('tanggal', start).lte('tanggal', end);
  const totalPerPemilik = new Map();
  for (const row of data || []) {
    const tanda = row.tipe_transaksi === 'setor' ? 1 : -1;
    totalPerPemilik.set(row.pemilik_id, (totalPerPemilik.get(row.pemilik_id) || 0) + tanda * Number(row.jumlah));
  }
  return totalPerPemilik;
}

module.exports = { getSaldoSimpanan, getRasioShu, getKontribusiPanenTahun, getPartisipasiSimpananTahun };
