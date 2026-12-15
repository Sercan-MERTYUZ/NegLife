import 'package:flutter/material.dart';

class Section extends StatelessWidget {
  const Section({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainer,
    borderRadius: BorderRadius.circular(28),
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}
