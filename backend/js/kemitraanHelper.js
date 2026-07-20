// Helper Modul Kemitraan Formal (Fase 2.1, docs/PRD-fase2.md §1)
const supabase = require('../db/database');

// Template kontrak keanggotaan aktif — belum ada modul versioning (FR-M11, Could,
// di luar scope MVP Fase 2.1), jadi dihardcode di sini sebagai satu versi 'v1'.
const TEMPLATE_KONTRAK_VERSI = 'v1';
const TEMPLATE_KONTRAK_ISI = `SURAT PERSETUJUAN KEANGGOTAAN KOPERASI

Dengan menyetujui kontrak ini, saya menyatakan bersedia menjadi anggota resmi
koperasi, tunduk pada AD/ART koperasi, dan memahami bahwa:

1. Koperasi berfungsi sebagai agregator hasil panen (mengumpulkan tonase untuk
   negosiasi ke pabrik), fasilitator legalitas/subsidi, penyedia sarana produksi,
   dan distributor Sisa Hasil Usaha (SHU).
2. Koperasi tidak ikut campur dalam operasional harian kebun saya — saya tetap
   manajer independen atas lahan saya sendiri (menugaskan mandor, membayar upah
   pekerja harian).
3. Kelayakan saya menerima SHU, pinjaman, dan subsidi koperasi ditentukan oleh
   status keanggotaan aktif saya di koperasi.`;

// Nomor urut sederhana per tahun, format 'KOP-2026-0001'. Tidak transaksional —
// risiko race condition minor diterima untuk MVP (konsisten dengan pola penomoran
// lain di codebase ini, mis. nomor_stdb, yang juga tidak pakai sequence terkunci).
async function generateNomorAnggota() {
  const tahun = new Date().getFullYear();
  const prefix = `KOP-${tahun}-`;
  const { count, error } = await supabase
    .from('keanggotaan')
    .select('id', { count: 'exact', head: true })
    .like('nomor_anggota', `${prefix}%`);
  if (error) throw error;
  const urut = (count || 0) + 1;
  return `${prefix}${String(urut).padStart(4, '0')}`;
}

module.exports = { TEMPLATE_KONTRAK_VERSI, TEMPLATE_KONTRAK_ISI, generateNomorAnggota };
