import 'package:flutter/material.dart';

/// Onay penceresi. Onaylanırsa `true` döner. [link] verilirse mesajın altında
/// bir bağlantı çıkar; dokununca pencere onaysız kapanır ve bağlantı açılır.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  ({String hint, String label, VoidCallback open})? link,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: link == null
          ? Text(message)
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message),
                  const SizedBox(height: 12),
                  Text(link.hint),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop(false);
                      link.open();
                    },
                    child: Text(link.label),
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
