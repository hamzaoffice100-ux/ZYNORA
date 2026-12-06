import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local persistent memory for user-approved information.
class MemoryDatasource {
  static const String _storageKey = 'zynora_approved_memories';

  Future<List<Map<String, dynamic>>> getMemories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<String> saveMemory(String content) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw ArgumentError('Memory cannot be empty.');
    }

    final memories = await getMemories();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final now = DateTime.now().toIso8601String();

    memories.add({
      'id': id,
      'content': text,
      'createdAt': now,
      'updatedAt': now,
    });

    await _write(memories);
    return id;
  }

  Future<bool> updateMemory(String id, String content) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw ArgumentError('Memory cannot be empty.');
    }

    final memories = await getMemories();
    final index = memories.indexWhere((item) => item['id'] == id);

    if (index == -1) return false;

    memories[index]['content'] = text;
    memories[index]['updatedAt'] = DateTime.now().toIso8601String();

    await _write(memories);
    return true;
  }

  Future<bool> deleteMemory(String id) async {
    final memories = await getMemories();
    final originalLength = memories.length;

    memories.removeWhere((item) => item['id'] == id);

    if (memories.length == originalLength) return false;

    await _write(memories);
    return true;
  }

  Future<void> clearAllMemories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<void> _write(List<Map<String, dynamic>> memories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(memories));
  }
}
