import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'auth_service.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => message;
}

class ApiService {
  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static dynamic _handle(http.Response res) {
    final decoded = res.body.isEmpty ? null : json.decode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final message = (decoded is Map && decoded['error'] != null)
          ? decoded['error'] as String
          : 'Request gagal (${res.statusCode})';
      throw ApiException(message, res.statusCode);
    }
    return decoded;
  }

  static Future<dynamic> _get(String path) async {
    final res = await http.get(Uri.parse('$kBaseUrl$path'), headers: await _headers());
    return _handle(res);
  }

  static Future<dynamic> _post(String path, dynamic body) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl$path'),
      headers: await _headers(),
      body: json.encode(body),
    );
    return _handle(res);
  }

  static Future<dynamic> _patch(String path, dynamic body) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl$path'),
      headers: await _headers(),
      body: json.encode(body),
    );
    return _handle(res);
  }

  static Future<dynamic> _delete(String path) async {
    final res = await http.delete(Uri.parse('$kBaseUrl$path'), headers: await _headers());
    return _handle(res);
  }

  static Future<dynamic> _uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    required Map<String, String> fields,
  }) async {
    final token = await AuthService.getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$kBaseUrl$path'))
      ..headers.addAll({if (token != null) 'Authorization': 'Bearer $token'})
      ..fields.addAll(fields)
      ..files.add(await http.MultipartFile.fromPath(fieldName, filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return _handle(res);
  }

  static Future<Map<String, dynamic>> login(String username, String password) async =>
      await _post('/api/auth/login', {'username': username, 'password': password});

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String username,
    required String password,
    required String email,
  }) async =>
      await _post('/api/auth/register', {
        'full_name': fullName, 'username': username, 'password': password,
        'email': email,
      });

  static Future<Map<String, dynamic>> registerMandor({
    required String fullName,
    required String username,
    required String password,
    required String email,
  }) async =>
      await _post('/api/auth/register-mandor', {
        'full_name': fullName, 'username': username, 'password': password, 'email': email,
      });

  static Future<Map<String, dynamic>> getMe() async =>
      await _get('/api/auth/me') as Map<String, dynamic>;

  static Future<dynamic> setEmail(String email) =>
      _post('/api/auth/set-email', {'email': email});

  static Future<dynamic> verifyEmail(String pin) =>
      _post('/api/auth/verify-email', {'pin': pin});

  static Future<dynamic> resendVerifyEmail() =>
      _post('/api/auth/verify-email/resend', {});

  static Future<dynamic> requestChangePasswordPin(String currentPassword) =>
      _post('/api/auth/change-password/request-pin', {'current_password': currentPassword});

  static Future<dynamic> confirmChangePassword({
    required String pin,
    required String newPassword,
  }) =>
      _post('/api/auth/change-password/confirm', {'pin': pin, 'new_password': newPassword});

  static Future<dynamic> forgotPasswordRequest(String email) =>
      _post('/api/auth/forgot-password/request', {'email': email});

  static Future<dynamic> forgotPasswordReset({
    required String email,
    required String pin,
    required String newPassword,
  }) =>
      _post('/api/auth/forgot-password/reset', {
        'email': email, 'pin': pin, 'new_password': newPassword,
      });

  static Future<dynamic> assignMandor(int lahanId, String mandorUsername) =>
      _post('/api/lahan/$lahanId/assign-mandor', {'mandor_username': mandorUsername});

  static Future<List<dynamic>> getMandorInfo() async => await _get('/api/auth/mandor-info');

  static Future<List<dynamic>> getLahan() async => await _get('/api/lahan');

  static Future<dynamic> createLahan(Map<String, dynamic> data) => _post('/api/lahan', data);

  static Future<dynamic> updateLahan(int id, Map<String, dynamic> data) =>
      _patch('/api/lahan/$id', data);

  static Future<List<dynamic>> getPekerja(int lahanId) async =>
      await _get('/api/pekerja?lahan_id=$lahanId');

  static Future<dynamic> createPekerja(int lahanId, String fullName) =>
      _post('/api/pekerja', {'lahan_id': lahanId, 'full_name': fullName});

  static Future<List<dynamic>> getLahanMandors(int lahanId) async =>
      await _get('/api/lahan/$lahanId/mandors');

  static Future<dynamic> getTarifAktif(int lahanId) => _get('/api/tarif/aktif?lahan_id=$lahanId');

  static Future<dynamic> getPriceToday() => _get('/api/price/today');

  static Future<List<dynamic>> getPriceHistory() async => await _get('/api/price/history');

  static Future<Map<String, dynamic>> getPriceSummary(String period) async =>
      await _get('/api/price/history?period=$period') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> getHarvestSummary(String period) async =>
      await _get('/api/harvest/summary?period=$period') as Map<String, dynamic>;

  static Future<dynamic> setHargaTbs({required double hargaPerKg, required String berlakuDari}) =>
      _post('/api/price', {'harga_per_kg': hargaPerKg, 'berlaku_dari': berlakuDari});

  static Future<dynamic> setTarifBorongan({
    int? lahanId,
    required double tarifPekerjaPerHa,
    required double tarifMandorPerHa,
    required String berlakuDari,
  }) =>
      _post('/api/tarif', {
        'lahan_id': lahanId,
        'tarif_pekerja_per_ha': tarifPekerjaPerHa,
        'tarif_mandor_per_ha': tarifMandorPerHa,
        'berlaku_dari': berlakuDari,
      });

  static Future<dynamic> submitHarvest(Map<String, dynamic> data) =>
      _post('/api/harvest', data);

  static Future<dynamic> submitHistoricalHarvest(Map<String, dynamic> data) =>
      _post('/api/harvest/admin-input', data);

  static Future<dynamic> syncHarvest(List<Map<String, dynamic>> sessions) =>
      _post('/api/harvest/sync', sessions);

  static Future<List<dynamic>> getDashboard() async => await _get('/api/harvest/dashboard');

  static Future<String> sendChatMessage(String message) async {
    final res = await _post('/api/chatbot/message', {'message': message});
    return res['reply'] ?? '';
  }

  // ── Sertifikat: Dokumen ──────────────────────────────────────────────
  static Future<dynamic> uploadDokumenSertifikat({
    required int lahanId,
    required String filePath,
    required String jenisDokumen,
    String? catatan,
  }) =>
      _uploadFile(
        '/api/lahan/$lahanId/dokumen',
        filePath: filePath,
        fieldName: 'file',
        fields: {
          'jenis_dokumen': jenisDokumen,
          if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
        },
      );

  static Future<List<dynamic>> getDokumenSertifikat(int lahanId) async =>
      await _get('/api/lahan/$lahanId/dokumen');

  static Future<dynamic> deleteDokumenSertifikat(int lahanId, int dokumenId) =>
      _delete('/api/lahan/$lahanId/dokumen/$dokumenId');

  // ── Sertifikat: Riwayat Kepemilikan ──────────────────────────────────
  static Future<dynamic> createRiwayatKepemilikan(int lahanId, Map<String, dynamic> data) =>
      _post('/api/lahan/$lahanId/riwayat', data);

  static Future<List<dynamic>> getRiwayatKepemilikan(int lahanId) async =>
      await _get('/api/lahan/$lahanId/riwayat');

  // ── Sertifikat: Admin Verifikasi ──────────────────────────────────────
  static Future<List<dynamic>> getAdminLahanSertifikat({Map<String, String>? filter}) async {
    final query = (filter == null || filter.isEmpty)
        ? ''
        : '?${filter.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return await _get('/api/admin/lahan-sertifikat$query');
  }

  static Future<Map<String, dynamic>> getAdminLahanSertifikatDetail(int lahanId) async =>
      await _get('/api/admin/lahan-sertifikat/$lahanId') as Map<String, dynamic>;

  static Future<dynamic> verifikasiLahan(int lahanId, {required String status, String? catatan}) =>
      _post('/api/admin/lahan-sertifikat/$lahanId/verifikasi', {
        'status_verifikasi': status,
        if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
      });

  static Future<dynamic> validasiRiwayat(int riwayatId) =>
      _post('/api/admin/riwayat/$riwayatId/validasi', {});

  static Future<List<dynamic>> getAdminLahanAlert() async => await _get('/api/admin/lahan-alert');

  static Future<dynamic> tandaiAlertSelesai(int alertId) =>
      _patch('/api/admin/lahan-alert/$alertId/selesai', {});

  static Future<String> getEksporKreditBankCsv() async {
    final res = await http.get(Uri.parse('$kBaseUrl/api/admin/ekspor/kredit-bank'), headers: await _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) throw ApiException('Gagal mengambil data ekspor', res.statusCode);
    return res.body;
  }

  static Future<String> getEksporPsrCsv() async {
    final res = await http.get(Uri.parse('$kBaseUrl/api/admin/ekspor/psr'), headers: await _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) throw ApiException('Gagal mengambil data ekspor', res.statusCode);
    return res.body;
  }

  // ── Koperasi: Dashboard Admin ─────────────────────────────────────────
  static Future<Map<String, dynamic>> getKoperasiStats({
    String? periode,
    String? start,
    String? end,
    int? bulanTren,
  }) async {
    final params = <String, String>{
      if (periode != null) 'periode': periode,
      if (start != null) 'start': start,
      if (end != null) 'end': end,
      if (bulanTren != null) 'bulan_tren': '$bulanTren',
    };
    final query = params.isEmpty ? '' : '?${params.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return await _get('/api/admin/koperasi-stats$query') as Map<String, dynamic>;
  }

  static Future<dynamic> setKoperasiConfig({
    required double monthlyShuPool,
    required String berlakuBulan,
    String? catatan,
  }) =>
      _post('/api/admin/koperasi-config', {
        'monthly_shu_pool': monthlyShuPool,
        'berlaku_bulan': berlakuBulan,
        if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
      });

  static Future<Map<String, dynamic>> getAnggotaDetail(int pemilikId) async =>
      await _get('/api/admin/anggota-detail/$pemilikId') as Map<String, dynamic>;

  static Future<String> getKoperasiEksporCsv() async {
    final res = await http.get(Uri.parse('$kBaseUrl/api/admin/koperasi-ekspor'), headers: await _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) throw ApiException('Gagal mengambil laporan koperasi', res.statusCode);
    return res.body;
  }

  // ── Koperasi: Card Status (Pemilik) ───────────────────────────────────
  static Future<Map<String, dynamic>> getKoperasiSummary() async =>
      await _get('/api/pemilik/koperasi-summary') as Map<String, dynamic>;

  // ── Kemitraan: Admin (Fase 2.1) ────────────────────────────────────────
  static Future<List<dynamic>> getKemitraanList({String? status, String? search}) async {
    final params = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final query = params.isEmpty ? '' : '?${params.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return await _get('/api/admin/kemitraan$query');
  }

  static Future<Map<String, dynamic>> getKemitraanDetail(int pemilikId) async =>
      await _get('/api/admin/kemitraan/$pemilikId') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> setujuiKemitraan(int pemilikId) async =>
      await _post('/api/admin/kemitraan/$pemilikId/setujui', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> ubahStatusKemitraan(
    int pemilikId, {
    String? status,
    String? alasanKeluar,
    String? catatanAdmin,
    String? kelasAnggota,
  }) async =>
      await _patch('/api/admin/kemitraan/$pemilikId/status', {
        if (status != null) 'status': status,
        if (alasanKeluar != null) 'alasan_keluar': alasanKeluar,
        if (catatanAdmin != null) 'catatan_admin': catatanAdmin,
        if (kelasAnggota != null) 'kelas_anggota': kelasAnggota,
      }) as Map<String, dynamic>;

  // ── Kemitraan: Pemilik (Fase 2.1) ──────────────────────────────────────
  static Future<Map<String, dynamic>> getKeanggotaanSaya() async =>
      await _get('/api/pemilik/keanggotaan') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> setujuiKontrakKeanggotaan(int kontrakId) async =>
      await _post('/api/pemilik/keanggotaan/kontrak/$kontrakId/setujui', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> tolakKontrakKeanggotaan(int kontrakId) async =>
      await _post('/api/pemilik/keanggotaan/kontrak/$kontrakId/tolak', {}) as Map<String, dynamic>;

  // ── Distribusi & Penjualan ke PT (Fase 2.2) ────────────────────────────
  static Future<Map<String, dynamic>> getSesiBelumDitagih({required String start, required String end}) async =>
      await _get('/api/admin/distribusi/sesi-belum-ditagih?start=$start&end=$end') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> buatInvoice({
    required String periodeMulai,
    required String periodeSelesai,
    required double hargaPerKg,
    required List<int> sesiIds,
  }) async =>
      await _post('/api/admin/distribusi/invoice', {
        'periode_mulai': periodeMulai,
        'periode_selesai': periodeSelesai,
        'harga_per_kg': hargaPerKg,
        'sesi_ids': sesiIds,
      }) as Map<String, dynamic>;

  static Future<List<dynamic>> getInvoiceList({String? status}) async =>
      await _get('/api/admin/distribusi/invoice${status != null ? '?status=$status' : ''}');

  static Future<Map<String, dynamic>> getInvoiceDetail(int invoiceId) async =>
      await _get('/api/admin/distribusi/invoice/$invoiceId') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> generateInvoicePdf(int invoiceId) async =>
      await _post('/api/admin/distribusi/invoice/$invoiceId/pdf', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> tandaiInvoiceTerkirim(int invoiceId) async =>
      await _post('/api/admin/distribusi/invoice/$invoiceId/kirim', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> catatPembayaranPt(
    int invoiceId, {
    required double jumlahDibayar,
    required String tanggalBayar,
    String? metode,
    String? catatan,
  }) async =>
      await _post('/api/admin/distribusi/invoice/$invoiceId/pembayaran', {
        'jumlah_dibayar': jumlahDibayar,
        'tanggal_bayar': tanggalBayar,
        if (metode != null) 'metode': metode,
        if (catatan != null) 'catatan': catatan,
      }) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> batalkanInvoice(int invoiceId) async =>
      await _post('/api/admin/distribusi/invoice/$invoiceId/batalkan', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> getRekonsiliasi({int? tahun}) async =>
      await _get('/api/admin/distribusi/rekonsiliasi${tahun != null ? '?tahun=$tahun' : ''}') as Map<String, dynamic>;

  static Future<String> getDistribusiEksporCsv({String? start, String? end}) async {
    final params = <String, String>{
      if (start != null) 'start': start,
      if (end != null) 'end': end,
    };
    final query = params.isEmpty ? '' : '?${params.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    final res = await http.get(Uri.parse('$kBaseUrl/api/admin/distribusi/ekspor$query'), headers: await _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) throw ApiException('Gagal mengambil laporan invoice', res.statusCode);
    return res.body;
  }

  // ── Simpanan & SHU Final: Admin (Fase 2.3) ─────────────────────────────
  static Future<Map<String, dynamic>> catatSimpanan({
    required int pemilikId,
    required String jenis,
    required String tipeTransaksi,
    required double jumlah,
    required String tanggal,
    String? keterangan,
  }) async =>
      await _post('/api/admin/simpanan', {
        'pemilik_id': pemilikId,
        'jenis': jenis,
        'tipe_transaksi': tipeTransaksi,
        'jumlah': jumlah,
        'tanggal': tanggal,
        if (keterangan != null) 'keterangan': keterangan,
      }) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> getSimpananAnggota(int pemilikId) async =>
      await _get('/api/admin/simpanan/$pemilikId') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> hitungShu({required int tahunBuku, double? biayaOperasional}) async =>
      await _post('/api/admin/shu/hitung', {
        'tahun_buku': tahunBuku,
        if (biayaOperasional != null) 'biaya_operasional': biayaOperasional,
      }) as Map<String, dynamic>;

  static Future<List<dynamic>> getShuList({int? tahunBuku}) async =>
      await _get('/api/admin/shu${tahunBuku != null ? '?tahun_buku=$tahunBuku' : ''}');

  static Future<Map<String, dynamic>> koreksiShu(
    int id, {
    double? shuDariPanen,
    double? shuDariSimpanan,
    required String catatanKoreksi,
  }) async =>
      await _patch('/api/admin/shu/$id', {
        if (shuDariPanen != null) 'shu_dari_panen': shuDariPanen,
        if (shuDariSimpanan != null) 'shu_dari_simpanan': shuDariSimpanan,
        'catatan_koreksi': catatanKoreksi,
      }) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> sahkanShu(int tahunBuku) async =>
      await _post('/api/admin/shu/sahkan', {'tahun_buku': tahunBuku}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> tandaiShuDibayar(int id) async =>
      await _post('/api/admin/shu/$id/bayar', {}) as Map<String, dynamic>;

  static Future<String> getShuEksporCsv(int tahunBuku) async {
    final res = await http.get(Uri.parse('$kBaseUrl/api/admin/shu/ekspor?tahun_buku=$tahunBuku'), headers: await _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) throw ApiException('Gagal mengambil laporan SHU', res.statusCode);
    return res.body;
  }

  // ── Simpanan & SHU: Pemilik (Fase 2.3) ─────────────────────────────────
  static Future<Map<String, dynamic>> getSimpananSaya() async =>
      await _get('/api/pemilik/simpanan') as Map<String, dynamic>;

  static Future<List<dynamic>> getShuSaya() async => await _get('/api/pemilik/shu');

  // ── Saprotan & Pinjaman: Admin (Fase 2.4) ──────────────────────────────
  static Future<List<dynamic>> getSaprotanList() async => await _get('/api/admin/saprotan');

  static Future<Map<String, dynamic>> tambahItemSaprotan({
    required String namaItem,
    required String kategori,
    required String satuan,
    required double hargaPerSatuan,
    double? stokMinimumAlert,
  }) async =>
      await _post('/api/admin/saprotan', {
        'nama_item': namaItem,
        'kategori': kategori,
        'satuan': satuan,
        'harga_per_satuan': hargaPerSatuan,
        if (stokMinimumAlert != null) 'stok_minimum_alert': stokMinimumAlert,
      }) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> restockSaprotan(int itemId, {required double jumlah}) async =>
      await _post('/api/admin/saprotan/$itemId/restock', {'jumlah': jumlah}) as Map<String, dynamic>;

  static Future<List<dynamic>> getPinjamanList({String? status}) async =>
      await _get('/api/admin/pinjaman${status != null ? '?status=$status' : ''}');

  static Future<Map<String, dynamic>> getPinjamanDetailAdmin(int id) async =>
      await _get('/api/admin/pinjaman/$id') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> setujuiPinjaman(int id, {required int jumlahCicilan, String? catatanAdmin}) async =>
      await _post('/api/admin/pinjaman/$id/setujui', {
        'jumlah_cicilan': jumlahCicilan,
        if (catatanAdmin != null) 'catatan_admin': catatanAdmin,
      }) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> tolakPinjaman(int id, {String? catatanAdmin}) async =>
      await _post('/api/admin/pinjaman/$id/tolak', {
        if (catatanAdmin != null) 'catatan_admin': catatanAdmin,
      }) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> salurkanPinjaman(int id) async =>
      await _post('/api/admin/pinjaman/$id/salurkan', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> tandaiPinjamanMacet(int id) async =>
      await _post('/api/admin/pinjaman/$id/macet', {}) as Map<String, dynamic>;

  static Future<String> getPinjamanEksporCsv() async {
    final res = await http.get(Uri.parse('$kBaseUrl/api/admin/pinjaman/ekspor'), headers: await _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) throw ApiException('Gagal mengambil laporan pinjaman', res.statusCode);
    return res.body;
  }

  // ── Saprotan & Pinjaman: Pemilik (Fase 2.4) ────────────────────────────
  static Future<List<dynamic>> getSaprotanSaya() async => await _get('/api/pemilik/saprotan');

  static Future<Map<String, dynamic>> ajukanPinjaman({
    required String jenis,
    int? itemId,
    required double jumlahDiminta,
    String? tujuan,
  }) async =>
      await _post('/api/pemilik/pinjaman', {
        'jenis': jenis,
        if (itemId != null) 'item_id': itemId,
        'jumlah_diminta': jumlahDiminta,
        if (tujuan != null) 'tujuan': tujuan,
      }) as Map<String, dynamic>;

  static Future<List<dynamic>> getPinjamanSaya() async => await _get('/api/pemilik/pinjaman');

  static Future<Map<String, dynamic>> getPinjamanDetailSaya(int id) async =>
      await _get('/api/pemilik/pinjaman/$id') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> bayarCicilanMandiri(
    int pinjamanId, {
    required double jumlah,
    required String tanggal,
    String? keterangan,
  }) async =>
      await _post('/api/pemilik/pinjaman/$pinjamanId/bayar-mandiri', {
        'jumlah': jumlah,
        'tanggal': tanggal,
        if (keterangan != null) 'keterangan': keterangan,
      }) as Map<String, dynamic>;
}
