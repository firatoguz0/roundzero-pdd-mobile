import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/team_role.dart';
import '../models/membership.dart';
import '../providers/profile_provider.dart';
import '../providers/team_provider.dart';

/// Takım seçici: ana sayfa üst çubuğunda aktif takımın adı (büyük, vurgulu) ve
/// aşağı ok. Dokununca alttan panel açılır; panelde üyelikler ve "Takım ekle"
/// vardır (docs/05, "Ana sayfa üst başlığı" ve "Takım seçici").
///
/// Seçici yalnız görünümdür. Veritabanı her satırda üyeliği ayrıca denetler.
class TeamSwitcher extends ConsumerWidget {
  const TeamSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeTeamProvider).value;
    if (active == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      hint: 'Takım seç',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openSheet(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  active.teamName,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.keyboard_arrow_down),
            ],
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
    final active = ref.watch(activeTeamProvider).value;
    final activeId = active?.teamId;
    final role = active?.role;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in memberships)
              ListTile(
                minTileHeight: 56,
                title: Text(m.teamName),
                subtitle: Text(m.roleLabel),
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
                role != null && role.tabs.contains(AppTab.team)
                    ? router.go(AppTab.team.path)
                    : router.push(AppTab.team.path);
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

/// Giriş yapan kişi: baş harfleri yuvarlak içinde, adı ve rolü (kırmızı etiket).
/// Ad henüz yüklenmediyse yalnız rol görünür.
class UserBadge extends ConsumerWidget {
  const UserBadge({super.key});

  /// "Emre Kaya" → "EK"; tek kelimede ilk harf.
  static String initials(String fullName) {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    if (words.isEmpty) return '';
    final first = words.first;
    final last = words.length > 1 ? words.last : '';
    return '${first[0]}${last.isEmpty ? '' : last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const SizedBox.shrink();
    final name = ref.watch(currentProfileProvider).value?.fullName;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Row(
      children: [
        if (name != null) ...[
          CircleAvatar(
            radius: 16,
            backgroundColor: colors.surfaceContainerHighest,
            child: Text(initials(name), style: text.labelMedium),
          ),
          const SizedBox(width: 10),
        ],
        // Yan yana sığmazsa etiket adın altına iner; branş kesilmez.
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (name != null)
                Text(
                  name,
                  style: text.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  team.roleLabel,
                  style: text.labelMedium?.copyWith(color: colors.onSurface),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
