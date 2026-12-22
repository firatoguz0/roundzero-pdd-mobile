import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/services/pdf_saver.dart';

/// Testlerde platform Android sayılır; telefon tarafının cevabı taklit edilir.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(pdfChannel, null));

  final bytes = Uint8List.fromList([1, 2, 3]);

  test('dosya ve adı telefona verilir, kaydedildi bilgisi döner', () async {
    MethodCall? sent;
    messenger.setMockMethodCallHandler(pdfChannel, (call) async {
      sent = call;
      return true;
    });
    expect(await savePdf(bytes, 'rapor.pdf'), isTrue);
    expect(sent!.method, 'savePdf');
    expect(sent!.arguments, {'bytes': bytes, 'name': 'rapor.pdf'});
  });

  test('yer seçmekten vazgeçilirse false', () async {
    messenger.setMockMethodCallHandler(pdfChannel, (call) async => false);
    expect(await savePdf(bytes, 'rapor.pdf'), isFalse);
  });

  test('yazılamazsa anlaşılır hata', () async {
    messenger.setMockMethodCallHandler(
      pdfChannel,
      (call) async => throw PlatformException(code: 'write_failed'),
    );
    await expectLater(
      savePdf(bytes, 'rapor.pdf'),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.message,
          'message',
          contains('kaydedilemedi'),
        ),
      ),
    );
  });
}
