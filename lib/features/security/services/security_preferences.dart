import 'package:shared_preferences/shared_preferences.dart';

class SecurityPreferences {
  static const String _biometricKey = 'zynora_biometric_enabled';

  Future<bool?> readBiometricEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_biometricKey) ?? false;
    } catch (_) {
      return null;
    }
  }

  Future<bool> isBiometricEnabled() async {
    return await readBiometricEnabled() ?? false;
  }

  Future<bool> setBiometricEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setBool(_biometricKey, enabled);
    } catch (_) {
      return false;
    }
  }
}
