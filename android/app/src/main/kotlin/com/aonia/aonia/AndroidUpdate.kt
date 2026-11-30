package com.aonia.aonia

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class UpdateFileProvider : FileProvider()

@Suppress("DEPRECATION")
class AndroidUpdate(private val activity: Activity) {
    private var pending: MethodChannel.Result? = null
    private var expected = ""
    private val file get() = File(activity.filesDir, "aonia-updates/pending.apk")
    private val permissionRequest = 18942
    private val installRequest = 18943

    private fun signers(info: PackageInfo): Set<List<Byte>> {
        val certificates = if (Build.VERSION.SDK_INT >= 28) info.signingInfo?.apkContentsSigners else info.signatures
        return certificates.orEmpty().map { MessageDigest.getInstance("SHA-256").digest(it.toByteArray()).toList() }.toSet()
    }

    private fun versionCode(info: PackageInfo) = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()

    private fun validate() {
        val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val manager = activity.packageManager
        val archive = manager.getPackageArchiveInfo(file.path, flags) ?: error("无法读取安装包或开发者证书，请重新下载")
        val installed = manager.getPackageInfo(activity.packageName, flags)
        check(archive.packageName == activity.packageName && archive.versionName == expected && versionCode(archive) > versionCode(installed)) { "安装包的应用或版本不匹配" }
        val current = signers(installed)
        check(current.isNotEmpty() && current == signers(archive)) { "安装包与当前应用的开发者签名不同，不能覆盖安装" }
    }

    private fun fail(message: String) {
        pending?.error("install", message, null)
        pending = null
    }

    fun install(version: String, result: MethodChannel.Result) {
        if (pending != null) { result.error("busy", "系统安装确认已打开", null); return }
        pending = result
        expected = version
        Thread {
            try {
                validate()
                activity.runOnUiThread {
                    try {
                        if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
                            activity.startActivityForResult(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}")), permissionRequest)
                        } else launch()
                    } catch (_: Exception) { fail("系统不允许此来源安装应用，请检查设备安装策略") }
                }
            } catch (failure: Exception) { activity.runOnUiThread { fail(failure.message ?: "签名校验失败") } }
        }.start()
    }

    private fun launch() {
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.updates", file)
        val intent = Intent(Intent.ACTION_INSTALL_PACKAGE).setData(uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION).putExtra(Intent.EXTRA_RETURN_RESULT, true)
        intent.clipData = ClipData.newRawUri("Aonia", uri)
        activity.startActivityForResult(intent, installRequest)
    }

    fun onResult(request: Int, result: Int, data: Intent?) {
        if (pending == null) return
        if (request == permissionRequest) {
            if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
                fail("未允许 Aonia 安装更新；已下载的安装包会保留")
            } else try { launch() } catch (_: Exception) { fail("未找到可用的系统安装程序") }
        } else if (request == installRequest) {
            val status = data?.getIntExtra("android.intent.extra.INSTALL_RESULT", 0) ?: 0
            if (result == Activity.RESULT_OK) {
                pending?.success(null)
                pending = null
            } else if (status == -7) fail("设备中已有不同签名的 Aonia，不能覆盖安装")
            else if (status == -4) fail("设备存储空间不足")
            else if (status == 0 || status == -115) fail("安装未完成，可再次确认安装")
            else fail("系统未安装更新（$status），请查看安装器的具体提示")
        }
    }
}
