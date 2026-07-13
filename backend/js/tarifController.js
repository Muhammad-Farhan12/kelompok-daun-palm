const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');

const router = express.Router();

// Cek tarif lahan-spesifik dulu, fallback ke tarif global (lahan_id IS NULL)
const getTarifAktif = async (lahanId, date) => {
  if (lahanId) {
    const { data } = await supabase
      .from('tarif_borongan')
      .select('*')
      .eq('lahan_id', lahanId)
      .lte('berlaku_dari', date)
      .order('berlaku_dari', { ascending: false })
      .limit(1).maybeSingle();
    if (data) return data;
  }

  const { data } = await supabase
    .from('tarif_borongan')
    .select('*')
    .is('lahan_id', null)
    .lte('berlaku_dari', date)
    .order('berlaku_dari', { ascending: false })
    .limit(1).maybeSingle();
  return data;
};

// POST /api/tarif — Admin only. Set tarif borongan/ha (pekerja & mandor), global atau per lahan.
router.post('/', auth, role('admin'), async (req, res) => {
  try {
    const { lahan_id, tarif_pekerja_per_ha, tarif_mandor_per_ha, berlaku_dari } = req.body;
    const { data, error } = await supabase
      .from('tarif_borongan')
      .insert({
        lahan_id: lahan_id || null,
        tarif_pekerja_per_ha, tarif_mandor_per_ha, berlaku_dari,
        set_oleh: req.user.userId,
      })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/tarif/aktif?lahan_id= — All authenticated
router.get('/aktif', auth, async (req, res) => {
  try {
    const today = new Date().toISOString().split('T')[0];
    const tarif = await getTarifAktif(req.query.lahan_id ? Number(req.query.lahan_id) : null, today);
    if (!tarif) return res.status(404).json({ error: 'Belum ada tarif borongan aktif' });
    res.json(tarif);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
module.exports.getTarifAktif = getTarifAktif;
