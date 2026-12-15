import 'package:flutter/material.dart';

enum Vessel { cup, glass, bottle }

/// İçinde su olan kap çizimi. [fill] 0-1 arası doluluk.
class VesselIcon extends StatelessWidget {
  const VesselIcon(
    this.vessel, {
    super.key,
    this.fill = .7,
    this.size = const Size(40, 48),
  });
  final Vessel vessel;
  final double fill;
  final Size size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: size,
    painter: _VesselPainter(
      vessel,
      fill,
      Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _VesselPainter extends CustomPainter {
  _VesselPainter(this.vessel, this.fill, this.ink);
  final Vessel vessel;
  final double fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final stroke = (w * .06).clamp(2.2, 5.0);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = ink;
    late final Path body;
    late final double top, bottom;
    switch (vessel) {
      case Vessel.cup:
        (top, bottom) = (h * .38, h * .92);
        body = Path()
          ..moveTo(w * .1, top)
          ..lineTo(w * .74, top)
          ..lineTo(w * .7, h * .78)
          ..quadraticBezierTo(w * .68, bottom, w * .54, bottom)
          ..lineTo(w * .3, bottom)
          ..quadraticBezierTo(w * .16, bottom, w * .14, h * .78)
          ..close();
        canvas.drawArc(
          Rect.fromLTRB(w * .56, h * .46, w * .96, h * .76),
          -1.5,
          3.0,
          false,
          line,
        );
      case Vessel.glass:
        (top, bottom) = (h * .06, h * .95);
        body = Path()
          ..moveTo(w * .12, top)
          ..lineTo(w * .88, top)
          ..lineTo(w * .78, h * .88)
          ..quadraticBezierTo(w * .77, bottom, w * .68, bottom)
          ..lineTo(w * .32, bottom)
          ..quadraticBezierTo(w * .23, bottom, w * .22, h * .88)
          ..close();
      case Vessel.bottle:
        (top, bottom) = (h * .12, h * .96);
        body = Path()
          ..moveTo(w * .38, top)
          ..lineTo(w * .62, top)
          ..lineTo(w * .62, h * .22)
          ..quadraticBezierTo(w * .8, h * .3, w * .8, h * .42)
          ..lineTo(w * .8, h * .88)
          ..quadraticBezierTo(w * .8, bottom, w * .7, bottom)
          ..lineTo(w * .3, bottom)
          ..quadraticBezierTo(w * .2, bottom, w * .2, h * .88)
          ..lineTo(w * .2, h * .42)
          ..quadraticBezierTo(w * .2, h * .3, w * .38, h * .22)
          ..close();
        canvas.drawRRect(
          RRect.fromLTRBR(
            w * .34,
            h * .01,
            w * .66,
            h * .1,
            const Radius.circular(3),
          ),
          Paint()..color = coralCap,
        );
    }
    canvas.save();
    canvas.clipPath(body);
    final y = bottom - (bottom - top) * fill;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(w * .25, y - h * .05, w * .5, y)
        ..quadraticBezierTo(w * .75, y + h * .05, w, y)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF45C3D6), Color(0xFF0C7F95)],
        ).createShader(Rect.fromLTRB(0, y, w, h)),
    );
    canvas.restore();
    canvas.drawPath(body, line);
  }

  static const coralCap = Color(0xFFFF8357);

  @override
  bool shouldRepaint(_VesselPainter old) =>
      old.vessel != vessel || old.fill != fill || old.ink != ink;
}
