import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../core/app_settings.dart';
import '../core/deepseek_theme.dart';
import '../core/theme.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../state/app_controller.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/conversation_drawer.dart';
import '../widgets/message_bubble.dart';
import 'settings_screen.dart';

/// 主对话页。视觉按 DeepSeek 官方规范：近黑画布、单一强调色、克制的导航。
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _input = TextEditingController();
  bool _followBottom = true;
  List<ChatMessage>? _demo;

  static const List<String> _suggestions = <String>[
    '用一句话解释量子纠缠',
    '帮我把这段话改得更正式一点',
    '写一个批量重命名文件的 Python 脚本',
    '解释一下这个报错：MissingPluginException',
  ];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    _followBottom =
        _scroll.position.maxScrollExtent - _scroll.position.pixels < 120;
  }

  void _onControllerChanged() {
    final String? err = widget.controller.lastError;
    if (err != null && mounted) {
      widget.controller.clearError();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
    if (!_followBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? _) {
        final DSColors c = DSColors.of(context);
        final Conversation? conv = widget.controller.currentConversation;
        final List<ChatMessage> messages =
            _demo ?? conv?.messages ?? <ChatMessage>[];

        return GlassScaffold(
          background: _background(c, widget.controller.settings),
          contentAwareBrightness: true,
          resizeToAvoidBottomInset: false,
          appBar: GlassAppBar(
            centerTitle: true,
            leading: GlassIconButton(
              icon: Icon(Icons.menu_rounded, size: 20, color: c.textSecondary),
              onPressed: () => showConversationDrawer(context, widget.controller),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: DSColors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.auto_awesome, size: 12, color: Color(0xFFFFFFFF)),
                ),
                const SizedBox(width: 7),
                Text(
                  'DeepSeek',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              GlassIconButton(
                icon: Icon(Icons.add_rounded, size: 22, color: c.textSecondary),
                onPressed: () => widget.controller.newConversation(),
              ),
              GlassIconButton(
                icon: Icon(Icons.tune_rounded, size: 20, color: c.textSecondary),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) =>
                        SettingsScreen(controller: widget.controller),
                  ),
                ),
              ),
            ],
          ),
          body: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: Column(
              children: <Widget>[
                if (_demo != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    color: c.blueSoft,
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.visibility_outlined, size: 14, color: DSColors.blue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '示例对话：不会发送任何请求，仅用于查看界面',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _demo = null),
                          child: const Text(
                            '退出',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: DSColors.blue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: messages.isEmpty
                      ? _EmptyState(
                          colors: c,
                          onPreview: _showDemo,
                          onPick: (String text) {
                            _input.text = text;
                            _input.selection = TextSelection.fromPosition(
                              TextPosition(offset: text.length),
                            );
                          },
                          suggestions: _suggestions,
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          itemCount: messages.length,
                          itemBuilder: (BuildContext context, int index) {
                            final ChatMessage message = messages[index];
                            final bool last = index == messages.length - 1;
                            return MessageBubble(
                              key: ValueKey<String>(message.id),
                              message: message,
                              isLast: last,
                              onCopy: () => _copy(context, message.content),
                              onRegenerate: last ? widget.controller.regenerate : null,
                              onDelete: () => widget.controller.deleteMessage(message.id),
                            );
                          },
                        ),
                ),
                ChatInputBar(
                  controller: widget.controller,
                  textController: _input,
                  onSend: (String text) {
                    _followBottom = true;
                    widget.controller.send(text);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDemo() {
    final DateTime now = DateTime.now();
    setState(() {
      _demo = <ChatMessage>[
        ChatMessage(
          id: 'demo-u1',
          role: MessageRole.user,
          createdAt: now,
          content: '帮我解释一下快速排序，并给个 Python 实现',
        ),
        ChatMessage(
          id: 'demo-a1',
          role: MessageRole.assistant,
          createdAt: now,
          model: 'deepseek-reasoner',
          reasoning:
              '用户要的是三件事：概念解释、算法思路、可运行的代码。\n'
              '先用一句话讲清楚分治思想，再说明为什么平均 O(n log n)，最后给一个原地排序的实现，'
              '顺带提醒最坏情况。不需要展开证明。',
          content: '## 快速排序\n\n'
              '**核心思想**：选一个基准值，把数组分成比它小和比它大的两部分，再对两部分递归。'
              '平均时间复杂度 O(n log n)，最坏 O(n²)（已有序且基准取端点时）。\n\n'
              '```python\n'
              'def quick_sort(arr):\n'
              '    if len(arr) <= 1:\n'
              '        return arr\n'
              '    pivot = arr[len(arr) // 2]\n'
              '    left = [x for x in arr if x < pivot]\n'
              '    mid = [x for x in arr if x == pivot]\n'
              '    right = [x for x in arr if x > pivot]\n'
              '    return quick_sort(left) + mid + quick_sort(right)\n'
              '```\n\n'
              '- 空间：这个写法 O(n)，原地版本可以做到 O(log n)\n'
              '- 稳定性：不稳定\n'
              '- 工程上通常用随机基准或三数取中避免最坏情况',
        ),
        ChatMessage(
          id: 'demo-u2',
          role: MessageRole.user,
          createdAt: now,
          content: '那它和归并排序比，哪个更适合处理百万级数据？',
        ),
        ChatMessage(
          id: 'demo-a2',
          role: MessageRole.assistant,
          createdAt: now,
          model: 'deepseek-chat',
          content:
              '百万级数据两者都能用，取舍在于**内存**和**最坏情况**：\n\n'
              '| | 快速排序 | 归并排序 |\n'
              '|---|---|---|\n'
              '| 平均时间 | O(n log n) | O(n log n) |\n'
              '| 最坏时间 | O(n²) | O(n log n) |\n'
              '| 额外空间 | O(log n) | O(n) |\n'
              '| 稳定性 | 不稳定 | 稳定 |\n\n'
              '数据量大且内存紧 → 快排（配随机基准）；需要稳定排序 → 归并。实库里一般用混合方案（如 Timsort、pdqsort）。',
        ),
      ];
    });
  }

  Future<void> _copy(BuildContext context, String text) async {
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已复制'),
        duration: Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 背景：索引 0 是纯净画布（默认，最接近官方），其余为可选渐变。
  Widget _background(DSColors c, AppSettings settings) {
    if (settings.wallpaperIndex <= 0) {
      return ColoredBox(color: c.canvas);
    }
    final AppWallpaper wp = kWallpapers[settings.wallpaperIndex % kWallpapers.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: wp.colors,
          begin: wp.begin ?? Alignment.topLeft,
          end: wp.end ?? Alignment.bottomRight,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.colors,
    required this.onPick,
    required this.onPreview,
    required this.suggestions,
  });

  final DSColors colors;
  final ValueChanged<String> onPick;
  final VoidCallback onPreview;
  final List<String> suggestions;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: DSColors.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: Color(0xFFFFFFFF), size: 26),
            ),
            const SizedBox(height: 22),
            Text(
              '有什么可以帮你？',
              style: TextStyle(
                fontSize: DSType.screenTitle,
                fontWeight: FontWeight.w700,
                height: 1.25,
                letterSpacing: -0.3,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '用自己的 API Key 直连 DeepSeek',
              style: TextStyle(fontSize: 14, color: colors.textSecondary),
            ),
            const SizedBox(height: 28),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onPreview,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: colors.blueSoft,
                  border: Border.all(color: colors.blueBorder),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.play_circle_outline, size: 16, color: DSColors.blue),
                    const SizedBox(width: 8),
                    Text(
                      '预览一段示例对话',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: DSColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (final String s in suggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Suggestion(text: s, colors: colors, onTap: () => onPick(s)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.text,
    required this.colors,
    required this.onTap,
  });

  final String text;
  final DSColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: colors.surface1,
          border: Border.all(color: colors.divider),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 14.5, color: colors.textPrimary),
              ),
            ),
            Icon(Icons.arrow_outward_rounded, size: 15, color: colors.textTertiary),
          ],
        ),
      ),
    );
  }
}
