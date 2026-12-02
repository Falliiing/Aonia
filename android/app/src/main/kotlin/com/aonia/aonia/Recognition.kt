package com.aonia.aonia

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.media.projection.MediaProjectionConfig
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ResultReceiver
import android.view.View
import android.view.ViewGroup
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream

class Recognition(private val activity: Activity) {
    private val host = "recognition.aonia.invalid"
    private val page = "https://$host/index.html"
    private var result: MethodChannel.Result? = null
    private var web: WebView? = null
    private var serial = 0
    private var consent = false
    private var waitingPermission = false
    private var ready = false
    private val pendingPcm = mutableListOf<String>()
    private var onCandidate: ((String) -> Unit)? = null
    val permissionCode = 18945
    private val projectionCode = 18946

    fun capture(reply: MethodChannel.Result, candidate: (String) -> Unit) {
        if (result != null || consent || waitingPermission) { reply.error("busy", "请先完成当前授权", null); return }
        if (Build.VERSION.SDK_INT < 29) { reply.error("unsupported", "识别设备播放需要 Android 10 或更高版本", null); return }
        result = reply
        onCandidate = candidate
        try {
            if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                waitingPermission = true
                activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), permissionCode)
            } else requestConsent()
        } catch (_: Exception) { waitingPermission = false; consent = false; cancel("无法请求设备音频权限") }
    }
    fun granted() {
        waitingPermission = false
        if (result == null) return
        if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) cancel("设备播放捕获需要系统录音权限")
        else try { requestConsent() } catch (_: Exception) { consent = false; cancel("无法请求设备音频授权") }
    }
    private fun requestConsent() {
        val manager = activity.getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        val prompt = if (Build.VERSION.SDK_INT >= 34) manager.createScreenCaptureIntent(MediaProjectionConfig.createConfigForDefaultDisplay()) else manager.createScreenCaptureIntent()
        consent = true
        activity.startActivityForResult(prompt, projectionCode)
    }
    fun onResult(code: Int, status: Int, data: Intent?) {
        if (code != projectionCode) return
        consent = false
        if (result == null) return
        if (status != Activity.RESULT_OK || data == null) { cancel("未授权捕获设备播放"); return }
        val token = serial
        val receiver = object : ResultReceiver(Handler(Looper.getMainLooper())) {
            override fun onReceiveResult(resultCode: Int, resultData: Bundle?) {
                if (token != serial || result == null) return
                val value = resultData?.getString("pcm")
                when {
                    value != null && resultCode == Activity.RESULT_FIRST_USER -> pendingPcm.add("8:$value")
                    value != null && resultCode == Activity.RESULT_OK -> pendingPcm.add("15:$value")
                    else -> { cancel(resultData?.getString("error") ?: "捕获已结束"); return }
                }
                feed()
            }
        }
        try {
            open()
            activity.startForegroundService(Intent(activity, PlaybackCaptureService::class.java).putExtra("grant", data).putExtra("receiver", receiver))
        } catch (_: Exception) { cancel("无法启动设备播放捕获") }
    }
    private fun feed() {
        if (!ready) return
        for (value in pendingPcm) web?.evaluateJavascript("window.matchPlayback('$value')", null)
        pendingPcm.clear()
    }
    fun cancel(message: String = "已取消识别") = finish(null, message)
    private fun finish(value: String?, message: String?) {
        serial++
        val reply = result
        result = null
        pendingPcm.clear()
        onCandidate = null
        ready = false
        if (Build.VERSION.SDK_INT >= 29) activity.stopService(Intent(activity, PlaybackCaptureService::class.java))
        web?.let { view ->
            view.removeJavascriptInterface("AoniaFingerprint")
            (view.parent as? ViewGroup)?.removeView(view)
            view.stopLoading()
            view.destroy()
        }
        web = null
        if (value != null) reply?.success(value) else reply?.error("recognition", message, null)
    }
    @SuppressLint("SetJavaScriptEnabled", "AddJavascriptInterface")
    private fun open() {
        val token = serial
        val view = WebView(activity)
        web = view
        view.settings.javaScriptEnabled = true
        view.settings.allowFileAccess = false
        view.settings.allowContentAccess = false
        view.isFocusable = false
        view.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        view.alpha = .01f
        view.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = request.url.toString() != page
            override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse {
                val uri = request.url
                val mime = if (uri.path == "/index.html") "text/html" else "application/javascript"
                if (uri.scheme == "https" && uri.authority == host && request.method == "GET" && uri.path in setOf("/index.html", "/capture.js", "/afp.js", "/afp.wasm.js")) {
                    return WebResourceResponse(mime, "utf-8", activity.assets.open("flutter_assets/assets/recognition${uri.path}"))
                }
                return WebResourceResponse("text/plain", "utf-8", 403, "Forbidden", emptyMap(), ByteArrayInputStream(byteArrayOf()))
            }
        }
        view.addJavascriptInterface(object {
            @JavascriptInterface fun complete(value: String) {
                activity.runOnUiThread {
                    if (serial != token || web !== view || view.url != page) return@runOnUiThread
                    if (value == "!ready") { ready = true; feed() }
                    else if (value.startsWith("8:")) {
                        val fingerprint = value.substring(2)
                        if (validFingerprint(fingerprint)) onCandidate?.invoke(fingerprint)
                    } else if (value.startsWith("15:") && validFingerprint(value.substring(3))) finish(value.substring(3), null)
                    else cancel(if (value == "!silence") "未捕获到音乐：设备静音或播放应用不允许捕获" else "未能生成播放音频指纹")
                }
            }
        }, "AoniaFingerprint")
        activity.addContentView(view, ViewGroup.LayoutParams(1,1))
        view.loadUrl(page)
    }

    private fun validFingerprint(value: String) = value.length in 4..16384 && Regex("^[A-Za-z0-9+/]+={0,2}$").matches(value)
}
