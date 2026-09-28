package com.domark.domark

// SPIKE FASE 4 - progress reporting. Bukan kode produksi.
//
// Menguji satu hal yang menentukan desain seluruh Fase 4:
// apakah Python (di dalam Chaquopy) bisa MENERJAKAN event ke Dart
// di tengah-tengah satu panggilan konversi yang masih berjalan.
//
// Rantainya 3-hop:
//
//   Python  --(Java static call)-->  Kotlin  --(EventChannel)-->  Dart
//
// Kalau rantai ini tidak jalan, progress bar hanya bisa jadi estimasi
// kasar - dan `IMPLEMENTATION_PLAN.md` Baseline Performa menyatakan
// progress WAJIB riil karena satu file 50 MB butuh ~71 detik.
//
// Menguji dari ujung ke ujung dalam satu spike, supaya tidak ada lagi
// "asumsi belum divalidasi" yang menyisa di Fase 4.

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

object SpikeBridge {

    private const val TAG = "DoMarkSpikeProgress"
    private const val CHANNEL = "com.domark/spikeProgress"

    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null

    fun attach(messenger: io.flutter.plugin.common.BinaryMessenger) {
        EventChannel(messenger, CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sink = events
                }

                override fun onCancel(arguments: Any?) {
                    sink = null
                }
            }
        )
    }

    /**
     * Dipanggil DARI PYTHON lewat JNI. Harus static, jadi hanya
     * @JvmStatic yang bisa dipanggil Python.
     */
    @JvmStatic
    fun emit(stage: String, percent: Int) {
        android.util.Log.d(TAG, "BRIDGE_EMIT stage=$stage pct=$percent")
        val payload = mapOf("stage" to stage, "percent" to percent)
        main.post {
            sink?.success(payload)
        }
    }

    @JvmStatic
    fun emitCount(n: Int) {
        android.util.Log.d(TAG, "BRIDGE_COUNT n=$n")
    }
}
