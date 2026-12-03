import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/deepseek_theme.dart';
import 'core/theme.dart';
import 'screens/chat_screen.dart';
import 'screens/onboarding_screen.dart';
import 'state/app_controller_impl.dart';

/// 应用根组件。
class DeepSeekGlassApp extends StatefulWidget {
  const DeepSeekGlassApp({super.key});

  @override
  State<DeepSeekGlassApp> createState() => _DeepSeekGlassAppState();
}

class _DeepSeekGlassAppState extends State<DeepSeekGlassApp> {
  late final AppControllerImpl _controller;
  final ValueNotifier<ThemeMode> _themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.system);
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    _controller = AppControllerImpl();
    _controller.addListener(_syncThemeMode);
    _controller.init().whenComplete(() {
      if (!mounted) return;
      _syncThemeMode();
      setState(() => _booting = false);
    });
  }

  void _syncThemeMode() {
    _themeMode.value = _controller.settings.materialThemeMode;
  }

  @override
  void dispose() {
    _controller.removeListener(_syncThemeMode);
    _controller.dispose();
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_booting) return const _BootSplash();

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (BuildContext context, ThemeMode mode, Widget? _) {
        return MaterialApp(
          title: 'DeepSeek',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const <Locale>[
            Locale('zh', 'CN'),
            Locale('en', 'US'),
          ],
          locale: const Locale('zh', 'CN'),
          // GlassScaffold 不是 Material 的 Scaffold，Text 没有 Material 祖先时
          // Flutter 会给文字打黄色下划线警告。这里补一层透明 Material 消除它。
          builder: (BuildContext context, Widget? child) => Material(
            type: MaterialType.transparency,
            child: CupertinoTheme(
              data: const CupertinoThemeData(primaryColor: kAccentColor),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: ListenableBuilder(
            listenable: _controller,
            builder: (BuildContext context, Widget? _) {
              if (!_controller.hasApiKey && !_controller.settings.skipOnboarding) {
                return OnboardingScreen(controller: _controller);
              }
              return ChatScreen(controller: _controller);
            },
          ),
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: DSColors.blue,
      brightness: brightness,
    );
    final DSColors ds = brightness == Brightness.dark ? DSColors.dark : DSColors.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: ds.canvas,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

/// 启动瞬间的极简占位页。
class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    final AppWallpaper wallpaper = kWallpapers[0];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: wallpaper.colors,
          begin: wallpaper.begin ?? Alignment.topLeft,
          end: wallpaper.end ?? Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'DeepSeek',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 18),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
