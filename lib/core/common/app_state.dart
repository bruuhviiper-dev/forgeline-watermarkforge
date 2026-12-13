import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  static const _keyOnboarding    = 'onboarding_done';
  static const _keyTheme         = 'theme_mode';
  static const _keyWatermarkCount = 'watermark_count_today';
  static const _keyWatermarkDate  = 'watermark_date';
  static const _keyIsPro         = 'is_pro';

  bool      _onboardingDone    = false;
  ThemeMode _themeMode         = ThemeMode.system;
  bool      _isPro             = false;
  int       _watermarksToday   = 0;

  static const int freePerDay = 5;

  bool      get onboardingDone  => _onboardingDone;
  ThemeMode get themeMode       => _themeMode;
  bool      get isPro           => _isPro;
  int       get watermarksToday => _watermarksToday;
  bool      get canWatermark    => _isPro || _watermarksToday < freePerDay;
  int       get watermarksLeft  => _isPro ? 999 : (freePerDay - _watermarksToday).clamp(0, freePerDay);

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    _onboardingDone  = p.getBool(_keyOnboarding) ?? false;
    _isPro           = p.getBool(_keyIsPro) ?? false;
    _themeMode       = ThemeMode.values[p.getInt(_keyTheme) ?? 0];
    _resetDailyCountIfNeeded(p);
    notifyListeners();
  }

  void _resetDailyCountIfNeeded(SharedPreferences p) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final saved = p.getString(_keyWatermarkDate) ?? '';
    if (saved != today) {
      _watermarksToday = 0;
      p.setString(_keyWatermarkDate, today);
      p.setInt(_keyWatermarkCount, 0);
    } else {
      _watermarksToday = p.getInt(_keyWatermarkCount) ?? 0;
    }
  }

  Future<void> recordWatermark() async {
    _watermarksToday++;
    final p = await SharedPreferences.getInstance();
    p.setInt(_keyWatermarkCount, _watermarksToday);
    notifyListeners();
  }

  Future<void> setOnboardingDone() async {
    _onboardingDone = true;
    final p = await SharedPreferences.getInstance();
    p.setBool(_keyOnboarding, true);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final p = await SharedPreferences.getInstance();
    p.setInt(_keyTheme, mode.index);
    notifyListeners();
  }

  Future<void> grantPro({bool value = true}) async {
    _isPro = value;
    final p = await SharedPreferences.getInstance();
    p.setBool(_keyIsPro, value);
    notifyListeners();
  }
}
