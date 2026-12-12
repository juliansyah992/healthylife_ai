import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static Future<bool> registerUser(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('registered_email', email);
    await prefs.setString('registered_password', password);
    await prefs.setBool('is_logged_in', true);
    return true;
  }

  static Future<bool> loginUser(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('registered_email');
    final savedPassword = prefs.getString('registered_password');

    if (savedEmail == null || savedEmail.isEmpty) {
      if (email.isNotEmpty) {
        await prefs.setString('registered_email', email);
        await prefs.setString('registered_password', password);
      }
      await prefs.setBool('is_logged_in', true);
      return true;
    }

    if (email.toLowerCase() == savedEmail.toLowerCase() &&
        password == savedPassword) {
      await prefs.setBool('is_logged_in', true);
      return true;
    }
    return false;
  }

  static Future<bool> resetPassword(String email, String newPassword) async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('registered_email');
    if (savedEmail != null &&
        savedEmail.isNotEmpty &&
        savedEmail.toLowerCase() != email.toLowerCase()) {
      return false;
    }
    await prefs.setString('registered_email', email);
    await prefs.setString('registered_password', newPassword);
    return true;
  }

  static Future<bool> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
  }
}
