import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A single focal surface. The fine orbit lines are decorative, never a chart.
class StudioBanner extends StatelessWidget {
  const StudioBanner({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    final contrast = MediaQuery.highContrastOf(context);
    final end = Color.lerp(
      Studio.ink,
      c.blue,
      contrast
          ? .18
          : (Theme.of(context).brightness == Brightness.dark ? .32 : .82),
    )!;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Studio.ink, end],
        ),
        border: Border.all(color: contrast ? c.border : end),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _Orbits(
            Directionality.of(context) == TextDirection.rtl,
            contrast,
          ),
          child: Padding(
            padding: padding,
            child: IconTheme(
              data: const IconThemeData(color: Studio.paper),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Studio.paper),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Orbits extends CustomPainter {
  const _Orbits(this.rtl, this.contrast);
  final bool rtl, contrast;
  @override
  void paint(Canvas canvas, Size size) {
    if (contrast) return;
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.translate(size.width * .93, size.height * .15);
    canvas.rotate(-.75);
    final pen = Paint()
      ..color = Studio.paper.withValues(alpha: .115)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 6; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 205 + i * 26,
          height: 69 + i * 23,
        ),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Orbits old) => rtl != old.rtl || contrast != old.contrast;
}

class StudioIcon extends StatelessWidget {
  const StudioIcon(this.icon, {super.key, this.tone, this.size = 44});
  final IconData icon;
  final Color? tone;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    final color = tone ?? c.blue;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: .1), c.surface),
        borderRadius: BorderRadius.circular(size * .31),
      ),
      child: Icon(icon, color: color, size: size * .52),
    );
  }
}
