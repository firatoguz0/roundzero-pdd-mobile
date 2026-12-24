import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/training_session.dart';
import '../../widgets/fist_mark.dart';

/// Dövüşçü antrenmanı "Tamamlandı" yapınca açılan kart (docs/05 "Logo").
/// [progress] haftanın sayısıdır; okunamadıysa `null`, o zaman yazılmaz.
class WellDoneDialog extends StatelessWidget {
  const WellDoneDialog({super.key, this.progress});

  final WeekProgress? progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final progress = this.progress;
    return AlertDialog(
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.success, width: 2),
      ),
      content: SingleChildScrollView(
        child: Row(
          children: [
            const FistMark(height: 84),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Eline sağlık!',
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 6),
                    Text(progress.sentence(DateTime.now())),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tamam'),
          ),
        ),
      ],
    );
  }
}
