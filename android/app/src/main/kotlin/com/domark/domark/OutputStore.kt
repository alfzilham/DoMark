package com.domark.domark

// Penyimpanan hasil konversi (Batch 1).
//
// Satu tanggung jawab: menghapus file hasil yang sudah ditulis Python tapi
// kemudian DITOLAK lapisan validasi di Dart.
//
// Kenapa ini perlu ada (ARCHITECTURE.md section 4):
//
//   Urutan sebenarnya di native adalah
//     1. Python mengonversi
//     2. Python menulis .md / .zip ke storage internal
//     3. Dart memvalidasi hasil
//
//   Validasi ada di Dart, penulisan ada di Python, jadi tidak mungkin
//   memvalidasi SEBELUM menulis. Kalau langkah 3 menolak, file dari
//   langkah 2 sudah ada di disk - padahal user tidak pernah melihatnya,
//   tidak tahu ada, dan tidak bisa menghapusnya.
//
//   Efeknya: setiap percobaan yang gagal validasi meninggalkan file
//   yatim. Untuk user yang sering mencoba dokumen bermasalah, storage
//   internal terisi diam-diam tanpa pernah dibersihkan.
//
//   Opsi yang ditolak: (a) validasi sebelum tulis - mustahil lintas bahasa
//   seperti di atas; (b) hapus setelah ditolak - ini yang dilakukan di sini.
//
// KEAMANAN: `deleteIfExists` hanya boleh menyentuh file di dalam
// `filesDir` aplikasi. Tanpa itu, Dart bisa meminta aplikasi menghapus
// file apa pun yang bisa dibaca proses ini - termasuk database profil
// yang tersimpan di tempat yang sama. Path di luar `filesDir` ditolak
// dan dicatat, bukan dieksekusi.
//
// Kegagalan menghapus TIDAK mengubah hasil konversi jadi error. User
// tetap perlu tahu dokumennya gagal divalidasi - bukan gagal karena
// file tidak bisa dihapus.

import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

object OutputStore {

    private const val TAG = "DoMarkOutput"
    const val CHANNEL = "com.domark/output"

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    @Volatile
    private var appContext: Context? = null

    private val filesDir: File?
        get() = appContext?.filesDir

    @Volatile
    private var activity: android.app.Activity? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        appContext = context.applicationContext
        activity = context as? android.app.Activity
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareFile" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrEmpty()) {
                        result.success(false)
                    } else {
                        try {
                            result.success(shareFile(path))
                        } catch (t: Throwable) {
                            Log.w(TAG, "gagal menyiapkan Intent share: ${t.message}")
                            result.success(false)
                        }
                    }
                }
                "deleteIfExists" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrEmpty()) {
                        result.success(false)
                    } else {
                        scope.launch {
                            val ok = deleteIfOwned(path)
                            withContext(Dispatchers.Main) { result.success(ok) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Hapus satu file hasil - HANYA kalau berada di dalam `filesDir`.
     *
     * Mengembalikan true hanya kalau file benar-benar ada lalu hilang.
     */
    private fun deleteIfOwned(path: String): Boolean {
        val root = filesDir
        if (root == null) {
            Log.w(TAG, "filesDir belum di-set, hapus ditolak")
            return false
        }
        val target = try {
            File(path).canonicalFile
        } catch (t: Throwable) {
            Log.w(TAG, "path tidak bisa di-resolve: ${t.message}")
            return false
        }
        val rootPath = try {
            root.canonicalPath
        } catch (t: Throwable) {
            return false
        }
        if (target.path != rootPath && !target.path.startsWith("$rootPath${File.separator}")) {
            // Di luar area aplikasi: tolak. Ini yang mencegah Dart
            // meminta aplikasi menghapus file di luar miliknya sendiri.
            Log.w(TAG, "path di luar filesDir, hapus ditolak: ${target.path}")
            return false
        }
        if (!target.exists()) return false
        return target.delete()
    }

    /**
     * Siapkan `ACTION_SEND` untuk satu file hasil, lalu buka chooser.
     *
     * Mengembalikan true kalau Intent berhasil disiapkan. Sheet share di
     * Android tidak memberi hasil balik, jadi nilai ini hanya berarti
     * "penyusunan berhasil", bukan "user benar-benar membagikan".
     *
     * KENAPA TANPA `share_plus`. Paket itu adalah pilihan yang wajar, tapi
     * menambah dependency untuk satu Intent yang sudah punya API bawaan.
     * Bridge native sudah jadi pola di project ini (`OutputStore`,
     * `ProgressBridge`), jadi konsisten/additif nol.
     *
     * File harus diubah jadi `content://` lewat FileProvider dulu -
     * Intent `file://` ditolak sejak Android 7 (FileUriExposedException),
     * dan/share ini dijalankan di luar app kita.
     */
    private fun shareFile(path: String): Boolean {
        val root = filesDir
            ?: throw IllegalStateException("filesDir belum di-set")
        val target = File(path).canonicalFile
        val rootPath = root.canonicalPath
        // Path di luar area aplikasi ditolak, sama seperti
        // `deleteIfOwned`. Share intent adalah jalur yang bisa
        //_serializing file; batasi ke file milik app sendiri.
        if (target.path != rootPath &&
            !target.path.startsWith("$rootPath${File.separator}")
        ) {
            throw SecurityException("path di luar filesDir: ${target.path}")
        }
        if (!target.exists()) {
            throw IllegalStateException("file tidak ada: ${target.path}")
        }

        val ctx = appContext
            ?: throw IllegalStateException("context belum di-set")
        val uri = androidx.core.content.FileProvider.getUriForFile(
            ctx,
            "${ctx.packageName}.spikefileprovider",
            target,
        )
        val send = Intent(Intent.ACTION_SEND).apply {
            type = mimeOf(target)
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        val chooser = Intent.createChooser(send, "Bagikan hasil konversi")
        // Chooser dibawa ke activity yang sedang berjalan. Kalau tidak,
        //sistem Android akan complain "no activity found" - dan itu user
        // yang melihat, bukan log.
        val current = activity
            ?: throw IllegalStateException(
                "tidak ada activity untuk menampilkan chooser")
        current.startActivity(chooser)
        return true
    }

    private fun mimeOf(f: File): String = when (f.extension.lowercase()) {
        "zip" -> "application/zip"
        "md" -> "text/markdown"
        "pdf" -> "application/pdf"
        else -> "application/octet-stream"
    }
}
