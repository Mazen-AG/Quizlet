package com.example.quizlet

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.security.KeyStore
import javax.crypto.KeyGenerator
import javax.crypto.Mac
import javax.crypto.SecretKey

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(
            messenger,
            "quizlet/database_key",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            if (call.method != "databasePassword") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val password = databasePassword(call.argument<Boolean>("allowCreate") == true)
                if (password == null) {
                    result.error("missing_key", "The database key is unavailable.", null)
                } else {
                    result.success(password)
                }
            } catch (_: Exception) {
                result.error("keystore_error", "Could not access the database key.", null)
            }
        }
    }

    private fun databasePassword(allowCreate: Boolean): String? {
        val alias = "quizlet_sqlcipher_v1"
        val keystore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existingKey = keystore.getKey(alias, null)
        if (existingKey == null && !allowCreate) return null

        val key = if (existingKey == null) {
            KeyGenerator.getInstance(
                KeyProperties.KEY_ALGORITHM_HMAC_SHA256,
                "AndroidKeyStore"
            ).apply {
                init(
                    KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN)
                        .setKeySize(256)
                        .build()
                )
            }.generateKey()
        } else {
            existingKey as SecretKey
        }

        // Derive the SQLCipher password without exporting the Keystore key.
        val mac = Mac.getInstance("HmacSHA256").apply { init(key) }
        val password = mac.doFinal("Quizlet SQLCipher database v1".toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(password, Base64.NO_WRAP)
    }
}
