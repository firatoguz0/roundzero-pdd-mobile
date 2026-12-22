package com.roundzero.roundzero

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * PDF indirme (FR-38). Telefonun "nereye kaydedilsin" ekranını açar, dosyayı
 * seçilen yere yazar ve PDF uygulamasında gösterir. Yeri kullanıcı seçtiği
 * için depolama izni gerekmez.
 */
class MainActivity : FlutterActivity() {
    private var pendingBytes: ByteArray? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "roundzero/files")
            .setMethodCallHandler { call, result ->
                if (call.method == "savePdf") {
                    askWhere(call.argument("bytes")!!, call.argument("name")!!, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun askWhere(bytes: ByteArray, name: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("busy", null, null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(PDF)
            .putExtra(Intent.EXTRA_TITLE, name)
        try {
            startActivityForResult(intent, SAVE_REQUEST)
            pendingBytes = bytes
            pendingResult = result
        } catch (e: ActivityNotFoundException) {
            result.error("no_picker", null, null)
        }
    }

    @Deprecated("FlutterActivity yeni sonuç API'sini desteklemiyor")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_REQUEST) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val bytes = pendingBytes
        val result = pendingResult
        pendingBytes = null
        pendingResult = null

        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            result?.success(false) // vazgeçti
            return
        }
        // Drive gibi bir yer seçilebilir; yazma ekranı dondurmasın.
        thread {
            val saved = bytes != null && write(uri, bytes)
            if (!saved) delete(uri) // boş veya yarım dosya kalmasın
            runOnUiThread {
                if (saved) {
                    open(uri)
                    result?.success(true)
                } else {
                    result?.error("write_failed", null, null)
                }
            }
        }
    }

    private fun write(uri: Uri, bytes: ByteArray): Boolean = try {
        contentResolver.openOutputStream(uri)?.use { it.write(bytes) } != null
    } catch (e: Exception) {
        false
    }

    private fun delete(uri: Uri) {
        try {
            DocumentsContract.deleteDocument(contentResolver, uri)
        } catch (e: Exception) {
            // Silinemezse yapılacak bir şey yok; hata zaten bildiriliyor.
        }
    }

    /** PDF açan uygulama yoksa dosya yine kaydedilmiştir. */
    private fun open(uri: Uri) {
        try {
            startActivity(
                Intent(Intent.ACTION_VIEW)
                    .setDataAndType(uri, PDF)
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
            )
        } catch (e: Exception) {
            // Dosya kaydedildi; uygulama "PDF kaydedildi" yazar.
        }
    }

    private companion object {
        const val PDF = "application/pdf"
        const val SAVE_REQUEST = 3801
    }
}
