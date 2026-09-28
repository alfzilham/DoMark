"""SPIKE FASE 4 - progress reporting. Bukan kode produksi.

Menguji apakah Python di dalam Chaquopy bisa memanggil Java (@JvmStatic)
di tengah-tengah eksekusi, supaya ia bisa mendorong event progress ke
Kotlin -> Dart saat satu konversi panjang masih berjalan.

Kalau ini berhasil, progress bar bisa pakai angka riil dari dalam loop
konversi. Kalau gagal, kita hanya punya estimasi kasar - dan itu
bertentangan dengan Baseline Performa di IMPLEMENTATION_PLAN.md.
"""

import time

# Rantai yang diuji:
#   Python -> com.domark.domark.SpikeBridge.emit() -> EventChannel -> Dart


def _try_import_bridge():
    """Chaquopy mengekspos kelas Java sebagai modul Python."""
    try:
        from com.domark.domark import SpikeBridge
        return SpikeBridge
    except Exception as exc:  # noqa: BLE001 - spike ini memang mau gagal
        return exc


def spike_report(N=10, sleep_s=0.35, work_s=0.0):
    """
    Emit N event progress dari Python, lalu balikkan ringkasan.

    Dipanggil lewat MethodChannel yang MASIH PENDING saat event dikirim -
    itu justru titik yang sedang diuji.
    """
    bridge = _try_import_bridge()
    if isinstance(bridge, Exception):
        return {
            "ok": False,
            "stage": "import",
            "error": "%s: %s" % (type(bridge).__name__, bridge),
        }

    got = []
    try:
        for i in range(1, N + 1):
            pct = int(i * 100 / N)
            bridge.emit("stage-%d" % i, pct)
            got.append(pct)
            if work_s:
                # Simulasi kerja di antara event, seperti loop konversi nyata.
                time.sleep(work_s)
            else:
                time.sleep(sleep_s)
    except Exception as exc:  # noqa: BLE001
        return {
            "ok": False,
            "stage": "emit",
            "error": "%s: %s" % (type(exc).__name__, exc),
            "emitted_before_failure": got,
        }

    bridge.emitCount(N)
    return {"ok": True, "emitted": got, "count": N}


def spike_batch_process(n_items=6, sleep_s=0.3):
    """
    Bentuk lain yang mungkin dipakai: satu panggilan Python, banyak item
    diproses, progress diemit per item selesai.

    Meniru struktur resume/checkpoint: kalau gagal di item 4, item 1-3
    sudah sempat di-emit sehingga Dart tahu sejauh mana proses berjalan.
    """
    bridge = _try_import_bridge()
    if isinstance(bridge, Exception):
        return {
            "ok": False,
            "stage": "import",
            "error": "%s: %s" % (type(bridge).__name__, bridge),
        }

    done = []
    for i in range(1, n_items + 1):
        time.sleep(sleep_s)
        bridge.emit("item-%d-done" % i, int(i * 100 / n_items))
        done.append(i)
    return {"ok": True, "items_done": done, "total": n_items}


def spike_real_docx(path, every=2000):
    """
    Spike paling penting: emit progress dari dalam parsing DOCX sungguhan.

    Spike `report` di atas memakai `time.sleep`, yang MELEPAS GIL. Kondisi
    sebenarnya berbeda: `python-docx` memegang GIL sepanjang parsing, jadi
    ada kemungkinan panggilan JNI dari Python tertahan atau membuat
    konversi melambat drastis.

    Yang diukur di sini:
      - apakah event tetap sampai ke Dart SAAT Python sibuk di CPU,
      - berapa Kali event yang benar-benar terkirim (kalau GIL menahan
        emit, jumlahnya bisa jauh kurang dari yang diharapkan),
      - apakah kecepatan parsing tetap layak.
    """
    from docx import Document

    bridge = _try_import_bridge()
    if isinstance(bridge, Exception):
        return {
            "ok": False,
            "stage": "import",
            "error": "%s: %s" % (type(bridge).__name__, bridge),
        }

    started = time.time()
    emitted = 0

    bridge.emit("membuka", 0)
    d = Document(path)
    bridge.emit("terbuka", 2)

    total = len(d.paragraphs)
    if total == 0:
        bridge.emit("kosong", 100)
        return {"ok": True, "paragraphs": 0, "emitted": 2,
                "seconds": round(time.time() - started, 2)}

    for i, p in enumerate(d.paragraphs, start=1):
        # Touch the paragraph so this is not an empty loop: this mirrors what
        # a real converter does per paragraph.
        _ = len(p.text)
        if i % every == 0 or i == total:
            bridge.emit("paragraf-%d" % i, min(98, int(i * 100 / total)))
            emitted += 1

    elapsed = time.time() - started
    bridge.emit("selesai", 100)
    print("SPIKE_PY returning from spike_real_docx", flush=True)
    return {
        "ok": True,
        "paragraphs": total,
        "expected_emits": -(-total // every),
        "emitted": emitted,
        "seconds": round(elapsed, 2),
        "paras_per_sec": int(total / elapsed) if elapsed else None,
    }

