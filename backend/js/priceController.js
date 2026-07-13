const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { getPeriodBuckets } = require('./periodHelper');

const router = express.Router();

// POST /api/price — Admin only. Harga beli TBS/kg dari PT (dasar nilai jual, BUKAN upah).
router.post('/', auth, role('admin'), async (req, res) => {
  try {
    const { harga_per_kg, berlaku_dari, berlaku_sampai } = req.body;
    const { data, error } = await supabase
      .from('harga_tbs')
      .insert({ harga_per_kg, berlaku_dari, berlaku_sampai, set_oleh: req.user.userId })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/price/today — All authenticated
router.get('/today', auth, async (req, res) => {
  try {
    const today = new Date().toISOString().split('T')[0];
    const { data, error } = await supabase
      .from('harga_tbs')
      .select('*')
      .lte('berlaku_dari', today)
      .or(`berlaku_sampai.is.null,berlaku_sampai.gte.${today}`)
      .order('berlaku_dari', { ascending: false })
      .limit(1).single();
    if (error) throw error;
    res.json(data);
  } catch {
    res.status(404).json({ error: 'Belum ada harga TBS untuk hari ini' });
  }
});

// GET /api/price/history — Owner & Admin
// Tanpa ?period= — 30 baris mentah terbaru (kompatibel dengan pemanggil lama).
// Dengan ?period=biweekly|monthly|quarterly|yearly — harga di akhir tiap bucket, untuk grafik.
router.get('/history', auth, role('owner', 'admin'), async (req, res) => {
  try {
    const { period } = req.query;

    if (!period) {
      const { data, error } = await supabase
        .from('harga_tbs')
        .select('*')
        .order('berlaku_dari', { ascending: false })
        .limit(30);
      if (error) throw error;
      return res.json(data);
    }

    const buckets = getPeriodBuckets(period);

    const { data: allHarga, error } = await supabase
      .from('harga_tbs')
      .select('harga_per_kg, berlaku_dari')
      .order('berlaku_dari', { ascending: true });
    if (error) throw error;

    const result = buckets.map(b => {
      const applicable = (allHarga || []).filter(h => h.berlaku_dari <= b.periodEnd);
      const latest = applicable[applicable.length - 1];
      return { ...b, hargaPerKg: latest ? Number(latest.harga_per_kg) : null };
    });

    res.json({ period, buckets: result });
  } catch (err) {
    if (err.message === 'Periode tidak valid') {
      return res.status(400).json({ error: err.message });
    }
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
