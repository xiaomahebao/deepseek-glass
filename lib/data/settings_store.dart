import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_settings.dart';

/// 设置的读写。
///
/// 分工很明确：
/// - **API Key** 只写系统密钥库（Android Keystore / iOS Keychain），
///   不落 SharedPreferences，不进日志；
/// - 其余普通设置走 SharedPreferences。
class SettingsStore {
  SettingsStore({
    FlutterSecureStorage? secure,
    SharedPreferences? prefs,
  })  : _secure = secure ??
            const FlutterSecureStorage(aOptions: AndroidOptions()),
        _prefs = prefs;

  static const String _settingsKey = 'app_settings_v1';
  static const String _apiKeyKey = 'deepseek_api_key';

  final FlutterSecureStorage _secure;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<AppSettings> load() async {
    final SharedPreferences p = await _p;
    final String? raw = p.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
    } catch (_) {
      // 配置损坏就回落到默认值，不让用户卡在打不开的界面
    }
    return const AppSettings();
  }

  Future<void> save(AppSettings settings) async {
    final SharedPreferences p = await _p;
    await p.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<String?> readApiKey() async {
    try {
      final String? key = await _secure.read(key: _apiKeyKey);
      return (key == null || key.trim().isEmpty) ? null : key.trim();
    } catch (_) {
      return null;
    }
  }

  Future<void> writeApiKey(String key) =>
      _secure.write(key: _apiKeyKey, value: key.trim());

  Future<void> deleteApiKey() => _secure.delete(key: _apiKeyKey);

  Future<void> clearAll() async {
    final SharedPreferences p = await _p;
    await p.remove(_settingsKey);
    await _secure.delete(key: _apiKeyKey);
  }
}
