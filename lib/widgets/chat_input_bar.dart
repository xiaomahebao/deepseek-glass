import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/deepseek_theme.dart';
import '../state/app_controller.dart';

/// 底部输入区，按 DeepSeek 官方结构：
/// 上方一排 pill 开关，下方 50pt 输入胶囊 + 36pt 圆形发送按钮。
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.textController,
    required this.onSend,
  });

  final AppController controller;
  final TextEditingController textController;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    final bool generating = controller.isGenerating;
    final bool deepThink = controller.settings.deepThink;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          color: c.canvas.withValues(alpha: 0.82),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 开关行
                  Row(
                    children: <Widget>[
                      _TogglePill(
                        icon: Icons.psychology_outlined,
                        label: '深度思考',
                        active: deepThink,
                        onTap: () => controller.saveSettings(
                          controller.settings.copyWith(deepThink: !deepThink),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 输入胶囊 + 发送
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 50),
                          decoration: BoxDecoration(
                            color: c.surface1,
                            border: Border.all(color: c.divider),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: TextField(
                            controller: textController,
                            minLines: 1,
                            maxLines: 5,
                            textInputAction: TextInputAction.newline,
                            keyboardType: TextInputType.multiline,
                            cursorColor: DSColors.blue,
                            style: TextStyle(
                              fontSize: DSType.body,
                              height: 1.45,
                              color: c.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: '给 DeepSeek 发送消息',
                              hintStyle: TextStyle(
                                fontSize: DSType.body,
                                color: c.textTertiary,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SendButton(
                        generating: generating,
                        enabled: generating || textController.text.trim().isNotEmpty,
                        onTap: () {
                          if (generating) {
                            controller.stop();
                          } else {
                            final String text = textController.text.trim();
                            if (text.isNotEmpty) {
                              textController.clear();
                              onSend(text);
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: DSType.fast,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: active ? c.blueSoft : c.surface1,
          border: Border.all(color: active ? DSColors.blue : c.divider),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 14,
              color: active ? DSColors.blue : c.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: active ? DSColors.blue : c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.generating,
    required this.enabled,
    required this.onTap,
  });

  final bool generating;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    final Color bg = !enabled
        ? c.surface2
        : (generating ? c.error : DSColors.blue);
    final Color fg = !enabled ? c.textTertiary : const Color(0xFFFFFFFF);

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: DSType.fast,
        width: 50,
        height: 50,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(
          generating ? Icons.stop_rounded : Icons.arrow_upward_rounded,
          size: generating ? 20 : 22,
          color: fg,
        ),
      ),
    );
  }
}
