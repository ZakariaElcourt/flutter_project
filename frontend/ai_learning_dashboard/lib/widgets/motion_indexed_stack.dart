import 'package:flutter/material.dart';

/// Animates the selected tab without replacing any of the tab subtrees.
class MotionIndexedStack extends StatefulWidget {
  const MotionIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<MotionIndexedStack> createState() => _MotionIndexedStackState();
}

class _MotionIndexedStackState extends State<MotionIndexedStack>
    with SingleTickerProviderStateMixin {
  // Mount a tab on first visit, then keep its forms and scroll position.
  late final Set<int> _visited = {widget.index};

  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );
  late final Animation<double> _opacity = _time.drive(
    Tween<double>(begin: .86, end: 1).chain(CurveTween(curve: Curves.easeOut)),
  );
  late final Animation<Offset> _offset = _time.drive(
    Tween<Offset>(
      begin: const Offset(0, .014),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOut)),
  );

  @override
  void didUpdateWidget(covariant MotionIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _visited.add(widget.index);
      if (MediaQuery.disableAnimationsOf(context)) {
        _time.value = 1;
      } else {
        _time.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return FadeTransition(
      opacity: reduced ? const AlwaysStoppedAnimation(1.0) : _opacity,
      child: SlideTransition(
        position: reduced ? const AlwaysStoppedAnimation(Offset.zero) : _offset,
        child: IndexedStack(
          index: widget.index,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              TickerMode(
                enabled: i == widget.index,
                child: _visited.contains(i)
                    ? widget.children[i]
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}
