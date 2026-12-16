import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/membership.dart';
import '../providers/team_provider.dart';

/// Takım seçici: aktif takımın adı ve rolü. Dokununca alttan panel açılır;
/// panelde üyelikler ve "Takım ekle" vardır (docs/05, "Takım seçici").
///
/// Seçici yalnız görünümdür. Veritabanı her satırda üyeliği ayrıca denetler.
class TeamSwitcher extends ConsumerWidget {
  const TeamSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeTeamProvider).value;
    if (active == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openSheet(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        active.teamName,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(active.role.label, style: text.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.unfold_more),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _TeamSheet(),
    );
  }
}

class _TeamSheet extends ConsumerWidget {
  const _TeamSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberships =
        ref.watch(membershipsProvider).value ?? const <Membership>[];
    final activeId = ref.watch(activeTeamProvider).value?.teamId;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in memberships)
              ListTile(
                minTileHeight: 56,
                title: Text(m.teamName),
                subtitle: Text(m.role.label),
                trailing: m.teamId == activeId ? const Icon(Icons.check) : null,
                onTap: () async {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  if (m.teamId != activeId) {
                    await ref.read(selectActiveTeamProvider)(m.teamId);
                  }
                  // Takım değişince ana sayfaya dönülür.
                  router.go('/home');
                },
              ),
            const Divider(height: 1),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.groups_outlined),
              title: const Text('Takım üyeleri'),
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.go('/team');
              },
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.add),
              title: const Text('Takım ekle'),
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.go('/onboarding');
              },
            ),
          ],
        ),
      ),
    );
  }
}
