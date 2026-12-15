import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../creatures.dart';
import '../theme.dart';

/// Hedefin hangi oranında denize kim katılır.
const visitors = [
  (at: .2, name: 'balık sürüsü'),
  (at: .4, name: 'palyaço balıkları'),
  (at: .6, name: 'denizanaları'),
  (at: .8, name: 'kaplumbağa'),
  (at: 1.0, name: 'balina'),
];

/// Su içildikçe yükselen ve canlanan deniz. Gökyüzü günün saatini izler.
class SeaScene extends StatefulWidget {
  const SeaScene({
    super.key,
    required this.progress,
    required this.time,
    this.residents = const [],
  });

  /// İçilen miktar / hedef.
  final double progress;
  final DateTime time;

  /// Akvaryumda kazanılıp denizde gösterilen canlılar.
  final List<Creature> residents;

  @override
  State<SeaScene> createState() => _SeaSceneState();
}

class _SeaSceneState extends State<SeaScene>
    with SingleTickerProviderStateMixin {
  final _t = ValueNotifier<double>(20);
  double _splashAt = -10;
  late final Ticker _ticker = createTicker(
    (d) => _t.value = 20 + d.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(SeaScene old) {
    super.didUpdateWidget(old);
    if (widget.progress > old.progress && _ticker.isActive) {
      _splashAt = _t.value;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final dim = Theme.of(context).brightness == Brightness.dark;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: min(widget.progress, 1.0)),
      duration: Duration(milliseconds: still ? 0 : 1600),
      curve: const Interval(.25, 1, curve: Curves.easeOutCubic),
      builder: (context, p, _) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _SeaPainter(
            t: _t,
            p: p,
            hour: widget.time.hour + widget.time.minute / 60,
            splashAt: _splashAt,
            dim: dim,
            residents: widget.residents,
          ),
        ),
      ),
    );
  }
}

const _sky = [
  (0.0, Color(0xFF0A1136), Color(0xFF142759), Color(0xFF28497F)),
  (5.0, Color(0xFF151F4E), Color(0xFF3A407B), Color(0xFF8B6B94)),
  (7.0, Color(0xFF2A5799), Color(0xFF7286BB), Color(0xFFF4B58C)),
  (10.0, Color(0xFF1765AB), Color(0xFF3488C6), Color(0xFF97D2E7)),
  (16.0, Color(0xFF1765AB), Color(0xFF3F86BF), Color(0xFFB5D6DC)),
  (19.0, Color(0xFF383D7E), Color(0xFFA55A86), Color(0xFFF79C6C)),
  (21.0, Color(0xFF0F1946), Color(0xFF22366F), Color(0xFF4B5691)),
  (24.0, Color(0xFF0A1136), Color(0xFF142759), Color(0xFF28497F)),
];

class _SeaPainter extends CustomPainter {
  _SeaPainter({
    required this.t,
    required this.p,
    required this.hour,
    required this.splashAt,
    required this.dim,
    required this.residents,
  }) : super(repaint: t);

  final ValueNotifier<double> t;
  final double p, hour, splashAt;
  final bool dim;
  final List<Creature> residents;

  /// 0: gündüz, 1: gece.
  double get _night {
    if (hour < 5 || hour > 21) return 1;
    if (hour < 7.5) return (7.5 - hour) / 2.5;
    if (hour > 18.5) return (hour - 18.5) / 2.5;
    return 0;
  }

  double _wave(double x, double w, double amp, double speed, double shift) {
    final a = x / w * 2 * pi;
    return sin(a * 1.1 + t.value * speed + shift) * amp +
        sin(a * 2.3 - t.value * speed * .7 + shift * 2) * amp * .4;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, now = t.value;
    final surface = h * (1 - (.17 + p * .62));
    final floor = h - 46;
    canvas.clipRect(Offset.zero & size);

    _paintSky(canvas, size, surface);

    // Arkadaki iki dalga katmanı.
    for (final (lift, color, speed, shift) in [
      (20.0, const Color(0xFF6CC5D2), .5, 2.0),
      (10.0, const Color(0xFF2FA0B3), .7, 4.2),
    ]) {
      canvas.drawPath(
        _water(size, surface - lift, 8, speed, shift),
        Paint()
          ..color = Color.lerp(
            color,
            const Color(0xFF1B3F6B),
            _night * .75,
          )!.withValues(alpha: .75),
      );
    }

    final sea = _water(size, surface, 6, .9, 0);
    final top = Color.lerp(
      const Color(0xFF0C8197),
      const Color(0xFF0D4A70),
      _night,
    )!;
    canvas.drawPath(
      sea,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, Color.lerp(top, seabed, .55)!, const Color(0xFF083149)],
          stops: const [0, .5, 1],
        ).createShader(Rect.fromLTRB(0, surface, w, h)),
    );

    canvas.save();
    canvas.clipPath(sea);
    _paintRays(canvas, size, surface);
    if (p > .985) _whale(canvas, size, surface, floor, _in(1.0));
    _paintFloor(canvas, size, floor);
    _paintLife(canvas, size, surface, floor);
    _paintResidents(canvas, size, surface, floor);
    _paintBubbles(canvas, size, surface, floor, now);
    canvas.restore();

    // Yüzeydeki ışık çizgisi.
    final crest = Path();
    for (double x = 0; x <= w + 6; x += 6) {
      final y = surface + _wave(x, w, 6, .9, 0);
      x == 0 ? crest.moveTo(x, y) : crest.lineTo(x, y);
    }
    canvas.drawPath(
      crest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white.withValues(alpha: .55 - _night * .25),
    );

    _paintSplash(canvas, size, surface, now - splashAt);
    if (dim) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF04101C).withValues(alpha: .16),
      );
    }
  }

  double _in(double at, [double span = .012]) =>
      ((p - at + span) / span).clamp(0.0, 1.0);

  Path _water(Size s, double y, double amp, double speed, double shift) {
    final path = Path()..moveTo(0, s.height);
    for (double x = 0; x <= s.width + 6; x += 6) {
      path.lineTo(x, y + _wave(x, s.width, amp, speed, shift));
    }
    return path
      ..lineTo(s.width + 6, s.height)
      ..close();
  }

  void _paintSky(Canvas canvas, Size size, double surface) {
    final i = _sky.lastIndexWhere((k) => k.$1 <= hour).clamp(0, 6);
    final a = _sky[i], b = _sky[i + 1];
    final f = ((hour - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
    final rect = Rect.fromLTWH(0, 0, size.width, size.height * .85);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(a.$2, b.$2, f)!,
            Color.lerp(a.$3, b.$3, f)!,
            Color.lerp(a.$4, b.$4, f)!,
          ],
          stops: const [0, .5, 1],
        ).createShader(rect),
    );

    if (_night > 0) {
      final r = Random(7);
      for (var i = 0; i < 60; i++) {
        final o = Offset(
          r.nextDouble() * size.width,
          r.nextDouble() * size.height * .6,
        );
        final blink = .55 + .45 * sin(t.value * (1 + r.nextDouble()) + i);
        canvas.drawCircle(
          o,
          .7 + r.nextDouble() * 1.3,
          Paint()..color = Colors.white.withValues(alpha: _night * blink * .8),
        );
      }
    }

    // Güneş ve ay yazıdan uzakta, sağ tarafta yükselip alçalır.
    final day = hour >= 6 && hour < 20;
    final arc = day
        ? (hour - 6) / 14
        : ((hour < 6 ? hour + 24 : hour) - 20) / 10;
    final c = Offset(
      size.width * .82,
      size.height * (.62 - .43 * sin(arc * pi).clamp(0.0, 1.0)),
    );
    final warm = day ? (1 - sin(arc * pi)).clamp(0.0, 1.0) : 0.0;
    final color = day
        ? Color.lerp(const Color(0xFFFFF0B8), const Color(0xFFFFB06B), warm)!
        : const Color(0xFFE9EEF9);
    canvas.drawCircle(
      c,
      90,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: day ? .5 : .28),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: 90)),
    );
    canvas.drawCircle(c, day ? 30 : 24, Paint()..color = color);
    if (!day) {
      final crater = Paint()..color = const Color(0xFFCBD5EA);
      canvas.drawCircle(c + const Offset(-7, -5), 5, crater);
      canvas.drawCircle(c + const Offset(6, 7), 3.5, crater);
    }

    for (final (seed, y, s) in const [(.1, .1, 1.0), (.75, .33, .7)]) {
      final x = ((seed + t.value * .006) % 1.4 - .2) * size.width;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: .22 - _night * .15);
      final cloud = Path();
      for (final (dx, dy, r) in const [
        (-30.0, 4.0, 15.0),
        (-8.0, -6.0, 22.0),
        (18.0, 0.0, 18.0),
        (38.0, 6.0, 12.0),
      ]) {
        cloud.addOval(
          Rect.fromCircle(
            center: Offset(x + dx * s, y * size.height + dy * s),
            radius: r * s,
          ),
        );
      }
      canvas.drawPath(cloud, paint);
    }
  }

  void _paintRays(Canvas canvas, Size size, double surface) {
    final depth = size.height - surface;
    for (var i = 0; i < 4; i++) {
      final x = size.width * (.3 + i * .24) + sin(t.value * .3 + i) * 14;
      final wide = 22.0 + i * 9;
      final ray = Path()
        ..moveTo(x, surface - 10)
        ..lineTo(x + wide, surface - 10)
        ..lineTo(x + wide - depth * .35 + 40, size.height)
        ..lineTo(x - depth * .35 - 20, size.height)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(
                alpha:
                    (.13 + .04 * sin(t.value * .8 + i * 2)) * (1 - _night * .7),
              ),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(0, surface, size.width, size.height)),
      );
    }
  }

  void _paintFloor(Canvas canvas, Size size, double floor) {
    Path dune(double y, double amp, double shift) {
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width + 8; x += 8) {
        path.lineTo(x, y + sin(x / size.width * 5 + shift) * amp);
      }
      return path
        ..lineTo(size.width + 8, size.height)
        ..close();
    }

    canvas.drawPath(
      dune(floor - 8, 12, 1),
      Paint()..color = const Color(0xFF12566D),
    );
    _weeds(canvas, size, floor);
    canvas.drawPath(dune(floor + 14, 8, 3.4), Paint()..color = seabed);
  }

  void _weeds(Canvas canvas, Size size, double floor) {
    final grow = .25 + .75 * (p / .5).clamp(0.0, 1.0);
    for (final (i, (x, tall, color)) in const [
      (.05, 105.0, Color(0xFF1C8C7C)),
      (.11, 74.0, Color(0xFF2FB08F)),
      (.17, 46.0, Color(0xFF1C8C7C)),
      (.8, 52.0, Color(0xFF2FB08F)),
      (.87, 120.0, Color(0xFF1C8C7C)),
      (.94, 84.0, Color(0xFF2FB08F)),
    ].indexed) {
      final base = Offset(size.width * x, floor + 22);
      final height = tall * grow;
      final sway = sin(t.value * .9 + i * 1.3) * 10 * grow;
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..cubicTo(
            base.dx - 14,
            base.dy - height * .35,
            base.dx + 14 + sway * .5,
            base.dy - height * .65,
            base.dx + sway,
            base.dy - height,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 8
          ..color = Color.lerp(color, seabed, _night * .35)!,
      );
    }
  }

  void _paintLife(Canvas canvas, Size size, double surface, double floor) {
    final w = size.width;
    double depth(double d) => surface + 34 + (floor - surface - 70) * d;
    double swim(double seed, double speed) =>
        ((seed + t.value * speed) % 1.4 - .2) * w;

    // Üç balık hep denizdedir; %20'den sonra sürü içtikçe kalabalıklaşır.
    const silver = Color(0xFFBFEAF0);
    final trio = _lane(w, .2, .03, .1, .9);
    for (var i = 0; i < 3; i++) {
      _fish(
        canvas,
        Offset(
          trio.x + (i - 1) * 24,
          depth(.55) + (i - 1) * 10 + sin(t.value * 1.1 + i * 2) * 4,
        ),
        8,
        silver,
        trio.dir,
        1,
        i * 3,
      );
    }
    _school(
      canvas,
      w,
      count: 9,
      from: .2,
      full: .6,
      seed: 1.1,
      speed: .028,
      y: depth(.78),
      body: 9,
      color: silver,
    );
    _school(
      canvas,
      w,
      count: 8,
      from: .5,
      full: .9,
      seed: .6,
      speed: .024,
      y: depth(.28),
      body: 8,
      color: const Color(0xFFFFD866),
    );
    for (final (i, (seed, d, s)) in const [
      (.2, .45, 17.0),
      (.42, .6, 13.0),
      (.75, .52, 15.0),
      (.95, .36, 12.0),
      (1.15, .68, 14.0),
    ].indexed) {
      // İlk üçü %40'ta, diğerleri içtikçe gelir.
      final alpha = _in(i < 3 ? .4 : .4 + (i - 2) * .12);
      if (alpha == 0) continue;
      _fish(
        canvas,
        Offset(w - swim(seed, .028), depth(d) + sin(t.value + seed * 9) * 6),
        s,
        coral,
        -1,
        alpha,
        seed * 20,
        stripes: true,
      );
    }
    final jelly = _in(.6);
    if (jelly > 0) {
      for (final (x, d, s) in const [(.72, .3, 20.0), (.88, .5, 14.0)]) {
        final bob = sin(t.value * .8 + x * 10);
        _jelly(
          canvas,
          Offset(w * x + sin(t.value * .2) * 12, depth(d) + bob * 12),
          s * (1 + bob * .04),
          jelly,
        );
      }
    }
    final turtle = _in(.8);
    if (turtle > 0) {
      _turtle(
        canvas,
        Offset(swim(.75, .018), depth(.2) + sin(t.value * .6) * 8),
        turtle,
      );
    }
  }

  /// İki kenar arasında gidip gelen yüzüş. [dir] dönüşte yumuşakça çevrilir.
  ({double x, double dir}) _lane(
    double w,
    double seed,
    double speed,
    double from,
    double to,
  ) {
    final f = (seed + t.value * speed) % 2;
    final along = f < 1 ? f : 2 - f;
    final eased = along * along * (3 - 2 * along);
    final turn = min(along, 1 - along) / .04;
    final sign = f < 1 ? 1.0 : -1.0;
    return (
      x: w * (from + (to - from) * eased),
      dir: sign * turn.clamp(.15, 1.0),
    );
  }

  /// Üyeleri [from] ile [full] arasında tek tek katılan balık sürüsü.
  void _school(
    Canvas canvas,
    double w, {
    required int count,
    required double from,
    required double full,
    required double seed,
    required double speed,
    required double y,
    required double body,
    required Color color,
  }) {
    if (p < from - .02) return;
    final lane = _lane(w, seed, speed, .16, .84);
    for (var i = 0; i < count; i++) {
      // İlk yarısı birlikte gelir, gerisi sırayla.
      final at = from + (full - from) * max(0, i - count ~/ 2) / count * 2;
      final alpha = _in(at);
      if (alpha == 0) continue;
      final row = (i % 3) - 1;
      _fish(
        canvas,
        Offset(
          lane.x - lane.dir * ((i - (count - 1) / 2) * 13.0 + row.abs() * 5),
          y + row * 15 + (i % 2) * 5 + sin(t.value * 1.2 + i * 1.7) * 4,
        ),
        body * (.85 + (i * 7 % 4) * .08),
        color,
        lane.dir,
        alpha,
        i * 2.3,
      );
    }
  }

  void _fish(
    Canvas canvas,
    Offset o,
    double s,
    Color color,
    double dir,
    double alpha,
    double phase, {
    bool stripes = false,
  }) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.scale(dir * s / 10, s / 10);
    final paint = Paint()..color = color.withValues(alpha: alpha);
    final wag = sin(t.value * 7 + phase) * 3;
    canvas.drawPath(
      Path()
        ..moveTo(-11, 0)
        ..lineTo(-21, -7 + wag)
        ..quadraticBezierTo(-17, wag * .5, -21, 7 + wag)
        ..close(),
      paint,
    );
    final body = Path()
      ..moveTo(15, 0)
      ..cubicTo(8, -11, -6, -10, -14, 0)
      ..cubicTo(-6, 10, 8, 11, 15, 0);
    canvas.drawPath(body, paint);
    if (stripes) {
      canvas.save();
      canvas.clipPath(body);
      final white = Paint()..color = Colors.white.withValues(alpha: alpha);
      canvas.drawRect(const Rect.fromLTWH(2, -12, 4, 24), white);
      canvas.drawRect(const Rect.fromLTWH(-8, -12, 3.5, 24), white);
      canvas.restore();
    }
    canvas.drawCircle(
      const Offset(10, -2),
      1.6,
      Paint()..color = const Color(0xFF0B2E42).withValues(alpha: alpha),
    );
    canvas.restore();
  }

  void _jelly(Canvas canvas, Offset o, double s, double alpha) {
    const color = Color(0xFFF3B7D3);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * .12
      ..color = color.withValues(alpha: .65 * alpha);
    for (var i = -2; i <= 2; i++) {
      final path = Path()..moveTo(o.dx + i * s * .36, o.dy);
      for (var k = 1; k <= 8; k++) {
        path.lineTo(
          o.dx + i * s * .36 + sin(t.value * 2 + k * .8 + i) * s * .12,
          o.dy + k * s * .23,
        );
      }
      canvas.drawPath(path, line);
    }
    canvas.drawPath(
      Path()
        ..moveTo(o.dx - s, o.dy)
        ..cubicTo(
          o.dx - s,
          o.dy - s * 1.5,
          o.dx + s,
          o.dy - s * 1.5,
          o.dx + s,
          o.dy,
        )
        ..quadraticBezierTo(o.dx, o.dy + s * .35, o.dx - s, o.dy),
      Paint()..color = color.withValues(alpha: .85 * alpha),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: o + Offset(-s * .35, -s * .65),
        width: s * .5,
        height: s * .25,
      ),
      Paint()..color = Colors.white.withValues(alpha: .5 * alpha),
    );
  }

  void _turtle(Canvas canvas, Offset o, double alpha) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(sin(t.value * .6) * .06);
    final skin = Paint()
      ..color = const Color(0xFF9FD08A).withValues(alpha: alpha);
    final shell = Paint()
      ..color = const Color(0xFF4C8F62).withValues(alpha: alpha);
    final flap = sin(t.value * 1.8) * .45;
    void flipper(Offset at, double length, double angle) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(angle);
      canvas.drawOval(Rect.fromLTWH(-6, 0, 12, length), skin);
      canvas.restore();
    }

    flipper(const Offset(-20, 6), 18, .8 - flap * .5);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(36, -3), width: 22, height: 17),
      skin,
    );
    canvas.drawCircle(
      const Offset(40, -5),
      1.8,
      Paint()..color = const Color(0xFF0B2E42).withValues(alpha: alpha),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-30, 6)
        ..cubicTo(-24, -26, 22, -26, 30, 6)
        ..quadraticBezierTo(0, 16, -30, 6),
      shell,
    );
    final spot = Paint()
      ..color = const Color(0xFF74B57E).withValues(alpha: alpha);
    for (final (x, y, r) in const [
      (-13.0, -5.0, 5.0),
      (1.0, -9.0, 6.0),
      (15.0, -4.0, 5.0),
    ]) {
      canvas.drawCircle(Offset(x, y), r, spot);
    }
    flipper(const Offset(14, 5), 30, .5 + flap);
    canvas.restore();
  }

  void _whale(
    Canvas canvas,
    Size size,
    double surface,
    double floor,
    double alpha,
  ) {
    final x = ((.42 + t.value * .008) % 1.8 - .4) * size.width;
    final y = surface + (floor - surface) * .66 + sin(t.value * .5) * 10;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(sin(t.value * .5) * .03);
    canvas.scale(size.width / 400);
    final wag = sin(t.value * 1.1) * 10;
    final blue = Paint()
      ..color = const Color(0xFF3F7FA8).withValues(alpha: alpha);
    canvas.drawPath(
      Path()
        ..moveTo(-92, 2)
        ..quadraticBezierTo(-128, -2 + wag * .5, -138, -34 + wag)
        ..quadraticBezierTo(-154, -38 + wag, -168, -28 + wag)
        ..quadraticBezierTo(-156, -10 + wag, -142, -8 + wag)
        ..quadraticBezierTo(-160, 2 + wag, -166, 18 + wag)
        ..quadraticBezierTo(-130, 24 + wag * .5, -86, 26)
        ..close(),
      blue,
    );
    final body = Path()
      ..moveTo(-100, 12)
      ..cubicTo(-70, -42, 30, -62, 84, -30)
      ..cubicTo(112, -12, 112, 22, 84, 36)
      ..cubicTo(30, 54, -50, 46, -100, 12);
    canvas.drawPath(body, blue);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawOval(
      const Rect.fromLTRB(-50, 14, 130, 80),
      Paint()..color = const Color(0xFFD3E8EF).withValues(alpha: alpha),
    );
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF8FB9CB).withValues(alpha: alpha);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromLTRB(-30 + i * 8, 22 + i * 7, 130, 92),
        pi,
        1.5,
        false,
        groove,
      );
    }
    canvas.restore();
    canvas.drawCircle(
      const Offset(76, 4),
      3.6,
      Paint()..color = const Color(0xFF0B2E42).withValues(alpha: alpha),
    );
    canvas.save();
    canvas.translate(22, 30);
    canvas.rotate(.5 + sin(t.value * 1.1) * .2);
    canvas.drawOval(
      const Rect.fromLTWH(-10, 0, 20, 42),
      Paint()..color = const Color(0xFF32698D).withValues(alpha: alpha),
    );
    canvas.restore();
    canvas.restore();
  }

  void _paintResidents(Canvas canvas, Size size, double surface, double floor) {
    final w = size.width, now = t.value;
    final column = floor - surface;
    double depth(double d) => surface + 30 + (column - 60) * d;
    double swim(double seed, double speed) =>
        ((seed + now * speed) % 1.6 - .3) * w;
    // Yüzenler, sığ suda sıkışmasın diye deniz biraz yükselince gelir.
    final deep = p >= .3;
    for (final c in residents) {
      final (Offset at, double scale, bool flip, bool visible) = switch (c) {
        Creature.starfish => (Offset(w * .6, floor + 14), .34, false, true),
        Creature.octopus => (Offset(w * .4, floor - 14), .62, false, p >= .12),
        Creature.seahorse => (
          Offset(w * .26, depth(.72) + sin(now * .8) * 8),
          .55,
          false,
          deep,
        ),
        Creature.ray => (
          Offset(swim(.9, .022), depth(.88) + sin(now * .5) * 6),
          .75,
          false,
          deep,
        ),
        Creature.shark => (
          Offset(w - swim(.5, .03), depth(.38) + sin(now * .7) * 8),
          1.05,
          true,
          deep,
        ),
        Creature.dolphin => (
          Offset(swim(.2, .045), depth(.12) + sin(now * 1.3) * 12),
          .85,
          false,
          deep,
        ),
        Creature.narwhal => (
          Offset(w - swim(1.1, .02), depth(.58) + sin(now * .6) * 8),
          1.0,
          true,
          deep,
        ),
      };
      if (!visible) continue;
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(flip ? -scale : scale, scale);
      drawCreature(canvas, c, now);
      canvas.restore();
    }
  }

  void _paintBubbles(
    Canvas canvas,
    Size size,
    double surface,
    double floor,
    double now,
  ) {
    final r = Random(3);
    final burst = ((now - splashAt - .4) / 2.5).clamp(0.0, 1.0);
    for (var i = 0; i < 16; i++) {
      final speed = .07 + r.nextDouble() * .1;
      final f = (r.nextDouble() + now * speed) % 1;
      final x = r.nextDouble() * size.width + sin(now * 1.4 + i) * 6;
      _bubble(
        canvas,
        Offset(x, floor + (surface - floor) * f),
        1.5 + r.nextDouble() * 4,
        .5,
      );
    }
    if (burst > 0 && burst < 1) {
      for (var i = 0; i < 22; i++) {
        final dx = (r.nextDouble() - .5) * 150 * (.4 + burst);
        final deep = 20 + r.nextDouble() * 150;
        final y = surface + deep * sin(burst * pi);
        _bubble(
          canvas,
          Offset(size.width * .62 + dx, y),
          2 + r.nextDouble() * 6,
          1 - burst,
        );
      }
    }
  }

  void _bubble(Canvas canvas, Offset o, double r, double alpha) {
    canvas.drawCircle(
      o,
      r,
      Paint()..color = Colors.white.withValues(alpha: alpha * .25),
    );
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: alpha),
    );
  }

  void _paintSplash(Canvas canvas, Size size, double surface, double age) {
    if (age < 0 || age > 1.8) return;
    final x = size.width * .62;
    const fall = .45;
    if (age < fall) {
      final f = age / fall;
      final y = surface * f * f;
      canvas.drawPath(
        Path()
          ..moveTo(x, y - 34)
          ..cubicTo(x + 4, y - 20, x + 13, y - 12, x + 13, y)
          ..arcToPoint(Offset(x - 13, y), radius: const Radius.circular(13))
          ..cubicTo(x - 13, y - 12, x - 4, y - 20, x, y - 34),
        Paint()..color = const Color(0xFFD6F5FA),
      );
      return;
    }
    final f = (age - fall) / (1.8 - fall);
    for (var i = 0; i < 3; i++) {
      final g = (f * 1.4 - i * .18).clamp(0.0, 1.0);
      if (g == 0 || g == 1) continue;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, surface + 4),
          width: 190 * g,
          height: 30 * g,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white.withValues(alpha: (1 - g) * .8),
      );
    }
    for (var i = -3; i <= 3; i++) {
      final g = f * 1.8;
      if (g > 1 || i == 0) continue;
      canvas.drawCircle(
        Offset(x + i * 24 * g, surface - sin(g * pi) * (64 - i.abs() * 11)),
        4.5 * (1 - g * .5),
        Paint()..color = const Color(0xFFD6F5FA).withValues(alpha: 1 - g),
      );
    }
  }

  @override
  bool shouldRepaint(_SeaPainter old) =>
      old.p != p ||
      old.hour != hour ||
      old.splashAt != splashAt ||
      old.dim != dim ||
      !listEquals(old.residents, residents);
}
