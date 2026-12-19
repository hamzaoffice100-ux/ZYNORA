import 'package:shared_preferences/shared_preferences.dart';

class WelcomeGreetingStore {
  WelcomeGreetingStore._();

  static const enabledKey = 'zynora_welcome_voice_enabled';
  static const nameKey = 'zynora_welcome_name';
  static const selectedKey = 'zynora_welcome_template';
  static const templatesKey = 'zynora_welcome_templates';

  static const defaults = <String>[
    'Welcome, {name}.',
    '{name}, welcome back.',
    'Welcome to ZYNORA, {name}.',
    'Good to see you, {name}. ZYNORA is ready.',
    'At your command, {name}.',
  ];

  static Future<Map<String, dynamic>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'enabled': prefs.getBool(enabledKey) ?? true,
      'name': prefs.getString(nameKey) ?? '',
      'selected': (prefs.getInt(selectedKey) ?? 0).clamp(0, 4).toInt(),
      'templates': (prefs.getStringList(templatesKey) ?? defaults).take(5).toList(),
    };
  }

  static Future<void> save({
    required bool enabled,
    required String name,
    required int selected,
    required List<String> templates,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledKey, enabled);
    await prefs.setString(nameKey, name.trim());
    await prefs.setInt(selectedKey, selected.clamp(0, 4).toInt());
    await prefs.setStringList(templatesKey, templates.take(5).toList());
  }

  static String buildGreeting({
    required String name,
    required String template,
  }) {
    final cleanName = name.trim();
    final greeting = template.replaceAll('{name}', cleanName);
    return greeting
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^\s*,\s*'), '')
        .replaceAll(RegExp(r',\s*\.'), '.')
        .trim();
  }
}
