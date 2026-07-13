const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');

const router = express.Router();

// GET /api/admin/lahan-sertifikat — Admin: daftar semua lahan + status sertifikat + skor kelayakan
// Query filter opsional: ?status=pending|verified|ditolak|perlu_perbaikan
//                        ?belum_stdb=true | ?hgu_akan_expired=true | ?nama_tidak_cocok=true
router.get('/lahan-sertifikat', auth, role('admin'), async (req, res) => {
  try {
    let query = supabase
      .from('lahan_dengan_status_sertifikat')
      .select('*')
      .order('skor_kelayakan', { ascending: true });

    if (req.query.status) query = query.eq('status_verifikasi', req.query.status);
    if (req.query.belum_stdb === 'true') query = query.eq('punya_stdb', false);
    if (req.query.hgu_akan_expired === 'true') query = query.eq('status_hgu', 'akan_expired');
    if (req.query.nama_tidak_cocok === 'true') query = query.eq('nama_cocok', false);

    const { data, error } = await query;
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/lahan-sertifikat/:id — Admin: detail lahan + dokumen + riwayat + alert aktif
router.get('/lahan-sertifikat/:id', auth, role('admin'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    const { data: lahan, error: lahanErr } = await supabase
      .from('lahan_dengan_status_sertifikat').select('*').eq('id', lahanId).single();
    if (lahanErr || !lahan) return res.status(404).json({ error: 'Lahan tidak ditemukan' });

    const { data: dokumen } = await supabase
      .from('dokumen_sertifikat').select('*').eq('lahan_id', lahanId).order('uploaded_at', { ascending: false });
    const { data: riwayat } = await supabase
      .from('riwayat_kepemilikan').select('*').eq('lahan_id', lahanId).order('tanggal_pengalihan', { ascending: false });
    const { data: alerts } = await supabase
      .from('alert_sertifikat').select('*').eq('lahan_id', lahanId).eq('ditangani', false).order('created_at', { ascending: false });

    res.json({ ...lahan, dokumen: dokumen || [], riwayat: riwayat || [], alerts: alerts || [] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/admin/lahan-sertifikat/:id/verifikasi — Admin: set status_verifikasi + catatan
router.post('/lahan-sertifikat/:id/verifikasi', auth, role('admin'), async (req, res) => {
  try {
    const lahanId = req.params.id;
    const { status_verifikasi, catatan } = req.body;
    if (!['verified', 'ditolak', 'perlu_perbaikan'].includes(status_verifikasi)) {
      return res.status(400).json({ error: 'status_verifikasi tidak valid' });
    }

    const { data, error } = await supabase
      .from('lahan')
      .update({
        status_verifikasi,
        verifikasi_catatan: catatan || null,
        verified_by: req.user.userId,
        verified_at: new Date().toISOString(),
      })
      .eq('id', lahanId)
      .select().single();
    if (error) throw error;
    if (!data) return res.status(404).json({ error: 'Lahan tidak ditemukan' });
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/admin/riwayat/:id/validasi — Admin: validasi riwayat pengalihan, buka kunci lahan
router.post('/riwayat/:id/validasi', auth, role('admin'), async (req, res) => {
  try {
    const { data: riwayat, error } = await supabase
      .from('riwayat_kepemilikan')
      .update({ divalidasi_koperasi: true, validated_by: req.user.userId, validated_at: new Date().toISOString() })
      .eq('id', req.params.id)
      .select().single();
    if (error) throw error;
    if (!riwayat) return res.status(404).json({ error: 'Riwayat tidak ditemukan' });

    const { data: pendingLain } = await supabase
      .from('riwayat_kepemilikan')
      .select('id').eq('lahan_id', riwayat.lahan_id).eq('divalidasi_koperasi', false);
    if (!pendingLain || pendingLain.length === 0) {
      await supabase.from('lahan').update({ riwayat_terkunci: false }).eq('id', riwayat.lahan_id);
    }

    res.json(riwayat);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ── Alert Sertifikat ─────────────────────────────────────────────────────
// GET /api/admin/lahan-alert — Admin: semua alert aktif, urut urgensi
router.get('/lahan-alert', auth, role('admin'), async (req, res) => {
  try {
    const urgensiOrder = { kritis: 0, tinggi: 1, sedang: 2, rendah: 3 };
    const { data, error } = await supabase
      .from('alert_sertifikat')
      .select('*, lahan:lahan_id(nama, kode, pemilik:pemilik_id(full_name))')
      .eq('ditangani', false)
      .order('created_at', { ascending: false });
    if (error) throw error;
    const sorted = (data || []).sort((a, b) => urgensiOrder[a.tingkat_urgensi] - urgensiOrder[b.tingkat_urgensi]);
    res.json(sorted);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// PATCH /api/admin/lahan-alert/:id/selesai — Admin: tandai alert sudah ditangani
router.patch('/lahan-alert/:id/selesai', auth, role('admin'), async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('alert_sertifikat')
      .update({ ditangani: true, resolved_at: new Date().toISOString(), resolved_by: req.user.userId })
      .eq('id', req.params.id)
      .select().single();
    if (error) throw error;
    if (!data) return res.status(404).json({ error: 'Alert tidak ditemukan' });
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ── Ekspor CSV ───────────────────────────────────────────────────────────
function toCsv(rows, columns) {
  const header = columns.map(c => c.label).join(',');
  const lines = rows.map(r => columns.map(c => {
    const v = c.value(r);
    const s = v === null || v === undefined ? '' : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  }).join(','));
  return [header, ...lines].join('\n');
}

function sendCsv(res, filename, csv) {
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
  res.send('﻿' + csv); // BOM supaya Excel baca UTF-8 dengan benar
}

// GET /api/admin/ekspor/kredit-bank — Admin: lahan layak diajukan agunan kredit bank
// Syarat: verified, SHM/HGU, (HGU) sisa masa berlaku >5 tahun, punya STDB, 0 alert aktif.
router.get('/ekspor/kredit-bank', auth, role('admin'), async (req, res) => {
  try {
    const { data, error } = await supabase.from('lahan_dengan_status_sertifikat').select('*');
    if (error) throw error;

    const lima_tahun_lagi = new Date();
    lima_tahun_lagi.setFullYear(lima_tahun_lagi.getFullYear() + 5);
    const batasTanggal = lima_tahun_lagi.toISOString().split('T')[0];

    const layak = (data || []).filter(l =>
      l.status_verifikasi === 'verified' &&
      ['SHM', 'HGU'].includes(l.jenis_sertifikat) &&
      (l.jenis_sertifikat !== 'HGU' || (l.masa_berlaku_sampai && l.masa_berlaku_sampai > batasTanggal)) &&
      l.punya_stdb &&
      l.jumlah_alert_aktif === 0
    );

    const csv = toCsv(layak, [
      { label: 'Nama Pemilik', value: r => r.nama_user },
      { label: 'Nama Lahan', value: r => r.nama_lahan },
      { label: 'Luas (ha)', value: r => r.luas_ha },
      { label: 'Jenis Sertifikat', value: r => r.jenis_sertifikat },
      { label: 'Nomor Sertifikat', value: r => r.nomor_sertifikat },
      { label: 'Masa Berlaku Sampai', value: r => r.masa_berlaku_sampai || '-' },
    ]);
    sendCsv(res, 'lahan-layak-kredit-bank.csv', csv);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/admin/ekspor/psr — Admin: lahan layak program PSR BPDPKS
// Syarat: sama seperti kredit bank, plus usia pohon >=20 tahun (butuh replanting).
router.get('/ekspor/psr', auth, role('admin'), async (req, res) => {
  try {
    const { data, error } = await supabase.from('lahan_dengan_status_sertifikat').select('*');
    if (error) throw error;

    const lima_tahun_lagi = new Date();
    lima_tahun_lagi.setFullYear(lima_tahun_lagi.getFullYear() + 5);
    const batasTanggal = lima_tahun_lagi.toISOString().split('T')[0];
    const tahunSekarang = new Date().getFullYear();

    const layak = (data || []).filter(l =>
      l.status_verifikasi === 'verified' &&
      ['SHM', 'HGU'].includes(l.jenis_sertifikat) &&
      (l.jenis_sertifikat !== 'HGU' || (l.masa_berlaku_sampai && l.masa_berlaku_sampai > batasTanggal)) &&
      l.punya_stdb &&
      l.jumlah_alert_aktif === 0 &&
      l.status_lahan === 'ditanam' && l.tahun_tanam &&
      (tahunSekarang - l.tahun_tanam) >= 20
    );

    const csv = toCsv(layak, [
      { label: 'Nama Pemilik', value: r => r.nama_user },
      { label: 'Nama Lahan', value: r => r.nama_lahan },
      { label: 'Luas (ha)', value: r => r.luas_ha },
      { label: 'Jenis Sertifikat', value: r => r.jenis_sertifikat },
      { label: 'Nomor Sertifikat', value: r => r.nomor_sertifikat },
      { label: 'Usia Pohon (tahun)', value: r => tahunSekarang - r.tahun_tanam },
    ]);
    sendCsv(res, 'lahan-layak-psr-bpdpks.csv', csv);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
