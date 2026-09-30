package com.domark.domark

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Notifikasi lokal "konversi selesai" (SPEC.md section 4, baris "Notifikasi
 * push saat convert selesai" - berlaku untuk gratis dan premium).
 *
 * CATATAN TERMINOLOGI: SPEC memakai kata "push", tapi aplikasi ini 100%
 * on-device - tidak ada server, tidak ada Firebase, tidak ada jaringan.
 * Yang diimplementasikan di sini adalah notifikasi lokal sistem, dan itu
 * satu-satunya makna "push" yang mungkin di aplikasi ini. Kalau nanti
 * benar-benar dibutuhkan push dari server, itu fitur berbeda dengan
 * biaya dan izin (INTERNET) yang berbeda juga.
 *
 * Izin runtime (Android 13+): `POST_NOTIFICATIONS`. Di bawah Android 13
 * permission-nya implisit dan tidak perlu diminta.
 *
 * Kegagalan di sini TIDAK PERNAH melempar ke Dart. Notifikasi adalah
 * kenyamanan; conversionsnya sendiri sudah sukses dan file sudah ditulis
 * ketika method ini dipanggil. Melempar balik akan mengubah hasil yang
 * sudah benar jadi error, dan itu lebih buruk daripada tidak ada
 * notifikasi sama sekali.
 */
object Notifier {

    private const val TAG = "DoMarkNotifier"
    const val CHANNEL = "com.domark/notifier"

    private const val CHANNEL_ID = "domark_convert"
    private const val NOTIF_ID_SUCCESS = 1001

    // Satu instance per proses; Activity hanya dibuat sekali.
    private var activeStore: NotificationStore? = null

    // Channel dibuat sekali. `IMPORTANCE_DEFAULT` supaya notifikasi muncul
    // di heads-up tanpa harus dinaikkan manual; user yang tidak suka bisa
    // mematikannya lewat setelan sistem, dan itu hak mereka.
    private const val CHANNEL_NAME = "Konversi selesai"
    private const val CHANNEL_DESC =
        "Memberi tahu saat konversi dokumen selesai."

    /**
     * Daftarkan handler channel.
     *
     * Dibanggil dari `onCreate`, jadi siap sebelum Dart sempat memanggil.
     */
    fun attach(act: Activity, messenger: BinaryMessenger) {
        val store = NotificationStore(act)
        activeStore = store
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                // Android 13+: true kalau permission diberikan (atau tidak
                // perlu). Android 12 ke bawah: selalu true, karena izinnya
                // ada sejak install.
                "permissionStatus" -> result.success(store.hasPermission())
                "requestPermission" -> store.requestPermission(
                    act,
                    result,
                )
                // Satu-satunya cara menyalakan notifikasi setelah user
                // menolak dialog runtime adalah lewat setelan sistem.
                // Tanpa method ini, baris Notifikasi di Settings jadi
                // jalan buntu: user tidak bisa mengaktifkan apa pun.
                "openNotificationSettings" -> {
                    result.success(store.openSystemSettings())
                }
                "notifyFinished" -> {
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    val ok = store.notifyFinished(title, body)
                    // `posted: false` berarti tidak ada yang ditampilkan -
                    // permission ditolak. Dart memakai ini untuk diam, bukan
                    // untuk mengeluh: user yang menolak tidakifikasinya
                    // tidak perlu diberi tahu setiap kali.
                    result.success(mapOf("posted" to ok))
                }
                else -> result.notImplemented()
            }
        }
    }

    private class NotificationStore(private val act: Activity) {

        /**
         * Future Dart yang menunggu jawaban dialog permission.
         *
         * Disimpan di objek, bukan di handler, karena
         * `onRequestPermissionsResult` dipanggil oleh Activity - di
         * situlah callback ini berasal, bukan dari channel.
         */
        private var pendingResult: MethodChannel.Result? = null

        fun hasPermission(): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                return NotificationManagerCompat.from(act).areNotificationsEnabled()
            }
            return ContextCompat.checkSelfPermission(
                act,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }

        fun requestPermission(activity: Activity, result: MethodChannel.Result) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                // Tidak ada yang perlu diminta; cek saja apakah user
                // mematikan notifikasi lewat setelan sistem.
                result.success(
                    mapOf(
                        "granted" to hasPermission(),
                        // Tidak ada dialog runtime di sini. Satu-satunya
                        // cara menyalakan lagi adalah lewat setelan
                        // sistem, dan Dart harus mengarahkan ke sana.
                        "needsSystemSettings" to !hasPermission(),
                    ),
                )
                return
            }
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_CODE,
            )
            // `requestPermissions` asynchronous, jadi jawabannya tidak boleh
            // ditebak di sini. Future Dart ditahan sampai
            // `onRequestPermissionsResult` meneruskan jawaban sebenarnya.
            pendingResult = result
        }

        /**
         * Selesaikan future permission yang ditahan [requestPermission].
         *
         * `shouldShowRequestPermissionRationale` sengaja tidak
         * diteruskan ke Dart. Untuk user, "permanen ditolak" dan "ditolak
         * sekali" menghasilkan tindakan yang sama - buka setelan sistem.
         * Membedakan keduanya hanya menambah cabang tanpa tindakan
         * nyata yang bisa dilakukan user.
         */
        fun finishPermissionRequest(activity: Activity, granted: Boolean) {
            val result = pendingResult ?: return
            pendingResult = null
            result.success(
                mapOf(
                    "granted" to granted,
                    "needsSystemSettings" to !granted,
                ),
            )
        }

        /**
         * Buka halaman setelan notifikasi aplikasi ini di pengaturan sistem.
         *
         * Dipakai kalau user sudah menolak dialog runtime: Android tidak
         * menampilkan dialog itu lagi, jadi tanpa halaman setelan tidak ada
         * jalan untuk mengaktifkan notifikasi dari dalam aplikasi.
         */
        fun openSystemSettings(): Boolean {
            return try {
                val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(
                        Settings.EXTRA_APP_PACKAGE,
                        act.packageName,
                    )
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                act.startActivity(intent)
                true
            } catch (e: Exception) {
                // Beberapa OEM tidak punya activity itu. Tidak layak
                // menjatuhkan UI karena preferensi; user masih bisa lewat
                // setelan sistem secara manual.
                Log.e(TAG, "gagal membuka setelan notifikasi: ${e.message}", e)
                false
            }
        }

        fun notifyFinished(title: String?, body: String?): Boolean {
            return try {
                if (!hasPermission()) {
                    Log.i(TAG, "notifikasi dilewati: permission belum diberikan")
                    return false
                }
                ensureChannel(act)

                // Tap membuka aplikasi. Menuju halaman hasil secara
                // langsung (deep link ke route hasil) belum ada - app ini
                // belum punya mekanisme deep link, dan menambahkannya lebih
                // besar daripada nilainya di fase ini. Yang dijanjikan ke
                // user hanya "notifikasi memberitahu selesai", dan itu
                // terpenuhi.
                val intent = Intent(act, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val pending = PendingIntent.getActivity(
                    act,
                    0,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE,
                )

                val notification = NotificationCompat.Builder(act, CHANNEL_ID)
                    // Small icon WAJIB moniker putih; mipmap launcher
                    // akan die-render sebagai kotak penuh di status bar,
                    // jadi itu salah. Ikon framework dipakai sebagai
                    // ganti sementara. Ikon milik app sendiri bisa
                    // menyusul sebagai vector drawable.
                    //
                    // Nama field diverifikasi terhadap android.jar
                    // (API 36): `stat_notify_done` TIDAK ADA. Ikon yang
                    // paling mendekati makna "selesai" di antara yang
                    // tersedia adalah `stat_notify_sync`.
                    .setSmallIcon(android.R.drawable.stat_notify_sync)
                    .setContentTitle(title ?: "Konversi selesai")
                    .setContentText(body ?: "Dokumenmu sudah jadi Markdown.")
                    .setStyle(
                        NotificationCompat.BigTextStyle().bigText(
                            body ?: "Dokumenmu sudah jadi Markdown.",
                        ),
                    )
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setAutoCancel(true)
                    .setContentIntent(pending)
                    .build()

                NotificationManagerCompat.from(act)
                    .notify(NOTIF_ID_SUCCESS, notification)
                true
            } catch (e: Exception) {
                // SecurityException kalau izin dicabut di tengah jalan, dan
                // apa pun yang lain. Notifikasi tidak boleh menjatuhkan
                // hasil konversi yang sudah berhasil.
                Log.e(TAG, "gagal mengirim notifikasi: ${e.message}", e)
                false
            }
        }

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(NotificationManager::class.java)
            if (nm.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = CHANNEL_DESC
                // Tidak dikunci ke user: kalau notifikasi jelek, user harus
                // bisa mematikannya tanpa kehilangan hasil konversinya.
                enableVibration(true)
            }
            nm.createNotificationChannel(channel)
        }
    }

    const val REQUEST_CODE = 9001

    /**
     * Dijanggil dari `MainActivity.onRequestPermissionsResult`.
     *
     * Tanpa ini, future Dart untuk `requestPermission` menggantung
     * selamanya - tidak ada error, hanya tidak pernah selesai.
     */
    fun onRequestPermissionsResult(
        activity: Activity,
        requestCode: Int,
        grantResults: IntArray,
    ) {
        if (requestCode != REQUEST_CODE) return
        val store = activeStore ?: return
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        store.finishPermissionRequest(activity, granted)
    }
}
