import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import 'number_dialog.dart';
import 'vessel.dart';

class GoalEditor extends StatefulWidget {
  const GoalEditor(this.store, {super.key});
  final AppStore store;

  @override
  State<GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<GoalEditor> {
  int? _dragging;

  Future<void> _fromWeight() async {
    final kg = await showDialog<int>(
      context: context,
      builder: (_) => const NumberDialog(
        title: 'Kaç kilosun?',
        suffix: 'kg',
        action: 'Hesapla',
        min: 30,
        max: 250,
      ),
    );
    if (kg != null) await widget.store.setGoal(suggestedGoal(kg));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = _dragging ?? widget.store.goal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            VesselIcon(
              Vessel.bottle,
              fill: goal / AppStore.maxGoal * .9,
              size: const Size(60, 88),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    child: Text(ml(goal), style: theme.textTheme.displaySmall),
                  ),
                  Text(
                    'Yaklaşık ${(goal / 250).round()} bardak',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
        Slider(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          value: goal.toDouble(),
          min: AppStore.minGoal.toDouble(),
          max: AppStore.maxGoal.toDouble(),
          divisions: (AppStore.maxGoal - AppStore.minGoal) ~/ 100,
          semanticFormatterCallback: (v) => ml(v.round()),
          onChanged: (v) => setState(() => _dragging = v.round()),
          onChangeEnd: (v) {
            _dragging = null;
            widget.store.setGoal(v.round());
          },
        ),
        if (goal > AppStore.highGoal)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bu hedef çoğu kişi için yüksek. Doktorun önermediyse '
                    '${ml(AppStore.highGoal)} altında kalman daha güvenli.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 44),
            textStyle: theme.textTheme.labelLarge,
          ),
          onPressed: _fromWeight,
          icon: const Icon(Icons.monitor_weight_outlined, size: 20),
          label: const Text('Kiloma göre öner'),
        ),
      ],
    );
  }
}

/// Hatırlatma aralığı; her nokta bir bildirimi gösterir.
class HoursEditor extends StatefulWidget {
  const HoursEditor(this.store, {super.key});
  final AppStore store;

  @override
  State<HoursEditor> createState() => _HoursEditorState();
}

class _HoursEditorState extends State<HoursEditor> {
  RangeValues? _dragging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final range =
        _dragging ??
        RangeValues(
          widget.store.startHour.toDouble(),
          widget.store.endHour.toDouble(),
        );
    final start = range.start.round(), end = range.end.round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          child: Text(
            '${hour(start)} ile ${hour(end)} arası',
            style: theme.textTheme.headlineMedium,
          ),
        ),
        Text(
          'Günde ${end - start + 1} hatırlatma',
          style: theme.textTheme.bodyMedium,
        ),
        RangeSlider(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          values: range,
          max: 23,
          divisions: 23,
          semanticFormatterCallback: (v) => hour(v.round()),
          onChanged: (v) {
            if (v.end - v.start >= 1) setState(() => _dragging = v);
          },
          onChangeEnd: (_) {
            final v = _dragging;
            _dragging = null;
            if (v != null) {
              widget.store.setHours(v.start.round(), v.end.round());
            }
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var h = 0; h < 24; h++)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: h >= start && h <= end
                        ? coral
                        : scheme.surfaceContainerHighest,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
