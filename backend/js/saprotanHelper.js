// Helper Modul Peningkatan Kapasitas & Saprotan (Fase 2.4, docs/PRD-fase2.md §4)
const supabase = require('../db/database');

// FR-SAP08: jadwal cicilan otomatis — bagi rata nilai_rupiah ke jumlahCicilan baris,
// tahun_buku_jatuh_tempo mulai tahun berjalan+1. Sisa pembulatan masuk cicilan terakhir
// supaya total persis sama dengan nilai_rupiah (bukan lebih/kurang karena floor per baris).
async function buatJadwalCicilan(pinjaman, jumlahCicilan) {
  const tahunSekarang = new Date().getFullYear();
  const nilaiPerCicilan = Math.floor(Number(pinjaman.nilai_rupiah) / Number(jumlahCicilan));
  const rows = [];
  let totalTerhitung = 0;
  for (let i = 1; i <= Number(jumlahCicilan); i++) {
    const jumlahWajib = i === Number(jumlahCicilan)
      ? Number(pinjaman.nilai_rupiah) - totalTerhitung
      : nilaiPerCicilan;
    totalTerhitung += jumlahWajib;
    rows.push({
      pinjaman_id: pinjaman.id, cicilan_ke: i, tahun_buku_jatuh_tempo: tahunSekarang + i,
      jumlah_wajib: jumlahWajib, jumlah_terpotong: 0, status: 'belum_jatuh_tempo',
    });
  }
  const { error } = await supabase.from('cicilan_pinjaman').insert(rows);
  if (error) throw error;
}

// FR-SAP12 (potong dari SHU tahunan) + FR-SAP19 (geser sisa ke tahun berikutnya) + FR-SAP13
// (tandai pinjaman lunas kalau semua cicilan lunas). Dipanggil oleh adminShuController.js
// setelah baris shu_final anggota ini tersimpan (butuh shuFinalId untuk shu_final_id_sumber).
// Return: total Rupiah yang berhasil dipotong dari SHU anggota ini.
async function potongCicilanDariShu(pemilikId, tahunBuku, shuTersedia, shuFinalId) {
  const { data: pinjamanList } = await supabase
    .from('pengajuan_pinjaman').select('id').eq('pemilik_id', pemilikId).eq('sumber_potongan', 'shu_tahunan');
  if (!pinjamanList || pinjamanList.length === 0) return 0;
  const pinjamanIds = pinjamanList.map(p => p.id);

  const { data: cicilanJatuhTempo } = await supabase
    .from('cicilan_pinjaman')
    .select('*')
    .in('pinjaman_id', pinjamanIds)
    .eq('tahun_buku_jatuh_tempo', tahunBuku)
    .neq('status', 'lunas');
  if (!cicilanJatuhTempo || cicilanJatuhTempo.length === 0) return 0;

  let sisaShu = shuTersedia;
  let totalDipotong = 0;

  for (const cicilan of cicilanJatuhTempo) {
    const sisaWajib = Number(cicilan.jumlah_wajib) - Number(cicilan.jumlah_terpotong);
    const potong = Math.min(sisaWajib, Math.max(0, sisaShu));
    const jumlahTerpotongBaru = Number(cicilan.jumlah_terpotong) + potong;
    const statusBaru = jumlahTerpotongBaru >= Number(cicilan.jumlah_wajib) ? 'lunas'
      : (potong > 0 ? 'terpotong_sebagian' : 'gagal_potong');

    await supabase.from('cicilan_pinjaman').update({
      jumlah_terpotong: jumlahTerpotongBaru,
      status: statusBaru,
      shu_final_id_sumber: shuFinalId,
    }).eq('id', cicilan.id);

    sisaShu -= potong;
    totalDipotong += potong;

    // FR-SAP19: kekurangan otomatis digeser ke jumlah_wajib cicilan tahun berikutnya
    // (atau baris baru dibuat kalau ini cicilan terakhir yang dijadwalkan)
    const kekurangan = Number(cicilan.jumlah_wajib) - jumlahTerpotongBaru;
    if (kekurangan > 0) {
      const { data: cicilanBerikutnya } = await supabase
        .from('cicilan_pinjaman')
        .select('*')
        .eq('pinjaman_id', cicilan.pinjaman_id)
        .eq('tahun_buku_jatuh_tempo', tahunBuku + 1)
        .maybeSingle();

      if (cicilanBerikutnya) {
        await supabase.from('cicilan_pinjaman')
          .update({ jumlah_wajib: Number(cicilanBerikutnya.jumlah_wajib) + kekurangan })
          .eq('id', cicilanBerikutnya.id);
      } else {
        const { data: maxCicilan } = await supabase
          .from('cicilan_pinjaman').select('cicilan_ke').eq('pinjaman_id', cicilan.pinjaman_id)
          .order('cicilan_ke', { ascending: false }).limit(1).maybeSingle();
        await supabase.from('cicilan_pinjaman').insert({
          pinjaman_id: cicilan.pinjaman_id,
          cicilan_ke: (maxCicilan?.cicilan_ke || cicilan.cicilan_ke) + 1,
          tahun_buku_jatuh_tempo: tahunBuku + 1,
          jumlah_wajib: kekurangan,
          jumlah_terpotong: 0,
          status: 'belum_jatuh_tempo',
        });
      }
    }
  }

  await tandaiLunasJikaSemuaCicilanLunas([...new Set(cicilanJatuhTempo.map(c => c.pinjaman_id))]);
  return totalDipotong;
}

// FR-SAP16/17: alokasi pembayaran mandiri ke cicilan_pinjaman waterfall (tahun_buku_jatuh_tempo
// paling awal dulu, status != lunas). Pola alokasi sama dengan potongCicilanDariShu tapi TIDAK
// mengisi shu_final_id_sumber (bukan sumber SHU) dan TIDAK memicu FR-SAP19 (bukan jatuh tempo).
async function alokasikanPembayaranMandiri(pinjamanId, jumlahBayar) {
  const { data: cicilanList } = await supabase
    .from('cicilan_pinjaman')
    .select('*')
    .eq('pinjaman_id', pinjamanId)
    .neq('status', 'lunas')
    .order('tahun_buku_jatuh_tempo', { ascending: true });
  if (!cicilanList || cicilanList.length === 0) return;

  let sisaBayar = jumlahBayar;
  for (const cicilan of cicilanList) {
    if (sisaBayar <= 0) break;
    const sisaWajib = Number(cicilan.jumlah_wajib) - Number(cicilan.jumlah_terpotong);
    const alokasi = Math.min(sisaWajib, sisaBayar);
    if (alokasi <= 0) continue;
    const jumlahTerpotongBaru = Number(cicilan.jumlah_terpotong) + alokasi;
    const statusBaru = jumlahTerpotongBaru >= Number(cicilan.jumlah_wajib) ? 'lunas' : 'terpotong_sebagian';
    await supabase.from('cicilan_pinjaman')
      .update({ jumlah_terpotong: jumlahTerpotongBaru, status: statusBaru })
      .eq('id', cicilan.id);
    sisaBayar -= alokasi;
  }

  await tandaiLunasJikaSemuaCicilanLunas([pinjamanId]);
}

async function tandaiLunasJikaSemuaCicilanLunas(pinjamanIds) {
  for (const pinjamanId of pinjamanIds) {
    const { data: semuaCicilan } = await supabase.from('cicilan_pinjaman').select('status').eq('pinjaman_id', pinjamanId);
    if ((semuaCicilan || []).length > 0 && (semuaCicilan || []).every(c => c.status === 'lunas')) {
      await supabase.from('pengajuan_pinjaman').update({ status: 'lunas' }).eq('id', pinjamanId);
    }
  }
}

module.exports = { buatJadwalCicilan, potongCicilanDariShu, alokasikanPembayaranMandiri };
