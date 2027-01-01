package com.domark.domark

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.workDataOf
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.TimeUnit

/** The Android side of the in-app update. Dart downloads and hashes, this installs. */
object UpdateBridge {
    private const val CHANNEL = "com.domark/update"

    fun attach(act: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "installedVersionCode" -> result.success(versionCode(act).toInt())
                    "folder" -> result.success(File(act.cacheDir, "updates").path)
                    "verifyApk" -> result.success(verify(act, call.argument<String>("path")!!))
                    "canInstall" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            act.packageManager.canRequestPackageInstalls(),
                    )
                    "openInstallSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            act.startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:${act.packageName}"),
                                ),
                            )
                        }
                        result.success(null)
                    }
                    "install" -> {
                        install(act, call.argument<String>("path")!!)
                        result.success(null)
                    }
                    "schedule" -> {
                        schedule(act.applicationContext, call.argument<String>("url")!!)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("update_failed", e.javaClass.simpleName, null)
            }
        }
    }

    fun versionCode(context: Context): Long =
        code(context.packageManager.getPackageInfo(context.packageName, 0))

    @Suppress("DEPRECATION")
    private fun code(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong()

    @Suppress("DEPRECATION")
    private fun signers(info: PackageInfo): Set<Signature> {
        val modern = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.signingInfo?.apkContentsSigners else null
        return (modern ?: info.signatures)?.toSet() ?: emptySet()
    }

    /** Same package, not older, and signed with the certificate of the installed app. */
    @Suppress("DEPRECATION")
    private fun verify(context: Context, path: String): Boolean {
        val updates = File(context.cacheDir, "updates").canonicalPath
        val file = File(path).canonicalFile
        if (file.parent != updates) return false
        var flags = PackageManager.GET_SIGNATURES
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) flags = flags or PackageManager.GET_SIGNING_CERTIFICATES
        val pm = context.packageManager
        val next = pm.getPackageArchiveInfo(file.path, flags) ?: return false
        val own = pm.getPackageInfo(context.packageName, flags)
        val expected = signers(own)
        return next.packageName == context.packageName &&
            code(next) >= code(own) &&
            expected.isNotEmpty() &&
            signers(next) == expected
    }

    private fun install(act: Activity, path: String) {
        check(verify(act, path)) { "untrusted_apk" }
        val uri = FileProvider.getUriForFile(act, "${act.packageName}.fileprovider", File(path))
        act.startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }

    private fun schedule(context: Context, url: String) {
        val request = PeriodicWorkRequestBuilder<UpdateWorker>(24, TimeUnit.HOURS)
            .setInputData(workDataOf(UpdateWorker.URL to url))
            .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
            .build()
        WorkManager.getInstance(context)
            .enqueueUniquePeriodicWork("domark_update", ExistingPeriodicWorkPolicy.UPDATE, request)
    }
}
