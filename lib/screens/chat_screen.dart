import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_settings.dart';
import '../core/deepseek_theme.dart';
import '../core/theme.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../state/app_controller.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/conversation_drawer.dart';
import '../widgets/message_bubble.dart';
import '../widgets/pressable.dart';
import 'settings_screen.dart';

/// 主对话页，iOS 观感（Cupertino 导航栏 + 原生列表手感）。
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
    final bool near = _scroll.position.maxScrollExtent - _scroll.position.pixels < 140;
    if (near != _followBottom) setState(() => _followBottom = near);
  }

  void _onControllerChanged() {
    final String? err = widget.controller.lastError;
    if (err != null && mounted) {
      widget.controller.clearError();
      showCupertinoDialog<void>(
        context: context,
        builder: (BuildContext ctx) => CupertinoAlertDialog(
          title: const Text('提示'),
          content: Text(err),
          actions: <Widget>[
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('好'),
            ),
          ],
        ),
      );
    }
    if (!_followBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);

    return CupertinoPageScaffold(
      backgroundColor: c.canvas,
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        middle: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(color: DSColors.blue, shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome, size: 12, color: Color(0xFFFFFFFF)),
            ),
            const SizedBox(width: 7),
            Text(
              'DeepSeek',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(40, 40),
          onPressed: () => _openDrawer(context),
          child: Icon(Icons.menu_rounded, size: 22, color: c.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(40, 40),
              onPressed: () => widget.controller.newConversation(),
              child: Icon(Icons.add_rounded, size: 24, color: c.textSecondary),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(40, 40),
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute<void>(
                  builder: (BuildContext _) => SettingsScreen(controller: widget.controller),
                ),
              ),
              child: Icon(Icons.tune_rounded, size: 21, color: c.textSecondary),
            ),
          ],
        ),
        backgroundColor: c.canvas.withValues(alpha: 0.94),
        border: Border(bottom: BorderSide(color: c.divider, width: 0.5)),
        transitionBetweenRoutes: false,
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (BuildContext context, Widget? _) {
                final Conversation? conv = widget.controller.currentConversation;
                final List<ChatMessage> messages =
                    _demo ?? conv?.messages ?? <ChatMessage>[];
                if (messages.isEmpty) {
                  return _EmptyState(
                    colors: c,
                    onPreview: _showDemo,
                    onPick: (String text) {
                      _input.text = text;
                      _input.selection = TextSelection.fromPosition(
                        TextPosition(offset: text.length),
                      );
                    },
                    suggestions: _suggestions,
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  itemCount: messages.length + (_demo != null ? 1 : 0),
                  itemBuilder: (BuildContext context, int index) {
                    if (_demo != null && index == 0) return _demoBanner(c);
                    final ChatMessage message = messages[index - (_demo != null ? 1 : 0)];
                    final bool last =
                        index == messages.length + (_demo != null ? 1 : 0) - 1;
                    return _MessageEntrance(
                      key: ValueKey<String>(message.id),
                      animate: last && !message.isStreaming,
                      child: Pressable(
                        onLongPress: () => _longPressMessage(context, message),
                        child: MessageBubble(
                          message: message,
                          isLast: last,
                          onCopy: () => _copy(context, message.content),
                          onRegenerate: last ? widget.controller.regenerate : null,
                          onDelete: () => widget.controller.deleteMessage(message.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          ListenableBuilder(
            listenable: widget.controller,
            builder: (BuildContext context, Widget? _) => ChatInputBar(
              controller: widget.controller,
              textController: _input,
              onSend: (String text) {
                HapticFeedback.mediumImpact();
                _followBottom = true;
                widget.controller.send(text);
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDrawer(BuildContext context) =>
      showConversationDrawer(context, widget.controller);

  Widget _demoBanner(DSColors c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: c.blueSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.blueBorder),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.visibility_outlined, size: 14, color: DSColors.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '示例对话：不会发送任何请求',
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(36, 24),
            onPressed: () => setState(() => _demo = null),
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
          reasoning: '用户要三件事：概念、思路、代码。先用一句话讲清分治，再说明复杂度，'
              '最后给一个可运行的实现，顺带提醒最坏情况，不展开证明。',
          content: '## 快速排序\n\n'
              '**核心思想**：选一个基准值，把数组分成比它小和比它大的两部分，再分别递归。'
              '平均 O(n log n)，最坏 O(n²)。\n\n'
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
              '- 空间：这个写法 O(n)，原地版本可做到 O(log n)\n'
              '- 稳定性：不稳定',
        ),
        ChatMessage(
          id: 'demo-u2',
          role: MessageRole.user,
          createdAt: now,
          content: '那它和归并排序比，哪个更适合百万级数据？',
        ),
        ChatMessage(
          id: 'demo-a2',
          role: MessageRole.assistant,
          createdAt: now,
          model: 'deepseek-chat',
          content: '百万级两者都能用，取舍在**内存**和**最坏情况**：\n\n'
              '| | 快速排序 | 归并排序 |\n'
              '|---|---|---|\n'
              '| 平均时间 | O(n log n) | O(n log n) |\n'
              '| 最坏时间 | O(n²) | O(n log n) |\n'
              '| 额外空间 | O(log n) | O(n) |\n'
              '| 稳定性 | 不稳定 | 稳定 |\n\n'
              '内存紧 → 快排（配随机基准）；需要稳定 → 归并。',
        ),
      ];
    });
  }

  Future<void> _longPressMessage(BuildContext context, ChatMessage message) async {
    final DSColors c = DSColors.of(context);
    HapticFeedback.mediumImpact();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext ctx) => CupertinoActionSheet(
        actions: <Widget>[
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              _copy(context, message.content);
            },
            child: const Text('复制'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.controller.deleteMessage(message.id);
            },
            child: const Text('删除这条消息'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('取消'),
        ),
      ),
    );
    // 避免未使用告警
    if (!mounted) return;
    c.textPrimary;
  }

  Future<void> _copy(BuildContext context, String text) async {
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    HapticFeedback.selectionClick();
  }

  // 保留壁纸能力（索引 0 为纯净画布）
  // ignore: unused_element
  Widget _background(DSColors c) {
    final AppSettings s = widget.controller.settings;
    if (s.wallpaperIndex <= 0) return ColoredBox(color: c.canvas);
    final AppWallpaper wp = kWallpapers[s.wallpaperIndex % kWallpapers.length];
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(color: DSColors.blue, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome, color: Color(0xFFFFFFFF), size: 25),
          ),
          const SizedBox(height: 20),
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
          const SizedBox(height: 6),
          Text(
            '用自己的 API Key 直连 DeepSeek',
            style: TextStyle(fontSize: 14, color: colors.textSecondary),
          ),
          const SizedBox(height: 24),
          Pressable(
            onTap: onPreview,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: colors.blueSoft,
                border: Border.all(color: colors.blueBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: <Widget>[
                  Icon(Icons.play_circle_outline, size: 16, color: DSColors.blue),
                  SizedBox(width: 8),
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
              child: Pressable(
                onTap: () => onPick(s),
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
                          s,
                          style: TextStyle(fontSize: 14.5, color: colors.textPrimary),
                        ),
                      ),
                      Icon(Icons.arrow_outward_rounded, size: 15, color: colors.textTertiary),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MessageEntrance extends StatelessWidget {
  const _MessageEntrance({super.key, required this.child, this.animate = true});

  final Widget child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double v, Widget? c) => Transform.translate(
        offset: Offset(0, (1 - v) * 8),
        child: Opacity(opacity: v, child: c),
      ),
      child: child,
    );
  }
}
