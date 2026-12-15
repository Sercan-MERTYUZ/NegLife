import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../creatures.dart';

/// İçinde canlının yüzdüğü yuvarlak gemi penceresi. Kazanılmamış canlı
/// yalnızca karartı olarak görünür.
class Porthole extends StatefulWidget {
  const Porthole(
    this.creature, {
    super.key,
    required this.size,
    this.earned = true,
    this.lit = true,
  });
  final Creature creature;
  final double size;
  final bool earned;

  /// false: kazanıldı ama ana denizde gösterilmiyor.
  final bool lit;

  @override
  State<Porthole> createState() => _PortholeState();
}

class _PortholeState extends State<Porthole>
    with SingleTickerProviderStateMixin {
  final _t = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (d) => _t.value = d.inMicroseconds / 1e6,
  );

  void _sync() {
    final run = widget.earned && !MediaQuery.disableAnimationsOf(context);
    if (run && !_ticker.isActive) _ticker.start();
    if (!run && _ticker.isActive) _ticker.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Porthole old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: _PortholePainter(_t, widget.creature, widget.earned, widget.lit),
    ),
  );
}

class _PortholePainter extends CustomPainter {
  _PortholePainter(this.t, this.creature, this.earned, this.lit)
    : super(repaint: t);
  final ValueNotifier<double> t;
  final Creature creature;
  final bool earned, lit;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = earned ? const Color(0xFFFF8357) : const Color(0xFF2B5266),
    );
    final glass = Rect.fromCircle(center: c, radius: r * .88);
    canvas.drawOval(
      glass,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: earned
              ? const [Color(0xFF1C9DB2), Color(0xFF0B4A68)]
              : const [Color(0xFF12394F), Color(0xFF0A2A3E)],
        ).createShader(glass),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(glass));
    if (earned) {
      for (var i = 0; i < 5; i++) {
        final f = (i * .23 + t.value * (.06 + i * .012)) % 1;
        canvas.drawCircle(
          Offset(c.dx + (i * 37 % 100 / 50 - 1) * r * .7, c.dy + r - f * 2 * r),
          2.0 + i % 3,
          Paint()..color = Colors.white.withValues(alpha: .25),
        );
      }
    }
    canvas.translate(c.dx, c.dy + (earned ? sin(t.value) * r * .04 : 0));
    canvas.scale(r * 1.36 / 100);
    if (earned) {
      drawCreature(canvas, creature, t.value);
    } else {
      canvas.saveLayer(
        const Rect.fromLTRB(-80, -80, 80, 80),
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0xFF2B5F78),
            BlendMode.srcIn,
          ),
      );
      drawCreature(canvas, creature, 0);
      canvas.restore();
    }
    canvas.restore();
    if (earned && !lit) {
      canvas.drawOval(glass, Paint()..color = const Color(0x99062A40));
    }
    // Camın parlaması
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * .76),
      3.5,
      .8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * .05
        ..color = Colors.white.withValues(alpha: earned ? .5 : .15),
    );
  }

  @override
  bool shouldRepaint(_PortholePainter old) =>
      old.creature != creature || old.earned != earned || old.lit != lit;
}
