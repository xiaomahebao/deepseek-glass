import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/deepseek_theme.dart';
import '../models/conversation.dart';
import '../state/app_controller.dart';
import '../widgets/pressable.dart';

/// 历史：全部对话（顶层 tab 之一）。
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    return CupertinoPageScaffold(
      backgroundColor: c.canvas,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          '历史',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: () => controller.newConversation(),
          child: const Icon(Icons.add_rounded, size: 24, color: DSColors.blue),
        ),
        backgroundColor: c.canvas.withValues(alpha: 0.94),
        border: Border(bottom: BorderSide(color: c.divider, width: 0.5)),
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, Widget? _) {
          final List<Conversation> list = controller.conversations;
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.chat_bubble_outline_rounded, size: 36, color: c.textTertiary),
                  const SizedBox(height: 12),
                  Text('还没有对话', style: TextStyle(fontSize: 15, color: c.textSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    '在「对话」里开始第一次提问',
                    style: TextStyle(fontSize: DSType.meta, color: c.textTertiary),
                  ),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  color: c.surface1,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.divider, width: 0.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < list.length; i++) ...<Widget>[
                      if (i > 0) Divider(height: 0.5, thickness: 0.5, color: c.divider),
                      _HistoryRow(
                        colors: c,
                        conversation: list[i],
                        current: list[i].id == controller.currentId,
                        onOpen: () => controller.openConversation(list[i].id),
                        onLongPress: () => _actions(context, list[i]),
                        onDelete: () => controller.deleteConversation(list[i].id),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _actions(BuildContext context, Conversation conv) async {
    HapticFeedback.mediumImpact();
    final String? action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (BuildContext ctx) => CupertinoActionSheet(
        actions: <Widget>[
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop('rename'),
            child: const Text('重命名'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop('pin'),
            child: Text(conv.pinned ? '取消置顶' : '置顶'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop('delete'),
            child: const Text('删除'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('取消'),
        ),
      ),
    );
    if (action == null) return;

    if (action == 'pin') {
      await controller.pinConversation(conv.id, !conv.pinned);
    } else if (action == 'delete') {
      await controller.deleteConversation(conv.id);
    } else if (action == 'rename') {
      final TextEditingController edit = TextEditingController(text: conv.title);
      final String? name = await showCupertinoDialog<String>(
        context: context,
        builder: (BuildContext ctx) => CupertinoAlertDialog(
          title: const Text('重命名对话'),
          content: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CupertinoTextField(
              controller: edit,
              autofocus: true,
              placeholder: '对话名称',
              padding: const EdgeInsets.all(10),
            ),
          ),
          actions: <Widget>[
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(edit.text),
              child: const Text('保存'),
            ),
          ],
        ),
      );
      edit.dispose();
      if (name != null && name.trim().isNotEmpty) {
        await controller.renameConversation(conv.id, name.trim());
      }
    }
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.colors,
    required this.conversation,
    required this.current,
    required this.onOpen,
    required this.onLongPress,
    required this.onDelete,
  });

  final DSColors colors;
  final Conversation conversation;
  final bool current;
  final VoidCallback onOpen;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey<String>(conversation.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colors.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFFFFFF)),
      ),
      onDismissed: (_) => onDelete(),
      child: Pressable(
        onTap: onOpen,
        onLongPress: onLongPress,
        scale: 0.99,
        child: Container(
          color: current ? colors.blueSoft : Colors.transparent,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: <Widget>[
              Icon(
                conversation.pinned
                    ? Icons.push_pin_rounded
                    : Icons.chat_bubble_outline_rounded,
                size: 18,
                color: conversation.pinned ? DSColors.blue : colors.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  conversation.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: DSType.callout,
                    color: colors.textPrimary,
                    fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (current) const Icon(Icons.check_rounded, size: 18, color: DSColors.blue),
            ],
          ),
        ),
      ),
    );
  }
}
