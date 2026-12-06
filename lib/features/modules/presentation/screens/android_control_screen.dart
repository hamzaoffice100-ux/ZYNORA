import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/theme/app_theme.dart';

class AndroidControlScreen extends StatefulWidget {
  const AndroidControlScreen({super.key});

  @override
  State<AndroidControlScreen> createState() =>
      _AndroidControlScreenState();
}

class _AndroidControlScreenState
    extends State<AndroidControlScreen> {
  bool _checkingPermissions = false;
  Map<Permission, PermissionStatus> _permissions = {};

  Map<String, dynamic> _deviceInfo = {};
  Map<String, dynamic> _batteryInfo = {};
  bool _loadingDeviceInfo = false;

  Future<void> _loadDeviceInfo() async {
    if (!mounted) return;
    setState(() => _loadingDeviceInfo = true);

    try {
      final device = await _deviceChannel.invokeMapMethod<String, dynamic>(
        'getDeviceInfo',
      );
      final battery = await _deviceChannel.invokeMapMethod<String, dynamic>(
        'getBatteryStatus',
      );

      if (!mounted) return;

      setState(() {
        _deviceInfo = device ?? {};
        _batteryInfo = battery ?? {};
        _loadingDeviceInfo = false;
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() => _loadingDeviceInfo = false);
      _showInfo('Device Status', 'Could not load device information.');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _loadingDeviceInfo = false);
      _showInfo('Device Status', 'Native service unavailable.');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPermissions();
    _loadDeviceInfo();
  }

  Future<void> _loadPermissions() async {
    setState(() => _checkingPermissions = true);

    try {
      final cameraStatus = await Permission.camera.status;
      final microphoneStatus = await Permission.microphone.status;

      if (!mounted) return;

      setState(() {
        _permissions = {
          Permission.camera: cameraStatus,
          Permission.microphone: microphoneStatus,
        };
        _checkingPermissions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _checkingPermissions = false);
      _showInfo('Permission Check', 'Could not check permissions.');
    }
  }

  Future<void> _requestPermissions() async {
    setState(() => _checkingPermissions = true);

    try {
      await [
        Permission.camera,
        Permission.microphone,
      ].request();

      await _loadPermissions();
    } catch (e) {
      if (!mounted) return;
      setState(() => _checkingPermissions = false);
      _showInfo('Permission Request', 'Could not request permissions.');
    }
  }

  static const MethodChannel _deviceChannel =
      MethodChannel('sfc_jarvis/device');

  Future<void> _openNativeSettings(String method) async {
    try {
      await _deviceChannel.invokeMethod<bool>(method);
    } on PlatformException {
      _showInfo('Settings', 'Could not open Android Settings.');
    } on MissingPluginException {
      _showInfo('Settings', 'Native settings service unavailable.');
    }
  }

  void _showInfo(String title, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $message'),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 22,
        bottom: 12,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: JarvisColors.neonCyan,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _controlCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: JarvisColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: JarvisColors.neonCyan.withValues(alpha: 0.25),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 7,
        ),
        leading: Icon(
          icon,
          color: JarvisColors.neonCyan,
          size: 27,
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: JarvisColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: JarvisColors.textSecondary,
            fontSize: 12,
          ),
        ),
        trailing: const Icon(
          Icons.open_in_new_rounded,
          color: JarvisColors.neonBlue,
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _deviceStatusCard() {
    final percentage = _batteryInfo['percentage'] ?? -1;

    return Card(
      color: JarvisColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: JarvisColors.neonCyan.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'DEVICE INFORMATION',
              style: TextStyle(
                color: JarvisColors.neonCyan,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_loadingDeviceInfo)
              const Center(child: CircularProgressIndicator())
            else ...[
              _statusRow('Manufacturer', _deviceInfo['manufacturer']),
              _statusRow('Model', _deviceInfo['model']),
              _statusRow('Android Version', _deviceInfo['androidVersion']),
              _statusRow('SDK Version', _deviceInfo['sdkInt']),
              const Divider(color: JarvisColors.surface, height: 24),
              const Text(
                'BATTERY STATUS',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              _statusRow(
                'Battery Level',
                percentage >= 0 ? '$percentage%' : 'Unavailable',
              ),
              _statusRow(
                'Charging',
                _batteryInfo['chargingStatus'] ?? 'Unavailable',
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _loadingDeviceInfo ? null : _loadDeviceInfo,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh Status'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(
            color: JarvisColors.textSecondary,
          )),
          Flexible(
            child: Text(
              value?.toString() ?? 'Unavailable',
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: JarvisColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _permissionCard(
    Permission permission,
    String title,
  ) {
    final status = _permissions[permission];

    final granted = status?.isGranted ?? false;

    final permanentlyDenied = status?.isPermanentlyDenied ?? false;

    return ListTile(
      leading: Icon(
        granted
            ? Icons.check_circle_rounded
            : Icons.lock_outline_rounded,
        color: granted
            ? JarvisColors.success
            : JarvisColors.textSecondary,
      ),
      title: Text(title),
      subtitle: Text(
        _checkingPermissions
            ? 'Checking...'
            : granted
                ? 'Permission granted'
                : permanentlyDenied
                    ? 'Permission blocked. Open Settings to allow it.'
                    : 'Permission not granted',
      ),
      trailing: permanentlyDenied
          ? TextButton(
              onPressed: openAppSettings,
              child: const Text('Settings'),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ANDROID CONTROL'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.5,
            colors: [
              JarvisColors.surface,
              JarvisColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: JarvisColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: JarvisColors.neonCyan,
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.phone_android_rounded,
                      color: JarvisColors.neonCyan,
                      size: 55,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'ZYNORA DEVICE CENTER',
                      style: TextStyle(
                        color: JarvisColors.neonCyan,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Android device tools and system shortcuts',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: JarvisColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.circle,
                          color: JarvisColors.success,
                          size: 9,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'CONTROL CENTER READY',
                          style: TextStyle(
                            color: JarvisColors.success,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              _sectionTitle('CONNECTIVITY'),

              _controlCard(
                icon: Icons.wifi_rounded,
                title: 'Wi-Fi Settings',
                subtitle: 'Manage wireless connections',
                onTap: () => _openNativeSettings('openWifiSettings'),
              ),

              _controlCard(
                icon: Icons.bluetooth_rounded,
                title: 'Bluetooth Settings',
                subtitle: 'Manage paired devices',
                onTap: () => _openNativeSettings('openBluetoothSettings'),
              ),

              _sectionTitle('DEVICE SETTINGS'),

              _controlCard(
                icon: Icons.volume_up_rounded,
                title: 'Sound Settings',
                subtitle: 'Volume and audio preferences',
                onTap: () => _openNativeSettings('openSoundSettings'),
              ),

              _controlCard(
                icon: Icons.display_settings_rounded,
                title: 'Display Settings',
                subtitle: 'Brightness and display preferences',
                onTap: () => _openNativeSettings('openDisplaySettings'),
              ),

              _controlCard(
                icon: Icons.apps_rounded,
                title: 'Application Settings',
                subtitle: 'Manage installed applications',
                onTap: () => _openNativeSettings('openAppSettings'),
              ),

              _sectionTitle('DEVICE STATUS'),

              _deviceStatusCard(),

              _sectionTitle('PERMISSION STATUS'),

              Card(
                color: JarvisColors.card,
                child: Column(
                  children: [
                    _permissionCard(
                      Permission.camera,
                      'Camera',
                    ),
                    const Divider(color: JarvisColors.surface),
                    _permissionCard(
                      Permission.microphone,
                      'Microphone',
                    ),
                    TextButton.icon(
                      onPressed: _checkingPermissions
                          ? null
                          : _requestPermissions,
                      icon: const Icon(
                        Icons.lock_open_rounded,
                      ),
                      label: Text(
                        _checkingPermissions
                            ? 'Please wait...'
                            : 'Request Permissions',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'ZYNORA • ANDROID CONTROL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: JarvisColors.textSecondary,
                  fontSize: 10,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
