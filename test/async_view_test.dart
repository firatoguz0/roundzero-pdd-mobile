import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/widgets/async_view.dart';

void main() {
  Future<void> pump(WidgetTester tester, AsyncValue<List<String>> value) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncView<List<String>>(
            value: value,
            isEmpty: (items) => items.isEmpty,
            onRetry: () {},
            data: (items) => Text(items.first),
          ),
        ),
      ),
    );
  }

  testWidgets('yükleniyor', (tester) async {
    await pump(tester, const AsyncLoading());
    expect(find.byType(Card), findsNWidgets(3));
  });

  testWidgets('hata', (tester) async {
    await pump(tester, AsyncError(Exception('x'), StackTrace.empty));
    expect(find.text('Beklenmeyen bir hata oluştu.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  testWidgets('boş', (tester) async {
    await pump(tester, const AsyncData([]));
    expect(find.text('Henüz kayıt yok.'), findsOneWidget);
  });

  testWidgets('veri', (tester) async {
    await pump(tester, const AsyncData(['Emre']));
    expect(find.text('Emre'), findsOneWidget);
  });
}
