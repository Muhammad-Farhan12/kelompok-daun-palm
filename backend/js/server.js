require('dotenv').config({ path: require('path').join(__dirname, '../.env') });
const express = require('express');
const cors = require('cors');
const cron = require('node-cron');
const { checkSertifikatAlerts } = require('./sertifikatAlertJob');

const app = express();
app.use(cors());
app.use(express.json());

app.use('/api/auth',    require('./authController'));
app.use('/api/lahan',   require('./lahanController'));
app.use('/api/pekerja', require('./pekerjaController'));
app.use('/api/tarif',   require('./tarifController'));
app.use('/api/harvest', require('./harvestController'));
app.use('/api/price',   require('./priceController'));
app.use('/api/chatbot', require('./chatbotController'));
app.use('/api/lahan',   require('./sertifikatController'));
app.use('/api/admin',   require('./adminSertifikatController'));
app.use('/api/lahan',   require('./agronomyController'));
app.use('/api/admin',   require('./adminAgronomyController'));
app.use('/api/admin',   require('./adminKoperasiController'));
app.use('/api/pemilik', require('./pemilikKoperasiController'));
app.use('/api/admin',   require('./adminKemitraanController'));
app.use('/api/pemilik', require('./pemilikKemitraanController'));
app.use('/api/admin',   require('./adminDistribusiController'));
app.use('/api/admin',   require('./adminShuController'));
app.use('/api/pemilik', require('./pemilikShuController'));
app.use('/api/admin',   require('./adminSaprotanController'));
app.use('/api/pemilik', require('./pemilikSaprotanController'));

// Cron harian 00:00 WIB — generate alert sertifikat (HGU expired, belum STDB, nama tidak cocok, dll)
cron.schedule('0 0 * * *', () => {
  checkSertifikatAlerts().catch(err => console.error('[SertifikatAlertJob] Error:', err.message));
}, { timezone: 'Asia/Jakarta' });

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`PALM Backend running on port ${PORT}`));
