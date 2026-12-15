import 'package:flutter/material.dart';

import '../creatures.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/porthole.dart';

/// Seriyle kazanılan canlıların koleksiyonu. Her temada su altıdır.
class AquariumScreen extends StatelessWidget {
  const AquariumScreen(this.store, {super.key});
  final AppStore store;

  String _subtitle(List<Creature> earned) {
    if (earned.length == Creature.values.length) {
      return 'Tüm canlıları topladın.';
    }
    final next = Creature.values[earned.length];
    final left = next.days - store.streak;
    return 'Sıradaki ${next.label}. $left gün üst üste hedefini tamamla.';
  }

  @override
  Widget build(BuildContext context) {
    final earned = Creature.earned(store.longestStreak);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C6C82), Color(0xFF07293D)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text(
              '${earned.length} / ${Creature.values.length} canlı',
              style: const TextStyle(
                fontFamily: display,
                fontSize: 40,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _subtitle(earned),
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            LayoutBuilder(
              builder: (context, box) {
                final size = (box.maxWidth - 20) / 2;
                return Wrap(
                  spacing: 20,
                  runSpacing: 24,
                  children: [
                    for (final c in Creature.values)
                      SizedBox(
                        width: size,
                        child: _tile(
                          context,
                          c,
                          size * .88,
                          earned.contains(c),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, Creature c, double size, bool earned) {
    final lit = !store.resting.contains(c.name);
    final status = earned
        ? (lit ? 'Denizinde yüzüyor' : 'Dinleniyor')
        : '${c.days} günlük seri';
    return Semantics(
      button: earned,
      label: '${c.label}. $status',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: earned ? () => showCreature(context, store, c) : null,
        child: Column(
          children: [
            Porthole(c, size: size, earned: earned, lit: lit),
            const SizedBox(height: 8),
            FittedBox(
              child: Text(
                c.label,
                style: const TextStyle(
                  fontFamily: display,
                  fontSize: 20,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              status,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB9DCE6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Canlının ayrıntısı; [isNew] ise kazanma kutlaması olarak açılır.
Future<void> showCreature(
  BuildContext context,
  AppStore store,
  Creature c, {
  bool isNew = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) {
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: isNew ? .3 : 1, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: Porthole(c, size: 200),
            ),
            const SizedBox(height: 20),
            Text(
              isNew ? '${c.label} denizine katıldı' : c.label,
              textAlign: TextAlign.center,
              style: text.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              isNew ? '${c.days} günlük serinle kazandın. ${c.fact}' : c.fact,
              textAlign: TextAlign.center,
              style: text.bodyMedium!.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 16),
            if (isNew)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Harika'),
                ),
              )
            else
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Denizimde yüzsün', style: text.titleMedium),
                value: !store.resting.contains(c.name),
                onChanged: (_) => store.toggleResting(c.name),
              ),
          ],
        ),
      ),
    );
  },
);
