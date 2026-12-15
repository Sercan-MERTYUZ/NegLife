import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

class NumberDialog extends StatefulWidget {
  const NumberDialog({
    super.key,
    required this.title,
    required this.suffix,
    required this.action,
    required this.min,
    required this.max,
  });
  final String title, suffix, action;
  final int min, max;

  @override
  State<NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<NumberDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = int.tryParse(_controller.text);
    if (v == null || v < widget.min || v > widget.max) {
      setState(
        () => _error =
            '${number(widget.min)} ile ${number(widget.max)} arası bir sayı gir.',
      );
    } else {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      autofocus: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(suffixText: widget.suffix, errorText: _error),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Vazgeç'),
      ),
      TextButton(onPressed: _submit, child: Text(widget.action)),
    ],
  );
}
