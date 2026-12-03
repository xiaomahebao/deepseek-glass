import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../models/conversation.dart';
import '../state/app_controller.dart';
import 'pressable.dart';

/// 打开会话列表抽屉。
Future<void> showConversationDrawer(
  BuildContext context,
  AppController controller,
) async {
  await GlassModalSheet.show<void>(
    context: context,
    detents: const <GlassSheetDetent>{
      GlassSheetDetent.medium,
      GlassSheetDetent.large,
    },
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (BuildContext sheetContext) => _ConversationSheet(
      controller: controller,
      sheetContext: sheetContext,
    ),
  );
}

class _ConversationSheet extends StatelessWidget {
  const _ConversationSheet({
    required this.controller,
    required this.sheetContext,
  });

  final AppController controller;
  final BuildContext sheetContext;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final List<Conversation> list = controller.conversations;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Text(
                    '全部对话',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  GlassIconButton(
                    icon: const Icon(Icons.add_rounded, size: 20),
                    onPressed: () async {
                      await controller.newConversation();
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text(
                          '还没有对话',
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.45),
                          ),
                        ),
                      )
                    : GlassSwipeActionScope(
                        child: ListView(
                        padding: EdgeInsets.zero,
                        children: <Widget>[
                          GlassGroupedSection(
                            surfaceStyle: GlassSurfaceStyle.solid,
                            children: <Widget>[
                              for (final Conversation conv in list)
                                _ConversationRow(
                                  conversation: conv,
                                  controller: controller,
                                  isCurrent: conv.id == controller.currentId,
                                  onOpen: () async {
                                    await controller.openConversation(conv.id);
                                    if (sheetContext.mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.conversation,
    required this.controller,
    required this.isCurrent,
    required this.onOpen,
  });

  final Conversation conversation;
  final AppController controller;
  final bool isCurrent;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;

    return Pressable(
      onLongPress: () => _showActions(context),
      child: Container(
        color: isCurrent
            ? (dark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.03))
            : Colors.transparent,
        child: GlassListTile(
          trailingSwipeActions: <GlassSwipeAction>[
            GlassSwipeAction(
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              label: const Text('删除'),
              isDestructive: true,
              onTap: () => controller.deleteConversation(conversation.id),
            ),
          ],
          onDismissed: () => controller.deleteConversation(conversation.id),
          leading: Icon(
            conversation.pinned
                ? Icons.push_pin_rounded
                : Icons.chat_bubble_outline_rounded,
            size: 19,
            color: conversation.pinned
                ? scheme.primary
                : scheme.onSurface.withValues(alpha: 0.6),
          ),
          title: Text(
            conversation.displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          trailing: GlassPullDownButton(
            icon: Icon(
              Icons.more_horiz_rounded,
              size: 19,
              color: scheme.onSurface.withValues(alpha: 0.55),
            ),
            items: <GlassMenuItem>[
              GlassMenuItem(
                title: '重命名',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onTap: () => _rename(context),
              ),
              GlassMenuItem(
                title: conversation.pinned ? '取消置顶' : '置顶',
                icon: Icon(
                  conversation.pinned
                      ? Icons.push_pin_outlined
                      : Icons.push_pin_rounded,
                  size: 18,
                ),
                onTap: () =>
                    controller.pinConversation(conversation.id, !conversation.pinned),
              ),
              GlassMenuItem(
                title: '删除',
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                isDestructive: true,
                onTap: () => _delete(context),
              ),
            ],
          ),
          onTap: onOpen,
        ),
      ),
    );
  }

  Future<void> _showActions(BuildContext context) async {
    final ColorScheme scheme = Theme.of(context).colorScheme;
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
                icon: Icons.edit_outlined,
                label: '重命名',
                onTap: () {
                  Navigator.of(ctx).pop();
                  _rename(context);
                },
              ),
              _SheetAction(
                icon: conversation.pinned
                    ? Icons.push_pin_outlined
                    : Icons.push_pin_rounded,
                label: conversation.pinned ? '取消置顶' : '置顶',
                onTap: () {
                  Navigator.of(ctx).pop();
                  controller.pinConversation(conversation.id, !conversation.pinned);
                },
              ),
              _SheetAction(
                icon: Icons.delete_outline_rounded,
                label: '删除',
                destructive: true,
                onTap: () {
                  Navigator.of(ctx).pop();
                  _delete(context);
                },
              ),
              const SizedBox(height: 4),
              Text(
                conversation.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: scheme.onSurface.withValues(alpha: 0.4)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final TextEditingController edit = TextEditingController(
      text: conversation.title,
    );
    final String? next = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('重命名对话'),
        content: TextField(
          controller: edit,
          autofocus: true,
          decoration: const InputDecoration(hintText: '对话名称'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(edit.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (next != null && next.trim().isNotEmpty) {
      await controller.renameConversation(conversation.id, next);
    }
  }

  Future<void> _delete(BuildContext context) async {
    await GlassDialog.show<void>(
      context: context,
      title: '删除这条对话？',
      message: '删除后无法恢复。',
      actions: <GlassDialogAction>[
        GlassDialogAction(
          label: '取消',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: '删除',
          isDestructive: true,
          onPressed: () {
            Navigator.of(context).pop();
            controller.deleteConversation(conversation.id);
          },
        ),
      ],
    );
  }
}


class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Brightness b = Theme.of(context).brightness;
    final Color surface = b == Brightness.dark ? const Color(0xFF1A1B1E) : const Color(0xFFF5F6F8);
    final Color divider = b == Brightness.dark ? const Color(0xFF2E2F33) : const Color(0xFFE4E6EB);
    final Color fg = destructive
        ? const Color(0xFFE5484D)
        : (b == Brightness.dark ? const Color(0xFFECECEC) : const Color(0xFF1A1B1E));

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: divider),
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
