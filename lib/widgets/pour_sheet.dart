import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'number_dialog.dart';
import 'vessel.dart';

/// Bardağın içindeki suyu parmakla yükseltip alçaltarak miktar seçtirir.
class PourSheet extends StatefulWidget {
  const PourSheet({super.key, this.initial = 250, this.editing = false});
  final int initial;

  /// true: su eklemek yerine hazır bardağın miktarı değiştirilir.
  final bool editing;

  static Future<int?> show(
    BuildContext context, {
    int initial = 250,
    bool editing = false,
  }) => showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useSafeArea: true,
    builder: (_) => PourSheet(initial: initial, editing: editing),
  );

  @override
  State<PourSheet> createState() => _PourSheetState();
}

class _PourSheetState extends State<PourSheet> {
  static const _min = 50, _max = 1000;
  static const _glass = Size(170, 220);
  late int _ml = widget.initial;

  void _set(int v) {
    final next = v.clamp(_min, _max);
    if (next == _ml) return;
    HapticFeedback.selectionClick();
    setState(() => _ml = next);
  }

  void _fromTouch(double dy) {
    // Bardağın içi, çizimin %6 ile %95'i arasındadır.
    final f = 1 - (dy / _glass.height - .06) / .89;
    _set((f * _max / 10).round() * 10);
  }

  Future<void> _type() async {
    final v = await showDialog<int>(
      context: context,
      builder: (_) => NumberDialog(
        title: widget.editing ? 'Bu bardak kaç ml?' : 'Ne kadar içtin?',
        suffix: 'ml',
        action: widget.editing ? 'Kaydet' : 'Ekle',
        min: 10,
        max: 2000,
      ),
    );
    if (v != null && mounted) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.editing ? 'Bu bardak kaç ml?' : 'Bardağı parmağınla doldur',
            style: text.titleLarge,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: '50 ml azalt',
                iconSize: 28,
                onPressed: _ml > _min ? () => _set(_ml - 50) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: FittedBox(
                  child: Semantics(
                    slider: true,
                    value: ml(_ml),
                    increasedValue: ml(min(_ml + 50, _max)),
                    decreasedValue: ml(max(_ml - 50, _min)),
                    onIncrease: () => _set(_ml + 50),
                    onDecrease: () => _set(_ml - 50),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) => _fromTouch(d.localPosition.dy),
                      onVerticalDragUpdate: (d) =>
                          _fromTouch(d.localPosition.dy),
                      child: VesselIcon(
                        Vessel.glass,
                        fill: min(_ml / _max, 1),
                        size: _glass,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              IconButton.filledTonal(
                tooltip: '50 ml artır',
                iconSize: 28,
                onPressed: _ml < _max ? () => _set(_ml + 50) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          TextButton(
            onPressed: _type,
            child: const Text('Sayıyı klavyeyle yaz'),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, _ml),
              child: Text(
                widget.editing ? '${ml(_ml)} olarak kaydet' : '${ml(_ml)} ekle',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
