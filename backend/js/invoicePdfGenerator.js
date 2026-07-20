// Generator PDF invoice resmi Koperasi → PT (Fase 2.2, docs/PRD-fase2.md §2.3 FR-D05).
// pdfkit dipilih di §5.7 (17 Jul 2026) — pure JS, tidak butuh headless Chromium.
const PDFDocument = require('pdfkit');

function formatRupiah(value) {
  const v = Math.round(Number(value) || 0);
  return `Rp ${v.toLocaleString('id-ID')}`;
}

// invoice: baris invoice_pt. detail: invoice_pt_detail + { nama } (nama pemilik) per baris.
function generateInvoicePdfBuffer(invoice, detail) {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ margin: 50, size: 'A4' });
    const chunks = [];
    doc.on('data', (chunk) => chunks.push(chunk));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    doc.fontSize(16).text('INVOICE PENJUALAN TBS KOPERASI', { align: 'center' });
    doc.moveDown(0.5);
    doc.fontSize(10)
      .text(`Nomor Invoice: ${invoice.nomor_invoice}`)
      .text(`Periode: ${invoice.periode_mulai} s/d ${invoice.periode_selesai}`)
      .text(`Tanggal Cetak: ${new Date().toISOString().split('T')[0]}`);
    doc.moveDown();

    doc.fontSize(11).text('Rincian per Anggota', { underline: true });
    doc.moveDown(0.3);

    const grouped = new Map();
    for (const d of detail) {
      const key = d.pemilik_id;
      if (!grouped.has(key)) grouped.set(key, { nama: d.nama || `Anggota #${key}`, totalKg: 0 });
      grouped.get(key).totalKg += Number(d.berat_bersih_kg || 0);
    }

    doc.fontSize(9);
    for (const [, g] of grouped) {
      doc.text(`${g.nama}  —  ${g.totalKg.toFixed(2)} kg`);
    }

    doc.moveDown();
    doc.fontSize(11)
      .text(`Total Berat: ${Number(invoice.total_berat_kg).toFixed(2)} kg`)
      .text(`Harga per kg: ${formatRupiah(invoice.harga_per_kg)}`)
      .text(`Total Tagihan: ${formatRupiah(invoice.total_tagihan)}`, { underline: true });

    doc.end();
  });
}

module.exports = { generateInvoicePdfBuffer };
