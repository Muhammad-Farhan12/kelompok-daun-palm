// Android emulator: 10.0.2.2 → host localhost
// Physical device: ganti dengan IP komputer Anda
const String kBaseUrl = 'http://192.168.1.15:3000';

// Supabase config. Isi nilai-nya saat project Supabase sudah dibuat.
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: '',
);

const String kSupabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: '',
);
