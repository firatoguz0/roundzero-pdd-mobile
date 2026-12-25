import 'package:flutter/material.dart';

import '../../../models/sparring.dart' show Restriction, noSparring;
import '../../../widgets/team_switcher.dart';
import '../../../widgets/status_tag.dart';

/// Baş harfler, ad, ayrıntı ve sağda etiket veya çizgi (Fizyo ve Branş ana
/// sayfası).
class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.name,
    required this.detail,
    required this.trailing,
    required this.onTap,
  });

  final String name;
  final String detail;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: colors.surfaceContainerHighest,
              child: Text(UserBadge.initials(name), style: text.labelMedium),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    detail,
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Bayrağın seviyesi: "Sparring yasak" kırmızı, "Hafif temas" sarı.
class FlagTag extends StatelessWidget {
  const FlagTag(this.flag, {super.key});

  final Restriction flag;

  @override
  Widget build(BuildContext context) => flag.level == noSparring
      ? const StatusTag(
          tone: StatusTone.danger,
          icon: Icons.block,
          label: 'Sparring yasak',
        )
      : const StatusTag(
          tone: StatusTone.warning,
          icon: Icons.back_hand_outlined,
          label: 'Hafif temas',
        );
}
