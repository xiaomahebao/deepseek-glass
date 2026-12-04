import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/deepseek_theme.dart';
import '../state/app_controller.dart';
import 'chat_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

/// 顶层导航：iOS 惯例的 tab bar（对话 / 历史 / 设置）。
///
/// `designing-for-ios.md`：顶层导航用 tab bar，tab 只做导航不做动作，
/// 少数几个、单词标签、选中态用强调色。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final DSColors c = DSColors.of(context);
    // 键盘弹出时收起 tab bar，把空间让给输入框
    final bool keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Column(
      children: <Widget>[
        Expanded(
          child: IndexedStack(
            index: _index,
            children: <Widget>[
              ChatScreen(controller: widget.controller),
              HistoryScreen(controller: widget.controller),
              SettingsScreen(controller: widget.controller, embedded: true),
            ],
          ),
        ),
        if (!keyboardOpen)
          Container(
            color: c.canvas.withValues(alpha: 0.96),
            child: SafeArea(
              top: false,
              child: CupertinoTabBar(
                currentIndex: _index,
                onTap: (int i) {
                  if (i == _index) return;
                  setState(() => _index = i);
                },
                backgroundColor: c.canvas.withValues(alpha: 0.96),
                activeColor: DSColors.blue,
                inactiveColor: c.textTertiary,
                border: Border(top: BorderSide(color: c.divider, width: 0.5)),
                items: const <BottomNavigationBarItem>[
                  BottomNavigationBarItem(
                    icon: Icon(Icons.chat_bubble_outline_rounded),
                    activeIcon: Icon(Icons.chat_bubble_rounded),
                    label: '对话',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.history_rounded),
                    activeIcon: Icon(Icons.history_rounded),
                    label: '历史',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.settings_outlined),
                    activeIcon: Icon(Icons.settings_rounded),
                    label: '设置',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
