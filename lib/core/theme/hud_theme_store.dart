import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HudThemeStore {
  HudThemeStore._();

  static const preferenceKey = 'zynora_hud_theme';

  static const names = <String>[
    'ARC REACTOR',
    'JARVIS CLASSIC',
    'CYBERPUNK',
    'HOLOGRAPHIC',
    'SCANNER',
    'TACTICAL',
    'GLASS CORE',
    'ORBITAL',
    'NEURAL WAVE',
    'STARK COMMAND',
  ];

  static final ValueNotifier<int> selected = ValueNotifier<int>(0);
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      selected.value = (prefs.getInt(preferenceKey) ?? 0).clamp(0, 9).toInt();
      _loaded = true;
    } catch (_) {
      selected.value = 0;
      _loaded = true;
    }
  }

  static Future<void> save(int index) async {
    final safeIndex = index.clamp(0, 9).toInt();
    selected.value = safeIndex;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(preferenceKey, safeIndex);
      _loaded = true;
    } catch (_) {
      // Keep the current selection in memory if storage is unavailable.
    }
  }
}
