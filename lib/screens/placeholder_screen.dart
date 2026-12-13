import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Henüz geliştirilmemiş ekranların yer tutucusu.
/// Her ekran kendi adımında gerçek haliyle değiştirilecek.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.id, required this.title});

  final String id;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'Ekran listesi',
              icon: const Icon(Icons.apps),
              onPressed: () => context.go('/'),
            ),
        ],
      ),
      body: Center(child: Text('$id · Yapım aşamasında')),
    );
  }
}
