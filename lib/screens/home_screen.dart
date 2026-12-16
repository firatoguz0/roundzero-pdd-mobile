import 'package:flutter/material.dart';

import '../widgets/team_switcher.dart';

/// S06 — Ana sayfa. Şimdilik yalnız takım seçici var; rol ana sayfaları
/// (dashboard-reporting adımı) sonra eklenecek.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TeamSwitcher(),
              Expanded(child: Center(child: Text('S06 · Yapım aşamasında'))),
            ],
          ),
        ),
      ),
    );
  }
}
