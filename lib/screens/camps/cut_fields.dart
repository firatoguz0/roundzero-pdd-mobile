import 'package:flutter/material.dart';

import '../../models/fight_camp.dart';

/// Kamp formu ve düzenleme: "Son kesme yapılacak" anahtarı; açıkken kesmeye
/// başlama kilosu ve kesme başlangıcı (BR-12). Yöntem önerilmez.
class CutFields extends StatelessWidget {
  const CutFields({
    super.key,
    required this.enabled,
    required this.onEnabled,
    required this.kg,
    required this.validator,
    required this.onKgChanged,
    required this.date,
    required this.onPickDate,
    required this.busy,
  });

  final bool enabled;
  final ValueChanged<bool> onEnabled;
  final TextEditingController kg;
  final FormFieldValidator<String> validator;
  final VoidCallback onKgChanged;

  /// Tartı günü seçilmediyse `null`.
  final DateTime? date;
  final VoidCallback onPickDate;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final date = this.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Son kesme yapılacak'),
          value: enabled,
          onChanged: busy ? null : onEnabled,
        ),
        if (enabled) ...[
          TextFormField(
            controller: kg,
            enabled: !busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: validator,
            onChanged: (_) => onKgChanged(),
            decoration: const InputDecoration(
              labelText: 'Kesmeye başlama kilosu (kg)',
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : onPickDate,
            icon: const Icon(Icons.event),
            label: Text(
              'Kesme başlangıcı: '
              '${date == null ? 'Önce bitiş tarihi' : formatDate(date)}',
            ),
          ),
        ],
      ],
    );
  }
}
