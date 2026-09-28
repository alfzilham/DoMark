package com.domark.domark

// Progress bridge (Batch 1).
//
// Menghubungkan progress reporter di Python ke Dart lewat EventChannel.
//
// BATASAN DARI SPIKE YANG DIPERHATIKAN DI SINI:
//
//  L1  Balas ke Dart SELALU String/primitif, tidak pernah `toString()` dari
//      PyObject. Jalur progress tidak pernah menyentuh PyObject sama sekali
//      setelah Python selesai memanggil `emit` - dari situ onwards datanya
//      sudah berupa Long/String/Int Kotlin.
//
//  L2  `emit` SELALU dipanggil dari thread Python (Dispatchers.IO), bukan
//      dari main thread. Satu-satunya yang menyeberang ke main thread adalah
//      `map` berisi primitif yang sudah dibangun, jadi tidak ada lock Python
//      di thread UI.
//
// SIFAT JARINGANNYA
//
//  EventChannel = ALIRAN. Berbeda dengan MethodChannel yang satu kali
//  kirim, stream boleh mengirim beberapa event selama satu panggilan masih
//  berjalan. Ini yang sudah dibuktikan spike di device nyata: progress
//  sampai ke Dart sementara Future `convertDocument` masih pending.
//
//  Kotlin TIDAK menyaring apa pun. Pembuatan dan pembatalan `jobId` adalah
//  urusan Dart (pemilik lifecycle pekerjaan), supaya tidak mungkin ada
//  progress dari pekerjaan lama yang sampai ke pekerjaan baru.

import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import java.util.concurrent.atomic.AtomicLong

object ProgressBridge {

    private const val TAG = "DoMarkProgress"
    const val CHANNEL = "com.domark/progress"

    private val main = Handler(Looper.getMainLooper())

    // `@Volatile` WAJIB. `sink` ditulis di main thread (onListen/onCancel)
    // tapi dibaca di thread Python (emit). Tanpa volatile, thread Python
    // boleh membaca nilai basi - hasilnya progress yang valid hilang
    // tanpa satu pun error yang terlihat.
    @Volatile
    private var sink: EventChannel.EventSink? = null

    /** Jumlah event yang dikirim, untuk didiagnosis saat ada UI yang macet. */
    private val emitted = AtomicLong(0)

    fun attach(messenger: BinaryMessenger) {
        EventChannel(messenger, CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sink = events
                    emitted.set(0)
                    Log.i(TAG, "progress stream attached")
                }

                override fun onCancel(arguments: Any?) {
                    sink = null
                    // Ada listener yang berhenti tepat saat native sedang
                    // mengirim. Mencetak jumlahnya di sini membedakan
                    // "UI berhenti duluan" dari "native tidak mengirim".
                    Log.i(TAG, "progress stream detached, total event=$emitted")
                }
            }
        )
    }

    /**
     * DIPANGGIL DARI PYTHON lewat JNI, di thread Python.
     *
     * Hanya menerima tipe primitif. Kalau parameternya bukan primitif,
     * Chaquopy akan gagal saat konversi - itu lebih baik daripada diam-diam
     * mengirim data yang salah ke UI.
     *
     * TIDAK ada `finish()` terpisah di sini. Penutupan progress dilakukan
     * Python lewat `ProgressReporter.done()`, yang memanggil fungsi ini
     * dengan stage "selesai". Fungsi terpisah untuk itu hanya berisiko
     * mengirim event 1000 dua kali.
     */
    @JvmStatic
    fun emit(jobId: String, stage: String, permille: Int, done: Long, total: Long) {
        val payload = mapOf(
            "jobId" to jobId,
            "stage" to stage,
            "permille" to permille,
            "done" to done,
            "total" to total,
        )
        emitted.incrementAndGet()
        // Snapshot sink di thread Python, kirim di thread main. Kalau
        // listener berhenti antara keduanya, event ini hilang dengan
        // diam-diam - itu benar, karena tidak ada yang menampilkannya lagi.
        val target = sink
        if (target == null) return
        main.post {
            try {
                target.success(payload)
            } catch (t: Throwable) {
                Log.w(TAG, "progress event gagal dikirim: ${t.message}")
            }
        }
    }
}
