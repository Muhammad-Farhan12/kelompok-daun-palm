const supabase = require('../db/database');

// Buat alert baru hanya kalau belum ada alert jenis yang sama & masih aktif untuk lahan ini (idempoten).
async function createIfNotExists(lahanId, jenisAlert, tingkatUrgensi, pesan) {
  const { data: existing } = await supabase
    .from('alert_sertifikat')
    .select('id')
    .eq('lahan_id', lahanId)
    .eq('jenis_alert', jenisAlert)
    .eq('ditangani', false)
    .maybeSingle();
  if (existing) return false;

  const { error } = await supabase
    .from('alert_sertifikat')
    .insert({ lahan_id: lahanId, jenis_alert: jenisAlert, tingkat_urgensi: tingkatUrgensi, pesan });
  if (error) throw error;
  return true;
}

const ENAM_BULAN_MS = 1000 * 60 * 60 * 24 * 30 * 6;

// Cek semua lahan aktif dan buat alert sesuai kondisi sertifikatnya.
// Dipanggil oleh cron harian (lihat server.js) — aman dipanggil berkali-kali (idempoten).
async function checkSertifikatAlerts() {
  const { data: lahanList, error } = await supabase
    .from('lahan_dengan_status_sertifikat')
    .select('*');
  if (error) throw error;

  let jumlahAlertBaru = 0;
  const now = Date.now();

  for (const l of lahanList || []) {
    if (l.status_hgu === 'expired') {
      if (await createIfNotExists(l.id, 'sertifikat_expired', 'kritis',
        `HGU lahan ${l.nama_lahan} sudah expired sejak ${l.masa_berlaku_sampai}. Segera perpanjangan ke BPN.`)) jumlahAlertBaru++;
    } else if (l.status_hgu === 'akan_expired') {
      if (await createIfNotExists(l.id, 'hgu_akan_expired', 'sedang',
        `HGU lahan ${l.nama_lahan} akan expired pada ${l.masa_berlaku_sampai} (< 2 tahun lagi).`)) jumlahAlertBaru++;
    }

    if (['SKT', 'Girik'].includes(l.jenis_sertifikat) && l.created_at &&
        (now - new Date(l.created_at).getTime()) > ENAM_BULAN_MS) {
      if (await createIfNotExists(l.id, 'belum_ada_sertifikat', 'tinggi',
        `Lahan ${l.nama_lahan} masih pakai ${l.jenis_sertifikat}, belum jadi sertifikat resmi (SHM/HGU) setelah >6 bulan.`)) jumlahAlertBaru++;
    }

    if (!l.punya_stdb) {
      if (await createIfNotExists(l.id, 'belum_ada_stdb', 'tinggi',
        `Lahan ${l.nama_lahan} belum punya STDB (wajib untuk sawit swadaya).`)) jumlahAlertBaru++;
    }

    if (l.nama_cocok === false) {
      if (await createIfNotExists(l.id, 'nama_tidak_cocok', 'sedang',
        `Nama pemilik di sertifikat lahan ${l.nama_lahan} ("${l.nama_pemilik_sertifikat}") tidak cocok dengan nama akun ("${l.nama_user}") — kemungkinan warisan belum diurus.`)) jumlahAlertBaru++;
    }
  }

  console.log(`[SertifikatAlertJob] Selesai: ${jumlahAlertBaru} alert baru dari ${(lahanList || []).length} lahan.`);
  return jumlahAlertBaru;
}

module.exports = { checkSertifikatAlerts };
