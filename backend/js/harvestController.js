const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { isMandorAssigned } = require('./pekerjaController');
const { getTarifAktif } = require('./tarifController');
const { getPeriodBuckets } = require('./periodHelper');

const router = express.Router();

const getHargaTbsAktif = async (date) => {
  const { data } = await supabase
    .from('harga_tbs')
    .select('harga_per_kg')
    .lte('berlaku_dari', date)
    .or(`berlaku_sampai.is.null,berlaku_sampai.gte.${date}`)
    .order('berlaku_dari', { ascending: false })
    .limit(1).maybeSingle();
  return data?.harga_per_kg || 0;
};

const getLahanOwner = async (lahanId) => {
  const { data } = await supabase.from('lahan').select('pemilik_id').eq('id', lahanId).single();
  return data?.pemilik_id;
};

// Simpan satu sesi panen + baris ancak_pekerja-nya. `ancak` = [{ pekerja_id, porsi_ha }, ...]
// Idempoten lewat client_local_id (dikirim mobile, lihat sesi_panen.dart) — kalau sesi
// dengan client_local_id yang sama dari mandor ini sudah pernah tersimpan (mis. request
// sync/submit terkirim >1x karena race condition reconnect di client), baris yang sudah
// ada dikembalikan apa adanya, TIDAK insert lagi (cegah data dobel di dashboard Pemilik).
const simpanSesiPanen = async (mandorId, payload) => {
  const { lahan_id, bruto_kg, tara_kg, session_date, ancak = [], biaya_transport, catatan, client_local_id } = payload;
  const tanggal = session_date || new Date().toISOString().split('T')[0];

  if (client_local_id) {
    const { data: existing } = await supabase
      .from('sesi_panen')
      .select('*')
      .eq('mandor_id', mandorId)
      .eq('client_local_id', client_local_id)
      .maybeSingle();
    if (existing) return existing;
  }

  const [harga_per_kg, tarif] = await Promise.all([
    getHargaTbsAktif(tanggal),
    getTarifAktif(lahan_id, tanggal),
  ]);
  if (!tarif) throw new Error('Belum ada tarif borongan aktif untuk lahan ini');

  const totalLuasHa = ancak.reduce((sum, a) => sum + (Number(a.porsi_ha) || 0), 0);

  const { data: sesi, error: sesiErr } = await supabase
    .from('sesi_panen')
    .insert({
      lahan_id, mandor_id: mandorId, tanggal_panen: tanggal,
      berat_bruto_kg: bruto_kg, berat_tara_kg: tara_kg,
      harga_per_kg, total_luas_ha: totalLuasHa,
      tarif_mandor_per_ha: tarif.tarif_mandor_per_ha,
      biaya_transport: biaya_transport || 0, catatan,
      client_local_id: client_local_id || null,
    })
    .select().single();
  if (sesiErr) {
    // Race lost terhadap request duplikat lain yang barusan insert duluan (dua
    // request nyaris bersamaan lolos dari cek existing di atas) — index unik
    // parsial di client_local_id akan menolak insert ini, ambil baris yang menang.
    if (sesiErr.code === '23505' && client_local_id) {
      const { data: existing } = await supabase
        .from('sesi_panen').select('*')
        .eq('mandor_id', mandorId).eq('client_local_id', client_local_id).single();
      if (existing) return existing;
    }
    throw sesiErr;
  }

  if (ancak.length > 0) {
    const ancakRows = ancak.map(a => ({
      sesi_panen_id: sesi.id,
      pekerja_id: a.pekerja_id,
      porsi_ha: a.porsi_ha,
      tarif_pekerja_per_ha: tarif.tarif_pekerja_per_ha,
    }));
    const { error: ancakErr } = await supabase.from('ancak_pekerja').insert(ancakRows);
    if (ancakErr) throw ancakErr;
  }

  return sesi;
};

// POST /api/harvest — Mandor
router.post('/', auth, role('mandor'), async (req, res) => {
  try {
    const { lahan_id } = req.body;
    if (!(await isMandorAssigned(req.user.userId, lahan_id))) {
      return res.status(403).json({ error: 'Anda tidak ditugaskan ke lahan ini' });
    }
    const sesi = await simpanSesiPanen(req.user.userId, req.body);
    res.json(sesi);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/harvest/sync — Mandor (batch offline)
router.post('/sync', auth, role('mandor'), async (req, res) => {
  try {
    const sessions = req.body;
    let synced = 0;
    for (const payload of sessions) {
      if (!(await isMandorAssigned(req.user.userId, payload.lahan_id))) continue;
      await simpanSesiPanen(req.user.userId, payload);
      synced++;
    }
    res.json({ synced });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/harvest/admin-input — Admin: input/backfill data historis (bebas set tanggal & mandor)
router.post('/admin-input', auth, role('admin'), async (req, res) => {
  try {
    const { lahan_id, mandor_id, session_date } = req.body;
    if (!lahan_id || !mandor_id || !session_date) {
      return res.status(400).json({ error: 'lahan_id, mandor_id, dan session_date wajib diisi' });
    }

    const { data: mandorUser } = await supabase
      .from('users').select('role').eq('id', mandor_id).single();
    if (!mandorUser || mandorUser.role !== 'mandor') {
      return res.status(400).json({ error: 'mandor_id bukan akun mandor yang valid' });
    }

    const sesi = await simpanSesiPanen(mandor_id, req.body);
    res.json(sesi);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/harvest/dashboard — Owner
router.get('/dashboard', auth, role('owner'), async (req, res) => {
  try {
    const { data: lahanList } = await supabase
      .from('lahan').select('id').eq('pemilik_id', req.user.userId);
    const lahanIds = (lahanList || []).map(l => l.id);
    if (lahanIds.length === 0) return res.json([]);

    const { data, error } = await supabase
      .from('sesi_panen')
      .select('*, lahan:lahan_id(nama)')
      .in('lahan_id', lahanIds)
      .order('tanggal_panen', { ascending: false });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/harvest/summary — Owner: total hasil panen per bucket periode (untuk grafik)
// ?period=biweekly|monthly|quarterly|yearly (wajib)
router.get('/summary', auth, role('owner'), async (req, res) => {
  try {
    const { period } = req.query;
    if (!period) return res.status(400).json({ error: 'Parameter period wajib diisi' });

    const buckets = getPeriodBuckets(period);

    const { data: lahanList } = await supabase
      .from('lahan').select('id').eq('pemilik_id', req.user.userId);
    const lahanIds = (lahanList || []).map(l => l.id);

    if (lahanIds.length === 0) {
      const empty = buckets.map(b => ({ ...b, totalBeratBersihKg: 0, totalNilaiJual: 0, jumlahSesi: 0 }));
      return res.json({ period, buckets: empty });
    }

    const { data: sesiList, error } = await supabase
      .from('sesi_panen')
      .select('tanggal_panen, berat_bersih_kg, nilai_jual')
      .in('lahan_id', lahanIds)
      .gte('tanggal_panen', buckets[0].periodStart);
    if (error) throw error;

    const result = buckets.map(b => {
      const inBucket = (sesiList || []).filter(
        s => s.tanggal_panen >= b.periodStart && s.tanggal_panen <= b.periodEnd
      );
      return {
        ...b,
        totalBeratBersihKg: inBucket.reduce((sum, s) => sum + (Number(s.berat_bersih_kg) || 0), 0),
        totalNilaiJual: inBucket.reduce((sum, s) => sum + (Number(s.nilai_jual) || 0), 0),
        jumlahSesi: inBucket.length,
      };
    });

    res.json({ period, buckets: result });
  } catch (err) {
    if (err.message === 'Periode tidak valid') {
      return res.status(400).json({ error: err.message });
    }
    res.status(500).json({ error: err.message });
  }
});

// GET /api/harvest/:id/ancak — Owner & Mandor: detail upah per pekerja dalam satu sesi
router.get('/:id/ancak', auth, async (req, res) => {
  try {
    const { data: sesi } = await supabase
      .from('sesi_panen').select('lahan_id, mandor_id').eq('id', req.params.id).single();
    if (!sesi) return res.status(404).json({ error: 'Sesi tidak ditemukan' });

    if (req.user.role === 'owner' && (await getLahanOwner(sesi.lahan_id)) !== req.user.userId) {
      return res.status(403).json({ error: 'Forbidden' });
    }
    if (req.user.role === 'mandor' && sesi.mandor_id !== req.user.userId) {
      return res.status(403).json({ error: 'Forbidden' });
    }

    const { data, error } = await supabase
      .from('ancak_pekerja')
      .select('*, pekerja:pekerja_id(full_name, kode_pekerja)')
      .eq('sesi_panen_id', req.params.id);
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
