import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/team_role.dart';
import '../core/router/screens.dart';
import '../providers/active_role_provider.dart';

/// GEÇİCİ geliştirici menüsü (S01 yerine). Giriş eklenince kaldırılacak.
class DevMenuScreen extends ConsumerWidget {
  const DevMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(activeRoleProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('RoundZero · Ekran listesi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Alt menüyü hangi rolle görmek istiyorsun?'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final option in TeamRole.values)
                ChoiceChip(
                  label: Text(option.label),
                  selected: option == role,
                  onSelected: (_) =>
                      ref.read(activeRoleProvider.notifier).preview(option),
                ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => context.go('/home'),
            child: const Text('Ana sayfaya git'),
          ),
          const Divider(height: 32),
          for (final screen in screens)
            ListTile(
              leading: Text(screen.id),
              title: Text(screen.title),
              subtitle: Text(screen.example),
              onTap: () => context.go(screen.example),
            ),
        ],
      ),
    );
  }
}
