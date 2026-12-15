import 'dart:math';

import 'package:flutter/material.dart';

/// Seriyle kazanılan canlılar. Bir kez kazanılan, seri bozulsa da kalır.
enum Creature {
  starfish(1, 'Denizyıldızı', 'Kopan kolunun yerine yenisini çıkarabilir.'),
  seahorse(3, 'Denizatı', 'Yavruları anne değil, baba taşır.'),
  octopus(7, 'Ahtapot', 'Üç kalbi vardır.'),
  ray(14, 'Vatoz', 'Kuma gömülüp saklanır.'),
  shark(30, 'Köpekbalığı', 'Ataları dinozorlardan daha eskidir.'),
  dolphin(60, 'Yunus', 'Arkadaşlarına ıslıkla seslenir.'),
  narwhal(100, 'Denizgergedanı', 'Boynuz sandığın şey aslında bir diştir.');

  const Creature(this.days, this.label, this.fact);

  /// Kazanmak için gereken üst üste hedef günü.
  final int days;
  final String label, fact;

  static List<Creature> earned(int streak) => [
    for (final c in values)
      if (streak >= c.days) c,
  ];
}

const _ink = Color(0xFF0B2E42);

Paint _fill(int c) => Paint()..color = Color(c);

/// Canlıyı merkezi (0,0) olan, yaklaşık 100 birimlik alana çizer.
void drawCreature(Canvas canvas, Creature c, double t) {
  switch (c) {
    case Creature.starfish:
      _starfish(canvas, t);
    case Creature.seahorse:
      _seahorse(canvas, t);
    case Creature.octopus:
      _octopus(canvas, t);
    case Creature.ray:
      _ray(canvas, t);
    case Creature.shark:
      _shark(canvas, t);
    case Creature.dolphin:
      _dolphin(canvas, t);
    case Creature.narwhal:
      _narwhal(canvas, t);
  }
}

void _eye(Canvas canvas, Offset o, double r) {
  canvas.drawCircle(o, r, Paint()..color = _ink);
  canvas.drawCircle(
    o + Offset(r * .3, -r * .35),
    r * .35,
    Paint()..color = Colors.white,
  );
}

void _smile(Canvas canvas, Offset o, double w) => canvas.drawArc(
  Rect.fromCenter(center: o, width: w, height: w * .8),
  .3,
  pi - .6,
  false,
  Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..color = _ink,
);

void _starfish(Canvas canvas, double t) {
  canvas.save();
  canvas.rotate(sin(t * .5) * .08);
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final a = -pi / 2 + i * pi / 5;
    final r = i.isEven ? 40.0 : 19.0;
    final o = Offset(cos(a) * r, sin(a) * r);
    i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
  }
  path.close();
  canvas.drawPath(path, _fill(0xFFFFB347));
  canvas.drawPath(
    path,
    _fill(0xFFFFB347)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 13,
  );
  for (var i = 0; i < 5; i++) {
    final a = -pi / 2 + i * 2 * pi / 5;
    for (final (r, s) in const [(24.0, 3.2), (35.0, 2.4)]) {
      canvas.drawCircle(Offset(cos(a) * r, sin(a) * r), s, _fill(0xFFE8862E));
    }
  }
  _eye(canvas, const Offset(-7, -3), 3.2);
  _eye(canvas, const Offset(7, -3), 3.2);
  _smile(canvas, const Offset(0, 4), 10);
  canvas.restore();
}

void _seahorse(Canvas canvas, double t) {
  canvas.save();
  canvas.rotate(sin(t * .9) * .07);
  final body = _fill(0xFFF6C945);
  final dark = _fill(0xFFD99A22);
  // Sırt yüzgeci
  canvas.save();
  canvas.translate(-13, 2);
  canvas.scale(1 + sin(t * 9) * .12, 1);
  canvas.drawOval(const Rect.fromLTRB(-15, -13, 6, 13), dark);
  canvas.restore();
  // Kıvrık kuyruk
  canvas.drawPath(
    Path()
      ..moveTo(-2, 14)
      ..cubicTo(-4, 34, 4, 44, 12, 40)
      ..cubicTo(20, 35, 12, 26, 8, 32),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8
      ..color = body.color,
  );
  canvas.drawPath(
    Path()
      ..moveTo(-6, -28)
      ..cubicTo(-20, -10, -14, 16, -4, 24)
      ..cubicTo(8, 22, 20, 4, 8, -12)
      ..cubicTo(6, -18, 8, -22, 10, -26)
      ..close(),
    body,
  );
  for (final y in const [-4.0, 4.0, 12.0]) {
    canvas.drawLine(
      Offset(0, y),
      Offset(11 - (y - 4).abs() * .3, y),
      Paint()
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = dark.color,
    );
  }
  // Baş, burun, taç
  for (final x in const [-7.0, 0.0, 7.0]) {
    canvas.drawCircle(Offset(x, -45 + x.abs() * .3), 4, dark);
  }
  canvas.drawCircle(const Offset(0, -32), 13, body);
  canvas.drawRRect(
    RRect.fromLTRBR(6, -34, 28, -26, const Radius.circular(4)),
    body,
  );
  _eye(canvas, const Offset(4, -35), 3.4);
  canvas.restore();
}

void _octopus(Canvas canvas, double t) {
  final arm = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 10;
  for (var i = 0; i < 6; i++) {
    final x = -25.0 + i * 10;
    final out = (i - 2.5) * 9;
    final wave = sin(t * 1.6 + i) * 5;
    arm.color = Color(i.isEven ? 0xFFB5509C : 0xFFCC68B2);
    canvas.drawPath(
      Path()
        ..moveTo(x, 8)
        ..cubicTo(
          x + out * .2,
          24,
          x + out + wave,
          22,
          x + out * 1.1,
          38 + wave,
        )
        ..quadraticBezierTo(
          x + out * 1.2,
          45,
          x + out * 1.1 + out.sign * 8,
          42 + wave * .5,
        ),
      arm,
    );
  }
  canvas.drawPath(
    Path()
      ..moveTo(-30, 14)
      ..cubicTo(-46, -50, 46, -50, 30, 14)
      ..quadraticBezierTo(0, 26, -30, 14),
    _fill(0xFFCC68B2),
  );
  for (final (x, y, r) in const [
    (-14.0, -24.0, 4.0),
    (-4.0, -30.0, 2.8),
    (16.0, -22.0, 3.4),
  ]) {
    canvas.drawCircle(Offset(x, y), r, _fill(0xFFE59ACF));
  }
  _eye(canvas, const Offset(-11, -4), 5);
  _eye(canvas, const Offset(11, -4), 5);
  _smile(canvas, const Offset(0, 5), 12);
}

void _ray(Canvas canvas, double t) {
  final flap = sin(t * 1.5) * 10;
  canvas.drawPath(
    Path()
      ..moveTo(-18, 2)
      ..quadraticBezierTo(-38, 4 + flap * .4, -54, -4 + flap * .6),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5
      ..color = const Color(0xFF6E86C9),
  );
  canvas.drawPath(
    Path()
      ..moveTo(36, 0)
      ..cubicTo(26, -10, 14, -18, -2, -38 + flap)
      ..cubicTo(-10, -22, -16, -10, -24, 0)
      ..cubicTo(-16, 10, -10, 22, -2, 38 - flap)
      ..cubicTo(14, 18, 26, 10, 36, 0),
    _fill(0xFF8FA5E3),
  );
  for (final (x, y, r) in const [
    (0.0, -14.0, 3.5),
    (-6.0, -2.0, 4.5),
    (2.0, 13.0, 3.5),
    (10.0, 2.0, 3.0),
    (-12.0, 8.0, 2.4),
  ]) {
    canvas.drawCircle(Offset(x, y), r, _fill(0xFFC5D2F7));
  }
  _eye(canvas, const Offset(24, -6), 2.8);
  _eye(canvas, const Offset(24, 6), 2.8);
}

void _shark(Canvas canvas, double t) {
  final wag = sin(t * 2.2) * 6;
  final gray = _fill(0xFF7F9DB0);
  canvas.drawPath(
    Path()
      ..moveTo(-34, 0)
      ..lineTo(-56, -22 + wag)
      ..quadraticBezierTo(-47, wag, -52, 15 + wag)
      ..close(),
    gray,
  );
  canvas.drawPath(
    Path()
      ..moveTo(-8, -13)
      ..quadraticBezierTo(-4, -28, -12, -36)
      ..quadraticBezierTo(8, -32, 14, -12)
      ..close(),
    gray,
  );
  final body = Path()
    ..moveTo(54, -3)
    ..cubicTo(34, -20, -10, -20, -42, 0)
    ..cubicTo(-12, 17, 28, 20, 46, 8)
    ..close();
  canvas.drawPath(body, gray);
  canvas.save();
  canvas.clipPath(body);
  canvas.drawOval(const Rect.fromLTRB(-30, 4, 64, 30), _fill(0xFFE6F0F4));
  canvas.restore();
  canvas.drawPath(
    Path()
      ..moveTo(8, 9)
      ..quadraticBezierTo(0, 22, -12, 29)
      ..quadraticBezierTo(-8, 16, -6, 9)
      ..close(),
    _fill(0xFF6A8799),
  );
  final gill = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF55707F);
  for (var i = 0; i < 3; i++) {
    canvas.drawLine(Offset(15.0 + i * 5, -6), Offset(13.0 + i * 5, 3), gill);
  }
  _eye(canvas, const Offset(37, -6), 3);
}

void _dolphin(Canvas canvas, double t) {
  canvas.save();
  canvas.rotate(sin(t * 1.3) * .12);
  final wag = sin(t * 2.6) * 5;
  final blue = _fill(0xFF5FA8D3);
  canvas.drawPath(
    Path()
      ..moveTo(-34, 8)
      ..quadraticBezierTo(-46, 4 + wag, -58, 10 + wag)
      ..quadraticBezierTo(-50, 15 + wag, -48, 18 + wag)
      ..quadraticBezierTo(-52, 24 + wag, -52, 30 + wag)
      ..quadraticBezierTo(-40, 24 + wag, -30, 14)
      ..close(),
    blue,
  );
  canvas.drawPath(
    Path()
      ..moveTo(-8, -17)
      ..quadraticBezierTo(-8, -30, -20, -36)
      ..quadraticBezierTo(2, -36, 12, -18)
      ..close(),
    blue,
  );
  final body = Path()
    ..moveTo(40, -6)
    ..cubicTo(30, -28, -14, -24, -40, 10)
    ..cubicTo(-14, 20, 18, 20, 36, 5)
    ..quadraticBezierTo(48, 6, 57, 2)
    ..quadraticBezierTo(56, -5, 40, -6);
  canvas.drawPath(body, blue);
  canvas.save();
  canvas.clipPath(body);
  canvas.drawOval(const Rect.fromLTRB(-24, 2, 48, 30), _fill(0xFFDDF0F8));
  canvas.restore();
  canvas.drawPath(
    Path()
      ..moveTo(12, 8)
      ..quadraticBezierTo(6, 22, -6, 28)
      ..quadraticBezierTo(-4, 16, -2, 8)
      ..close(),
    _fill(0xFF4588B3),
  );
  _eye(canvas, const Offset(31, -7), 3);
  canvas.restore();
}

void _narwhal(Canvas canvas, double t) {
  final wag = sin(t * 1.8) * 6;
  final body = _fill(0xFFA9BFD6);
  // Burgulu diş
  final tusk = Path()
    ..moveTo(34, -8)
    ..lineTo(62, -30)
    ..lineTo(39, -1)
    ..close();
  canvas.drawPath(tusk, _fill(0xFFFFF1CC));
  for (final f in const [.25, .5, .72]) {
    final o = Offset.lerp(const Offset(36, -5), const Offset(62, -30), f)!;
    canvas.drawLine(
      o + const Offset(-2, -2),
      o + const Offset(2, 2.5),
      Paint()
        ..strokeWidth = 1.6
        ..color = const Color(0xFFD9B978),
    );
  }
  canvas.drawPath(
    Path()
      ..moveTo(-34, 4)
      ..lineTo(-54, -14 + wag)
      ..quadraticBezierTo(-48, 4 + wag, -54, 20 + wag)
      ..close(),
    body,
  );
  final shape = Path()
    ..moveTo(44, 2)
    ..cubicTo(42, -26, -8, -30, -42, 4)
    ..cubicTo(-12, 28, 38, 26, 44, 2);
  canvas.drawPath(shape, body);
  canvas.save();
  canvas.clipPath(shape);
  canvas.drawOval(const Rect.fromLTRB(-26, 8, 52, 38), _fill(0xFFF0F5FA));
  for (final (x, y, r) in const [
    (-12.0, -10.0, 3.6),
    (0.0, -15.0, 2.8),
    (8.0, -7.0, 3.2),
    (-22.0, -2.0, 2.6),
    (-3.0, -3.0, 2.2),
  ]) {
    canvas.drawCircle(Offset(x, y), r, _fill(0xFF7E99B5));
  }
  canvas.restore();
  canvas.drawOval(const Rect.fromLTRB(0, 10, 14, 30), _fill(0xFF8FA9C4));
  _eye(canvas, const Offset(29, -3), 3.2);
  _smile(canvas, const Offset(37, 5), 8);
}
