import 'package:flutter/cupertino.dart';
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
import '../widgets/pressable.dart';
import 'settings_screen.dart';

/// 主对话页。
///
/// 性能要点：
/// - 外层不监听 controller，避免流式输出时把顶栏玻璃按钮一起重建；
/// - 只有 body（消息列表 + 输入条）跟随刷新；
/// - 关闭逐帧内容采样与滚动边缘模糊；
/// - 只有最后一条消息做入场动画。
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
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    // GlassScaffold 不给 body 让位，自己留出「状态栏 + 工具栏」
    final double systemTop = MediaQuery.paddingOf(context).top;
    final double topSpace = (systemTop > 8 ? systemTop : 28) + 44;

    return GlassScaffold(
      background: _background(c),
      contentAwareBrightness: false,
      edgeFade: false,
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
              decoration: const BoxDecoration(color: DSColors.blue, shape: BoxShape.circle),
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
              CupertinoPageRoute<void>(
                builder: (BuildContext _) => SettingsScreen(controller: widget.controller),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (BuildContext context, Widget? _) {
            final Conversation? conv = widget.controller.currentConversation;
            final List<ChatMessage> messages =
                _demo ?? conv?.messages ?? <ChatMessage>[];
            final bool lastIsStreaming =
                messages.isNotEmpty && messages.last.isStreaming;

            return Column(
              children: <Widget>[
                if (_demo != null) _demoBanner(c),
                Expanded(
                  child: messages.isEmpty
                      ? _EmptyState(
                          colors: c,
                          topSpace: topSpace,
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
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(16, topSpace + 6, 16, 20),
                          itemCount: messages.length,
                          itemBuilder: (BuildContext context, int index) {
                            final ChatMessage message = messages[index];
                            final bool last = index == messages.length - 1;
                            return _MessageEntrance(
                              key: ValueKey<String>(message.id),
                              animate: last && !lastIsStreaming,
                              child: Pressable(
                                onLongPress: () => _longPressMessage(context, message),
                                child: MessageBubble(
                                  message: message,
                                  isLast: last,
                                  onCopy: () => _copy(context, message.content),
                                  onRegenerate: last ? widget.controller.regenerate : null,
                                  onDelete: () =>
                                      widget.controller.deleteMessage(message.id),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (!_followBottom && messages.isNotEmpty && _demo == null)
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _ScrollToBottom(
                        onTap: () {
                          setState(() => _followBottom = true);
                          if (!_scroll.hasClients) return;
                          _scroll.animateTo(
                            _scroll.position.maxScrollExtent,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        },
                      ),
                    ),
                  ),
                ChatInputBar(
                  controller: widget.controller,
                  textController: _input,
                  onSend: (String text) {
                    HapticFeedback.mediumImpact();
                    _followBottom = true;
                    widget.controller.send(text);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _demoBanner(DSColors c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: c.blueSoft,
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
          Pressable(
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
              '- 稳定性：不稳定\n'
              '- 工程上通常随机取基准，避免最坏情况',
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
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _SheetAction(
                colors: c,
                icon: Icons.copy_rounded,
                label: '复制',
                onTap: () {
                  Navigator.of(ctx).pop();
                  _copy(context, message.content);
                },
              ),
              _SheetAction(
                colors: c,
                icon: Icons.delete_outline_rounded,
                label: '删除这条消息',
                destructive: true,
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.controller.deleteMessage(message.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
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
    required this.topSpace,
    required this.onPick,
    required this.onPreview,
    required this.suggestions,
  });

  final DSColors colors;
  final double topSpace;
  final ValueChanged<String> onPick;
  final VoidCallback onPreview;
  final List<String> suggestions;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, topSpace + 10, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(color: DSColors.blue, shape: BoxShape.circle),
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
          const SizedBox(height: 26),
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

class _ScrollToBottom extends StatelessWidget {
  const _ScrollToBottom({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: c.surface2,
          shape: BoxShape.circle,
          border: Border.all(color: c.divider),
        ),
        child: Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: c.textSecondary),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.colors,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final DSColors colors;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Color fg = destructive ? colors.error : colors.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: colors.surface1,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.divider),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 12),
              Text(label, style: TextStyle(fontSize: 15, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
