import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _tokenKey = 'jwt_token';
  static const _roleKey  = 'user_role';

  static Future<void> saveAuth(String token, String userRole) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_roleKey, userRole);
  }

  static Future<String?> getToken() async {
    return (await SharedPreferences.getInstance()).getString(_tokenKey);
  }

  static Future<String?> getRole() async {
    return (await SharedPreferences.getInstance()).getString(_roleKey);
  }

  static Future<bool> isLoggedIn() async => (await getToken()) != null;

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
  }
}
