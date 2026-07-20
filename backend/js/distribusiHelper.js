// Helper Modul Distribusi & Penjualan ke PT (Fase 2.2, docs/PRD-fase2.md §2)
const supabase = require('../db/database');

const BUCKET_INVOICE = 'invoice-pt';

// Format 'INV/KOP/2026/07/0001' — sequential per bulan, sama pola non-transaksional
// dengan generateNomorAnggota() di kemitraanHelper.js (risiko race condition minor diterima).
async function generateNomorInvoice() {
  const now = new Date();
  const prefix = `INV/KOP/${now.getFullYear()}/${String(now.getMonth() + 1).padStart(2, '0')}/`;
  const { count, error } = await supabase
    .from('invoice_pt')
    .select('id', { count: 'exact', head: true })
    .like('nomor_invoice', `${prefix}%`);
  if (error) throw error;
  const urut = (count || 0) + 1;
  return `${prefix}${String(urut).padStart(4, '0')}`;
}

async function uploadInvoicePdf(invoiceId, pdfBuffer) {
  const storagePath = `invoice_${invoiceId}_${Date.now()}.pdf`;
  const { error } = await supabase.storage
    .from(BUCKET_INVOICE)
    .upload(storagePath, pdfBuffer, { contentType: 'application/pdf', upsert: true });
  if (error) throw error;
  return storagePath;
}

async function getInvoicePdfSignedUrl(storagePath, expiresInSeconds = 3600) {
  const { data, error } = await supabase.storage
    .from(BUCKET_INVOICE)
    .createSignedUrl(storagePath, expiresInSeconds);
  if (error) throw error;
  return data.signedUrl;
}

// Fase 2.3 (docs/PRD-fase2.md §3.2): total margin_kolektif 1 tahun buku (Jan-Des), dari
// invoice ber-status LUNAS saja — invoice yang belum lunas belum jadi uang riil di kas
// koperasi, jadi belum layak masuk pool SHU. Basis total_shu_pool_tahunan (bukan total_tagihan
// mentah, karena porsi harga dasar sudah "milik" Pemilik — lihat keputusan 17 Jul 2026 §2.2).
async function hitungMarginKolektifTahun(tahun) {
  const start = `${tahun}-01-01`;
  const end = `${tahun}-12-31`;
  const { data: invoices } = await supabase
    .from('invoice_pt').select('id, total_tagihan, status')
    .gte('periode_mulai', start).lte('periode_selesai', end);
  const invoiceLunas = (invoices || []).filter(i => i.status === 'lunas');
  const totalTagihanLunas = invoiceLunas.reduce((s, i) => s + Number(i.total_tagihan || 0), 0);

  const invoiceIds = invoiceLunas.map(i => i.id);
  if (invoiceIds.length === 0) return 0;
  const { data: detail } = await supabase
    .from('invoice_pt_detail').select('nilai_jual_dasar').in('invoice_id', invoiceIds);
  const totalNilaiJualDasar = (detail || []).reduce((s, d) => s + Number(d.nilai_jual_dasar || 0), 0);
  return totalTagihanLunas - totalNilaiJualDasar;
}

module.exports = {
  BUCKET_INVOICE, generateNomorInvoice, uploadInvoicePdf, getInvoicePdfSignedUrl, hitungMarginKolektifTahun,
};
