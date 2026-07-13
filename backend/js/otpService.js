const bcrypt = require('bcryptjs');
const supabase = require('../db/database');
const { sendOtpEmail } = require('./emailService');

const OTP_EXPIRY_MINUTES = 10;
const OTP_MAX_ATTEMPTS = 5;
const OTP_RESEND_COOLDOWN_SECONDS = 60;

const generatePin = () => Math.floor(100000 + Math.random() * 900000).toString();

// Membuat PIN baru, menyimpan hash-nya, dan mengirim ke email. Dibatasi cooldown
// per user+purpose supaya tidak bisa spam kirim ulang.
async function createAndSendOtp({ userId, email, fullName, purpose }) {
  const { data: last } = await supabase
    .from('email_otps')
    .select('created_at')
    .eq('user_id', userId)
    .eq('purpose', purpose)
    .is('consumed_at', null)
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();

  if (last) {
    const secondsSince = (Date.now() - new Date(last.created_at).getTime()) / 1000;
    if (secondsSince < OTP_RESEND_COOLDOWN_SECONDS) {
      const wait = Math.ceil(OTP_RESEND_COOLDOWN_SECONDS - secondsSince);
      const err = new Error(`Tunggu ${wait} detik sebelum minta kode baru`);
      err.status = 429;
      throw err;
    }
  }

  const pin = generatePin();
  const pinHash = await bcrypt.hash(pin, 10);
  const expiresAt = new Date(Date.now() + OTP_EXPIRY_MINUTES * 60 * 1000).toISOString();

  const { error } = await supabase
    .from('email_otps')
    .insert({ user_id: userId, pin_hash: pinHash, purpose, expires_at: expiresAt });
  if (error) throw error;

  await sendOtpEmail(email, fullName, pin, purpose);
}

// Verifikasi PIN yang dikirim user terhadap OTP aktif terbaru untuk user+purpose ini.
async function verifyOtp({ userId, purpose, pin }) {
  const { data: otp, error } = await supabase
    .from('email_otps')
    .select('*')
    .eq('user_id', userId)
    .eq('purpose', purpose)
    .is('consumed_at', null)
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error) throw error;

  if (!otp) {
    const err = new Error('Kode tidak ditemukan, minta kode baru');
    err.status = 400;
    throw err;
  }
  if (new Date(otp.expires_at) < new Date()) {
    const err = new Error('Kode sudah kedaluwarsa, minta kode baru');
    err.status = 400;
    throw err;
  }
  if (otp.attempt_count >= OTP_MAX_ATTEMPTS) {
    const err = new Error('Terlalu banyak percobaan salah, minta kode baru');
    err.status = 429;
    throw err;
  }

  const match = await bcrypt.compare(pin, otp.pin_hash);
  if (!match) {
    await supabase.from('email_otps').update({ attempt_count: otp.attempt_count + 1 }).eq('id', otp.id);
    const err = new Error('Kode salah');
    err.status = 400;
    throw err;
  }

  await supabase.from('email_otps').update({ consumed_at: new Date().toISOString() }).eq('id', otp.id);
}

module.exports = { createAndSendOtp, verifyOtp };
