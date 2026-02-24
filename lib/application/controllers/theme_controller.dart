import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends StateNotifier<ThemeMode> {
  ThemeController(this._prefs)
      : super(
          _prefs.getBool(_key) ?? false ? ThemeMode.dark : ThemeMode.light,
        );

  final SharedPreferences _prefs;
  static const String _key = 'theme_is_dark';

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await _prefs.setBool(_key, mode == ThemeMode.dark);
  }

  Future<void> toggleDarkMode(bool enabled) =>
      setThemeMode(enabled ? ThemeMode.dark : ThemeMode.light);
}
