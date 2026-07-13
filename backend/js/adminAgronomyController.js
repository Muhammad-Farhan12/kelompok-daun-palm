const express = require('express');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');

const router = express.Router();

// GET /api/admin/agronomi-ringkasan — Admin: ringkasan status pemupukan + hama aktif per lahan
// Dipakai untuk dashboard admin (lahan mana yang telat pupuk / masih ada hama belum ditangani).
router.get('/agronomi-ringkasan', auth, role('admin'), async (req, res) => {
  try {
    const { data: statusPupuk, error: pupukErr } = await supabase
      .from('lahan_status_pemupukan').select('*');
    if (pupukErr) throw pupukErr;

    const { data: hamaAktif, error: hamaErr } = await supabase
      .from('laporan_hama').select('lahan_id, tingkat_serangan').neq('status', 'selesai');
    if (hamaErr) throw hamaErr;

    const hamaPerLahan = {};
    for (const h of hamaAktif || []) {
      hamaPerLahan[h.lahan_id] = hamaPerLahan[h.lahan_id] || { jumlah: 0, ada_berat: false };
      hamaPerLahan[h.lahan_id].jumlah += 1;
      if (h.tingkat_serangan === 'berat') hamaPerLahan[h.lahan_id].ada_berat = true;
    }

    const ringkasan = (statusPupuk || []).map((l) => ({
      ...l,
      hama_aktif: hamaPerLahan[l.lahan_id]?.jumlah || 0,
      ada_hama_berat: hamaPerLahan[l.lahan_id]?.ada_berat || false,
    }));

    res.json(ringkasan);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
