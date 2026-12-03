import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../core/theme.dart';
import '../models/chat_message.dart';
import 'reasoning_panel.dart';
import 'thinking_dots.dart';

/// 单条消息气泡。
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
    return message.isUser ? _buildUser(context) : _buildAssistant(context);
  }

  Widget _buildUser(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.78,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    kAccentColor.withValues(alpha: 0.92),
                    kAccentColor.withValues(alpha: 0.78),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(kBubbleRadius),
                  topRight: Radius.circular(kBubbleRadius),
                  bottomLeft: Radius.circular(kBubbleRadius),
                  bottomRight: Radius.circular(6),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: kAccentColor.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                message.content,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  height: 1.42,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssistant(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Brightness brightness = Theme.of(context).brightness;
    final bool hasText = message.content.trim().isNotEmpty;
    final bool streaming = message.isStreaming;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReasoningPanel(message: message),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.055)
                  : Colors.white.withValues(alpha: 0.62),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(kBubbleRadius),
                bottomLeft: Radius.circular(kBubbleRadius),
                bottomRight: Radius.circular(kBubbleRadius),
              ),
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: 0.07),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (hasText)
                    MarkdownBody(
                      data: message.content,
                      selectable: true,
                      styleSheet: _markdownStyle(context),
                    )
                  else if (streaming)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: ThinkingDots(),
                    ),
                  if (streaming && hasText)
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: _StreamingCursor(),
                    ),
                  if (message.status == MessageStatus.error) ...<Widget>[
                    if (message.errorText != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          message.errorText!,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.error,
                            height: 1.4,
                          ),
                        ),
                      ),
                    if (onRegenerate != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: onRegenerate,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('重试', style: TextStyle(fontSize: 13)),
                          style: TextButton.styleFrom(
                            foregroundColor: scheme.error,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                  ],
                  if (!streaming && message.status != MessageStatus.error)
                    _MessageActions(
                      onCopy: onCopy,
                      onRegenerate: isLast ? onRegenerate : null,
                      onDelete: onDelete,
                    ),
                ],
              ),
            ),
          ),
          if (message.status == MessageStatus.stopped)
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: Text(
                '已停止生成',
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ),
        ],
      ),
    );
  }

  MarkdownStyleSheet _markdownStyle(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color text = scheme.onSurface;
    return MarkdownStyleSheet(
      p: TextStyle(fontSize: 15.2, height: 1.55, color: text),
      h1: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: text),
      h2: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: text),
      h3: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: text),
      code: TextStyle(
        fontSize: 13,
        fontFamily: 'monospace',
        color: text.withValues(alpha: 0.9),
        backgroundColor: scheme.onSurface.withValues(alpha: 0.06),
      ),
      codeblockDecoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      blockquoteDecoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.04),
        border: Border(
          left: BorderSide(color: kAccentColor.withValues(alpha: 0.6), width: 3),
        ),
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      listBullet: TextStyle(fontSize: 15, color: text),
      a: TextStyle(color: kAccentColor, decoration: TextDecoration.none),
    );
  }
}

class _StreamingCursor extends StatefulWidget {
  const _StreamingCursor();

  @override
  State<_StreamingCursor> createState() => _StreamingCursorState();
}

class _StreamingCursorState extends State<_StreamingCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: Text(
        '▍',
        style: TextStyle(
          fontSize: 14,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

class _MessageActions extends StatelessWidget {
  const _MessageActions({this.onCopy, this.onRegenerate, this.onDelete});

  final VoidCallback? onCopy;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final Color color =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (onCopy != null)
          _ActionIcon(
            icon: Icons.copy_rounded,
            color: color,
            onTap: () async {
              onCopy!();
              await HapticFeedback.selectionClick();
            },
          ),
        if (onRegenerate != null)
          _ActionIcon(
            icon: Icons.refresh_rounded,
            color: color,
            onTap: onRegenerate!,
          ),
        if (onDelete != null)
          _ActionIcon(
            icon: Icons.delete_outline_rounded,
            color: color,
            onTap: onDelete!,
          ),
      ],
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}
