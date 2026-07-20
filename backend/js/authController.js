const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const supabase = require('../db/database');
const auth = require('../middleware/authMiddleware');
const role = require('../middleware/roleMiddleware');
const { createAndSendOtp, verifyOtp } = require('./otpService');

const router = express.Router();

const signToken = (user) => jwt.sign(
  { userId: user.id, role: user.role },
  process.env.JWT_SECRET,
  { expiresIn: '7d' }
);

const isValidEmail = (email) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);

// POST /api/auth/register — Daftar Pemilik Kebun.
// Hanya membuat akun Pemilik — lahan TIDAK otomatis dibuat, Pemilik mendaftarkan
// lahannya sendiri lewat layar "Kelola Lahan" → "+ Tambah Lahan" (POST /api/lahan).
// Akun Mandor TIDAK dibuat di sini — Mandor mendaftar sendiri lewat
// /api/auth/register-mandor, lalu di-assign ke lahan oleh Pemilik lewat
// POST /api/lahan/:id/assign-mandor.
router.post('/register', async (req, res) => {
  try {
    const { full_name, username, password, email } = req.body;
    if (!full_name || !username || !password || !email) {
      return res.status(400).json({ error: 'Semua field wajib diisi' });
    }
    if (!isValidEmail(email)) {
      return res.status(400).json({ error: 'Format email tidak valid' });
    }
    const hashedPw = await bcrypt.hash(password, 10);

    const { data: owner, error: ownerErr } = await supabase
      .from('users')
      .insert({ username, full_name, password: hashedPw, role: 'owner', email })
      .select().single();
    if (ownerErr) throw ownerErr;

    // Registrasi tetap berhasil walau pengiriman email verifikasi gagal (mis. SMTP
    // belum dikonfigurasi) — user bisa kirim ulang lewat /verify-email/resend.
    try {
      await createAndSendOtp({ userId: owner.id, email, fullName: full_name, purpose: 'verify_email' });
    } catch (otpErr) {
      console.error('[register] Gagal kirim OTP verifikasi email:', otpErr.message);
    }

    // FR-M01 (docs/PRD-fase2.md §1): setiap Pemilik baru otomatis dapat baris
    // keanggotaan status 'pending' — TIDAK menghalangi akses fitur operasional
    // (DC-12), hanya prasyarat untuk fitur keuangan koperasi di modul lain.
    try {
      await supabase.from('keanggotaan').insert({ pemilik_id: owner.id, status: 'pending' });
    } catch (keanggotaanErr) {
      console.error('[register] Gagal membuat baris keanggotaan:', keanggotaanErr.message);
    }

    res.json({ token: signToken(owner), role: 'owner' });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/register-mandor — Mandor daftar akun sendiri.
// Belum terhubung ke lahan manapun sampai di-assign oleh Pemilik (lihat
// POST /api/lahan/:id/assign-mandor di lahanController.js).
router.post('/register-mandor', async (req, res) => {
  try {
    const { full_name, username, password, email } = req.body;
    if (!full_name || !username || !password || !email) {
      return res.status(400).json({ error: 'Semua field wajib diisi' });
    }
    if (!isValidEmail(email)) {
      return res.status(400).json({ error: 'Format email tidak valid' });
    }
    const hashedPw = await bcrypt.hash(password, 10);

    const { data: mandor, error } = await supabase
      .from('users')
      .insert({ username, full_name, password: hashedPw, role: 'mandor', email })
      .select().single();
    if (error) throw error;

    try {
      await createAndSendOtp({ userId: mandor.id, email, fullName: full_name, purpose: 'verify_email' });
    } catch (otpErr) {
      console.error('[register-mandor] Gagal kirim OTP verifikasi email:', otpErr.message);
    }

    res.json({ token: signToken(mandor), role: 'mandor' });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/login
router.post('/login', async (req, res) => {
  try {
    const { username, password } = req.body;
    const { data: user, error } = await supabase
      .from('users').select('*').eq('username', username).single();
    if (error || !user) return res.status(401).json({ error: 'Invalid credentials' });

    if (!await bcrypt.compare(password, user.password)) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    res.json({ token: signToken(user), role: user.role });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/auth/me — profil ringkas user yang sedang login, dipakai mobile untuk
// mengecek apakah email sudah diisi & terverifikasi.
router.get('/me', auth, async (req, res) => {
  try {
    const { data: user, error } = await supabase
      .from('users')
      .select('id, username, full_name, role, email, email_verified_at')
      .eq('id', req.user.userId)
      .single();
    if (error) throw error;

    res.json({
      id: user.id,
      username: user.username,
      full_name: user.full_name,
      role: user.role,
      email: user.email,
      email_verified: !!user.email_verified_at,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/auth/set-email — untuk akun lama yang dibuat sebelum kolom email ada.
// Hanya boleh dipakai sekali (selama email masih kosong) lalu langsung kirim PIN verifikasi.
router.post('/set-email', auth, async (req, res) => {
  try {
    const { email } = req.body;
    if (!email) return res.status(400).json({ error: 'Email wajib diisi' });
    if (!isValidEmail(email)) return res.status(400).json({ error: 'Format email tidak valid' });

    const { data: user, error: findErr } = await supabase
      .from('users').select('email, full_name').eq('id', req.user.userId).single();
    if (findErr) throw findErr;
    if (user.email) return res.status(400).json({ error: 'Email sudah diatur sebelumnya' });

    const { error } = await supabase
      .from('users').update({ email }).eq('id', req.user.userId);
    if (error) throw error;

    await createAndSendOtp({ userId: req.user.userId, email, fullName: user.full_name, purpose: 'verify_email' });
    res.json({ success: true });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/verify-email — konfirmasi PIN verifikasi email
router.post('/verify-email', auth, async (req, res) => {
  try {
    const { pin } = req.body;
    if (!pin) return res.status(400).json({ error: 'Kode wajib diisi' });

    await verifyOtp({ userId: req.user.userId, purpose: 'verify_email', pin });

    const { error } = await supabase
      .from('users')
      .update({ email_verified_at: new Date().toISOString() })
      .eq('id', req.user.userId);
    if (error) throw error;

    res.json({ success: true });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/verify-email/resend
router.post('/verify-email/resend', auth, async (req, res) => {
  try {
    const { data: user, error } = await supabase
      .from('users').select('email, full_name, email_verified_at').eq('id', req.user.userId).single();
    if (error) throw error;
    if (!user.email) return res.status(400).json({ error: 'Lengkapi email terlebih dahulu' });
    if (user.email_verified_at) return res.status(400).json({ error: 'Email sudah terverifikasi' });

    await createAndSendOtp({ userId: req.user.userId, email: user.email, fullName: user.full_name, purpose: 'verify_email' });
    res.json({ success: true });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/change-password/request-pin — ganti password saat sudah login.
// Wajib konfirmasi password lama dulu, baru PIN dikirim ke email terdaftar.
router.post('/change-password/request-pin', auth, async (req, res) => {
  try {
    const { current_password } = req.body;
    if (!current_password) return res.status(400).json({ error: 'Password saat ini wajib diisi' });

    const { data: user, error } = await supabase
      .from('users').select('password, email, full_name').eq('id', req.user.userId).single();
    if (error) throw error;
    if (!await bcrypt.compare(current_password, user.password)) {
      return res.status(401).json({ error: 'Password saat ini salah' });
    }
    if (!user.email) {
      return res.status(400).json({ error: 'Lengkapi email terlebih dahulu sebelum ganti password' });
    }

    await createAndSendOtp({ userId: req.user.userId, email: user.email, fullName: user.full_name, purpose: 'reset_password' });
    res.json({ success: true });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/change-password/confirm
router.post('/change-password/confirm', auth, async (req, res) => {
  try {
    const { pin, new_password } = req.body;
    if (!pin || !new_password) return res.status(400).json({ error: 'Kode dan password baru wajib diisi' });

    await verifyOtp({ userId: req.user.userId, purpose: 'reset_password', pin });

    const hashedPw = await bcrypt.hash(new_password, 10);
    const { error } = await supabase
      .from('users').update({ password: hashedPw }).eq('id', req.user.userId);
    if (error) throw error;

    res.json({ success: true });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// POST /api/auth/forgot-password/request — publik (belum login).
// Selalu balas pesan generik supaya tidak bocorkan email mana yang terdaftar.
router.post('/forgot-password/request', async (req, res) => {
  try {
    const { email } = req.body;
    if (!email) return res.status(400).json({ error: 'Email wajib diisi' });

    const { data: user } = await supabase
      .from('users').select('id, full_name').eq('email', email).maybeSingle();

    if (user) {
      try {
        await createAndSendOtp({ userId: user.id, email, fullName: user.full_name, purpose: 'reset_password' });
      } catch (otpErr) {
        console.error('[forgot-password/request] Gagal kirim OTP:', otpErr.message);
      }
    }

    res.json({ success: true, message: 'Jika email terdaftar, kode verifikasi telah dikirim' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/auth/forgot-password/reset — publik, verifikasi PIN + set password baru sekaligus
router.post('/forgot-password/reset', async (req, res) => {
  try {
    const { email, pin, new_password } = req.body;
    if (!email || !pin || !new_password) {
      return res.status(400).json({ error: 'Semua field wajib diisi' });
    }

    const { data: user, error } = await supabase
      .from('users').select('id').eq('email', email).maybeSingle();
    if (error) throw error;
    if (!user) return res.status(400).json({ error: 'Kode salah atau email tidak ditemukan' });

    await verifyOtp({ userId: user.id, purpose: 'reset_password', pin });

    const hashedPw = await bcrypt.hash(new_password, 10);
    const { error: updateErr } = await supabase
      .from('users').update({ password: hashedPw }).eq('id', user.id);
    if (updateErr) throw updateErr;

    res.json({ success: true });
  } catch (err) {
    res.status(err.status || 400).json({ error: err.message });
  }
});

// GET /api/auth/mandor-info — daftar mandor yang di-assign ke lahan milik owner ini
router.get('/mandor-info', auth, role('owner'), async (req, res) => {
  try {
    const { data: lahanIds } = await supabase
      .from('lahan').select('id').eq('pemilik_id', req.user.userId);
    const ids = (lahanIds || []).map(l => l.id);
    if (ids.length === 0) return res.json([]);

    const { data, error } = await supabase
      .from('lahan_mandor')
      .select('*, mandor:mandor_id(username, full_name), lahan:lahan_id(nama)')
      .in('lahan_id', ids)
      .eq('status', 'approved');
    if (error) throw error;
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
