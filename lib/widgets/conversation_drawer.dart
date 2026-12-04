import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/deepseek_theme.dart';
import '../state/app_controller.dart';
import '../widgets/pressable.dart';
import '../models/conversation.dart';

/// 会话列表：iOS 底部弹层观感。
Future<void> showConversationDrawer(BuildContext context, AppController controller) {
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (BuildContext ctx) {
      final DSColors d = DSColors.of(ctx);
      final double h = MediaQuery.sizeOf(ctx).height;
      return Container(
        height: h * 0.72,
        decoration: BoxDecoration(
          color: d.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          border: Border.all(color: d.divider, width: 0.5),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              // 抓手
              Container(
                width: 36,
                height: 5,
                margin: const EdgeInsets.only(top: 8, bottom: 6),
                decoration: BoxDecoration(
                  color: d.divider,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
                child: Row(
                  children: <Widget>[
                    Text(
                      '全部对话',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: d.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(40, 40),
                      onPressed: () async {
                        await controller.newConversation();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Icon(Icons.add_rounded, size: 24, color: DSColors.blue),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (BuildContext context, Widget? _) {
                    final List<Conversation> list = controller.conversations;
                    if (list.isEmpty) {
                      return Center(
                        child: Text(
                          '还没有对话',
                          style: TextStyle(fontSize: 14, color: d.textTertiary),
                        ),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: <Widget>[
                        Container(
                          decoration: BoxDecoration(
                            color: d.surface1,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: d.divider, width: 0.5),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: <Widget>[
                              for (int i = 0; i < list.length; i++) ...<Widget>[
                                if (i > 0)
                                  Divider(height: 0.5, thickness: 0.5, color: d.divider),
                                _Row(
                                  colors: d,
                                  conversation: list[i],
                                  current: list[i].id == controller.currentId,
                                  onOpen: () async {
                                    await controller.openConversation(list[i].id);
                                    if (ctx.mounted) Navigator.of(ctx).pop();
                                  },
                                  onLongPress: () => _actions(ctx, controller, list[i]),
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
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Row extends StatelessWidget {
  const _Row({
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: <Widget>[
              Icon(
                conversation.pinned ? Icons.push_pin_rounded : Icons.chat_bubble_outline_rounded,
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
                    fontSize: 15,
                    color: colors.textPrimary,
                    fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (current)
                const Icon(Icons.check_rounded, size: 18, color: DSColors.blue),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _actions(BuildContext context, AppController controller, Conversation conv) async {
  final DSColors d = DSColors.of(context);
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
    return;
  }
  if (action == 'delete') {
    await controller.deleteConversation(conv.id);
    return;
  }
  if (action == 'rename') {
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
  // 防止未使用告警
  d.textPrimary;
}
