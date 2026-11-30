package com.aonia.aonia

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.GeneratedPluginRegistrant

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        GeneratedPluginRegistrant.registerWith(flutterEngine)
        registerAccountProtection(flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aonia/window").setMethodCallHandler { call, result ->
            if (call.method != "openReleases") { result.notImplemented(); return@setMethodCallHandler }
            try {
                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://github.com/coferkim/Aonia/releases/latest")))
                result.success(null)
            } catch (_: Exception) { result.error("browser", "Could not open the release page", null) }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aonia/download").setMethodCallHandler { call, result ->
            if (call.method != "save") { result.notImplemented(); return@setMethodCallHandler }
            val uri = Uri.parse(call.argument<String>("url") ?: "")
            val name = call.argument<String>("name") ?: ""
            val host = uri.host.orEmpty()
            if (uri.scheme != "https" || !listOf("music.126.net", "music.163.com", "music.127.net").any { host == it || host.endsWith(".$it") } || name.isBlank() || name.contains('/') || name.contains('\\')) {
                result.error("invalid", "Invalid download", null); return@setMethodCallHandler
            }
            try {
                val request = DownloadManager.Request(uri).setTitle(name)
                    .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                if (android.os.Build.VERSION.SDK_INT >= 29) request.setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, name)
                else request.setDestinationInExternalFilesDir(this, Environment.DIRECTORY_DOWNLOADS, name)
                (getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager).enqueue(request)
                result.success(null)
            } catch (error: Exception) { result.error("download", "System download unavailable", null) }
        }
    }
}
