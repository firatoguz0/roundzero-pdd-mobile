import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/profile_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/error_state.dart';
import '../../widgets/sign_out_button.dart';

/// S01 — Açılış. Oturum, profil, üyelik ve izinler yüklenirken görünür;
/// yükleme bitince router kullanıcıyı gideceği ekrana yönlendirir.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failed = ref.watch(sessionProvider).phase == SessionPhase.error;

    // Telefonun açılış ekranı koyu; açık temada da aynı zeminle sürer.
    return Theme(
      data: AppTheme.dark,
      child: Scaffold(
        body: failed
            ? SafeArea(
                child: _Failed(
                  message: AppFailure.from(_firstError(ref)).message,
                  onRetry: () => refreshSession(ref),
                ),
              )
            : const _Loading(),
      ),
    );
  }

  Object _firstError(WidgetRef ref) {
    for (final value in [
      ref.watch(currentProfileProvider),
      ref.watch(membershipsProvider),
      ref.watch(activeTeamProvider),
      ref.watch(permissionsProvider),
    ]) {
      if (value.hasError) return value.error!;
    }
    return const AppFailure('Beklenmeyen bir hata oluştu.');
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Yükleniyor',
      child: const Center(
        child: Column(
          children: [
            Spacer(),
            // Telefonun açılışındaki logoyla aynı yer ve boy: geçişte zıplamaz.
            ZeroMark(height: 130),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: Column(
                  children: [
                    SizedBox(height: 16),
                    BrandName(fontSize: 36),
                    SizedBox(height: 24),
                    CircularProgressIndicator(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ErrorState(message: message, onRetry: onRetry),
        ),
        // Profil gibi kalıcı bir sorunda kullanıcı başka hesapla deneyebilsin.
        const Padding(
          padding: EdgeInsets.only(bottom: 24),
          child: SignOutButton(),
        ),
      ],
    );
  }
}
