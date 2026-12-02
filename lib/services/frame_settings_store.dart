import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/frame_settings.dart';

class FrameSettingsStore {
  static const _key = 'koiflame.frame_settings';

  Future<FrameSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return FrameSettings.fresh();
    try {
      return FrameSettings.decode(raw);
    } catch (_) {
      return FrameSettings.fresh();
    }
  }

  Future<void> save(FrameSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}
