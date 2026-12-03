import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 预热玻璃着色器，避免首帧白闪
  await LiquidGlassWidgets.initialize();

  // Android 15 起强制 edge-to-edge，显式声明让 Flutter 正确上报安全区
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));

  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    LiquidGlassWidgets.wrap(
      // 自适应基准会在前几秒反复切换画质，反而造成卡顿；固定用单 pass 的 standard
      adaptiveQuality: false,
      respectSystemAccessibility: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: GlassThemeData(
        style: GlassStyle.ios27,
        light: GlassThemeVariant.ios27Light.copyWith(quality: GlassQuality.standard),
        dark: GlassThemeVariant.ios27Dark.copyWith(quality: GlassQuality.standard),
      ),
      child: const DeepSeekGlassApp(),
    ),
  );
}
