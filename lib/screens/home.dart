import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../creatures.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/pour_sheet.dart';
import '../widgets/sea_scene.dart';
import '../widgets/vessel.dart';

Future<void> editCup(BuildContext context, AppStore store, int index) async {
  final v = await PourSheet.show(
    context,
    initial: store.cups[index],
    editing: true,
  );
  if (v != null) await store.setCup(index, v);
}

class HomeScreen extends StatelessWidget {
  const HomeScreen(this.store, {super.key});
  final AppStore store;

  String get _pace {
    final left = store.goal - store.todayTotal;
    if (left <= 0) return 'Bugünkü hedefini tamamladın';
    final behind = store.expectedByNow - store.todayTotal;
    return behind >= 100
        ? 'Bu saate göre ${ml(behind)} geridesin'
        : 'Temponu koruyorsun';
  }

  /// Denize sırada kimin geleceği.
  String get _next {
    for (final v in visitors) {
      final need = (store.goal * v.at).ceil() - store.todayTotal;
      if (need > 0) return '${ml(need)} sonra: ${v.name}';
    }
    return 'Balina seni görmeye geldi';
  }

  Future<void> _add(BuildContext context, int amount) async {
    final messenger = ScaffoldMessenger.of(context);
    final before = store.reachedToday;
    final adding = store.add(amount);
    !before && store.reachedToday
        ? HapticFeedback.heavyImpact()
        : HapticFeedback.lightImpact();
    messenger.clearSnackBars();
    if (store.lastHourTotal > AppStore.hourlyLimit) {
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 7),
          content: Text(
            'Son bir saatte ${ml(store.lastHourTotal)} içtin. '
            'Biraz ara ver, kısa sürede çok su içmek zararlı olabilir.',
          ),
        ),
      );
    }
    await adding;
  }

  Future<void> _custom(BuildContext context) async {
    final amount = await PourSheet.show(context);
    if (amount != null && context.mounted) await _add(context, amount);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: Stack(
          fit: StackFit.expand,
          children: [
            SeaScene(
              progress: store.todayTotal / store.goal,
              time: store.now,
              residents: [
                for (final c in Creature.earned(store.longestStreak))
                  if (!store.resting.contains(c.name)) c,
              ],
            ),
            SafeArea(bottom: false, child: _overlay()),
          ],
        ),
      ),
      _panel(context),
    ],
  );

  Widget _overlay() {
    const white = TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('d MMMM EEEE', 'tr').format(store.now),
                  style: white,
                ),
              ),
              if (store.streak > 0)
                _Pill(
                  color: coral,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        size: 18,
                        color: Color(0xFF3A1204),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${store.streak} gün',
                        style: white.copyWith(color: const Color(0xFF3A1204)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: Semantics(
              label:
                  'Bugün ${ml(store.todayTotal)} içtin. '
                  'Hedef ${ml(store.goal)}.',
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: store.todayTotal.toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Text(
                        number(v.round()),
                        style: const TextStyle(
                          fontFamily: display,
                          fontSize: 104,
                          height: .95,
                          letterSpacing: -2,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: [
                            Shadow(color: Color(0x40062A40), blurRadius: 16),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      '/ ${ml(store.goal)}',
                      style: const TextStyle(
                        fontFamily: display,
                        fontSize: 26,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        shadows: [
                          Shadow(color: Color(0x66062A40), blurRadius: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _Pill(child: Text(_pace, style: white.copyWith(fontSize: 15))),
          const SizedBox(height: 8),
          _Pill(child: Text(_next, style: white.copyWith(fontSize: 15))),
        ],
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final drinks = store.drinksOn(store.today);
    return ColoredBox(
      color: Color.alphaBlend(
        scheme.brightness == Brightness.dark
            ? const Color(0xFF04101C).withValues(alpha: .16)
            : Colors.transparent,
        seabed,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, (vessel, size)) in const [
                  (Vessel.cup, Size(46, 46)),
                  (Vessel.glass, Size(42, 54)),
                  (Vessel.bottle, Size(46, 66)),
                ].indexed)
                  Expanded(
                    child: _DrinkButton(
                      icon: VesselIcon(vessel, size: size),
                      label: ml(store.cups[i]),
                      onTap: () => _add(context, store.cups[i]),
                      onLongPress: () => editCup(context, store, i),
                    ),
                  ),
                Expanded(
                  child: _DrinkButton(
                    icon: CircleAvatar(
                      radius: 24,
                      backgroundColor: scheme.primary,
                      child: Icon(
                        Icons.add_rounded,
                        size: 30,
                        color: scheme.onPrimary,
                      ),
                    ),
                    label: 'Diğer',
                    onTap: () => _custom(context),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: 44,
              child: drinks.isEmpty
                  ? Center(
                      child: Text(
                        'Bir bardağa dokun, deniz yükselsin.',
                        style: text.bodyMedium,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Son içtiğin: ${ml(drinks.last.ml)}, '
                              '${DateFormat.Hm('tr').format(drinks.last.at)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: () => store.remove(drinks.last),
                            child: const Text('Geri al'),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child, this.color = const Color(0x80062A40)});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    child: child,
  );
}

/// Dokununca hafifçe basılıp yaylanan kap butonu.
class _DrinkButton extends StatefulWidget {
  const _DrinkButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
  });
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_DrinkButton> createState() => _DrinkButtonState();
}

class _DrinkButtonState extends State<_DrinkButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(22),
    onTap: widget.onTap,
    onLongPress: widget.onLongPress,
    onHighlightChanged: (v) => setState(() => _down = v),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: _down ? .86 : 1,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: SizedBox(
              height: 68,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: widget.icon,
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            child: Text(
              widget.label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    ),
  );
}
