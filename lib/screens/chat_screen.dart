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
        final List<ChatMessage> messages = conv?.messages ?? <ChatMessage>[];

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
                Expanded(
                  child: messages.isEmpty
                      ? _EmptyState(
                          colors: c,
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
    required this.suggestions,
  });

  final DSColors colors;
  final ValueChanged<String> onPick;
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
