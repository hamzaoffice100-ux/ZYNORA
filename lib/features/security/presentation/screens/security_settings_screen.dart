import 'package:flutter/material.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _enabled = false;
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadSetting();
  }

  Future<void> _loadSetting() async {
    final enabled =
        await Injector.securityPreferences.readBiometricEnabled();

    if (!mounted) return;

    setState(() {
      _loadFailed = enabled == null;
      if (enabled != null) _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_loading) return;

    setState(() => _loading = true);

    if (value) {
      final available =
          await Injector.biometricService.isBiometricAvailable();

      if (!mounted) return;

      if (!available) {
        setState(() => _loading = false);
        _showMessage(
          'No enrolled fingerprint or supported face biometric found.',
        );
        return;
      }

      final authenticated =
          await Injector.biometricService.authenticate();

      if (!mounted) return;

      if (!authenticated) {
        setState(() => _loading = false);
        _showMessage('Authentication failed. Protection was not enabled.');
        return;
      }
    }

    final saved =
        await Injector.securityPreferences.setBiometricEnabled(value);

    if (!mounted) return;

    setState(() {
      _enabled = saved ? value : _enabled;
      _loading = false;
    });

    _showMessage(
      saved
          ? value
              ? 'Biometric protection enabled.'
              : 'Biometric protection disabled.'
          : 'Could not save security settings.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SECURITY SETTINGS'),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.5,
            colors: [
              JarvisColors.neonBlue.withValues(alpha: 0.12),
              JarvisColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.shield_outlined,
                color: JarvisColors.neonCyan,
                size: 76,
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'ZYNORA SECURITY',
                  style: TextStyle(
                    color: JarvisColors.neonCyan,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Protect access to your Command Center with '
                'your device biometrics.',
                textAlign: TextAlign.center,
                style: TextStyle(color: JarvisColors.textSecondary),
              ),
              const SizedBox(height: 28),
              Card(
                color: JarvisColors.surface,
                child: SwitchListTile(
                  value: _enabled,
                  onChanged: _loading || _loadFailed ? null : _toggleBiometric,
                  activeThumbColor: JarvisColors.neonCyan,
                  title: const Text(
                    'Biometric Protection',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    _loading
                        ? 'Checking security status...'
                        : _loadFailed
                            ? 'Security status unavailable — changes are disabled.'
                            : _enabled
                            ? 'Authentication required to unlock.'
                            : 'OFF — Command Center opens without authentication.',
                    style: const TextStyle(
                      color: JarvisColors.textSecondary,
                    ),
                  ),
                  secondary: const Icon(
                    Icons.fingerprint,
                    color: JarvisColors.neonCyan,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'SECURITY INFORMATION',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '• Protection is OFF on a fresh installation.\n'
                '• Enabling requires successful biometric verification.\n'
                '• Only biometrics supported by Android are available.\n'
                '• PIN and password are not accepted as biometric proof.\n'
                '• Authentication cancellation keeps the setting unchanged.',
                style: TextStyle(
                  color: JarvisColors.textSecondary,
                  height: 1.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
