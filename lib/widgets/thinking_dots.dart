import 'package:flutter/material.dart';

/// 等待首个 token 时的三点呼吸动画。
class ThinkingDots extends StatefulWidget {
  const ThinkingDots({super.key, this.color});

  final Color? color;

  @override
  State<ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<ThinkingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = widget.color ?? Theme.of(context).colorScheme.onSurface;
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (reduceMotion) {
      return Text(
        '正在思考…',
        style: TextStyle(fontSize: 14, color: color.withValues(alpha: 0.6)),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(3, (int i) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? _) {
            final double t = (_controller.value + i * 0.22) % 1.0;
            final double wave = t < 0.5 ? t * 2 : (1 - t) * 2;
            return Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.25 + 0.55 * wave),
                shape: BoxShape.circle,
              ),
            );
          },
        );
      }),
    );
  }
}
