import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum NoctAppMode { learning, sport }

class NoctModeController {
  NoctModeController._();

  static const String _storageKey = 'noct.active_mode.v1';
  static final ValueNotifier<NoctAppMode> mode =
      ValueNotifier<NoctAppMode>(NoctAppMode.learning);

  static Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    mode.value = preferences.getString(_storageKey) == 'sport'
        ? NoctAppMode.sport
        : NoctAppMode.learning;
  }

  static Future<void> setMode(NoctAppMode nextMode) async {
    mode.value = nextMode;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      nextMode == NoctAppMode.sport ? 'sport' : 'learning',
    );
  }
}
