import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/team_role.dart';

// Geri dönüş kuralı (docs/05 "Geri dönüş"): sayfa açan düğme `push` kullanır,
// geri oku gelinen yere döner. `go` yalnız sekme değiştirir.
//
// Dikkat: alt menünün dışındaki ekranlardan (ör. Bildirimler) sekmelerdeki
// ekranlara `push` yapılmaz; ikinci bir alt menü kurulur ve uygulama çöker.

/// Sekme ekranının geri oku. Rolün alt menüsünde olmayan ekrana doğrudan
/// gelindiyse (ör. bildirimden) altında sayfa yoktur; ok ana sayfaya döner.
/// `null` ise `AppBar` oku kendisi koyar.
Widget? tabLeading(BuildContext context, TeamRole role, AppTab tab) {
  final onTop = ModalRoute.of(context)?.canPop ?? false;
  if (onTop || role.tabs.contains(tab)) return null;
  return BackButton(onPressed: () => context.go(AppTab.home.path));
}

/// Kaydettikten veya sildikten sonra sayfayı kapatan işlev; altında sayfa
/// yoksa [fallback] açılır. İşlem beklenmeden önce alınır.
VoidCallback pageCloser(BuildContext context, String fallback) {
  final router = GoRouter.of(context);
  final page = ModalRoute.of(context);
  return () {
    // Beklerken kullanıcı kendisi geri döndüyse başka sayfa kapatılmaz.
    if (page != null && !page.isCurrent) return;
    router.canPop() ? router.pop() : router.go(fallback);
  };
}
