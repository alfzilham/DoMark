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

import android.net.Uri
import android.content.ActivityNotFoundException
import android.app.Activity
import android.content.ClipData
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
import java.lang.ref.WeakReference

object OutputStore {

    private const val TAG = "DoMarkOutput"
    const val CHANNEL = "com.domark/output"

    // Kode alasan kegagalan `shareFile`. String KOSONG berarti berhasil.
    //
    // Dulu method ini mengembalikan Boolean dan semua kegagalan jadi
    // `false` yang sama persis. Akibatnya penyebabnya hilang: activity
    // yang null terlihat identik dengan tidak adanya app yang bisa
    // menerima, padahal keduanya punya sebab dan perbaikan berbeda.
    private const val OK = ""
    private const val REASON_NO_PATH = "no_path"
    private const val REASON_NO_CONTEXT = "no_context"
    private const val REASON_OUTSIDE = "outside_files_dir"
    private const val REASON_MISSING = "file_missing"
    private const val REASON_URI = "uri_failed"
    private const val REASON_NO_RECEIVER = "no_receiver"
    private const val REASON_FAILED = "failed"

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    @Volatile
    private var appContext: Context? = null

    private val filesDir: File?
        get() = appContext?.filesDir

    // `WeakReference`, bukan referensi kuat. `OutputStore` adalah object
    // yang hidup selama proses; Activity bisa di-recreate (rotasi) tanpa
    // `configureFlutterEngine` dipanggil lagi kalau engine di-retain.
    // Referensi kuat ke Activity yang sudah mati akan membuat
    // `startActivity` gagal tanpa alasan yang jelas.
    @Volatile
    private var activityRef: WeakReference<Activity>? = null

    /**
     * [act] WAJIB Activity, bukan `applicationContext`.
     *
     * Ini akar bug "Bagikan file" yang selalu gagal: sebelumnya
     * `applicationContext` diteruskan, dan
     * `context as? android.app.Activity` menghasilkan null. Chooser
     * butuh Activity untuk muncul di task yang benar.
     *
     * `appContext` diambil dari sini juga, jadi pemanggil cukup
     * mengoper satu objek.
     */
    fun attach(act: Activity, messenger: BinaryMessenger) {
        appContext = act.applicationContext
        activityRef = WeakReference(act)
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareFile" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrEmpty()) {
                        result.success(REASON_NO_PATH)
                    } else {
                        try {
                            // String: kosong = berhasil, isi = kode alasan.
                            result.success(shareFile(path))
                        } catch (t: Throwable) {
                            Log.w(TAG, "gagal menyiapkan Intent share", t)
                            result.success(REASON_FAILED)
                        }
                    }
                }
                "openLink" -> {
                    result.success(openLink(act, call.argument<String>("url")))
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
     * Buka tautan https atau mailto di aplikasi lain. DoMark sendiri tidak
     * memakai jaringan, jadi ini tidak butuh izin INTERNET.
     */
    private fun openLink(act: Activity, url: String?): Boolean {
        val uri = Uri.parse(url ?: return false)
        if (uri.scheme != "https" && uri.scheme != "mailto") return false
        return try {
            act.startActivity(Intent(Intent.ACTION_VIEW, uri))
            true
        } catch (t: ActivityNotFoundException) {
            false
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
    private fun shareFile(path: String): String {
        val root = filesDir ?: return REASON_NO_CONTEXT
        val target = File(path).canonicalFile
        val rootPath = root.canonicalPath
        // Path di luar area aplikasi ditolak, sama seperti
        // `deleteIfOwned`. Share intent adalah jalur yang bisa
        // Assisialisasi file; batasi ke file milik app sendiri.
        //
        // Path-nya sengaja TIDAK ikut dikembalikan sebagai alasan: string
        // ini bisa sampai ke UI, dan path internal app tidak ada gunanya
        // bagi user.
        if (target.path != rootPath &&
            !target.path.startsWith("$rootPath${File.separator}")
        ) {
            return REASON_OUTSIDE
        }
        if (!target.exists()) {
            return REASON_MISSING
        }

        val ctx = appContext ?: return REASON_NO_CONTEXT
        val uri = try {
            androidx.core.content.FileProvider.getUriForFile(
                ctx,
                "${ctx.packageName}.fileprovider",
                target,
            )
        } catch (t: Throwable) {
            // Typically: authority tidak terdaftar di manifest, atau path
            // di luar <files-path> yang dikonfigurasi.
            Log.w(TAG, "getUriForFile gagal untuk ${target.name}", t)
            return REASON_URI
        }

        val mime = mimeOf(target)
        val send = Intent(Intent.ACTION_SEND).apply {
            type = mime
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            // WAJIB, bukan opsional. Sejak Android 7.1 grant permission
            // dipropagasi lewat `Intent.clipData`; flag saja tidak cukup.
            // Tanpa ini, chooser bisa terbuka rapi tapi app tujuan gagal
            // membaca file - gejala yang jauh lebih membingungkan.
            clipData = ClipData.newRawUri(mime, uri)
        }

        // Tidak ada app yang bisa menerima tipe ini? Jangan buka chooser
        // kosong; laporkan sebagai alasan yang bisa ditindaklanjuti.
        if (send.resolveActivity(ctx.packageManager) == null) {
            return REASON_NO_RECEIVER
        }

        val chooser = Intent.createChooser(send, ctx.getString(R.string.share_chooser_title))
        val act = activityRef?.get()
        if (act != null && !act.isFinishing && !act.isDestroyed) {
            act.startActivity(chooser)
            return OK
        }

        // Activity sudah tidak hidup - misalnya di-recreate saat engine
        // tetap sama, jadi `attach` tidak dipanggil ulang. Menjalankan
        // dari application context tetap membuka chooser, walau di task
        // baru. Lebih baik daripada gagal total dengan pesan kabur.
        Log.w(TAG, "activity tidak hidup, chooser dijalankan dari app context")
        chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            ctx.startActivity(chooser)
            OK
        } catch (t: Throwable) {
            Log.w(TAG, "startActivity dari app context gagal", t)
            REASON_NO_CONTEXT
        }
    }

    private fun mimeOf(f: File): String = when (f.extension.lowercase()) {
        "zip" -> "application/zip"
        "md" -> "text/markdown"
        "pdf" -> "application/pdf"
        else -> "application/octet-stream"
    }
}
