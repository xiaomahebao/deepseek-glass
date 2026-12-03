import 'package:flutter/material.dart';

import '../core/deepseek_theme.dart';
import '../models/chat_message.dart';

/// 推理面板：DeepSeek 的签名组件。
///
/// 规范要求：比画布更暗的凹陷底色 + 2pt 蓝色左条 + 斜体、次级灰度文字，
/// 视觉上必须"退到答案后面"。
class ReasoningPanel extends StatefulWidget {
  const ReasoningPanel({super.key, required this.message});

  final ChatMessage message;

  @override
  State<ReasoningPanel> createState() => _ReasoningPanelState();
}

class _ReasoningPanelState extends State<ReasoningPanel> {
  bool _expanded = true;
  bool _userToggled = false;
  bool _wasStreaming = false;

  @override
  void initState() {
    super.initState();
    _wasStreaming = widget.message.isStreaming;
    _expanded = widget.message.isStreaming;
  }

  @override
  void didUpdateWidget(covariant ReasoningPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message.isStreaming) {
      _wasStreaming = true;
      if (!_userToggled) _expanded = true;
    } else if (_wasStreaming) {
      _wasStreaming = false;
      // 生成结束后自动收起，除非用户手动操作过
      if (!_userToggled) _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    final String text = widget.message.reasoning.trim();
    if (text.isEmpty) return const SizedBox.shrink();

    final bool streaming = widget.message.isStreaming;
    final Duration elapsed = streaming
        ? DateTime.now().difference(widget.message.createdAt)
        : const Duration(seconds: 0);

    final String header = streaming
        ? '思考中… ${elapsed.inSeconds}s'
        : '已深度思考';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          color: c.reasoningBg,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(width: 2, color: DSColors.blue),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      InkWell(
                        onTap: () => setState(() {
                          _expanded = !_expanded;
                          _userToggled = true;
                        }),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                          child: Row(
                            children: <Widget>[
                              const Icon(Icons.psychology_outlined, size: 15, color: DSColors.blue),
                              const SizedBox(width: 7),
                              Text(
                                header,
                                style: TextStyle(
                                  fontSize: DSType.caption,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                streaming ? '' : (_expanded ? '· 点击收起' : '· 点击展开'),
                                style: TextStyle(fontSize: 11, color: c.textTertiary),
                              ),
                              const Spacer(),
                              AnimatedRotation(
                                turns: _expanded ? 0.5 : 0,
                                duration: DSType.normal,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: c.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: DSType.normal,
                        alignment: Alignment.topCenter,
                        child: _expanded
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(14, 0, 16, 14),
                                child: Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: DSType.reasoning,
                                    height: 1.55,
                                    fontStyle: FontStyle.italic,
                                    color: c.reasoningText,
                                  ),
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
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
