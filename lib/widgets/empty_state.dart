import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.art,
    this.hint,
    this.onAdd,
  });

  final String message;
  final IconData icon;

  /// Verilirse simgenin yerine çizilir (antrenman ve sparring'de yumruk).
  final Widget? art;

  /// Mesajın altındaki kısa yönlendirme.
  final String? hint;

  /// Yalnız ekleme yetkisi olan kullanıcıya verilir.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          art ?? Icon(icon, size: 48),
          SizedBox(height: art == null ? 12 : 20),
          Text(
            message,
            textAlign: TextAlign.center,
            style: art == null ? null : text.titleMedium,
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (onAdd != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Ekle'),
            ),
          ],
        ],
      ),
    );
    // Çizim yüksektir: klavye açıkken veya yan ekranda taşmasın, kaysın.
    return Center(
      child: art == null
          ? content
          : SingleChildScrollView(primary: false, child: content),
    );
  }
}
