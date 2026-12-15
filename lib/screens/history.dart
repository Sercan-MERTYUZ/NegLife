import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets/day_chart.dart';
import '../widgets/section.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen(this.store, {super.key});
  final AppStore store;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _month = false;
  late DateTime _selected = widget.store.today;
  late DateTime _shown = DateTime(_selected.year, _selected.month);

  void _select(DateTime d) => setState(() => _selected = d);

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final text = Theme.of(context).textTheme;
    final week = [
      for (var i = 0; i < 7; i++) addDays(store.today, -i),
    ].where((d) => store.totalOn(d) > 0);
    final average = week.isEmpty
        ? 0
        : week.fold(0, (s, d) => s + store.totalOn(d)) ~/ week.length;
    final drinks = store.drinksOn(_selected);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _StreakBanner(store),
        const SizedBox(height: 12),
        Section(
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Son 7 gün')),
                    ButtonSegment(value: true, label: Text('Ay')),
                  ],
                  selected: {_month},
                  onSelectionChanged: (s) => setState(() => _month = s.first),
                ),
              ),
              const SizedBox(height: 16),
              if (_month)
                MonthBubbles(
                  store: store,
                  month: _shown,
                  selected: _selected,
                  onSelect: _select,
                  onMonth: (m) => setState(() => _shown = m),
                )
              else ...[
                WeekChart(store: store, selected: _selected, onSelect: _select),
                const SizedBox(height: 12),
                Text(
                  week.isEmpty
                      ? 'Su ekledikçe günlerin burada görünecek.'
                      : 'Su kaydettiğin günlerde ortalama ${ml(average)}.',
                  style: text.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('d MMMM EEEE', 'tr').format(_selected),
                      style: text.titleMedium,
                    ),
                  ),
                  Text(ml(store.totalOn(_selected)), style: text.titleLarge),
                ],
              ),
              if (drinks.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Bu gün için kayıt yok.',
                      style: text.bodyMedium,
                    ),
                  ),
                ),
              for (final d in drinks.reversed)
                Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        DateFormat.Hm('tr').format(d.at),
                        style: text.bodyMedium,
                      ),
                    ),
                    Expanded(child: Text(ml(d.ml), style: text.bodyLarge)),
                    IconButton(
                      tooltip: 'Kaydı sil',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => store.remove(d),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakBanner extends StatelessWidget {
  const _StreakBanner(this.store);
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3A1204);
    final streak = store.streak, best = store.longestStreak;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: coral,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Text(
            '$streak',
            style: const TextStyle(
              fontFamily: display,
              fontSize: 72,
              height: 1,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  streak > 0 ? 'gündür hedeftesin' : 'Bugün bir seri başlat',
                  style: const TextStyle(
                    fontFamily: display,
                    fontSize: 22,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                Text(
                  best > 0
                      ? 'En uzun serin $best gün.'
                      : 'Hedefini tamamla, ilk günün yazılsın.',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.local_fire_department_rounded, size: 44, color: ink),
        ],
      ),
    );
  }
}
