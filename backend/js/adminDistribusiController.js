// Admin — Modul Distribusi & Penjualan ke PT (Fase 2.2, docs/PRD-fase2.md §2)
const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { generateNomorInvoice, uploadInvoicePdf, getInvoicePdfSignedUrl } = require('./distribusiHelper');
const { generateInvoicePdfBuffer } = require('./invoicePdfGenerator');
const { toCsv, sendCsv } = require('./csvHelper');

const router = express.Router();

// GET /api/admin/distribusi/sesi-belum-ditagih?start=&end= — pool sesi siap ditagih (FR-D01, FR-D02)
router.get('/distribusi/sesi-belum-ditagih', auth, role('admin'), async (req, res) => {
  try {
    const { start, end } = req.query;
    if (!start || !end) return res.status(400).json({ error: 'start dan end wajib diisi' });

    const { data: sudahDitagih } = await supabase.from('invoice_pt_detail').select('sesi_panen_id');
    const idsSudahDitagih = (sudahDitagih || []).map(d => d.sesi_panen_id);

    let query = supabase
      .from('sesi_panen')
      .select('id, lahan_id, tanggal_panen, berat_bersih_kg, harga_per_kg, nilai_jual, is_locked, lahan:lahan_id(nama, pemilik_id, pemilik:pemilik_id(full_name))')
      .gte('tanggal_panen', start)
      .lte('tanggal_panen', end)
      .eq('is_locked', true)
      .order('tanggal_panen', { ascending: true });
    if (idsSudahDitagih.length > 0) query = query.not('id', 'in', `(${idsSudahDitagih.join(',')})`);

    const { data: sesi, error } = await query;
    if (error) throw error;

    const totalBeratKg = (sesi || []).reduce((s, x) => s + Number(x.berat_bersih_kg || 0), 0);
    const totalNilaiJual = (sesi || []).reduce((s, x) => s + Number(x.nilai_jual || 0), 0);

    res.json({
      sesi: sesi || [],
      total_berat_kg: Number(totalBeratKg.toFixed(2)),
      harga_dasar_rata_rata: totalBeratKg > 0 ? Number((totalNilaiJual / totalBeratKg).toFixed(2)) : 0,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/admin/distribusi/invoice — buat invoice draft (FR-D03, FR-D04)
router.post('/distribusi/invoice', auth, role('admin'), async (req, res) => {
  try {
    const { periode_mulai, periode_selesai, harga_per_kg, sesi_ids } = req.body;
    if (!periode_mulai || !periode_selesai || !harga_per_kg || !Array.isArray(sesi_ids) || sesi_ids.length === 0) {
      return res.status(400).json({ error: 'periode_mulai, periode_selesai, harga_per_kg, dan sesi_ids wajib diisi' });
    }
    if (Number(harga_per_kg) <= 0) return res.status(400).json({ error: 'harga_per_kg harus lebih besar dari 0' });

    const { data: sesiList, error: sesiErr } = await supabase
      .from('sesi_panen')
      .select('id, lahan_id, berat_bersih_kg, nilai_jual, is_locked, lahan:lahan_id(pemilik_id)')
      .in('id', sesi_ids);
    if (sesiErr) throw sesiErr;
    if (!sesiList || sesiList.length !== sesi_ids.length) {
      return res.status(400).json({ error: 'Ada sesi panen yang tidak ditemukan' });
    }

    const belumLock = sesiList.filter(s => !s.is_locked);
    if (belumLock.length > 0) {
      return res.status(400).json({ error: `${belumLock.length} sesi belum lewat lock 15 menit, tidak bisa ditagih` });
    }

    const { data: existingDetail } = await supabase
      .from('invoice_pt_detail').select('sesi_panen_id').in('sesi_panen_id', sesi_ids);
    if (existingDetail && existingDetail.length > 0) {
      return res.status(400).json({ error: 'Ada sesi panen yang sudah masuk invoice lain' });
    }

    const totalBeratKg = sesiList.reduce((s, x) => s + Number(x.berat_bersih_kg || 0), 0);
    const totalTagihan = Math.round(totalBeratKg * Number(harga_per_kg));
    const nomorInvoice = await generateNomorInvoice();

    const { data: invoice, error: invErr } = await supabase
      .from('invoice_pt')
      .insert({
        nomor_invoice: nomorInvoice,
        periode_mulai, periode_selesai,
        total_berat_kg: Number(totalBeratKg.toFixed(2)),
        harga_per_kg,
        total_tagihan: totalTagihan,
        dibuat_oleh: req.user.userId,
      })
      .select().single();
    if (invErr) throw invErr;

    const detailRows = sesiList.map(s => ({
      invoice_id: invoice.id,
      sesi_panen_id: s.id,
      pemilik_id: s.lahan.pemilik_id,
      berat_bersih_kg: s.berat_bersih_kg,
      nilai_jual_dasar: s.nilai_jual,
    }));
    const { error: detailErr } = await supabase.from('invoice_pt_detail').insert(detailRows);
    if (detailErr) {
      // Supabase JS tidak dukung transaction multi-statement — rollback manual kalau
      // insert detail gagal (mis. UNIQUE sesi_panen_id kena race condition).
      await supabase.from('invoice_pt').delete().eq('id', invoice.id);
      throw detailErr;
    }

    res.json({ ...invoice, detail: detailRows });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/admin/distribusi/invoice?status= — daftar invoice
router.get('/distribusi/invoice', auth, role('admin'), async (req, res) => {
  try {
    let query = supabase.from('invoice_pt').select('*').order('created_at', { ascending: false });
    if (req.query.status) query = query.eq('status', req.query.status);
    const { data, error } = await query;
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/distribusi/invoice/:id — detail invoice + rincian + pembayaran
router.get('/distribusi/invoice/:id', auth, role('admin'), async (req, res) => {
  try {
    const invoiceId = Number(req.params.id);
    const { data: invoice, error } = await supabase.from('invoice_pt').select('*').eq('id', invoiceId).single();
    if (error || !invoice) return res.status(404).json({ error: 'Invoice tidak ditemukan' });

    const [{ data: detail }, { data: pembayaran }] = await Promise.all([
      supabase.from('invoice_pt_detail').select('*, pemilik:pemilik_id(full_name)').eq('invoice_id', invoiceId),
      supabase.from('pembayaran_pt').select('*').eq('invoice_id', invoiceId).order('tanggal_bayar', { ascending: false }),
    ]);

    let signedUrl = null;
    if (invoice.file_pdf_url) signedUrl = await getInvoicePdfSignedUrl(invoice.file_pdf_url).catch(() => null);

    res.json({ ...invoice, detail: detail || [], pembayaran: pembayaran || [], signed_url: signedUrl });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/admin/distribusi/invoice/:id/pdf — generate & upload PDF resmi (FR-D05)
router.post('/distribusi/invoice/:id/pdf', auth, role('admin'), async (req, res) => {
  try {
    const invoiceId = Number(req.params.id);
    const { data: invoice, error } = await supabase.from('invoice_pt').select('*').eq('id', invoiceId).single();
    if (error || !invoice) return res.status(404).json({ error: 'Invoice tidak ditemukan' });

    const { data: detail } = await supabase
      .from('invoice_pt_detail').select('*, pemilik:pemilik_id(full_name)').eq('invoice_id', invoiceId);
    const detailWithNama = (detail || []).map(d => ({ ...d, nama: d.pemilik?.full_name }));

    const pdfBuffer = await generateInvoicePdfBuffer(invoice, detailWithNama);
    const storagePath = await uploadInvoicePdf(invoiceId, pdfBuffer);

    const { data: updated, error: updateErr } = await supabase
      .from('invoice_pt').update({ file_pdf_url: storagePath }).eq('id', invoiceId).select().single();
    if (updateErr) throw updateErr;

    const signedUrl = await getInvoicePdfSignedUrl(storagePath);
    res.json({ ...updated, signed_url: signedUrl });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/distribusi/invoice/:id/kirim — tandai terkirim manual ke PT (FR-D06)
router.post('/distribusi/invoice/:id/kirim', auth, role('admin'), async (req, res) => {
  try {
    const invoiceId = Number(req.params.id);
    const { data: invoice, error } = await supabase.from('invoice_pt').select('*').eq('id', invoiceId).single();
    if (error || !invoice) return res.status(404).json({ error: 'Invoice tidak ditemukan' });
    if (invoice.status !== 'draft') return res.status(400).json({ error: 'Hanya invoice draft yang bisa ditandai terkirim' });

    const { data: updated, error: updateErr } = await supabase
      .from('invoice_pt').update({ status: 'terkirim' }).eq('id', invoiceId).select().single();
    if (updateErr) throw updateErr;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/distribusi/invoice/:id/pembayaran — catat pembayaran masuk (FR-D07, FR-D08)
router.post('/distribusi/invoice/:id/pembayaran', auth, role('admin'), async (req, res) => {
  try {
    const invoiceId = Number(req.params.id);
    const { jumlah_dibayar, tanggal_bayar, metode, bukti_url, catatan } = req.body;
    if (!jumlah_dibayar || Number(jumlah_dibayar) <= 0) return res.status(400).json({ error: 'jumlah_dibayar wajib > 0' });
    if (!tanggal_bayar) return res.status(400).json({ error: 'tanggal_bayar wajib diisi' });

    const { data: invoice, error } = await supabase.from('invoice_pt').select('*').eq('id', invoiceId).single();
    if (error || !invoice) return res.status(404).json({ error: 'Invoice tidak ditemukan' });
    if (!['terkirim', 'dibayar_sebagian'].includes(invoice.status)) {
      return res.status(400).json({ error: 'Invoice harus berstatus terkirim/dibayar sebagian untuk dicatat pembayarannya' });
    }

    const { data: pembayaran, error: bayarErr } = await supabase
      .from('pembayaran_pt')
      .insert({ invoice_id: invoiceId, jumlah_dibayar, tanggal_bayar, metode, bukti_url, catatan, dicatat_oleh: req.user.userId })
      .select().single();
    if (bayarErr) throw bayarErr;

    const { data: semuaPembayaran } = await supabase.from('pembayaran_pt').select('jumlah_dibayar').eq('invoice_id', invoiceId);
    const totalDibayar = (semuaPembayaran || []).reduce((s, p) => s + Number(p.jumlah_dibayar), 0);
    const statusBaru = totalDibayar >= Number(invoice.total_tagihan) ? 'lunas' : 'dibayar_sebagian';

    const { data: updatedInvoice, error: updateErr } = await supabase
      .from('invoice_pt').update({ status: statusBaru }).eq('id', invoiceId).select().single();
    if (updateErr) throw updateErr;

    res.json({ pembayaran, invoice: updatedInvoice, total_dibayar: totalDibayar });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/distribusi/invoice/:id/batalkan — batalkan invoice draft (FR-D09)
router.post('/distribusi/invoice/:id/batalkan', auth, role('admin'), async (req, res) => {
  try {
    const invoiceId = Number(req.params.id);
    const { data: invoice, error } = await supabase.from('invoice_pt').select('*').eq('id', invoiceId).single();
    if (error || !invoice) return res.status(404).json({ error: 'Invoice tidak ditemukan' });
    if (invoice.status !== 'draft') return res.status(400).json({ error: 'Hanya invoice draft yang bisa dibatalkan' });

    // Kembalikan sesi ke pool "belum ditagih" (FR-D09)
    await supabase.from('invoice_pt_detail').delete().eq('invoice_id', invoiceId);
    const { data: updated, error: updateErr } = await supabase
      .from('invoice_pt').update({ status: 'dibatalkan' }).eq('id', invoiceId).select().single();
    if (updateErr) throw updateErr;
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/admin/distribusi/rekonsiliasi?tahun= — nilai_jual Pemilik vs total_tagihan PT (FR-D10, FR-D13)
router.get('/distribusi/rekonsiliasi', auth, role('admin'), async (req, res) => {
  try {
    const tahun = Number(req.query.tahun) || new Date().getFullYear();
    const start = `${tahun}-01-01`;
    const end = `${tahun}-12-31`;

    const { data: sesi } = await supabase
      .from('sesi_panen').select('nilai_jual').gte('tanggal_panen', start).lte('tanggal_panen', end);
    const totalNilaiJualPemilik = (sesi || []).reduce((s, x) => s + Number(x.nilai_jual || 0), 0);

    const { data: invoices } = await supabase
      .from('invoice_pt').select('id, total_tagihan, status').gte('periode_mulai', start).lte('periode_selesai', end);
    const invoiceAktif = (invoices || []).filter(i => i.status !== 'dibatalkan');
    const totalTagihanPt = invoiceAktif.reduce((s, i) => s + Number(i.total_tagihan || 0), 0);

    let marginKolektif = 0;
    const invoiceIds = invoiceAktif.map(i => i.id);
    if (invoiceIds.length > 0) {
      const { data: detail } = await supabase
        .from('invoice_pt_detail').select('nilai_jual_dasar').in('invoice_id', invoiceIds);
      const totalNilaiJualDasarInvoiced = (detail || []).reduce((s, d) => s + Number(d.nilai_jual_dasar || 0), 0);
      marginKolektif = totalTagihanPt - totalNilaiJualDasarInvoiced;
    }

    res.json({
      tahun,
      total_nilai_jual_pemilik: totalNilaiJualPemilik,
      total_tagihan_pt: totalTagihanPt,
      selisih: totalTagihanPt - totalNilaiJualPemilik,
      margin_kolektif: Number(marginKolektif.toFixed(0)),
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/distribusi/ekspor?start=&end= — laporan invoice + status pembayaran (FR-D11)
router.get('/distribusi/ekspor', auth, role('admin'), async (req, res) => {
  try {
    const { start, end } = req.query;
    let query = supabase.from('invoice_pt').select('*').order('created_at', { ascending: false });
    if (start) query = query.gte('periode_mulai', start);
    if (end) query = query.lte('periode_selesai', end);
    const { data: invoices, error } = await query;
    if (error) throw error;

    const invoiceIds = (invoices || []).map(i => i.id);
    const totalDibayarMap = new Map();
    if (invoiceIds.length > 0) {
      const { data: pembayaran } = await supabase
        .from('pembayaran_pt').select('invoice_id, jumlah_dibayar').in('invoice_id', invoiceIds);
      for (const p of pembayaran || []) {
        totalDibayarMap.set(p.invoice_id, (totalDibayarMap.get(p.invoice_id) || 0) + Number(p.jumlah_dibayar));
      }
    }

    const rows = (invoices || []).map(i => ({ ...i, total_dibayar: totalDibayarMap.get(i.id) || 0 }));
    const csv = toCsv(rows, [
      { label: 'Nomor Invoice', value: r => r.nomor_invoice },
      { label: 'Periode Mulai', value: r => r.periode_mulai },
      { label: 'Periode Selesai', value: r => r.periode_selesai },
      { label: 'Total Berat (kg)', value: r => r.total_berat_kg },
      { label: 'Harga/kg', value: r => r.harga_per_kg },
      { label: 'Total Tagihan', value: r => r.total_tagihan },
      { label: 'Total Dibayar', value: r => r.total_dibayar },
      { label: 'Status', value: r => r.status },
    ]);
    sendCsv(res, 'laporan-invoice-pt.csv', csv);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
