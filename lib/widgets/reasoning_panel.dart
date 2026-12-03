import 'package:flutter/material.dart';

import '../models/chat_message.dart';

/// R1 的思维链面板：流式时展开，结束后折叠成一行。
class ReasoningPanel extends StatefulWidget {
  const ReasoningPanel({
    super.key,
    required this.message,
    this.initiallyExpanded,
  });

  final ChatMessage message;
  final bool? initiallyExpanded;

  @override
  State<ReasoningPanel> createState() => _ReasoningPanelState();
}

class _ReasoningPanelState extends State<ReasoningPanel> {
  bool? _expanded;
  bool _wasStreaming = false;

  bool get _isExpanded => _expanded ?? widget.initiallyExpanded ?? false;

  @override
  void initState() {
    super.initState();
    _wasStreaming = widget.message.isStreaming;
    _expanded = widget.message.isStreaming ? true : widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant ReasoningPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 生成结束后自动收起，用户手动展开过就不再强行改
    if (_wasStreaming && !widget.message.isStreaming) {
      _wasStreaming = false;
      if (_expanded == true) setState(() => _expanded = false);
    }
    if (widget.message.isStreaming) _wasStreaming = true;
  }

  @override
  Widget build(BuildContext context) {
    final String reasoning = widget.message.reasoning.trim();
    if (reasoning.isEmpty) return const SizedBox.shrink();

    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color muted = scheme.onSurface.withValues(alpha: 0.55);
    final bool streaming = widget.message.isStreaming;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _expanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(Icons.auto_awesome, size: 14, color: muted),
                  const SizedBox(width: 6),
                  Text(
                    streaming ? '深度思考中…' : '已深度思考',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down, size: 18, color: muted),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Text(
                reasoning,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.55,
                  color: muted,
                ),
              ),
            ),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}
