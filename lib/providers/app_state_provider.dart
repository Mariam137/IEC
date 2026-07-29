import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/practice_session.dart';

/// Persisted user preferences: theme, language, accessibility toggles and
/// profile info. Backed by [SharedPreferences] so choices survive restarts.
class AppSettings {
  const AppSettings({
    this.onboardingCompleted = false,
    this.themeMode = ThemeMode.dark,
    this.language = PracticeLanguage.english,
    this.reducedMotion = false,
    this.soundCuesEnabled = true,
    this.hapticCuesEnabled = true,
    this.userName = 'Alex Morgan',
    this.practiceGoal = 'Stay composed under challenging follow-up questions',
    this.defaultPracticeType = PracticeType.jobInterview,
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
  });

  final bool onboardingCompleted;
  final ThemeMode themeMode;
  final PracticeLanguage language;
  final bool reducedMotion;
  final bool soundCuesEnabled;
  final bool hapticCuesEnabled;
  final String userName;
  final String practiceGoal;
  final PracticeType defaultPracticeType;
  final bool cameraEnabled;
  final bool microphoneEnabled;

  AppSettings copyWith({
    bool? onboardingCompleted,
    ThemeMode? themeMode,
    PracticeLanguage? language,
    bool? reducedMotion,
    bool? soundCuesEnabled,
    bool? hapticCuesEnabled,
    String? userName,
    String? practiceGoal,
    PracticeType? defaultPracticeType,
    bool? cameraEnabled,
    bool? microphoneEnabled,
  }) {
    return AppSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      soundCuesEnabled: soundCuesEnabled ?? this.soundCuesEnabled,
      hapticCuesEnabled: hapticCuesEnabled ?? this.hapticCuesEnabled,
      userName: userName ?? this.userName,
      practiceGoal: practiceGoal ?? this.practiceGoal,
      defaultPracticeType: defaultPracticeType ?? this.defaultPracticeType,
      cameraEnabled: cameraEnabled ?? this.cameraEnabled,
      microphoneEnabled: microphoneEnabled ?? this.microphoneEnabled,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  static const _kOnboarding = 'onboarding_completed';
  static const _kThemeMode = 'theme_mode';
  static const _kLanguage = 'language';
  static const _kReducedMotion = 'reduced_motion';
  static const _kSoundCues = 'sound_cues';
  static const _kHapticCues = 'haptic_cues';
  static const _kUserName = 'user_name';
  static const _kPracticeGoal = 'practice_goal';
  static const _kDefaultType = 'default_practice_type';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = AppSettings(
      onboardingCompleted: prefs.getBool(_kOnboarding) ?? false,
      themeMode:
          ThemeMode.values[prefs.getInt(_kThemeMode) ?? ThemeMode.dark.index],
      language: PracticeLanguage.values[prefs.getInt(_kLanguage) ?? 0],
      reducedMotion: prefs.getBool(_kReducedMotion) ?? false,
      soundCuesEnabled: prefs.getBool(_kSoundCues) ?? true,
      hapticCuesEnabled: prefs.getBool(_kHapticCues) ?? true,
      userName: prefs.getString(_kUserName) ?? 'Alex Morgan',
      practiceGoal:
          prefs.getString(_kPracticeGoal) ??
          'Stay composed under challenging follow-up questions',
      defaultPracticeType:
          PracticeType.values[prefs.getInt(_kDefaultType) ?? 0],
    );
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingCompleted: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboarding, true);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeMode, mode.index);
  }

  Future<void> setLanguage(PracticeLanguage language) async {
    state = state.copyWith(language: language);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLanguage, language.index);
  }

  Future<void> setReducedMotion(bool value) async {
    state = state.copyWith(reducedMotion: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kReducedMotion, value);
  }

  Future<void> setSoundCues(bool value) async {
    state = state.copyWith(soundCuesEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSoundCues, value);
  }

  Future<void> setHapticCues(bool value) async {
    state = state.copyWith(hapticCuesEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHapticCues, value);
  }

  Future<void> setUserName(String name) async {
    state = state.copyWith(userName: name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUserName, name);
  }

  Future<void> setPracticeGoal(String goal) async {
    state = state.copyWith(practiceGoal: goal);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPracticeGoal, goal);
  }

  Future<void> setDefaultPracticeType(PracticeType type) async {
    state = state.copyWith(defaultPracticeType: type);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kDefaultType, type.index);
  }

  void setCameraEnabled(bool value) {
    state = state.copyWith(cameraEnabled: value);
  }

  void setMicrophoneEnabled(bool value) {
    state = state.copyWith(microphoneEnabled: value);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>(
      (ref) => AppSettingsNotifier(),
    );
