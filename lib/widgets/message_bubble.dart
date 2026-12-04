import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../core/deepseek_theme.dart';
import '../models/chat_message.dart';
import 'reasoning_panel.dart';
import 'thinking_dots.dart';

/// 一条消息。
///
/// 严格按 DeepSeek 官方规范：
/// - 用户消息：蓝色软底气泡，非对称圆角 18/18/4/18，右对齐，最大 78% 宽；
/// - 助手消息：**不套气泡**，全宽左对齐，顶部只显示 logo + 模型名。
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.isLast = false,
    this.onCopy,
    this.onRegenerate,
    this.onDelete,
  });

  final ChatMessage message;
  final bool isLast;
  final VoidCallback? onCopy;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return message.isUser ? _user(context) : _assistant(context);
  }

  Widget _user(BuildContext context) {
    final DSColors c = DSColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: c.blueSoft,
            border: Border.all(color: c.blueBorder),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(
            message.content,
            style: TextStyle(
              fontSize: DSType.body,
              height: 1.45,
              color: c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _assistant(BuildContext context) {
    final DSColors c = DSColors.of(context);
    final bool hasText = message.content.trim().isNotEmpty;
    final bool streaming = message.isStreaming;
    final String modelLabel = (message.model ?? 'deepseek-chat').contains('reasoner')
        ? 'DeepSeek-R1'
        : 'DeepSeek-V3';

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // 头部：logo + 模型名
          Row(
            children: <Widget>[
              Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: DSColors.blue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  size: 11,
                  color: Color(0xFFFFFFFF),
                ),
              ),
              const SizedBox(width: 7),
              Text(modelLabel, style: DSType.metaStyle(c, w: FontWeight.w600)),
              if (streaming) ...<Widget>[
                const SizedBox(width: 8),
                Text('生成中', style: TextStyle(fontSize: 11, color: c.textTertiary)),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (message.hasReasoning) ReasoningPanel(message: message),
          if (hasText)
            MarkdownBody(
              data: message.content,
              selectable: false,
              styleSheet: _markdown(c),
            )
          else if (streaming)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ThinkingDots(color: c.textSecondary),
            ),
          if (message.status == MessageStatus.error && message.errorText != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.error.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.error_outline, size: 15, color: c.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message.errorText!,
                      style: TextStyle(fontSize: 13, height: 1.4, color: c.error),
                    ),
                  ),
                ],
              ),
            ),
          if (message.status == MessageStatus.stopped)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('已停止', style: TextStyle(fontSize: 11.5, color: c.textTertiary)),
            ),
          if (!streaming)
            _Actions(
              colors: c,
              onCopy: onCopy,
              onRegenerate: isLast ? onRegenerate : null,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }

  MarkdownStyleSheet _markdown(DSColors c) {
    return MarkdownStyleSheet(
      p: TextStyle(fontSize: DSType.body, height: 1.6, color: c.textPrimary),
      h1: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: c.textPrimary, height: 1.3),
      h2: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.textPrimary, height: 1.3),
      h3: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary, height: 1.3),
      code: TextStyle(
        fontSize: DSType.code,
        fontFamily: 'monospace',
        color: c.codeToken,
        backgroundColor: Colors.transparent,
      ),
      codeblockDecoration: BoxDecoration(
        color: c.codeBg,
        borderRadius: BorderRadius.circular(8),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      blockquoteDecoration: BoxDecoration(
        color: c.reasoningBg,
        border: const Border(left: BorderSide(color: DSColors.blue, width: 2)),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      blockquote: TextStyle(fontSize: 14, height: 1.5, color: c.textSecondary),
      listBullet: TextStyle(fontSize: 14.5, color: c.textPrimary),
      a: TextStyle(color: DSColors.blue, decoration: TextDecoration.none),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.divider)),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.colors,
    this.onCopy,
    this.onRegenerate,
    this.onDelete,
  });

  final DSColors colors;
  final VoidCallback? onCopy;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 1),
      child: Row(
        children: <Widget>[
          if (onCopy != null)
            _icon(Icons.copy_rounded, () async {
              onCopy!();
              await HapticFeedback.selectionClick();
            }),
          if (onRegenerate != null)
            _icon(Icons.refresh_rounded, onRegenerate!),
          if (onDelete != null)
            _icon(Icons.delete_outline_rounded, onDelete!),
        ],
      ),
    );
  }

  Widget _icon(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 12, 6),
        child: Icon(icon, size: 15, color: colors.textTertiary),
      ),
    );
  }
}
