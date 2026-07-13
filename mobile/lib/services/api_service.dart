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
}
