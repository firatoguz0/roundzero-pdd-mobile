import 'package:flutter/material.dart';

/// Alt menüdeki sekmeler. `branch` sırası router'daki dal sırasıyla aynıdır.
enum AppTab {
  home('/home', 'Ana Sayfa', Icons.home_outlined),
  fighters('/fighters', 'Dövüşçüler', Icons.sports_mma_outlined),
  camps('/camps', 'Kamplar', Icons.flag_outlined),
  weight('/weight', 'Kilo', Icons.monitor_weight_outlined),
  training('/training', 'Antrenman', Icons.fitness_center),
  sparring('/sparring', 'Sparring', Icons.sports_kabaddi),
  health('/health', 'Sağlık', Icons.healing_outlined),
  opponents('/opponents', 'Rakipler', Icons.person_search_outlined),
  team('/team', 'Takım', Icons.groups_outlined),
  profile('/profile', 'Profil', Icons.account_circle_outlined);

  const AppTab(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;

  int get branch => index;
}

/// Kodlar veritabanındaki `roles.code` değerleriyle aynıdır.
enum TeamRole {
  headCoach('head_coach', 'Baş Antrenör', [
    AppTab.home,
    AppTab.fighters,
    AppTab.camps,
    AppTab.team,
    AppTab.profile,
  ]),
  assistantCoach('assistant_coach', 'Branş Antrenörü', [
    AppTab.home,
    AppTab.fighters,
    AppTab.sparring,
    AppTab.opponents,
    AppTab.profile,
  ]),
  physio('physio_sc', 'Fizyo/Kondisyoner', [
    AppTab.home,
    AppTab.fighters,
    AppTab.health,
    AppTab.training,
    AppTab.profile,
  ]),
  fighter('fighter', 'Dövüşçü', [
    AppTab.home,
    AppTab.weight,
    AppTab.training,
    AppTab.camps,
    AppTab.profile,
  ]);

  const TeamRole(this.code, this.label, this.tabs);

  final String code;
  final String label;
  final List<AppTab> tabs;

  /// `roles.code` değerinden rolü bulur; bilinmeyen kod `null` döner.
  static TeamRole? fromCode(String? code) {
    for (final role in values) {
      if (role.code == code) return role;
    }
    return null;
  }
}
