package com.aonia.platform

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal fun registerAccountProtection(messenger: BinaryMessenger): MethodChannel {
    val alias = "Aonia.account.v1"
    val channel = MethodChannel(messenger, "aonia/account-protection")
    channel.setMethodCallHandler { call, result ->
        if (call.method !in setOf("seal", "open")) { result.notImplemented(); return@setMethodCallHandler }
        try {
            val bytes = call.arguments as ByteArray
            require(bytes.size in 1..1048576)
            val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            val key = (store.getKey(alias, null) as? SecretKey) ?: run {
                require(call.method == "seal")
                KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
                    init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                        .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
                    generateKey()
                }
            }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            if (call.method == "seal") {
                cipher.init(Cipher.ENCRYPT_MODE, key)
                require(cipher.iv.size == 12)
                result.success(cipher.iv + cipher.doFinal(bytes))
            } else {
                require(bytes.size >= 28)
                cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, bytes, 0, 12))
                result.success(cipher.doFinal(bytes, 12, bytes.size - 12))
            }
        } catch (_: Exception) { result.error("protection", "Android account protection unavailable", null) }
    }
    return channel
}
