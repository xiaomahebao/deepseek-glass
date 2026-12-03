import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../core/theme.dart';
import '../state/app_controller.dart';

/// 底部玻璃输入条。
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
    final Brightness brightness = Theme.of(context).brightness;
    final bool generating = controller.isGenerating;
    final bool deepThink = controller.settings.deepThink;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: brightness == Brightness.dark
                ? Colors.black.withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.42),
            border: Border(
              top: BorderSide(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.06),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    _DeepThinkChip(
                      active: deepThink,
                      onTap: () => controller.saveSettings(
                        controller.settings.copyWith(deepThink: !deepThink),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: brightness == Brightness.dark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.08),
                          ),
                        ),
                        child: TextField(
                          controller: textController,
                          minLines: 1,
                          maxLines: 5,
                          textInputAction: TextInputAction.newline,
                          keyboardType: TextInputType.multiline,
                          style: const TextStyle(fontSize: 15.2, height: 1.4),
                          decoration: InputDecoration(
                            hintText: deepThink ? '问点需要想一想的…' : '给 DeepSeek 发送消息',
                            hintStyle: TextStyle(
                              fontSize: 15,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.35),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SendButton(
                      generating: generating,
                      enabled: generating ||
                          textController.text.trim().isNotEmpty,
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
                const SizedBox(height: 6),
                Text(
                  deepThink ? '深度思考模式 · DeepSeek R1' : '内容由 AI 生成，请自行核实',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeepThinkChip extends StatelessWidget {
  const _DeepThinkChip({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 38,
        width: 38,
        decoration: BoxDecoration(
          color: active
              ? kAccentColor.withValues(alpha: 0.9)
              : scheme.onSurface.withValues(alpha: 0.06),
          shape: BoxShape.circle,
          border: Border.all(
            color: scheme.onSurface.withValues(alpha: active ? 0.0 : 0.08),
          ),
        ),
        child: Icon(
          Icons.auto_awesome,
          size: 17,
          color: active ? Colors.white : scheme.onSurface.withValues(alpha: 0.55),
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
    return GlassIconButton(
      icon: Icon(
        generating ? Icons.stop_rounded : Icons.arrow_upward_rounded,
        size: 20,
      ),
      onPressed: enabled ? onTap : null,
    );
  }
}
