import 'package:flutter/widgets.dart';

/// 内置壁纸：Dart 直接画的渐变，不依赖图片资产。
///
/// 渐变越丰富，液态玻璃的折射和色散越明显，这是苹果那套观感的关键。
class AppWallpaper {
  const AppWallpaper(this.name, this.colors, {this.begin, this.end});

  final String name;
  final List<Color> colors;
  final Alignment? begin;
  final Alignment? end;
}

const List<AppWallpaper> kWallpapers = <AppWallpaper>[
  // 索引 0：不做渐变，直接用主题画布色（最接近官方观感）
  AppWallpaper('纯净', <Color>[Color(0xFF0E0E10), Color(0xFF0E0E10)]),
  AppWallpaper(
    '晨雾',
    <Color>[Color(0xFFE8EEF7), Color(0xFFCFE0F5), Color(0xFFF3D9E8)],
  ),
  AppWallpaper(
    '极光',
    <Color>[Color(0xFF0F2027), Color(0xFF2C5364), Color(0xFF6DD5FA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  AppWallpaper(
    '霞光',
    <Color>[Color(0xFFFF9A8B), Color(0xFFFF6A88), Color(0xFFFF99AC)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  ),
  AppWallpaper(
    '深海',
    <Color>[Color(0xFF020024), Color(0xFF090979), Color(0xFF00D4FF)],
  ),
  AppWallpaper(
    '石墨',
    <Color>[Color(0xFF1C1C1E), Color(0xFF3A3A3C), Color(0xFF48484A)],
  ),
];

/// 主题强调色（对应 CupertinoTheme.primaryColor，会染到选中 tab、开关等控件上）。
const Color kAccentColor = Color(0xFF4D8DFF);

/// 圆角基线。
const double kBubbleRadius = 20.0;
const double kCardRadius = 14.0;

/// 基于设置里的字号倍率生成正文样式。
TextStyle bodyStyle(BuildContext context, {double size = 16, bool bold = false, Color? color}) {
  final Brightness brightness = MediaQuery.platformBrightnessOf(context);
  final Color fallback = brightness == Brightness.dark
      ? const Color(0xFFF2F2F7)
      : const Color(0xFF1C1C1E);
  return TextStyle(
    fontSize: size,
    height: 1.45,
    color: color ?? fallback,
    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
  );
}


/// 部分 Android 15 机型在 edge-to-edge 下不会把状态栏高度上报给 Flutter，
/// 这时 SafeArea 会失效、顶栏直接压到状态栏上。这里做一层兜底。
double glassBarTopInset(BuildContext context) {
  final double top = MediaQuery.paddingOf(context).top;
  return top > 8 ? 0 : 28;
}
