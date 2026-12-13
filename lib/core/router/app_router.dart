import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../screens/dev_menu_screen.dart';
import '../../screens/placeholder_screen.dart';
import '../constants/team_role.dart';
import 'app_shell.dart';

/// Yer tutucu ekrana giden bir rota üretir.
GoRoute _page(
  String path,
  String id,
  String title, [
  List<RouteBase> routes = const [],
]) {
  return GoRoute(
    path: path,
    builder: (_, _) => PlaceholderScreen(id: id, title: title),
    routes: routes,
  );
}

/// Her sekmenin kendi gezinme geçmişi vardır.
List<RouteBase> _branchRoutes(AppTab tab) => switch (tab) {
  AppTab.home => [_page('/home', 'S06', 'Ana sayfa')],
  AppTab.fighters => [
    _page('/fighters', 'S14', 'Dövüşçüler', [
      _page(':id', 'S15', 'Dövüşçü detayı'),
    ]),
  ],
  AppTab.camps => [
    _page('/camps', 'S16', 'Dövüş kampları', [
      // 'edit', ':id' rotasından önce tanımlanmalı.
      _page('edit', 'S18', 'Kamp formu'),
      _page(':id', 'S17', 'Kamp detayı', [_page('weight', 'S19', 'Kilo takibi')]),
    ]),
  ],
  AppTab.weight => [_page('/weight', 'S19', 'Kilo takibi')],
  AppTab.training => [
    _page('/training', 'S22', 'Antrenman takvimi', [
      _page(':id', 'S23', 'Antrenman detayı'),
    ]),
  ],
  AppTab.sparring => [
    _page('/sparring', 'S24', 'Sparring', [
      _page(':id', 'S25', 'Sparring rauntları'),
    ]),
  ],
  AppTab.health => [
    _page('/health', 'S26', 'Sağlık', [
      _page('injuries/:id', 'S27', 'Sakatlık detayı'),
      _page('restrictions', 'S28', 'Kısıtlama bayrakları'),
    ]),
  ],
  AppTab.opponents => [
    _page('/opponents', 'S29', 'Rakipler', [
      _page(':id', 'S30', 'Rakip detayı'),
    ]),
  ],
  AppTab.team => [
    _page('/team', 'S10', 'Takım ve üyeler', [
      _page('members/:id', 'S11', 'Üye detayı'),
      _page('invites', 'S12', 'Davet kodları'),
    ]),
  ],
  AppTab.profile => [_page('/profile', 'S07', 'Profil')],
};

/// Giriş ve yetki yönlendirmeleri Adım 3'te eklenecek.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => kDebugMode
            ? const DevMenuScreen()
            : const PlaceholderScreen(id: 'S01', title: 'RoundZero'),
      ),
      _page('/login', 'S02', 'Giriş'),
      _page('/register', 'S03', 'Kayıt'),
      _page('/forgot', 'S04', 'Şifre sıfırlama'),
      _page('/onboarding', 'S05', 'Takım kur / Koda katıl'),
      _page('/settings', 'S08', 'Ayarlar'),
      _page('/notifications', 'S09', 'Bildirimler'),
      _page('/daily', 'S20', 'Günlük giriş'),
      _page('/pain/new', 'S21', 'Ağrı bildirimi'),
      _page('/fights/:id/analysis', 'S31', 'Raunt analizi'),
      _page('/reports', 'S32', 'Raporlar'),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          for (final tab in AppTab.values)
            StatefulShellBranch(routes: _branchRoutes(tab)),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
