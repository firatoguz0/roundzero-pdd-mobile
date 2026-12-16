import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository_providers.dart';

/// Uygulamanın teması. Koyu varsayılandır (docs/05).
class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _chosen = false;

  @override
  ThemeMode build() {
    _load();
    return ThemeMode.dark;
  }

  Future<void> _load() async {
    final isLight = await ref.read(themeStoreProvider).readIsLight();
    // Okuma sürerken kullanıcı seçim yaptıysa onun seçimi geçerlidir.
    if (isLight && !_chosen) state = ThemeMode.light;
  }

  Future<void> select(ThemeMode mode) async {
    _chosen = true;
    state = mode;
    await ref.read(themeStoreProvider).write(isLight: mode == ThemeMode.light);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
