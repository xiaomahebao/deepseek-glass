import 'package:flutter/material.dart' show ThemeMode;

import '../api/deepseek_client.dart';

enum AppThemeMode { system, light, dark }

/// 应用设置。
///
/// [apiKey] 不会跟着这个对象序列化，它由安全存储单独读写
/// （Android Keystore / iOS Keychain），见 `lib/data/settings_store.dart`。
class AppSettings {
  const AppSettings({
    this.baseUrl = kDefaultBaseUrl,
    this.model = 'deepseek-chat',
    this.deepThink = false,
    this.temperature = 1.0,
    this.contextMessages = 20,
    this.systemPrompt = '',
    this.themeMode = AppThemeMode.system,
    this.wallpaperIndex = 0,
    this.fontScale = 1.0,
    this.streaming = true,
    this.showUsage = true,
    this.revealReasoningByDefault = false,
    this.skipOnboarding = false,
  });

  final String baseUrl;
  final String model;
  final bool deepThink;
  final double temperature;
  final int contextMessages;
  final String systemPrompt;
  final AppThemeMode themeMode;
  final int wallpaperIndex;
  final double fontScale;
  final bool streaming;
  final bool showUsage;
  final bool revealReasoningByDefault;

  /// 用户选择「先看看界面」，没填 Key 也进主界面。
  final bool skipOnboarding;

  /// 实际请求用的模型：开了深度思考就走 reasoner。
  String get effectiveModel => deepThink ? 'deepseek-reasoner' : model;

  AppSettings copyWith({
    String? baseUrl,
    String? model,
    bool? deepThink,
    double? temperature,
    int? contextMessages,
    String? systemPrompt,
    AppThemeMode? themeMode,
    int? wallpaperIndex,
    double? fontScale,
    bool? streaming,
    bool? showUsage,
    bool? revealReasoningByDefault,
    bool? skipOnboarding,
  }) =>
      AppSettings(
        baseUrl: baseUrl ?? this.baseUrl,
        model: model ?? this.model,
        deepThink: deepThink ?? this.deepThink,
        temperature: temperature ?? this.temperature,
        contextMessages: contextMessages ?? this.contextMessages,
        systemPrompt: systemPrompt ?? this.systemPrompt,
        themeMode: themeMode ?? this.themeMode,
        wallpaperIndex: wallpaperIndex ?? this.wallpaperIndex,
        fontScale: fontScale ?? this.fontScale,
        streaming: streaming ?? this.streaming,
        showUsage: showUsage ?? this.showUsage,
        revealReasoningByDefault:
            revealReasoningByDefault ?? this.revealReasoningByDefault,
        skipOnboarding: skipOnboarding ?? this.skipOnboarding,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'baseUrl': baseUrl,
        'model': model,
        'deepThink': deepThink,
        'temperature': temperature,
        'contextMessages': contextMessages,
        'systemPrompt': systemPrompt,
        'themeMode': themeMode.name,
        'wallpaperIndex': wallpaperIndex,
        'fontScale': fontScale,
        'streaming': streaming,
        'showUsage': showUsage,
        'revealReasoningByDefault': revealReasoningByDefault,
        'skipOnboarding': skipOnboarding,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final AppSettings defaults = const AppSettings();
    return AppSettings(
      baseUrl: (json['baseUrl'] as String?) ?? defaults.baseUrl,
      model: (json['model'] as String?) ?? defaults.model,
      deepThink: (json['deepThink'] as bool?) ?? defaults.deepThink,
      temperature: (json['temperature'] as num?)?.toDouble() ??
          defaults.temperature,
      contextMessages:
          (json['contextMessages'] as int?) ?? defaults.contextMessages,
      systemPrompt: (json['systemPrompt'] as String?) ?? defaults.systemPrompt,
      themeMode: AppThemeMode.values.firstWhere(
        (AppThemeMode m) => m.name == json['themeMode'],
        orElse: () => defaults.themeMode,
      ),
      wallpaperIndex: (json['wallpaperIndex'] as int?) ?? defaults.wallpaperIndex,
      fontScale: (json['fontScale'] as num?)?.toDouble() ?? defaults.fontScale,
      streaming: (json['streaming'] as bool?) ?? defaults.streaming,
      showUsage: (json['showUsage'] as bool?) ?? defaults.showUsage,
      revealReasoningByDefault: (json['revealReasoningByDefault'] as bool?) ??
          defaults.revealReasoningByDefault,
      skipOnboarding: (json['skipOnboarding'] as bool?) ?? defaults.skipOnboarding,
    );
  }

  ThemeMode get materialThemeMode => switch (themeMode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      };
}
