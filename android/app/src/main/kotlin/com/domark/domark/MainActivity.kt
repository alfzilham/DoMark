package com.domark.domark

// FASE 0 SPIKE - rough on purpose.
//
// Native host for the Chaquopy bridge. Two things here are not negotiable,
// they come straight from ARCHITECTURE.md:
//   - section 3.1: Python must never run on the UI thread. Every call is
//     dispatched onto Dispatchers.IO via Coroutines.
//   - section 3.2: documents cross as a path, parse results as one JSON
//     string, images as a raw byte array (never base64).

import android.content.Intent
import android.util.Log
import org.json.JSONObject
import androidx.annotation.NonNull
import com.chaquo.python.PyObject
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : FlutterActivity() {

    private companion object {
        const val CHANNEL = "com.domark/converter"
        const val TAG = "DoMarkSpike"

        fun saveFailureCode(internalCode: String): String = when (internalCode) {
            "FILE_NOT_FOUND" -> "file_missing"
            "OUTSIDE_STORAGE" -> "outside_files_dir"
            "INVALID_MARKDOWN" -> "invalid_markdown"
            "MARKDOWN_TOO_LARGE" -> "markdown_too_large"
            "UNSUPPORTED_OUTPUT" -> "unsupported_output"
            "MARKDOWN_NOT_FOUND" -> "markdown_not_found"
            "CORRUPT_OUTPUT" -> "corrupt_output"
            else -> "save_failed"
        }

        fun mergeFailureCode(internalCode: String): String = when (internalCode) {
            "INVALID_SELECTION" -> "invalid_selection"
            "INVALID_TITLE" -> "invalid_title"
            "INVALID_REQUEST" -> "invalid_request"
            "FILE_NOT_FOUND" -> "file_missing"
            "OUTSIDE_STORAGE" -> "outside_files_dir"
            "DUPLICATE_SOURCE" -> "duplicate_source"
            "UNSUPPORTED_OUTPUT" -> "unsupported_output"
            "MARKDOWN_NOT_FOUND" -> "markdown_not_found"
            "MARKDOWN_TOO_LARGE" -> "markdown_too_large"
            "INVALID_MARKDOWN" -> "invalid_markdown"
            "CORRUPT_OUTPUT" -> "corrupt_output"
            "WRITE_FAILED" -> "write_failed"
            else -> "merge_failed"
        }
    }

    // Background pool for Python work. ARCHITECTURE.md section 3.1.
    private val pythonScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result -> handle(call, result) }
        DatabaseKeyVault.attach(flutterEngine.dartExecutor.binaryMessenger)
        ProgressBridge.attach(flutterEngine.dartExecutor.binaryMessenger)
        // `this`, BUKAN `applicationContext`. Chooser share butuh Activity
        // supaya muncul di task yang benar; `applicationContext` bukan
        // Activity, dan castingnya jadi null. Itu membuat "Bagikan file"
        // selalu gagal tanpa pesan yang bisa dibaca user.
        OutputStore.attach(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        // Dipanggil di dalam `onCreate`, jadi launcher didaftarkan SEBELUM
        // activity started - syarat wajib `registerForActivityResult`.
        DocumentImporter.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        SpikeBridge.attach(flutterEngine.dartExecutor.binaryMessenger)
        SpikeFileImport.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        // Notifikasi lokal "konversi selesai" (SPEC.md section 4).
        Notifier.attach(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    /**
     * Meneruskan jawaban dialog permission ke [Notifier].
     *
     * Tanpa override ini, future Dart untuk `requestPermission` menggantung
     * selamanya karena `ActivityCompat.requestPermissions` tidak pernah
     * membalas lewat channel.
     */
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        Notifier.onRequestPermissionsResult(this, requestCode, grantResults)
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        // Urutan penting: importer produksi dicek lebih dulu, baru spike.
        // Keduanya satu activity, dan `super` harus tetap dipanggil untuk
        // jawaban yang bukan milik kita.
        if (DocumentImporter.onActivityResult(requestCode, resultCode, data)) return
        if (SpikeFileImport.onActivityResult(requestCode, resultCode, data)) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        val path: String? = call.argument("path")

        pythonScope.launch {
            try {
                if (!Python.isStarted()) {
                    Python.start(AndroidPlatform(applicationContext))
                }
                val spike = Python.getInstance().getModule("spike")

                when (call.method) {
                    "manifest" -> result.success(spike.callAttr("spike_manifest").toString())

                    "spikeProgress" -> {
                        val fn = call.argument<String>("fn") ?: "report"
                        val n = call.argument<Int>("n") ?: 10
                        val sleepMs = call.argument<Int>("sleepMs") ?: 350
                        val mod = Python.getInstance().getModule("spike_progress")
                        // Sengaja TIDAK result.success() sebelum panggilan
                        // Python selesai: MethodChannel ini sengaja dibiarkan
                        // pending supaya teruji apakah event tetap sampai ke Dart.
                        val fnObj = when (fn) {
                            "batch" -> mod.callAttr("spike_batch_process", n, sleepMs / 1000.0)
                            "realdocx" -> mod.callAttr(
                                "spike_real_docx",
                                require(path),
                                call.argument<Int>("every") ?: 2000,
                            )
                            else -> mod.callAttr("spike_report", n, sleepMs / 1000.0)
                        }
                        // PENTING: toString() dipanggil DI THREAD INI (thread
                        // Python), bukan di dalam withContext(Main).
                        // PyObject.toString() butuh GIL; menjalankannya di main
                        // thread memblokir UI, dan pada spike ini membuat
                        // result.success() tidak pernah terkirim sama sekali.
                        val payload: String = fnObj.toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    // Baca markdown dari file hasil yang sudah ditulis.
                    // Dipakai Batch 4: Preview (premium) dan Copy dari
                    // Riwayat. Menangani .md langsung dan .zip yang
                    // berisi .md di dalamnya.
                    "readResultMarkdown" -> {
                        val api = Python.getInstance().getModule("domark.api")
                        val payload: String = api.callAttr(
                            "read_result_markdown",
                            require(path),
                        ).toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    "saveResultMarkdown" -> {
                        val markdown = call.argument<String>("markdown") ?: ""
                        val api = Python.getInstance().getModule("domark.api")
                        val pythonPayload = JSONObject(api.callAttr(
                            "save_result_markdown",
                            require(path),
                            markdown,
                        ).toString())
                        val ok = pythonPayload.optBoolean("ok")
                        val payload = JSONObject().put("ok", ok)
                        if (!ok) {
                            payload.put(
                                "error_code",
                                saveFailureCode(
                                    pythonPayload.optString("error_code"),
                                ),
                            )
                        }
                        withContext(Dispatchers.Main) {
                            result.success(payload.toString())
                        }
                    }

                    "mergeResultMarkdown" -> {
                        val paths = call.argument<List<String>>("paths") ?: emptyList()
                        val sourceNames =
                            call.argument<List<String>>("sourceNames") ?: emptyList()
                        val title = call.argument<String>("title") ?: ""
                        val includeToc = call.argument<Boolean>("includeToc") ?: false
                        val python = Python.getInstance()
                        val api = python.getModule("domark.api")
                        // Chaquopy menerima List Kotlin sebagai objek Java,
                        // sedangkan API Python memvalidasi list bawaan Python.
                        // Bentuk ulang koleksi sebelum melewati batas kanal.
                        val pythonPaths = python.getBuiltins().callAttr("list")
                        paths.forEach { pythonPaths.callAttr("append", it) }
                        val pythonSourceNames = python.getBuiltins().callAttr("list")
                        sourceNames.forEach {
                            pythonSourceNames.callAttr("append", it)
                        }
                        val pythonPayload = JSONObject(api.callAttr(
                            "merge_result_markdown",
                            pythonPaths,
                            pythonSourceNames,
                            title,
                            includeToc,
                        ).toString())
                        val ok = pythonPayload.optBoolean("ok")
                        val payload = JSONObject().put("ok", ok)
                        if (ok) {
                            payload.put("output_path", pythonPayload.optString("output_path"))
                            payload.put("output_type", pythonPayload.optString("output_type"))
                            payload.put("asset_count", pythonPayload.optInt("asset_count"))
                            payload.put("source_count", pythonPayload.optInt("source_count"))
                        } else {
                            payload.put(
                                "error_code",
                                mergeFailureCode(pythonPayload.optString("error_code")),
                            )
                        }
                        withContext(Dispatchers.Main) {
                            result.success(payload.toString())
                        }
                    }

                    "readResultAsset" -> {
                        val assetName = call.argument<String>("assetName") ?: ""
                        val api = Python.getInstance().getModule("domark.api")
                        val values = api.callAttr(
                            "read_result_asset",
                            require(path),
                            assetName,
                        ).asList()
                        val errorCode = values[1].toString()
                        val bytes = values[0]
                        val payload = if (bytes == null) {
                            mapOf("bytes" to null, "errorCode" to errorCode)
                        } else {
                            mapOf(
                                "bytes" to bytes.toJava(ByteArray::class.java),
                                "errorCode" to errorCode,
                            )
                        }
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    "convertDocument" -> {
                        val imageMode = call.argument<String>("imageMode") ?: "obsidian"
                        val writeOutput = call.argument<Boolean>("writeOutput") ?: false
                        val includeHiddenSheets = call.argument<Boolean>("includeHiddenSheets") ?: false
                        // `jobId` dibuat oleh Dart lalu diteruskan apa adanya.
                        // Python tidak pernah membuat id sendiri, jadi
                        // progress dari pekerjaan lama mustahil sampai ke
                        // pekerjaan baru.
                        val jobId: String? = call.argument("jobId")
                        // Nama asli dari DocumentsUI. Path yang diterima
                        // native adalah salinan internal yang diprefix
                        // timestamp, jadi tanpa argumen ini nama file hasil
                        // user-facing ikut tercemar timestamp.
                        val displayName: String? = call.argument("displayName")
                        // Id yang SAMA dengan `jobId`, jadi baris index di
                        // SQLite dan folder checkpoint di disk bisa
                        // dicocokkan tanpa kolom tambahan. Tanpa ini Python
                        // tidak menulis checkpoint sama sekali.
                        val checkpointId: String? = call.argument("checkpointId")
                        val api = Python.getInstance().getModule("domark.api")

                        // `toString()` WAJIB dipanggil di thread ini (thread
                        // Python), bukan di main thread: PyObject butuh GIL,
                        // dan menjalankannya di main thread memblokir UI.
                        // L1: balas ini JSON hasil `json.dumps`, bukan repr.
                        val payload: String = api.callAttr(
                            "convert_document",
                            require(path),
                            imageMode,
                            writeOutput,
                            jobId,
                            displayName,
                            checkpointId,
                            includeHiddenSheets,
                        ).toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    "inspectXlsxSheets" -> {
                        val api = Python.getInstance().getModule("domark.api")
                        val payload = api.callAttr(
                            "inspect_xlsx_sheets",
                            require(path),
                        ).toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    "resumeParse" -> {
                        val imageMode = call.argument<String>("imageMode") ?: "obsidian"
                        val jobId: String? = call.argument("jobId")
                        val displayName: String? = call.argument("displayName")
                        val checkpointId: String = requireNotNull(
                            call.argument<String>("checkpointId")
                        ) { "checkpointId wajib diisi" }
                        val api = Python.getInstance().getModule("domark.api")
                        val payload: String = api.callAttr(
                            "resume_parse",
                            require(path),
                            checkpointId,
                            imageMode,
                            jobId,
                            displayName,
                        ).toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    // Daftar checkpoint yang bisa dilanjutkan, untuk kartu
                    // "Lanjutkan" di Home. Tidak butuh `path`, jadi
                    // `require(path)` sengaja TIDAK dipakai di sini.
                    "listCheckpoints" -> {
                        val api = Python.getInstance().getModule("domark.api")
                        val payload: String =
                            api.callAttr("list_checkpoints").toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    "dropCheckpoint" -> {
                        val checkpointId: String = requireNotNull(
                            call.argument<String>("checkpointId")
                        ) { "checkpointId wajib diisi" }
                        val api = Python.getInstance().getModule("domark.api")
                        val payload: String =
                            api.callAttr("drop_checkpoint", checkpointId).toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    // Format mana yang benar-benar bisa DI LANJUTKAN.
                    // Dibaca dari Python, bukan didaftarkan ulang di Dart,
                    // supaya tidak ada dua daftar yang bisa melenceng
                    // diam-diam.
                    "resumeSupported" -> {
                        val api = Python.getInstance().getModule("domark.api")
                        val payload: String =
                            api.callAttr("resume_supported").toString()
                        withContext(Dispatchers.Main) {
                            result.success(payload)
                        }
                    }

                    "spikeDocx" -> result.success(
                        spike.callAttr("spike_docx", require(path)).toString()
                    )

                    "spikePptx" -> result.success(
                        spike.callAttr("spike_pptx", require(path)).toString()
                    )

                    "spikeXlsx" -> result.success(
                        spike.callAttr("spike_xlsx", require(path)).toString()
                    )

                    "spikePdf" -> result.success(
                        spike.callAttr("spike_pdf", require(path)).toString()
                    )

                    "spikeExtractImage" -> {
                        val index = call.argument<Int>("index") ?: 0
                        val tuple = spike.callAttr(
                            "spike_extract_image", require(path), index
                        ).asList()
                        val meta: String = tuple[1].toString()
                        // On a Python-side error the first element is None.
                        // Guard it, otherwise toJava() NPEs and we lose the
                        // real error message from the Python traceback.
                        if (tuple[0] == null) {
                            withContext(Dispatchers.Main) {
                                result.error("SPIKE_PY_ERROR", "python returned no bytes", meta)
                            }
                        } else {
                            // Raw byte array straight out of Python bytes.
                            // No base64 anywhere on this path.
                            val bytes: ByteArray = tuple[0].toJava(ByteArray::class.java)
                            // MethodChannel codecs already know Uint8List, so
                            // the byte array crosses as binary, not text.
                            withContext(Dispatchers.Main) {
                                result.success(mapOf("bytes" to bytes, "meta" to meta))
                            }
                        }
                    }

                    else -> withContext(Dispatchers.Main) {
                        result.notImplemented()
                    }
                }
            } catch (t: Throwable) {
                Log.e(TAG, "spike call failed: ${call.method}", t)
                withContext(Dispatchers.Main) {
                    result.error(
                        "SPIKE_ERROR",
                        "${t::class.java.simpleName}: ${t.message}",
                        Log.getStackTraceString(t)
                    )
                }
            }
        }
    }

    private fun require(path: String?): String =
        path ?: throw IllegalArgumentException("missing 'path' argument")
}
