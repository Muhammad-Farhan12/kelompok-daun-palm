const nodemailer = require('nodemailer');

// Baca banyak akun Gmail pengirim dari .env: GMAIL_USER_1/GMAIL_APP_PASSWORD_1,
// GMAIL_USER_2/GMAIL_APP_PASSWORD_2, dst (sebanyak apapun, backend baca sampai nomor
// berikutnya kosong). Kalau tidak ada yang bernomor, fallback ke GMAIL_USER/
// GMAIL_APP_PASSWORD lama (kompatibel dengan setup satu akun sebelumnya).
function loadGmailAccounts() {
  const accounts = [];
  let i = 1;
  while (process.env[`GMAIL_USER_${i}`]) {
    accounts.push({
      user: process.env[`GMAIL_USER_${i}`],
      pass: process.env[`GMAIL_APP_PASSWORD_${i}`],
    });
    i++;
  }
  if (accounts.length === 0 && process.env.GMAIL_USER) {
    accounts.push({ user: process.env.GMAIL_USER, pass: process.env.GMAIL_APP_PASSWORD });
  }
  return accounts;
}

const accounts = loadGmailAccounts();
const transporters = accounts.map(acc =>
  nodemailer.createTransport({ service: 'gmail', auth: acc })
);

// Pointer round-robin — tiap email terkirim gilir ke akun berikutnya,
// supaya beban terbagi rata dan tidak satu akun saja yang kena limit harian Gmail.
let roundRobinIndex = 0;

const SUBJECTS = {
  verify_email: 'Verifikasi Email - PALM',
  reset_password: 'Kode Ganti Password - PALM',
};

const ACTIONS = {
  verify_email: 'memverifikasi email',
  reset_password: 'mengganti password',
};

async function sendOtpEmail(toEmail, fullName, pin, purpose) {
  if (transporters.length === 0) {
    throw new Error('Belum ada akun Gmail pengirim yang dikonfigurasi di .env');
  }

  const mail = {
    to: toEmail,
    subject: SUBJECTS[purpose],
    text: `Halo ${fullName},\n\n` +
      `Kode verifikasi Anda untuk ${ACTIONS[purpose]} akun PALM adalah: ${pin}\n\n` +
      `Kode berlaku selama 10 menit. Jangan bagikan kode ini kepada siapapun.\n\n` +
      `Jika Anda tidak meminta ini, abaikan email ini.`,
  };

  // Coba mulai dari akun giliran round-robin; kalau gagal (mis. limit harian
  // tercapai), failover ke akun berikutnya sampai salah satu berhasil.
  let lastErr;
  for (let attempt = 0; attempt < transporters.length; attempt++) {
    const idx = (roundRobinIndex + attempt) % transporters.length;
    try {
      await transporters[idx].sendMail({ ...mail, from: `"PALM" <${accounts[idx].user}>` });
      roundRobinIndex = (idx + 1) % transporters.length;
      return;
    } catch (err) {
      lastErr = err;
      console.error(`[emailService] Gagal kirim via ${accounts[idx].user}: ${err.message}`);
    }
  }
  throw lastErr;
}

module.exports = { sendOtpEmail };
