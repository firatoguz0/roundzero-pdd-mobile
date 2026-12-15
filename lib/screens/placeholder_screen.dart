import 'package:flutter/material.dart';

/// Henüz geliştirilmemiş ekranların yer tutucusu.
/// Her ekran kendi adımında gerçek haliyle değiştirilecek.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.id, required this.title});

  final String id;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$id · Yapım aşamasında')),
    );
  }
}
