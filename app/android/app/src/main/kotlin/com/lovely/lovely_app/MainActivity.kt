package com.lovely.lovely_app

import android.app.Activity
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var pendingExport: PendingExport? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_PRIVACY_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == SET_SECURE_METHOD) {
                    setSecureWindow(call.arguments as? Boolean ?: false)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXPORT_CHANNEL)
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                val name = call.argument<String>("name")
                val text = call.argument<String>("text")
                if (call.method == SHARE_TEXT_METHOD && text != null) {
                    val intent = Intent(Intent.ACTION_SEND)
                        .setType("text/plain")
                        .putExtra(Intent.EXTRA_TEXT, text)
                    startActivity(Intent.createChooser(intent, null))
                    result.success(null)
                } else if (call.method != SAVE_DOCUMENT_METHOD || path == null || name == null) {
                    result.notImplemented()
                } else if (pendingExport != null) {
                    result.error(EXPORT_ERROR, "Another export is in progress", null)
                } else {
                    openSaveDialog(PendingExport(File(path), name, result))
                }
            }
    }

    private fun openSaveDialog(export: PendingExport) {
        pendingExport = export
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/zip")
            .putExtra(Intent.EXTRA_TITLE, export.name)
        try {
            startActivityForResult(intent, SAVE_DOCUMENT_REQUEST)
        } catch (error: Exception) {
            pendingExport = null
            export.result.error(EXPORT_ERROR, error.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_DOCUMENT_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val export = pendingExport ?: return
        pendingExport = null
        val target = data?.data
        if (resultCode != Activity.RESULT_OK || target == null) {
            export.result.success(null)
            return
        }
        thread { copyExport(export, target) }
    }

    private fun copyExport(export: PendingExport, target: Uri) {
        val createdByDialog = documentSize(target) == 0L
        try {
            val output = checkNotNull(contentResolver.openOutputStream(target, "wt"))
            output.use { sink -> export.source.inputStream().use { it.copyTo(sink) } }
            val savedName = displayName(target) ?: export.name
            runOnUiThread { export.result.success(savedName) }
        } catch (error: Exception) {
            if (createdByDialog) {
                runCatching { DocumentsContract.deleteDocument(contentResolver, target) }
            }
            runOnUiThread { export.result.error(EXPORT_ERROR, error.message, null) }
        }
    }

    private fun displayName(uri: Uri): String? =
        queryDocument(uri, OpenableColumns.DISPLAY_NAME) { it.getString(0) }

    private fun documentSize(uri: Uri): Long? =
        queryDocument(uri, OpenableColumns.SIZE) { if (it.isNull(0)) null else it.getLong(0) }

    private fun <T> queryDocument(uri: Uri, column: String, read: (Cursor) -> T?): T? = runCatching {
        contentResolver.query(uri, arrayOf(column), null, null, null)
            ?.use { if (it.moveToFirst()) read(it) else null }
    }.getOrNull()

    private fun setSecureWindow(secure: Boolean) {
        if (secure) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private class PendingExport(
        val source: File,
        val name: String,
        val result: MethodChannel.Result,
    )

    private companion object {
        const val EXPORT_CHANNEL = "com.lovely.lovely_app/export"
        const val SAVE_DOCUMENT_METHOD = "saveDocument"
        const val SHARE_TEXT_METHOD = "shareText"
        const val SAVE_DOCUMENT_REQUEST = 4101
        const val EXPORT_ERROR = "export_failed"
        const val SCREEN_PRIVACY_CHANNEL = "com.lovely.lovely_app/screen_privacy"
        const val SET_SECURE_METHOD = "setSecure"
    }
}
