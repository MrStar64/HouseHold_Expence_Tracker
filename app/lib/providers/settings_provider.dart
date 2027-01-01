import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    required this.serverUrl,
    required this.themeMode,
    required this.pinHash,
    required this.lastSyncedAt,
  });

  final String serverUrl;
  final ThemeMode themeMode;
  final String? pinHash;
  final DateTime? lastSyncedAt;

  bool get hasPin => pinHash != null && pinHash!.isNotEmpty;

  AppSettings copyWith({
    String? serverUrl,
    ThemeMode? themeMode,
    String? pinHash,
    bool clearPin = false,
    DateTime? lastSyncedAt,
    bool clearLastSynced = false,
  }) {
    return AppSettings(
      serverUrl: serverUrl ?? this.serverUrl,
      themeMode: themeMode ?? this.themeMode,
      pinHash: clearPin ? null : (pinHash ?? this.pinHash),
      lastSyncedAt:
          clearLastSynced ? null : (lastSyncedAt ?? this.lastSyncedAt),
    );
  }
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _kServerUrl = 'server_url';
  static const _kThemeMode = 'theme_mode';
  static const _kPinHash = 'pin_hash';
  static const _kLastSyncedAt = 'last_synced_at';
  static const _pinSalt = 'household_expense_tracker_v1';

  @override
  AppSettings build() {
    _load();
    return const AppSettings(
      serverUrl: 'http://192.168.1.100:8000',
      themeMode: ThemeMode.system,
      pinHash: null,
      lastSyncedAt: null,
    );
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_kServerUrl) ?? 'http://192.168.1.100:8000';
    final themeIndex = prefs.getInt(_kThemeMode) ?? ThemeMode.system.index;
    final pinHash = prefs.getString(_kPinHash);
    final lastSyncedStr = prefs.getString(_kLastSyncedAt);
    state = AppSettings(
      serverUrl: url,
      themeMode: ThemeMode.values[
          themeIndex.clamp(0, ThemeMode.values.length - 1)],
      pinHash: pinHash,
      lastSyncedAt:
          lastSyncedStr != null ? DateTime.tryParse(lastSyncedStr) : null,
    );
  }

  Future<void> setServerUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    state = state.copyWith(serverUrl: normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrl, normalized);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeMode, mode.index);
  }

  static String hashPin(String pin) {
    final bytes = utf8.encode('$_pinSalt:$pin');
    return sha256.convert(bytes).toString();
  }

  Future<void> setPin(String pin) async {
    final hash = hashPin(pin);
    state = state.copyWith(pinHash: hash);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPinHash, hash);
  }

  Future<void> clearPin() async {
    state = state.copyWith(clearPin: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPinHash);
  }

  bool verifyPin(String pin) {
    if (!state.hasPin) return true;
    return state.pinHash == hashPin(pin);
  }

  Future<void> setLastSyncedAt(DateTime dt) async {
    final utc = dt.toUtc();
    state = state.copyWith(lastSyncedAt: utc);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSyncedAt, utc.toIso8601String());
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
