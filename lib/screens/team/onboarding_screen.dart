import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/profile_provider.dart';
import '../../widgets/sign_out_button.dart';

/// S05 — Takım kur / Koda katıl.
///
/// GEÇİCİ: Takım kurma ve koda katılma adım 4'te eklenecek. Şimdilik yalnız
/// karşılama ve çıkış var; çıkış olmazsa takımsız kullanıcı başka hesapla
/// deneme yapamaz.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(currentProfileProvider).value?.firstName;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  name == null ? 'Hoş geldin' : 'Hoş geldin $name',
                  style: text.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'S05 · Takım kurma ve davet koduyla katılma bir sonraki '
                  'adımda eklenecek.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                const SignOutButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
