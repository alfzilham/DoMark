package com.domark.domark

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Enkripsi envelope kunci SQLCipher memakai kunci AES non-exportable. */
object DatabaseKeyVault {
    private const val CHANNEL = "com.domark/keystore"
    private const val ALIAS = "domark.database-key-envelope.v1"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"
    private const val TAG_LENGTH_BITS = 128

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "wrapKey" -> {
                        val encoded = call.argument<String>("key")
                            ?: throw IllegalArgumentException("Kunci tidak tersedia")
                        val cipher = Cipher.getInstance(TRANSFORMATION)
                        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
                        val encrypted = cipher.doFinal(Base64.decode(encoded, Base64.DEFAULT))
                        result.success(
                            mapOf(
                                "nonce" to Base64.encodeToString(cipher.iv, Base64.NO_WRAP),
                                "ciphertext" to Base64.encodeToString(encrypted, Base64.NO_WRAP),
                            ),
                        )
                    }
                    "unwrapKey" -> {
                        val nonce = call.argument<String>("nonce")
                            ?: throw IllegalArgumentException("Nonce tidak tersedia")
                        val encrypted = call.argument<String>("ciphertext")
                            ?: throw IllegalArgumentException("Ciphertext tidak tersedia")
                        val cipher = Cipher.getInstance(TRANSFORMATION)
                        cipher.init(
                            Cipher.DECRYPT_MODE,
                            getOrCreateKey(),
                            GCMParameterSpec(
                                TAG_LENGTH_BITS,
                                Base64.decode(nonce, Base64.DEFAULT),
                            ),
                        )
                        val decoded = cipher.doFinal(Base64.decode(encrypted, Base64.DEFAULT))
                        result.success(Base64.encodeToString(decoded, Base64.NO_WRAP))
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("KEYSTORE_OPERATION_FAILED", error.javaClass.simpleName, null)
            }
        }
    }

    private fun getOrCreateKey(): SecretKey {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (keyStore.getKey(ALIAS, null) as? SecretKey)?.let { return it }

        val generator = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore",
        )
        generator.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setRandomizedEncryptionRequired(true)
                .build(),
        )
        return generator.generateKey()
    }
}
