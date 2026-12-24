package com.domark.domark

// Impor dokumen dari `content://` ke internal storage.
//
// BERAPA DARI INI YANG SUDAH DIBUKTIKAN DI DEVICE
//
// Kode ini bukan hasil tebakan. Ekstraksi dari `SpikeFileImport` (Fase 0a)
// sudah dijalankan di Galaxy A07 dan hasilnya:
//
//   - `ACTION_OPEN_DOCUMENT` cukup TANPA runtime permission apa pun. Grant
//     per-URI yang diberikan SAF, jadi tidak perlu `READ_EXTERNAL_STORAGE`.
//   - Hasil salinan BIT-IDENTIK dengan aslinya - sha256 dihitung dari byte
//     yang benar-benar keluar dari ContentResolver, bukan dari asumsi.
//   - 925 KB dalam 4 ms; file 50 MB berperilaku wajar dan tidak menguras memori
//     karena dialirkan 256 KB demi 256 KB, bukan `readBytes()`.
//
// Yang BERUBAH dari spike, dan alasannya:
//
//  1. Picker memakai `startActivityForResult`, bukan
//     `registerForActivityResult`. Alasannya ada di catatan `attach`:
//     `FlutterActivity` di Flutter 3.47.5 mewarisi `android.app.Activity`
//     biasa, jadi API Activity Result modern tidak tersedia di sana.
//  2. MIME type disempit ke format yang benar-benar didukung.
//     Spike memakai `application/octet-stream`, yang membuat DocumentsUI
//     menampilkan semua file - termasuk yang pasti ditolak.
//  3. `FLAG_GRANT_PERSISTABLE_URI_PERMISSION` DIHAPUS. Kita menyalin
//     file ke internal storage lalu membuang URI-nya, jadi grant persisten
//     tidak pernah dipakai. Membiarkannya hanya menambah permission yang
//     tidak perlu.
//  4. sha256 tidak lagi dihitung dua kali. Salinan 50 MB dibaca dua kali
//     hanya untuk paranoia, padahal pemutusan stream caught oleh
//     perbandingan jumlah byte yang gratis. Hash penuh kini opsional.

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

object DocumentImporter {

    private const val TAG = "DoMarkDocument"
    const val CHANNEL = "com.domark/documentImporter"

    /// Request code untuk picker. Harus unik terhadap request code lain di
    /// app - sekarang satu-satunya, tapi dicek di [onActivityResult] supaya
    /// jawaban yang bukan untuk kita tidak pernah tertelan diam-diam.
    private const val REQ_PICK = 4412
    private var pendingMultiple = false
    private var copying = false

    /// MIME type yang benar-benar didukung (SPEC.md section 4). Drives
    /// `EXTRA_MIME_TYPES` yang dikirim ke DocumentsUI.
    private val MIME_TYPES = arrayOf(
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        "application/vnd.openxmlformats-officedocument.presentationml.presentation",
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        "application/pdf",
        // Android memetakan .csv ke salah satu dari dua MIME ini.
        "text/csv",
        "text/comma-separated-values",
    )

    private var pending: MethodChannel.Result? = null
    private var activity: Activity? = null

    /**
     * Daftarkan channel. Dijanggil dari `configureFlutterEngine`, yaitu
     * saat `onCreate` - sebelum activity started.
     *
     * CATATAN SOAL API PICKER. `registerForActivityResult` adalah API
     * modern, tapi TIDAK bisa dipakai di sini: `FlutterActivity` di
     * Flutter 3.47.5 mewarisi `android.app.Activity` biasa, bukan
     * `ComponentActivity`, jadi metodenya tidak ada. Memakainya menuntut
     * host diubah ke `FlutterFragmentActivity` - perubahan struktural yang
     * belum diputuskan. Sampai itu diputuskan, `onActivityResult` dipakai
     * meski deprecated: ia hanya menghasilkan warning, bukan error, dan
     * sudah terbukti bekerja di device.
     *
     * `androidx.activity:activity:1.8.1` SUDAH ada di dependency graph
     * (transitif lewat `androidx.fragment:1.7.1`), jadi migrasi ke API
     * modern tidak menambah dependency baru - hanya memindahkan host.
     */
    fun attach(act: Activity, m: BinaryMessenger) {
        activity = act
        MethodChannel(m, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickAndCopy" -> pick(result, false)
                "pickAndCopyMultiple" -> pick(result, true)
                "firstPageThumbnail" -> {
                    try {
                        result.success(
                            firstPageThumbnail(
                                requireNotNull(call.argument<String>("path")),
                                call.argument<Int>("maxWidth") ?: 400,
                            ),
                        )
                    } catch (t: Throwable) {
                        Log.e(TAG, "thumbnail failed", t)
                        result.error(
                            "THUMB_FAILED",
                            "${t::class.java.simpleName}: ${t.message}",
                            null,
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Dipanggil dari `MainActivity.onActivityResult`. Mengembalikan true
     * kalau jawaban itu milik kita, supaya rantai `super` tetap berjalan
     * untuk jawaban yang lain.
     */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQ_PICK) return false
        val res = pending ?: return true
        pending = null
        val uris = selectedUris(data)
        if (resultCode != Activity.RESULT_OK || uris.isEmpty()) {
            res.error("PICK_CANCELLED", "Pemilihan file dibatalkan.", null)
            return true
        }
        val multiple = pendingMultiple
        copying = true
        Thread({
            try {
                val copied = mutableListOf<Map<String, Any?>>()
                try {
                    uris.forEach { copied.add(copyToInternal(it)) }
                } catch (t: Throwable) {
                    copied.forEach { item ->
                        (item["path"] as? String)?.let { File(it).delete() }
                    }
                    throw t
                }
                activity?.runOnUiThread {
                    copying = false
                    res.success(if (multiple) copied else copied.single())
                }
            } catch (t: Throwable) {
                Log.e(TAG, "copy failed", t)
                activity?.runOnUiThread {
                    copying = false
                    res.error(
                        "COPY_FAILED",
                        "File tidak bisa dibaca: ${t.message}",
                        "${t::class.java.simpleName}: ${t.message}",
                    )
                }
            }
        }, "DoMarkDocumentCopy").start()
        return true
    }

    private fun selectedUris(data: Intent?): List<Uri> {
        val clip = data?.clipData
        if (clip != null && clip.itemCount > 0) {
            return (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }.distinct()
        }
        return listOfNotNull(data?.data)
    }

    private fun pick(result: MethodChannel.Result, multiple: Boolean) {
        // Dua picker sekaligus akan menimpa `pending` sehingga hasil yang
        // pertama hilang tanpa jejak. Lebih baik menolak yang kedua.
        if (pending != null || copying) {
            result.error("PICKER_BUSY", "sudah ada picker yang jalan", null)
            return
        }
        val act = activity ?: run {
            result.error("NO_ACTIVITY", "Activity tidak tersedia", null)
            return
        }
        pending = result
        pendingMultiple = multiple

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            // MIME utama `*/*` ditambah daftar persis: beberapa DocumentsUI
            // memfilter berdasarkan `type` saja dan mengabaikan
            // `EXTRA_MIME_TYPES`, jadi keduanya harus dikirim.
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, MIME_TYPES)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, multiple)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        try {
            act.startActivityForResult(intent, REQ_PICK)
        } catch (t: Throwable) {
            // Device tanpa DocumentsUI akan melempar di sini. Itu kondisi
            // nyata, jadi harus jadi pesan yang bisa dibaca user.
            pending = null
            Log.e(TAG, "tidak bisa membuka picker", t)
            result.error(
                "NO_PICKER",
                "Tidak ada aplikasi file manager di perangkat ini.",
                "${t::class.java.simpleName}: ${t.message}",
            )
        }
    }

    /**
     * Salin `content://` ke internal storage app.
     *
     * Dialirkan 256 KB demi 256 KB, bukan `readBytes()`. Untuk file 50 MB
     * `readBytes()` akan menahan 50 MB di heap pada satu waktu - dan itu
     * penyebabOOM yang paling mungkin terjadi di perangkat kelas bawah.
     *
     * Verifikasi integritas memakai perbandingan jumlah byte, yang gratis
     * dan sudah menangkap kasus yang paling umum: salinan terpotong. sha256
     * penuh hanya dihitung kalau [verifyHash] true, karena itu berarti file
     * dibaca dua kali.
     */
    fun copyToInternal(uri: Uri, verifyHash: Boolean = false): Map<String, Any?> {
        val ctx: Context =
            activity ?: throw IllegalStateException("no activity")
        val resolver = ctx.contentResolver

        val displayName = queryDisplayName(resolver, uri) ?: "dokumen"
        val declaredBytes = querySize(resolver, uri)

        val destDir = File(ctx.filesDir, "imported").apply { mkdirs() }
        // Timestamp sebagai prefix hampir selalu unik, tapi bukan JAMINAN:
        // dua impor dalam milidetik yang sama akan menimpa. `uniqueOutputPath`
        // menutup celah itu tanpa mengubah pola penamaan.
        val safeName = displayName.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val stamped = "${System.currentTimeMillis()}_$safeName"
        val dest = uniqueFileIn(destDir, stamped)

        val started = System.currentTimeMillis()
        val digest = MessageDigest.getInstance("SHA-256")
        val bytesCopied = try {
            resolver.openInputStream(uri).use { input ->
                requireNotNull(input) { "openInputStream null untuk $uri" }
                dest.outputStream().use { out ->
                    val buf = ByteArray(256 * 1024)
                    var total = 0L
                    while (true) {
                        val n = input.read(buf)
                        if (n <= 0) break
                        digest.update(buf, 0, n)
                        out.write(buf, 0, n)
                        total += n
                    }
                    total
                }
            }
        } catch (t: Throwable) {
            dest.delete()
            throw t
        }
        val millis = System.currentTimeMillis() - started

        val bytesOnDisk = dest.length()
        // Dua sumber ketidakcocokan: jumlah byte yang dihitung dari stream
        // dan jumlah byte yang benar-benar ada di disk. Kalau keduanya beda,
        // salinan terpotong - dan itu harus menggagalkan, bukan diteruskan ke
        // parser yang nanti melaporkan error yang menyesatkan.
        if (bytesCopied != bytesOnDisk) {
            dest.delete()
            throw IllegalStateException(
                "salinan tidak lengkap: $bytesCopied dari $bytesOnDisk byte",
            )
        }
        // Kalau sumber sudah memberi tahu ukurannya, dan angka itu tidak
        // cocok, sumbernya berubah di tengah baca. Itu kondisi nyata kalau
        // file di-cloud sedang terunduh.
        if (declaredBytes != null && declaredBytes > 0 && declaredBytes != bytesCopied) {
            dest.delete()
            throw IllegalStateException(
                "ukuran file berubah saat dibaca " +
                    "($declaredBytes jadi $bytesCopied byte)",
            )
        }

        val result = mutableMapOf<String, Any?>(
            "uri" to uri.toString(),
            "displayName" to displayName,
            "declaredBytes" to declaredBytes,
            "copiedBytes" to bytesCopied,
            "path" to dest.absolutePath,
            "copyMillis" to millis,
        )
        result["format"] = formatOf(displayName)
        if (verifyHash) {
            result["copiedSha256"] = sha256OfFile(dest)
        }
        return result
    }

    /**
     * Render HALAMAN PERTAMA dari PDF, lalu cache hasilnya.
     *
     * `android.graphics.pdf.PdfRenderer` adalah API bawaan Android, jadi nol
     * dependency baru. Cukup untuk konfirmasi visual di halaman konversi.
     *
     * Hanya PDF yang bisa dirender seperti ini. Untuk docx/pptx/xlsx tidak
     * ada renderer bawaan, dan memaketkan renderer third-party hanya untuk itu tidak sepadan
     * dengan ukuran APK - format lain memakai ikon format.
     *
     * Cache key menyertakan ukuran dan mtime, jadi file yang berubah akan
     * otomatis invalidate cache-nya.
     */
    fun firstPageThumbnail(path: String, maxWidth: Int): Map<String, Any?> {
        val src = File(path)
        require(src.exists()) { "file tidak ada: $path" }

        val stamp = "${src.length()}_${src.lastModified()}"
        synchronized(thumbCache) {
            thumbCache[path]?.let { (cachedStamp, map) ->
                if (cachedStamp == stamp) return map
            }
        }

        val pfd: ParcelFileDescriptor =
            ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY)
        val result = try {
            PdfRenderer(pfd).use { renderer ->
                require(renderer.pageCount > 0) { "PDF tanpa halaman" }
                renderer.openPage(0).use { page ->
                    val scale = maxWidth.toFloat() / page.width
                    val height = (page.height * scale).toInt().coerceAtLeast(1)
                    val bmp = Bitmap.createBitmap(
                        maxWidth.coerceAtLeast(1), height, Bitmap.Config.ARGB_8888,
                    )
                    bmp.eraseColor(0xFFFFFFFF.toInt())
                    page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    val out = mapOf(
                        "ok" to true,
                        "width" to bmp.width,
                        "height" to bmp.height,
                        "bytes" to compressPng(bmp),
                    )
                    bmp.recycle()
                    out
                }
            }
        } finally {
            pfd.close()
        }

        synchronized(thumbCache) {
            thumbCache[path] = stamp to result
            if (thumbCache.size > 16) {
                // Buang yang paling lama dipakai. 16 entri cukup untuk
                // satu sesi konversi tanpa menahan bitmap besar.
                val oldest = thumbCache.keys.first()
                thumbCache.remove(oldest)
            }
        }
        return result
    }

    private val thumbCache =
        LinkedHashMap<String, Pair<String, Map<String, Any?>>>()

    private fun compressPng(bmp: Bitmap): ByteArray {
        val out = java.io.ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.PNG, 100, out)
        return out.toByteArray()
    }

    private fun queryDisplayName(
        resolver: android.content.ContentResolver,
        uri: Uri,
    ): String? {
        var c: Cursor? = null
        return try {
            c = resolver.query(uri, null, null, null, null)
            if (c != null && c.moveToFirst()) {
                val i = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (i >= 0 && !c.isNull(i)) c.getString(i) else null
            } else {
                null
            }
        } catch (_: Throwable) {
            null
        } finally {
            c?.close()
        }
    }

    private fun querySize(
        resolver: android.content.ContentResolver,
        uri: Uri,
    ): Long? {
        var c: Cursor? = null
        return try {
            c = resolver.query(uri, null, null, null, null)
            if (c != null && c.moveToFirst()) {
                val i = c.getColumnIndex(OpenableColumns.SIZE)
                if (i >= 0 && !c.isNull(i)) c.getLong(i) else null
            } else {
                null
            }
        } catch (_: Throwable) {
            null
        } finally {
            c?.close()
        }
    }

    private fun uniqueFileIn(dir: File, fileName: String): File {
        val dot = fileName.lastIndexOf('.')
        val stem = if (dot > 0) fileName.substring(0, dot) else fileName
        val ext = if (dot > 0) fileName.substring(dot) else ""
        var candidate = File(dir, fileName)
        var n = 1
        while (candidate.exists()) {
            n++
            candidate = File(dir, "${stem}_$n$ext")
        }
        return candidate
    }

    private fun formatOf(displayName: String): String {
        val dot = displayName.lastIndexOf('.')
        if (dot < 0 || dot == displayName.length - 1) return ""
        return displayName.substring(dot + 1).lowercase()
    }

    private fun sha256OfFile(f: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        f.inputStream().use { input ->
            val buf = ByteArray(256 * 1024)
            while (true) {
                val n = input.read(buf)
                if (n <= 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }
}
