import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../state/app_controller.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/conversation_drawer.dart';
import '../widgets/message_bubble.dart';
import 'settings_screen.dart';

/// 主聊天页。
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
    final double distance =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    _followBottom = distance < 120;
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

  Future<void> _send(String text) async {
    _followBottom = true;
    await widget.controller.send(text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? _) {
        final Conversation? conv = widget.controller.currentConversation;
        final List<ChatMessage> messages = conv?.messages ?? <ChatMessage>[];

        return GlassScaffold(
          background: _wallpaper(widget.controller.settings),
          contentAwareBrightness: true,
          resizeToAvoidBottomInset: false,
          appBar: GlassAppBar(
            title: Text(
              conv?.displayTitle ?? 'DeepSeek',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            actions: <Widget>[
              GlassIconButton(
                icon: const Icon(Icons.add_rounded, size: 21),
                onPressed: () => widget.controller.newConversation(),
              ),
              GlassIconButton(
                icon: const Icon(Icons.forum_outlined, size: 20),
                onPressed: () =>
                    showConversationDrawer(context, widget.controller),
              ),
              GlassIconButton(
                icon: const Icon(Icons.settings_outlined, size: 20),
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
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: messages.isEmpty
                      ? _EmptyState(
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
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                          itemCount: messages.length,
                          itemBuilder: (BuildContext context, int index) {
                            final ChatMessage message = messages[index];
                            final bool isLast = index == messages.length - 1;
                            return MessageBubble(
                              key: ValueKey<String>(message.id),
                              message: message,
                              isLast: isLast,
                              onCopy: () => _copy(context, message.content),
                              onRegenerate: isLast
                                  ? widget.controller.regenerate
                                  : null,
                              onDelete: () => widget.controller
                                  .deleteMessage(message.id),
                            );
                          },
                        ),
                ),
                ChatInputBar(
                  controller: widget.controller,
                  textController: _input,
                  onSend: _send,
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

  Widget _wallpaper(AppSettings settings) {
    final AppWallpaper wp =
        kWallpapers[settings.wallpaperIndex % kWallpapers.length];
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
  const _EmptyState({required this.onPick, required this.suggestions});

  final ValueChanged<String> onPick;
  final List<String> suggestions;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: <Color>[
                    kAccentColor.withValues(alpha: 0.9),
                    kAccentColor.withValues(alpha: 0.55),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: kAccentColor.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 20),
            Text(
              '有什么可以帮你？',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '绑定你自己的 API Key，直连 DeepSeek',
              style: TextStyle(
                fontSize: 13,
                color: onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 26),
            for (final String s in suggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SuggestionCard(text: s, onTap: () => onPick(s)),
              ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: dark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.white.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.onSurface.withValues(alpha: 0.06)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  color: scheme.onSurface.withValues(alpha: 0.8),
                ),
              ),
            ),
            Icon(
              Icons.north_east_rounded,
              size: 15,
              color: scheme.onSurface.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}
