import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/errors/app_failure.dart';

/// Android tarafı `MainActivity.kt` içindedir.
const pdfChannel = MethodChannel('roundzero/files');

/// PDF'i telefona kaydeder (FR-38). Android'de yeri kullanıcı seçer, dosya
/// kaydedilince açılır. Kaydedildiyse `true`, vazgeçildiyse `false` döner.
///
/// iPhone'da paylaşım menüsü açılır ("Dosyalara Kaydet"); ne seçildiği kesin
/// bilinmediği için `false` döner.
Future<bool> savePdf(Uint8List bytes, String name) async {
  if (defaultTargetPlatform != TargetPlatform.android) {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
        fileNameOverrides: [name],
      ),
    );
    return false;
  }
  try {
    final saved = await pdfChannel.invokeMethod<bool>('savePdf', {
      'bytes': bytes,
      'name': name,
    });
    return saved ?? false;
  } on PlatformException {
    throw const AppFailure('PDF kaydedilemedi. Başka bir klasör dene.');
  }
}
