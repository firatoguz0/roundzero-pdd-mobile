import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/team_role.dart';
import '../core/router/route_access.dart';
import '../models/sparring.dart';
import '../providers/active_role_provider.dart';
import '../providers/health_provider.dart';
import '../providers/team_provider.dart';
import '../widgets/notification_bell.dart';
import '../widgets/restriction_banner.dart';
import '../widgets/team_switcher.dart';

/// S06 — Ana sayfa. Şimdilik bildirim zili, takım seçici, rolün alt menüde
/// olmayan ekranlarına düğmeler ve dövüşçünün aktif kısıtlama uyarısı var; rol
/// ana sayfaları (dashboard-reporting adımı) sonra eklenecek.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(activeRoleProvider);
    // Rakiplere girebilen ama alt menüsünde sekmesi olmayan rol (Baş Antrenör).
    final showOpponents =
        role != null &&
        canAccess(role, AppTab.opponents.path) &&
        !role.tabs.contains(AppTab.opponents);

    // Sağlığa girebilen ama alt menüsünde sekmesi olmayan roller (Baş Antrenör, dövüşçü).
    final showHealth =
        role != null &&
        canAccess(role, AppTab.health.path) &&
        !role.tabs.contains(AppTab.health);

    // Branş Antrenörü Sağlık'a giremez; bayrakları buradan açar.
    final showFlags = role != null && !canAccess(role, AppTab.health.path);

    return Scaffold(
      appBar: AppBar(
        title: const Text('RoundZero'),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TeamSwitcher(),
              if (role == TeamRole.fighter) const _FighterFlag(),
              const Expanded(
                child: Center(child: Text('S06 · Yapım aşamasında')),
              ),
              if (role == TeamRole.fighter)
                FilledButton.icon(
                  onPressed: () => context.push('/daily'),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: const Text('Günlük giriş'),
                ),
              if (role == TeamRole.fighter)
                OutlinedButton.icon(
                  onPressed: () => context.push('/pain/new'),
                  icon: const Icon(Icons.personal_injury_outlined),
                  label: const Text('Ağrı bildir'),
                ),
              if (showHealth)
                OutlinedButton.icon(
                  onPressed: () => context.go(AppTab.health.path),
                  icon: Icon(AppTab.health.icon),
                  label: Text(
                    role == TeamRole.fighter ? 'Sağlığım' : AppTab.health.label,
                  ),
                ),
              if (showFlags)
                OutlinedButton.icon(
                  onPressed: () => context.push('/health/restrictions'),
                  icon: const Icon(Icons.flag_circle_outlined),
                  label: const Text('Kısıtlama bayrakları'),
                ),
              if (showOpponents)
                OutlinedButton.icon(
                  onPressed: () => context.go(AppTab.opponents.path),
                  icon: Icon(AppTab.opponents.icon),
                  label: Text(AppTab.opponents.label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dövüşçünün bugün geçerli en ağır bayrağı; yoksa hiçbir şey göstermez.
class _FighterFlag extends ConsumerWidget {
  const _FighterFlag();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const SizedBox.shrink();
    final restrictions = restrictionsProvider(team.teamId);

    return ref
        .watch(restrictions)
        .when(
          loading: () => const SizedBox.shrink(),
          // Uyarı sessizce kaybolmasın: yüklenemediği söylenir.
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(restrictions),
            child: const Text('Kısıtlamalar yüklenemedi · Tekrar dene'),
          ),
          data: (list) {
            final active = restrictionOn(list, DateTime.now());
            if (active == null) return const SizedBox.shrink();
            return RestrictionBanner(
              active,
              title: active.level == noSparring
                  ? 'Sparring yapman yasak'
                  : 'Hafif temas: yalnız hafif sparring',
              onTap: () => context.push('/health/restrictions'),
            );
          },
        );
  }
}
