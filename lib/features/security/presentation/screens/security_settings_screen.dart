import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/welcome_greeting_store.dart';
import '../../../../core/theme/hud_theme_store.dart';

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
  List<BiometricType> _availableBiometrics = [];

  bool _welcomeEnabled = true;
  bool _welcomeLoaded = false;
  int _selectedGreeting = 0;
  final TextEditingController _welcomeNameController = TextEditingController();
  final List<TextEditingController> _greetingControllers = [];

  @override
  void initState() {
    super.initState();
    _loadSetting();
    _loadWelcomeSettings();
  }

  @override
  void dispose() {
    _welcomeNameController.dispose();
    for (final controller in _greetingControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadWelcomeSettings() async {
    try {
      final settings = await WelcomeGreetingStore.load();
      if (!mounted) return;

      _welcomeEnabled = settings['enabled'] as bool;
      _selectedGreeting = settings['selected'] as int;
      _welcomeNameController.text = settings['name'] as String;

      final templates = settings['templates'] as List<String>;
      for (final template in templates.take(5)) {
        _greetingControllers.add(TextEditingController(text: template));
      }
      while (_greetingControllers.length < 5) {
        _greetingControllers.add(
          TextEditingController(
            text: WelcomeGreetingStore.defaults[_greetingControllers.length],
          ),
        );
      }
      _welcomeLoaded = true;
      setState(() {});
    } catch (error) {
      debugPrint('Welcome settings load failed: $error');
      if (!mounted) return;

      _welcomeEnabled = true;
      _selectedGreeting = 0;
      _welcomeNameController.clear();

      for (final controller in _greetingControllers) {
        controller.dispose();
      }
      _greetingControllers
        ..clear()
        ..addAll(
          WelcomeGreetingStore.defaults.map(
            (template) => TextEditingController(text: template),
          ),
        );

      setState(() => _welcomeLoaded = true);
      _showMessage('Could not load saved greetings. Default greetings are available.');
    }
  }

  Future<void> _loadSetting() async {
    final enabled =
        await Injector.securityPreferences.readBiometricEnabled();
    final biometrics =
        await Injector.biometricService.getAvailableBiometrics();

    if (!mounted) return;

    setState(() {
      _availableBiometrics = biometrics;
      _loadFailed = enabled == null;
      if (enabled != null) _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_loading) return;

    setState(() => _loading = true);

    if (value) {
      final biometrics =
          await Injector.biometricService.getAvailableBiometrics();

      if (!mounted) return;

      setState(() => _availableBiometrics = biometrics);

      final available = biometrics.any(
        (type) =>
            type == BiometricType.face ||
            type == BiometricType.fingerprint ||
            type == BiometricType.strong ||
            type == BiometricType.weak,
      );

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

  Widget _biometricStatusRow(
    IconData icon,
    String label,
    bool available,
  ) {
    return Row(
      children: [
        Icon(icon, color: JarvisColors.neonCyan, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: JarvisColors.textPrimary),
          ),
        ),
        Text(
          available ? 'ENROLLED' : 'NOT REPORTED',
          style: TextStyle(
            color: available ? JarvisColors.success : JarvisColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Future<void> _saveWelcomeSettings() async {
    try {
      await WelcomeGreetingStore.save(
        enabled: _welcomeEnabled,
        name: _welcomeNameController.text,
        selected: _selectedGreeting,
        templates: _greetingControllers.map((c) => c.text).toList(),
      );
      if (mounted) _showMessage('Welcome settings saved.');
    } catch (_) {
      if (mounted) _showMessage('Could not save welcome settings.');
    }
  }

  Future<void> _previewGreeting() async {
    if (!_welcomeLoaded || _greetingControllers.isEmpty) return;

    final index = _selectedGreeting.clamp(
      0,
      _greetingControllers.length - 1,
    ).toInt();
    final greeting = WelcomeGreetingStore.buildGreeting(
      name: _welcomeNameController.text,
      template: _greetingControllers[index].text,
    );

    if (greeting.isEmpty) {
      _showMessage('Enter a greeting before previewing your voice.');
      return;
    }

    await Injector.ttsService.speak(greeting);
    if (mounted && Injector.ttsService.lastError != null) {
      _showMessage(Injector.ttsService.lastError!);
    }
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
              const SizedBox(height: 10),
              Card(
                color: JarvisColors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ANDROID BIOMETRIC STATUS',
                        style: TextStyle(
                          color: JarvisColors.neonCyan,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _biometricStatusRow(
                        Icons.face_rounded,
                        'Face authentication',
                        _availableBiometrics.contains(BiometricType.face),
                      ),
                      const SizedBox(height: 12),
                      _biometricStatusRow(
                        Icons.fingerprint_rounded,
                        'Fingerprint',
                        _availableBiometrics.contains(BiometricType.fingerprint),
                      ),
                      if (_availableBiometrics.isNotEmpty &&
                          !_availableBiometrics.contains(BiometricType.face) &&
                          !_availableBiometrics.contains(BiometricType.fingerprint))
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Android reports biometric capability, but does not identify the enrolled modality.',
                            style: TextStyle(
                              color: JarvisColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      const Text(
                        'Status reflects enrolled biometrics reported by Android.',
                        style: TextStyle(
                          color: JarvisColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text('HUD APPEARANCE', style: TextStyle(
                color: JarvisColors.neonCyan,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              )),
              const SizedBox(height: 8),
              const Text(
                'Choose the reactor design used across ZYNORA.',
                style: TextStyle(color: JarvisColors.textSecondary),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: HudThemeStore.selected,
                builder: (context, selected, _) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(HudThemeStore.names.length, (index) {
                    return ChoiceChip(
                      label: Text(HudThemeStore.names[index]),
                      selected: selected == index,
                      onSelected: (_) => HudThemeStore.save(index),
                      selectedColor: JarvisColors.neonCyan.withValues(alpha: 0.2),
                      side: BorderSide(
                        color: selected == index
                            ? JarvisColors.neonCyan
                            : JarvisColors.neonBlue.withValues(alpha: 0.3),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'WELCOME EXPERIENCE',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Personalize the spoken greeting when ZYNORA Command Center opens.',
                style: TextStyle(color: JarvisColors.textSecondary),
              ),
              const SizedBox(height: 12),
              if (!_welcomeLoaded)
                const Center(child: CircularProgressIndicator())
              else ...[
                Card(
                  color: JarvisColors.surface,
                  child: SwitchListTile(
                    value: _welcomeEnabled,
                    activeThumbColor: JarvisColors.neonCyan,
                    title: const Text('Welcome Voice'),
                    subtitle: const Text('Play a spoken greeting when the Command Center opens.'),
                    onChanged: (value) => setState(() => _welcomeEnabled = value),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _welcomeNameController,
                  decoration: const InputDecoration(
                    labelText: 'Your name',
                    hintText: 'Example: Hamza',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'CHOOSE AND EDIT YOUR GREETING',
                  style: TextStyle(
                    color: JarvisColors.neonCyan,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                for (int i = 0; i < 5; i++)
                  Card(
                    color: JarvisColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          RadioListTile<int>(
                            value: i,
                            groupValue: _selectedGreeting,
                            activeColor: JarvisColors.neonCyan,
                            title: Text('Greeting ${i + 1}'),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedGreeting = value);
                              }
                            },
                          ),
                          TextField(
                            controller: _greetingControllers[i],
                            maxLines: 2,
                            decoration: const InputDecoration(
                              hintText: 'Use {name} for your name',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _previewGreeting,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('PREVIEW VOICE'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saveWelcomeSettings,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('SAVE'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 22),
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
