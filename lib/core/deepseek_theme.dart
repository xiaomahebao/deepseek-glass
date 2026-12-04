import 'package:flutter/material.dart';

/// DeepSeek 官方设计 token。
///
/// 数值取自公开的 DeepSeek iOS 设计规范（近黑画布 + 单一强调色 + 推理面板），
/// 暗色/亮色两套一一对应。
class DSColors {
  const DSColors({
    required this.canvas,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.reasoningBg,
    required this.divider,
    required this.blueSoft,
    required this.blueBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.reasoningText,
    required this.codeBg,
    required this.codeToken,
    required this.error,
    required this.success,
  });

  final Color canvas;
  final Color surface1;
  final Color surface2;
  final Color surface3;
  final Color reasoningBg;
  final Color divider;
  final Color blueSoft;
  final Color blueBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color reasoningText;
  final Color codeBg;
  final Color codeToken;
  final Color error;
  final Color success;

  /// 唯一强调色，两套主题通用。
  static const Color blue = Color(0xFF4D6BFE);
  static const Color bluePressed = Color(0xFF3B57E0);

  static const DSColors dark = DSColors(
    canvas: Color(0xFF0E0E10),
    surface1: Color(0xFF1A1B1E),
    surface2: Color(0xFF232428),
    surface3: Color(0xFF2C2D31),
    reasoningBg: Color(0xFF16171A),
    divider: Color(0xFF2E2F33),
    blueSoft: Color(0xFF1E2240),
    blueBorder: Color(0xFF2A3360),
    textPrimary: Color(0xFFECECEC),
    textSecondary: Color(0xFF9A9BA0),
    textTertiary: Color(0xFF8E8E93),
    reasoningText: Color(0xFF8A8B90),
    codeBg: Color(0xFF232428),
    codeToken: Color(0xFFC5CDFF),
    error: Color(0xFFE5484D),
    success: Color(0xFF2EBD85),
  );

  static const DSColors light = DSColors(
    canvas: Color(0xFFFFFFFF),
    surface1: Color(0xFFF5F6F8),
    surface2: Color(0xFFECEEF2),
    surface3: Color(0xFFE2E5EA),
    reasoningBg: Color(0xFFF7F8FA),
    divider: Color(0xFFE4E6EB),
    blueSoft: Color(0xFFEBEFFF),
    blueBorder: Color(0xFFC9D2FF),
    textPrimary: Color(0xFF1A1B1E),
    textSecondary: Color(0xFF6A6B70),
    textTertiary: Color(0xFF8E8E93),
    reasoningText: Color(0xFF6E6F74),
    codeBg: Color(0xFFECEEF2),
    codeToken: Color(0xFF3B57E0),
    error: Color(0xFFE5484D),
    success: Color(0xFF2EBD85),
  );

  static DSColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// 字号阶梯（对齐官方 type scale）。
class DSType {
  const DSType._();

  // iOS 字号阶梯：Body 17 / Callout 16 / Subhead 15 / Footnote 13 / Caption 11
  static const double screenTitle = 28;
  static const double sectionTitle = 20;
  static const double body = 17;
  static const double callout = 16;
  static const double subhead = 15;
  static const double action = 16;
  static const double meta = 13;
  static const double reasoning = 14;
  static const double caption = 11;
  static const double code = 13;

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);

  /// 消息正文字体。
  static TextStyle bodyStyle(DSColors c) => TextStyle(
        fontSize: body,
        height: 1.6,
        color: c.textPrimary,
        fontWeight: FontWeight.w400,
      );

  /// 元信息。
  static TextStyle metaStyle(DSColors c, {FontWeight w = FontWeight.w500}) =>
      TextStyle(fontSize: meta, height: 1.4, color: c.textSecondary, fontWeight: w);
}
