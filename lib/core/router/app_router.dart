import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/session_provider.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../screens/camps/camp_detail_screen.dart';
import '../../screens/camps/camp_edit_screen.dart';
import '../../screens/camps/camp_form_screen.dart';
import '../../screens/camps/camp_list_screen.dart';
import '../../screens/fighters/fighter_detail_screen.dart';
import '../../screens/fighters/fighter_list_screen.dart';
import '../../screens/health/health_screen.dart';
import '../../screens/health/injury_detail_screen.dart';
import '../../screens/health/injury_form_screen.dart';
import '../../screens/health/pain_form_screen.dart';
import '../../screens/health/restriction_form_screen.dart';
import '../../screens/health/restrictions_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/opponents/analysis_screen.dart';
import '../../screens/opponents/opponent_detail_screen.dart';
import '../../screens/opponents/opponent_list_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/profile/change_password_screen.dart';
import '../../screens/profile/settings_screen.dart';
import '../../screens/reports/reports_screen.dart';
import '../../screens/sparring/sparring_detail_screen.dart';
import '../../screens/sparring/sparring_form.dart';
import '../../screens/sparring/sparring_screen.dart';
import '../../screens/team/invites_screen.dart';
import '../../screens/team/member_detail_screen.dart';
import '../../screens/team/onboarding_screen.dart';
import '../../screens/team/team_members_screen.dart';
import '../../screens/training/training_detail_screen.dart';
import '../../screens/training/training_form.dart';
import '../../screens/training/training_screen.dart';
import '../../screens/weight/daily_entry_screen.dart';
import '../../screens/weight/weight_screen.dart';
import '../constants/team_role.dart';
import 'app_shell.dart';
import 'redirect.dart';

/// Her sekmenin kendi gezinme geçmişi vardır.
List<RouteBase> _branchRoutes(AppTab tab) => switch (tab) {
  AppTab.home => [
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
  ],
  AppTab.fighters => [
    GoRoute(
      path: '/fighters',
      builder: (_, _) => const FighterListScreen(),
      routes: [
        GoRoute(
          path: ':id',
          builder: (_, state) =>
              FighterDetailScreen(fighterId: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
  AppTab.camps => [
    GoRoute(
      path: '/camps',
      builder: (_, _) => const CampListScreen(),
      routes: [
        // 'edit', ':id' rotasından önce tanımlanmalı.
        GoRoute(
          path: 'edit',
          builder: (_, state) {
            final campId = state.uri.queryParameters['camp'];
            return campId != null
                ? CampEditScreen(campId: campId)
                : CampFormScreen(
                    fighterId: state.uri.queryParameters['fighter'],
                  );
          },
        ),
        GoRoute(
          path: ':id',
          builder: (_, state) =>
              CampDetailScreen(campId: state.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'weight',
              builder: (_, state) =>
                  WeightScreen(campId: state.pathParameters['id']),
            ),
          ],
        ),
      ],
    ),
  ],
  AppTab.weight => [
    GoRoute(path: '/weight', builder: (_, _) => const WeightScreen()),
  ],
  AppTab.training => [
    GoRoute(
      path: '/training',
      builder: (_, state) =>
          TrainingScreen(fighterId: state.uri.queryParameters['fighter']),
      routes: [
        // 'new', ':id' rotasından önce tanımlanmalı.
        GoRoute(
          path: 'new',
          builder: (_, state) => TrainingFormScreen(
            fighterId: state.uri.queryParameters['fighter'],
          ),
        ),
        GoRoute(
          path: ':id',
          builder: (_, state) =>
              TrainingDetailScreen(trainingId: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
  AppTab.sparring => [
    GoRoute(
      path: '/sparring',
      builder: (_, state) =>
          SparringScreen(fighterId: state.uri.queryParameters['fighter']),
      routes: [
        // 'new', ':id' rotasından önce tanımlanmalı.
        GoRoute(
          path: 'new',
          builder: (_, state) => SparringFormScreen(
            fighterId: state.uri.queryParameters['fighter'],
          ),
        ),
        GoRoute(
          path: ':id',
          builder: (_, state) =>
              SparringDetailScreen(sparringId: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
  AppTab.health => [
    GoRoute(
      path: '/health',
      builder: (_, _) => const HealthScreen(),
      routes: [
        // 'new', ':id' rotasından önce tanımlanmalı.
        GoRoute(
          path: 'injuries/new',
          builder: (_, _) => const InjuryFormScreen(),
        ),
        GoRoute(
          path: 'injuries/:id',
          builder: (_, state) =>
              InjuryDetailScreen(injuryId: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
  AppTab.opponents => [
    GoRoute(
      path: '/opponents',
      builder: (_, _) => const OpponentListScreen(),
      routes: [
        // 'new', ':id' rotasından önce tanımlanmalı.
        GoRoute(path: 'new', builder: (_, _) => const OpponentDetailScreen()),
        GoRoute(
          path: ':id',
          builder: (_, state) =>
              OpponentDetailScreen(opponentId: state.pathParameters['id']),
        ),
      ],
    ),
  ],
  AppTab.team => [
    GoRoute(
      path: '/team',
      builder: (_, _) => const TeamMembersScreen(),
      routes: [
        GoRoute(
          path: 'members/:id',
          builder: (_, state) =>
              MemberDetailScreen(memberId: state.pathParameters['id']!),
        ),
        GoRoute(path: 'invites', builder: (_, _) => const InvitesScreen()),
      ],
    ),
  ],
  AppTab.profile => [
    GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
  ],
};

/// Uygulamanın tüm rotaları ve oturum/rol yönlendirmesi.
///
/// `redirect`, oturum durumuna göre kullanıcıyı doğru ekrana taşır
/// (kurallar: `computeRedirect`). Bu yalnız kullanıcı deneyimidir; gerçek
/// yetkiyi veritabanı denetler (docs/06).
final routerProvider = Provider<GoRouter>((ref) {
  // Oturum durumu değişince GoRouter'a "yönlendirmeyi yeniden değerlendir" der.
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (_, state) =>
        computeRedirect(ref.read(sessionProvider), state.uri.path),
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/settings/password',
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      // Sağlık sekmesi olmayan Branş Antrenörü de açabildiği için sekme
      // dışında; geri tuşu gelinen ekrana döner.
      GoRoute(
        path: '/health/restrictions',
        builder: (_, _) => const RestrictionsScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) => RestrictionFormScreen(
              fighterId: state.uri.queryParameters['fighter'],
            ),
          ),
        ],
      ),
      GoRoute(path: '/daily', builder: (_, _) => const DailyEntryScreen()),
      GoRoute(path: '/pain/new', builder: (_, _) => const PainFormScreen()),
      GoRoute(
        path: '/fights/:id/analysis',
        builder: (_, state) =>
            AnalysisScreen(fightId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/reports',
        builder: (_, state) =>
            ReportsScreen(fighterId: state.uri.queryParameters['fighter']),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          for (final tab in AppTab.values)
            StatefulShellBranch(routes: _branchRoutes(tab)),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
