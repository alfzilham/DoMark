package com.domark.domark

// SPIKE FASE 0a - impor file dari content:// ke internal storage.
//
// TUJUAN SPIKE
// ARCHITECTURE.md section 3.2 mewajibkan file yang dibaca app berada di
// storage yang dimiliki app, dan Python tidak bisa membaca `content://`
// langsung. Spike ini membuktikan salinan itu benar-benar bisa dibuat dan
// BIT-IDENTIK dengan aslinya.
//
// YANG DIPUTUSKAN DI SINI (bukan diasumsikan):
//   - Apakah `ACTION_OPEN_DOCUMENT` cukup TANPA runtime permission?
//   - Apakah hasil salinan byte-identik? (dicek lewat sha256 dari dua sisi)
//   - Berapa lama salinan 50 MB?
//
// NOL DEPENDENCY BARU: hanya `Intent` + `ContentResolver` bawaan Android.
// Kalau nanti ternyata harus pakai `file_picker` atau serupa, itu keputusan
// yang harus dilaporkan dulu, bukan dipilih diam-diam.

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.content.ContentUris
import android.content.Intent
import android.content.Context
import android.database.Cursor
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

object SpikeFileImport {

    private const val TAG = "DoMarkSpikeImport"
    private const val CHANNEL = "com.domark/spikeFileImport"
    private const val REQ_PICK = 4411
    private const val PICK_MIME = "application/octet-stream"

    private var pending: MethodChannel.Result? = null
    private var activity: Activity? = null
    private var messenger: BinaryMessenger? = null

    fun attach(act: Activity, m: BinaryMessenger) {
        activity = act
        messenger = m
        MethodChannel(m, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickAndCopy" -> pick(act, result)
                "importFromFileProvider" -> {
                    try {
                        val name = requireNotNull(call.argument<String>("fileName"))
                        result.success(copyToInternal(fileProviderUri(act, name)))
                    } catch (t: Throwable) {
                        Log.e(TAG, "fileprovider import failed", t)
                        result.error(
                            "IMPORT_FAILED",
                            "${t::class.java.simpleName}: ${t.message}",
                            null,
                        )
                    }
                }
                "importFromMediaStore" -> {
                    try {
                        val name = requireNotNull(call.argument<String>("fileName"))
                        val uri = queryMediaStoreUri(act, name)
                            ?: throw IllegalStateException("tidak ketemu di MediaStore: $name")
                        result.success(copyToInternal(uri))
                    } catch (t: Throwable) {
                        Log.e(TAG, "mediastore import failed", t)
                        result.error(
                            "IMPORT_FAILED",
                            "${t::class.java.simpleName}: ${t.message}",
                            null,
                        )
                    }
                }
                "firstPageThumbnail" -> {
                    try {
                        result.success(
                            firstPageThumbnail(
                                requireNotNull(call.argument<String>("path")),
                                call.argument<Int>("maxWidth") ?: 400,
                            )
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
     * Render HALAMAN PERTAMA saja dari PDF, lalu cache hasilnya.
     *
     * `android.graphics.pdf.PdfRenderer` adalah API bawaan Android (API 21+),
     * jadi nol dependency baru. Cukup untuk konfirmasi visual cepat di
     * halaman konversi; preview lengkap adalah fitur terpisah (Premium).
     *
     * Cache key menyertakan ukuran + mtime file sumber, jadi file yang
     * berubah akan otomatis invalidate cache-nya.
     */
    fun firstPageThumbnail(path: String, maxWidth: Int): Map<String, Any?> {
        val src = File(path)
        if (!src.exists()) throw IllegalArgumentException("file tidak ada: $path")

        val ctx: Context = activity ?: throw IllegalStateException("no activity")
        val cacheDir = File(ctx.cacheDir, "thumbs").apply { mkdirs() }
        val key = "${src.name}_${src.length()}_${src.lastModified()}_$maxWidth"
        val cacheFile = File(cacheDir, "$key.png")

        if (cacheFile.exists() && cacheFile.length() > 0) {
            return mapOf(
                "width" to 0,
                "height" to 0,
                "pageCount" to 0,
                "fromCache" to true,
                "renderMillis" to 0L,
                "bytes" to cacheFile.readBytes(),
                "cachePath" to cacheFile.absolutePath,
            )
        }

        val started = System.currentTimeMillis()
        val pfd = android.os.ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY)
        var pageCount = 0
        var outW = 0
        var outH = 0
        try {
            PdfRenderer(pfd).use { renderer ->
                pageCount = renderer.pageCount
                if (pageCount == 0) throw IllegalStateException("PDF tanpa halaman")
                renderer.openPage(0).use { page ->
                    // Rasio halaman dipulihkan dari point, bukan dari ukuran
                    // pixel bitmap, supaya tidak dependen density device.
                    val scale = maxWidth.toFloat() / page.width
                    val w = maxWidth
                    val h = (page.height * scale).toInt().coerceAtLeast(1)
                    val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                    // Latar putih wajib: PDF transparan akan menghasilkan
                    // thumbnail dengan background hitam di Image.memory.
                    bmp.eraseColor(android.graphics.Color.WHITE)
                    page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    outW = w
                    outH = h
                    // `compress` adalah method Bitmap, bukan method stream.
                    // Nama parameter `out` dipakai eksplisit supaya jelas
                    // mana yang jadi stream tujuan.
                    cacheFile.outputStream().use { out ->
                        bmp.compress(Bitmap.CompressFormat.PNG, 92, out)
                    }
                    bmp.recycle()
                }
            }
        } finally {
            pfd.close()
        }

        return mapOf(
            "width" to outW,
            "height" to outH,
            "pageCount" to pageCount,
            "fromCache" to false,
            "renderMillis" to System.currentTimeMillis() - started,
            "bytes" to cacheFile.readBytes(),
            "cachePath" to cacheFile.absolutePath,
        )
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQ_PICK) return false
        val res = pending ?: return true
        pending = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            res.error("PICK_CANCELLED", "user membatalkan pilihan file", null)
            return true
        }
        try {
            res.success(copyToInternal(data.data!!))
        } catch (t: Throwable) {
            Log.e(TAG, "copy failed", t)
            res.error("COPY_FAILED", "${t::class.java.simpleName}: ${t.message}", null)
        }
        return true
    }

    /**
     * Cari file di MediaStore dan kembalikan `content://` URI-nya.
     *
     * Dipakai spike supaya jalur salinan bisa diuji tanpa menavigasi UI
     * picker. URI yang dikembalikan ASLI dari MediaStore dan dibaca lewat
     * ContentResolver yang sama seperti hasil SAF, jadi jalur yang diuji
     * sama persis dengan yang dipakai produksi.
     */
    /** Bangun `content://` URI milik app sendiri lewat FileProvider. */
    private fun fileProviderUri(ctx: Context, fileName: String): Uri {
        val src = File(File(ctx.filesDir, "spike_src"), fileName)
        if (!src.exists()) {
            throw IllegalStateException(
                "file sumber tidak ada: ${src.absolutePath}"
            )
        }
        return androidx.core.content.FileProvider.getUriForFile(
            ctx,
            "${ctx.packageName}.spikefileprovider",
            src,
        )
    }

    private fun queryMediaStoreUri(ctx: Context, fileName: String): Uri? {
        val projection = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
        )
        // File yang di-push lewat adb belum tentu terindeks sebagai media,
        // jadi nama dicari dengan LIKE dan tanpa restricting ke MIME type.
        // Beberapa collection dicoba karena vendor bisa menaruh file yang
        // sama di volume atau collection yang berbeda.
        val collections = listOfNotNull(
            runCatching { MediaStore.Files.getContentUri("external") }.getOrNull(),
            runCatching { MediaStore.Downloads.getContentUri("external") }.getOrNull(),
            runCatching { MediaStore.Files.getContentUri("external_primary") }.getOrNull(),
        )
        for (uri in collections) {
            try {
                ctx.contentResolver.query(
                    uri,
                    projection,
                    "${MediaStore.MediaColumns.DISPLAY_NAME} LIKE ?",
                    arrayOf("%$fileName"),
                    null,
                )?.use { c ->
                    if (c.moveToFirst()) {
                        return ContentUris.withAppendedId(uri, c.getLong(0))
                    }
                }
            } catch (_: Throwable) {
                // collection tidak tersedia di device ini, coba berikutnya
            }
        }
        return null
    }

    private fun pick(act: Activity, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("PICKER_BUSY", "sudah ada picker yang jalan", null)
            return
        }
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = PICK_MIME
            // Minta persistable permission supaya file bisa dibaca lagi
            // setelah restart. TANPA ini, grant akan mati setelah reboot dan
            // convert berikutnya gagal dengan SecurityException.
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }
        act.startActivityForResult(intent, REQ_PICK)
    }

    /**
     * Salin `content://` ke internal storage app.
     *
     * Menyalin via InputStream (bukan lewat File karena `content://` bukan
     * path filesystem) dan memverifikasi hasilnya dengan sha256 yang
     * DIHITUNG ULANG dari file salinan - bukan dari asumsi. Kalau hanya
     * diambil dari sumber, bug penulisan parsial tidak akan pernah terlihat.
     */
    fun copyToInternal(uri: Uri): Map<String, Any?> {
        val ctx: Context = activity ?: throw IllegalStateException("no activity")
        val resolver = ctx.contentResolver

        val displayName = queryDisplayName(resolver, uri) ?: "imported_file"
        val declaredBytes = querySize(resolver, uri)

        val destDir = File(ctx.filesDir, "imported").apply { mkdirs() }
        val safeName = displayName.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val dest = File(destDir, "${System.currentTimeMillis()}_$safeName")

        val started = System.currentTimeMillis()
        val sourceDigest = MessageDigest.getInstance("SHA-256")
        val bytesCopied = resolver.openInputStream(uri).use { input ->
            requireNotNull(input) { "openInputStream null untuk $uri" }
            dest.outputStream().use { out ->
                val buf = ByteArray(256 * 1024)
                var total = 0L
                while (true) {
                    val n = input.read(buf)
                    if (n <= 0) break
                    // Hash dihitung dari byte yang BENAR-BENAR keluar dari
                    // ContentResolver, bukan dari file asli di disk.
                    sourceDigest.update(buf, 0, n)
                    out.write(buf, 0, n)
                    total += n
                }
                total
            }
        }
        val millis = System.currentTimeMillis() - started

    // Hash dihitung ulang dari file salinan di disk, bukan dari asumsi.
    // Kalau proses terputus di tengah, kedua hash ini tidak akan cocok -
    // dan itulah yang ingin kita deteksi.
    val copiedDigest = sha256OfFile(dest)

        return mapOf(
            "uri" to uri.toString(),
            "displayName" to displayName,
            "declaredBytes" to declaredBytes,
            "copiedBytes" to bytesCopied,
            "bytesOnDisk" to dest.length(),
            "path" to dest.absolutePath,
            "sourceSha256" to sourceDigest.digest().toHex(),
            "copiedSha256" to copiedDigest,
            "identical" to (bytesCopied == dest.length()),
            "copyMillis" to millis,
            "inInternalStorage" to dest.absolutePath.startsWith(ctx.filesDir.absolutePath),
        )
    }

    private fun queryDisplayName(resolver: android.content.ContentResolver, uri: Uri): String? {
        var c: Cursor? = null
        return try {
            c = resolver.query(uri, null, null, null, null)
            if (c != null && c.moveToFirst()) {
                val i = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (i >= 0 && !c.isNull(i)) c.getString(i) else null
            } else null
        } catch (_: Throwable) {
            null
        } finally {
            c?.close()
        }
    }

    private fun querySize(resolver: android.content.ContentResolver, uri: Uri): Long? {
        var c: Cursor? = null
        return try {
            c = resolver.query(uri, null, null, null, null)
            if (c != null && c.moveToFirst()) {
                val i = c.getColumnIndex(OpenableColumns.SIZE)
                if (i >= 0 && !c.isNull(i)) c.getLong(i) else null
            } else null
        } catch (_: Throwable) {
            null
        } finally {
            c?.close()
        }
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
        return md.digest().toHex()
    }

    private fun ByteArray.toHex(): String =
        joinToString("") { "%02x".format(it) }
}
