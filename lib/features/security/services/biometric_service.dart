import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      if (!await _auth.isDeviceSupported()) return [];
      if (!await _auth.canCheckBiometrics) return [];
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  Future<bool> isBiometricAvailable() async {
    final available = await getAvailableBiometrics();
    return available.any(
      (type) =>
          type == BiometricType.fingerprint ||
          type == BiometricType.face ||
          type == BiometricType.strong ||
          type == BiometricType.weak,
    );
  }

  Future<bool> authenticate() async {
    try {
      if (!await isBiometricAvailable()) return false;

      return await _auth.authenticate(
        localizedReason: 'Authenticate to unlock ZYNORA Command Center',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelAuthentication() async {
    try {
      await _auth.stopAuthentication();
    } catch (_) {
      // No active authentication session.
    }
  }
}
