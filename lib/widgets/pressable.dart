import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// iOS 风格的按压反馈：按下轻微缩小 + 变淡，120ms 缓动。
///
/// iOS 原生没有 Material 水波纹，按钮反馈就是"按下去缩一点、暗一点"，
/// 这个组件把整套交互统一成这种手感。
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.94,
    this.opacity = 0.7,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// 长按回调。**抬手后**才触发，避免手指还按着时滑动误选二级菜单。
  final VoidCallback? onLongPress;
  final double scale;
  final double opacity;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  static const Duration _d = Duration(milliseconds: 120);

  void _set(bool v) {
    if (_down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (TapDownDetails _) => _set(true),
      onTapUp: widget.onTap == null ? null : (TapUpDetails _) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      onLongPressStart: widget.onLongPress == null
          ? null
          : (LongPressStartDetails _) {
              _set(true);
              // 长按生效的触感提示：手指还按着时就震一下，
              // 这样用户知道"松手会弹菜单"，不会误以为没反应
              HapticFeedback.mediumImpact();
            },
      // 抬手才触发，避免按住不放时滑动直接命中菜单项
      onLongPressUp: widget.onLongPress,
      onLongPressEnd: widget.onLongPress == null
          ? null
          : (LongPressEndDetails _) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: _d,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _down ? widget.opacity : 1,
          duration: _d,
          child: widget.child,
        ),
      ),
    );
  }
}
