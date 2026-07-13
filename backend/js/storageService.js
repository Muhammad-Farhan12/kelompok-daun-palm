const supabase = require('../db/database');

const BUCKET = 'dokumen-sertifikat';

// Upload buffer dari multer memoryStorage ke Supabase Storage (bucket private).
// Path: lahan_<id>/<jenis_dokumen>_<timestamp>_<nama_file_asli>
async function uploadDokumen(lahanId, jenisDokumen, file) {
  const safeName = file.originalname.replace(/[^a-zA-Z0-9._-]/g, '_');
  const storagePath = `lahan_${lahanId}/${jenisDokumen}_${Date.now()}_${safeName}`;

  const { error } = await supabase.storage
    .from(BUCKET)
    .upload(storagePath, file.buffer, {
      contentType: file.mimetype,
      upsert: false,
    });
  if (error) throw error;

  return storagePath;
}

// URL sementara (1 jam) untuk preview/download dokumen privat.
async function getSignedUrl(storagePath, expiresInSeconds = 3600) {
  const { data, error } = await supabase.storage
    .from(BUCKET)
    .createSignedUrl(storagePath, expiresInSeconds);
  if (error) throw error;
  return data.signedUrl;
}

async function deleteDokumen(storagePath) {
  const { error } = await supabase.storage.from(BUCKET).remove([storagePath]);
  if (error) throw error;
}

module.exports = { BUCKET, uploadDokumen, getSignedUrl, deleteDokumen };
