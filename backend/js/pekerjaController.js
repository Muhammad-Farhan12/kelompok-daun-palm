const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');

const router = express.Router();

const isMandorAssigned = async (mandorId, lahanId) => {
  const { data } = await supabase
    .from('lahan_mandor')
    .select('id')
    .eq('mandor_id', mandorId)
    .eq('lahan_id', lahanId)
    .eq('status', 'approved')
    .maybeSingle();
  return !!data;
};

// GET /api/pekerja?lahan_id= — Mandor & Owner
router.get('/', auth, async (req, res) => {
  try {
    const lahanId = Number(req.query.lahan_id);
    if (!lahanId) return res.status(400).json({ error: 'lahan_id wajib diisi' });

    if (req.user.role === 'mandor' && !(await isMandorAssigned(req.user.userId, lahanId))) {
      return res.status(403).json({ error: 'Anda tidak ditugaskan ke lahan ini' });
    }

    const { data, error } = await supabase
      .from('pekerja')
      .select('*')
      .eq('lahan_id', lahanId)
      .eq('is_active', true)
      .order('full_name', { ascending: true });
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/pekerja — Mandor: tambah pekerja baru ke lahan yang ditugaskan
router.post('/', auth, role('mandor'), async (req, res) => {
  try {
    const { lahan_id, full_name, kode_pekerja } = req.body;
    if (!(await isMandorAssigned(req.user.userId, lahan_id))) {
      return res.status(403).json({ error: 'Anda tidak ditugaskan ke lahan ini' });
    }

    const { data, error } = await supabase
      .from('pekerja')
      .insert({ lahan_id, mandor_id: req.user.userId, full_name, kode_pekerja })
      .select().single();
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

module.exports = router;
module.exports.isMandorAssigned = isMandorAssigned;
