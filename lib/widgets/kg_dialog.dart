import 'package:flutter/material.dart';

import '../models/fight_camp.dart';

/// Tek kilo alanlı pencere. Onaylanırsa kg döner.
class KgDialog extends StatefulWidget {
  const KgDialog({super.key, required this.title, this.initial});

  final String title;
  final double? initial;

  @override
  State<KgDialog> createState() => _KgDialogState();
}

class _KgDialogState extends State<KgDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _kg = TextEditingController(
    text: widget.initial == null ? '' : formatKg(widget.initial!),
  );

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _kg,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: validateKg,
          decoration: const InputDecoration(labelText: 'Kilo (kg)'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(parseKg(_kg.text));
            }
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
