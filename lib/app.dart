import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/deepseek_theme.dart';
import 'screens/chat_screen.dart';
import 'screens/home_shell.dart';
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
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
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
          supportedLocales: const <Locale>[Locale('zh', 'CN'), Locale('en', 'US')],
          locale: const Locale('zh', 'CN'),
          // Cupertino 组件的强调色与页面转场
          builder: (BuildContext context, Widget? child) => CupertinoTheme(
            data: CupertinoThemeData(
              brightness: Theme.of(context).brightness,
              primaryColor: DSColors.blue,
              barBackgroundColor: DSColors.of(context).canvas,
              textTheme: const CupertinoTextThemeData(),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          home: ListenableBuilder(
            listenable: _controller,
            builder: (BuildContext context, Widget? _) {
              if (!_controller.hasApiKey && !_controller.settings.skipOnboarding) {
                return OnboardingScreen(controller: _controller);
              }
              return HomeShell(controller: _controller);
            },
          ),
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final DSColors ds = brightness == Brightness.dark ? DSColors.dark : DSColors.light;
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: DSColors.blue,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: ds.canvas,
      splashFactory: NoSplash.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    final bool dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final DSColors c = dark ? DSColors.dark : DSColors.light;
    return ColoredBox(
      color: c.canvas,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(color: DSColors.blue, shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome, color: Color(0xFFFFFFFF), size: 28),
            ),
            const SizedBox(height: 18),
            Text(
              'DeepSeek',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
