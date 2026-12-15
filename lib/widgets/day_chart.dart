import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../store.dart';
import '../theme.dart';

/// Son yedi günün çubuk grafiği.
class WeekChart extends StatelessWidget {
  const WeekChart({
    super.key,
    required this.store,
    required this.selected,
    required this.onSelect,
  });
  final AppStore store;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = [for (var i = 6; i >= 0; i--) addDays(store.today, -i)];
    final totals = [for (final d in days) store.totalOn(d)];
    final top = max(store.goal, totals.reduce(max)) * 1.14;
    const labels = 34.0;

    return SizedBox(
      height: 230,
      child: LayoutBuilder(
        builder: (context, box) {
          final plot = box.maxHeight - labels;
          final goalY = plot * (1 - store.goal / top);
          return Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, d) in days.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: d == selected,
                        label:
                            '${DateFormat('d MMMM', 'tr').format(d)}, '
                            '${ml(totals[i])}',
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(d),
                          child: Column(
                            children: [
                              SizedBox(
                                height: plot,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 500),
                                    curve: Curves.easeOutCubic,
                                    width: 24,
                                    height: max(plot * totals[i] / top, 4),
                                    decoration: BoxDecoration(
                                      color: totals[i] == 0
                                          ? scheme.surfaceContainerHighest
                                          : store.reachedOn(d)
                                          ? scheme.primary
                                          : scheme.primary.withValues(
                                              alpha: .45,
                                            ),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              _DayLabel(
                                DateFormat('EEE', 'tr').format(d),
                                selected: d == selected,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                top: goalY,
                child: IgnorePointer(
                  child: Container(height: 1.5, color: scheme.onSurfaceVariant),
                ),
              ),
              Positioned(
                left: 0,
                top: max(goalY - 20, 0),
                child: IgnorePointer(
                  child: Text(
                    'Hedef ${ml(store.goal)}',
                    style: theme.textTheme.bodyMedium!.copyWith(
                      fontSize: 13,
                      height: 1.2,
                      backgroundColor: scheme.surfaceContainer,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel(this.text, {required this.selected});
  final String text;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 26,
      alignment: Alignment.center,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: ShapeDecoration(
        color: selected ? scheme.onSurface : Colors.transparent,
        shape: const StadiumBorder(),
      ),
      child: FittedBox(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? scheme.surface : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Her günün, içilen su kadar dolan bir damla kabarcığı olduğu ay takvimi.
class MonthBubbles extends StatelessWidget {
  const MonthBubbles({
    super.key,
    required this.store,
    required this.month,
    required this.selected,
    required this.onSelect,
    required this.onMonth,
  });
  final AppStore store;
  final DateTime month, selected;
  final ValueChanged<DateTime> onSelect, onMonth;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final today = store.today;
    final first = DateTime(month.year, month.month);
    final count = DateTime(month.year, month.month + 1, 0).day;
    final current = first == DateTime(today.year, today.month);
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Önceki ay',
              onPressed: () => onMonth(DateTime(month.year, month.month - 1)),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM y', 'tr').format(month),
                textAlign: TextAlign.center,
                style: text.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Sonraki ay',
              onPressed: current
                  ? null
                  : () => onMonth(DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final d in const [
              'Pzt',
              'Sal',
              'Çar',
              'Per',
              'Cum',
              'Cmt',
              'Paz',
            ])
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    d,
                    style: text.bodyMedium!.copyWith(fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: 6),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 1; i < first.weekday; i++) const SizedBox(),
            for (var i = 0; i < count; i++) _bubble(context, addDays(first, i)),
          ],
        ),
      ],
    );
  }

  Widget _bubble(BuildContext context, DateTime day) {
    final scheme = Theme.of(context).colorScheme;
    final future = day.isAfter(store.today);
    final p = (store.totalOn(day) / store.goalOn(day)).clamp(0.0, 1.0);
    return Semantics(
      button: !future,
      selected: day == selected,
      label:
          '${DateFormat('d MMMM', 'tr').format(day)}, '
          '${ml(store.totalOn(day))}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: future ? null : () => onSelect(day),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: CustomPaint(
            painter: _BubblePainter(
              fill: p,
              water: p >= 1
                  ? scheme.primary
                  : scheme.primary.withValues(alpha: .4),
              glass: future
                  ? Colors.transparent
                  : scheme.surfaceContainerHighest,
              ring: day == selected ? scheme.onSurface : null,
            ),
            child: Center(
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: p >= 1
                      ? scheme.onPrimary
                      : future
                      ? scheme.onSurfaceVariant.withValues(alpha: .6)
                      : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter({
    required this.fill,
    required this.water,
    required this.glass,
    this.ring,
  });
  final double fill;
  final Color water, glass;
  final Color? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 2;
    final c = size.center(Offset.zero);
    final circle = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(c, r, Paint()..color = glass);
    if (fill > 0) {
      canvas.save();
      canvas.clipPath(Path()..addOval(circle));
      final y = circle.bottom - circle.height * fill;
      final wave = fill >= 1 ? 0.0 : 3.0;
      canvas.drawPath(
        Path()
          ..moveTo(circle.left, y)
          ..quadraticBezierTo(c.dx - r / 2, y - wave, c.dx, y)
          ..quadraticBezierTo(c.dx + r / 2, y + wave, circle.right, y)
          ..lineTo(circle.right, circle.bottom)
          ..lineTo(circle.left, circle.bottom)
          ..close(),
        Paint()..color = water,
      );
      canvas.restore();
    }
    if (ring case final color?) {
      canvas.drawCircle(
        c,
        r + 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.fill != fill ||
      old.water != water ||
      old.glass != glass ||
      old.ring != ring;
}
