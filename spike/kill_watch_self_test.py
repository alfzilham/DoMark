"""Self-test for spike/kill_watch.py. Run it before trusting the watcher.

    python spike/kill_watch_self_test.py

WHY THIS EXISTS
---------------
The previous PowerShell watcher failed on 2026-10-03 and cost a quota. It
fired on a stale folder, and it used `exit 0` after its first trigger, so
the real running job was never watched. "It compiles" and "it ran" prove
neither property, so both are asserted here against a scripted fake device.

THREE PROPERTIES, each asserted separately
------------------------------------------
  1. A folder that existed before the watcher started is NEVER a trigger.
  2. The watcher keeps watching after the first trigger and fires again on
     the next job. This is the defect that cost the quota.
  3. A folder created DURING watching but carrying a STALE manifest is
     rejected on `updated_ms`. This is the case that slipped through
     before, and it is the one that must not regress.

Plus a mismatch guard: a manifest whose `id` disagrees with its folder name
cannot be used, even if its timestamp looks fresh.

NOT production code, and it never touches a device.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import kill_watch  # noqa: E402

FAILURES = []
CHECKS = [0]


def check(label, cond, detail=""):
    CHECKS[0] += 1
    if cond:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILURES.append(label)


class FakeAdb(object):
    """
    Scripted device. `ls` advances one stage per call, so the watcher sees
    a folder set that evolves over polls exactly like a real run.
    """

    def __init__(self, stages, manifests):
        self.stages = stages
        self.manifests = manifests
        self.ls_calls = 0
        self.kills = []
        self.cat_reads = []

    def shell(self, cmd):
        if ("ls %s/" % kill_watch.CHECKPOINTS_DIR) in cmd:
            idx = min(self.ls_calls, len(self.stages) - 1)
            self.ls_calls += 1
            return "\n".join(sorted(self.stages[idx])) + "\n"
        if "manifest.json" in cmd:
            self.cat_reads.append(cmd)
            folder = None
            for part in cmd.split():
                if part.startswith("files/checkpoints/"):
                    folder = part.split("/")[-2]
                    break
            return self.manifests.get(folder, "")
        if "pidof" in cmd:
            return "12345\n"
        return ""

    def force_stop(self, pkg=None):
        self.kills.append(pkg)

    def pid(self, pkg=None):
        return "12345"


def man(folder, job_id, updated_ms, committed=2):
    return ('{"version": 1, "id": "%s", "format": "pdf", '
            '"committed": %d, "updated_ms": %d}'
            % (job_id, committed, updated_ms))


class Silent(object):
    def __call__(self, *_a, **_k):
        pass


def test_stale_never_triggers_and_watcher_survives_first_trigger():
    print("KASUS 1: folder basi + dua job baru")
    t0 = 1_700_000_000.0
    wall = int(t0 * 1000)
    stages = [
        ["stale1"],                       # baseline
        ["stale1"],                       # poll: nothing new
        ["stale1", "jobA"],              # poll: jobA appears
        ["stale1", "jobA", "jobB"],      # poll: jobB appears
        ["stale1", "jobA", "jobB"],      # would be poll 4, not needed
    ]
    manifests = {
        "stale1": man("stale1", "stale1", wall - 60_000),
        "jobA": man("jobA", "jobA", wall + 1_000),
        "jobB": man("jobB", "jobB", wall + 2_000),
    }
    adb = FakeAdb(stages, manifests)
    w = kill_watch.Watcher(adb, t0, timeout_s=30.0, poll_s=0.0,
                           max_kills=2, log=Silent(), report_json=False)
    code = w.run()

    check("kasus 1: dua trigger terjadi", len(w.triggers) == 2,
          "dapat %d" % len(w.triggers))
    ids = [t["job_id"] for t in w.triggers]
    check("kasus 1: jobId yang dipantau adalah jobA lalu jobB",
          ids == ["jobA", "jobB"], str(ids))
    check("kasus 1: folder basi TIDAK pernah jadi trigger",
          "stale1" not in ids, str(ids))
    check("kasus 1: watcher TIDAK keluar setelah trigger pertama",
          len(adb.kills) == 2, "kills=%d" % len(adb.kills))
    check("kasus 1: kode balik 0 karena target tercapai", code == 0,
          "dapat %d" % code)
    # Each rejected folder must be recorded EXACTLY ONCE. Before the dedupe
    # fix a stale folder was appended on every poll, which filled 45 million
    # rows in minutes. Count, do not just check membership.
    reasons = dict(w.skipped)
    check("kasus 1: folder basi tercatat dengan alasan baseline",
          "stale1" in reasons
          and "sebelum watcher mulai" in reasons["stale1"],
          str(reasons))
    check("kasus 1: folder yang SUDAH di-kill punya alasan sendiri",
          "jobA" in reasons
          and "pernah di-kill" in reasons["jobA"],
          str(reasons))
    check("kasus 1: tidak ada folder yang tercatat lebih dari sekali",
          len(w.skipped) == len(set(w.skipped)),
          "skip=%d unik=%d" % (len(w.skipped), len(set(w.skipped))))
    check("kasus 1: daftar skip tidak tumbuh tanpa batas",
          len(w.skipped) <= 2, str(w.skipped))
    check("kasus 1: baseline memuat folder basi itu",
          "stale1" in w.baseline, str(sorted(w.baseline)))
    check("kasus 1: folder yang di-kill TIDAK masuk baseline",
          "jobA" not in w.baseline, str(sorted(w.baseline)))


def test_stale_manifest_in_new_folder_is_rejected():
    print("")
    print("KASUS 2: folder BARU tapi manifest-nya basi")
    t0 = 1_700_001_000.0
    wall = int(t0 * 1000)
    stages = [
        [],
        ["late"],
        ["late"],
        ["late"],
    ]
    manifests = {"late": man("late", "late", wall - 5_000)}
    adb = FakeAdb(stages, manifests)
    w = kill_watch.Watcher(adb, t0, timeout_s=30.0, poll_s=0.0,
                           max_kills=1, log=Silent(), report_json=False)
    w.run()

    check("kasus 2: manifest basi di folder baru DITOLAK",
          len(w.triggers) == 0, "dapat %d trigger" % len(w.triggers))
    check("kasus 2: tidak ada force-stop yang terkirim", len(adb.kills) == 0,
          "kills=%d" % len(adb.kills))
    check("kasus 2: alasannya tercatat",
          any("basI" in r or "basi" in r for _, r in w.skipped),
          str(w.skipped))


def test_id_mismatch_is_rejected():
    print("")
    print("KASUS 3: manifest dengan id yang tidak sama dengan foldernya")
    t0 = 1_700_002_000.0
    wall = int(t0 * 1000)
    stages = [[], ["mixup"], ["mixup"], ["mixup"]]
    manifests = {"mixup": man("mixup", "someOtherJob", wall + 9_000)}
    adb = FakeAdb(stages, manifests)
    w = kill_watch.Watcher(adb, t0, timeout_s=30.0, poll_s=0.0,
                           max_kills=1, log=Silent(), report_json=False)
    w.run()

    check("kasus 3: id tidak cocok DITOLAK", len(w.triggers) == 0,
          "dapat %d" % len(w.triggers))
    check("kasus 3: alasannya tercatat",
          any("tidak sama dengan folder" in r for _, r in w.skipped),
          str(w.skipped))


def test_baseline_is_captured_before_polling():
    print("")
    print("KASUS 4: baseline diambil sebelum polling")
    t0 = 1_700_003_000.0
    wall = int(t0 * 1000)
    # A folder that exists from the very first call must be baseline.
    stages = [["pre"], ["pre", "later"], ["pre", "later"], ["pre", "later"]]
    manifests = {
        "pre": man("pre", "pre", wall + 500),
        "later": man("later", "later", wall + 1_500),
    }
    adb = FakeAdb(stages, manifests)
    w = kill_watch.Watcher(adb, t0, timeout_s=30.0, poll_s=0.0,
                           max_kills=1, log=Silent(), report_json=False)
    w.run()
    check("kasus 4: folder yang ada sejak awal tidak memicu walau "
          "timestamp-nya terlihat baru",
          [t["job_id"] for t in w.triggers] == ["later"],
          str([t["job_id"] for t in w.triggers]))


class GagalAdb(object):
    """Perangkat yang GAGAL. Semua perintah mengembalikan stderr.

    Meniru `run-as` yang ditolak atau direktori yang tidak bisa dibaca -
    kondisi yang di run 6 Okt tidak bisa dibedakan dari "tidak ada
    folder sama sekali", karena errornya dibuang `2>/dev/null`.
    """

    def __init__(self, pesan="run-as: package not debuggable"):
        self.pesan = pesan
        self.kills = []
        self.panggilan = 0
        # Perintah ikut disimpan. Perangkat palsu tidak
        # menjalankan shell, jadi 2>/dev/null tidak berefek
        # padanya - dan karena itu string perintahnya adalah
        # satu-satunya tempat penekanan stderr masih terlihat.
        self.perintah = []

    def shell_checked(self, cmd):
        self.panggilan += 1
        self.perintah.append(cmd)
        return "", ("%s\n" % self.pesan), 1

    def shell(self, cmd):
        return ""

    def force_stop(self, pkg=None):
        self.kills.append(pkg)


def test_folder_terlihat_tapi_manifest_belum_siap():
    """Folder muncul, manifest belum punya committed.

    Yang diuji: watcher TIDAK boleh diam. Ia harus mencatat bahwa
    folder itu terlihat, mencatat bahwa manifest belum siap, dan
    folder itu harus bisa ditemukan di `dilihat` - itulah yang
    membedakan "tidak pernah ada" dari "ada sebentar lalu lenyap".
    """
    print("KASUS 5: folder terlihat tapi manifest belum punya committed")
    t0 = 1_700_004_000.0
    wall = int(t0 * 1000)
    stages = [["pre"], ["pre", "baru"], ["pre", "baru"], ["pre", "baru"]]
    # Manifest-nya ADA tapi belum punya marker committed.
    manifests = {
        "pre": man("pre", "pre", wall + 500),
        "baru": '{"id": "baru", "updated_ms": %d}' % (wall + 1500),
    }
    adb = FakeAdb(stages, manifests)
    w = kill_watch.Watcher(adb, t0, timeout_s=30.0, poll_s=0.0,
                          max_kills=1, log=Silent(), report_json=False)
    w.run()

    check("kasus 5: tidak ada trigger (manifest belum siap)",
          w.triggers == [], str(w.triggers))
    check("kasus 5: tidak ada force-stop terkirim",
          adb.kills == [], str(adb.kills))
    check("kasus 5: folder BARU tercatat di dilihat - inilah yang "
          "membedakan 'ada sebentar' dari 'tidak pernah ada'",
          "baru" in w.dilihat, str(sorted(w.dilihat)))
    check("kasus 5: folder yang ditolak alasannya bukan 'tidak ada'",
          any(r[0] == "baru" and "committed" in r[1] for r in w.skipped),
          str(w.skipped[:4]))
    check("kasus 5: alasan tercatat sekali, tidak tiap poll",
          len([r for r in w.skipped if r[0] == "baru"]) == 1,
          str(len([r for r in w.skipped if r[0] == "baru"])))


def test_perangkat_gagal_tidak_boleh_terlihat_sebiasa():
    """Semua perintah perangkat gagal dengan pesan di stderr.

    Yang diuji: kegagalannya DILAPORKAN. Kalau tidak, watcher melihat
    daftar kosong dan terlihat seperti keadaan biasa - itu bentuk
    kegagalan yang paling berbahaya, karena tidak kelihatan.
    """
    print("KASUS 6: perintah perangkat gagal dan errornya tidak boleh "
          "hilang")
    t0 = 1_700_005_000.0
    adb = GagalAdb()
    baris = []

    def log(t):
        baris.append(t)

    w = kill_watch.Watcher(adb, t0, timeout_s=30.0, poll_s=0.0,
                          max_kills=1, log=log, report_json=False)
    kode = w.run()

    gabungan = chr(10).join(baris)
    check("kasus 6: kegagalannya tercatat di keluaran",
          "PERANGKAT GAGAL" in gabungan,
          gabungan[-200:])
    check("kasus 6: isi pesan error ikut terbawa",
          "not debuggable" in gabungan, gabungan[-200:])
    check("kasus 6: jumlah kegagalan dihitung",
          w.gagal_perintah > 0, str(w.gagal_perintah))
    check("kasus 6: tidak ada force-stop terkirim",
          adb.kills == [], str(adb.kills))
    check("kasus 6: laporan menutup dengan peringatan bahwa daftar "
          "folder tidak lengkap",
          "tidak boleh dianggap lengkap" in gabungan.lower()
          or "PERINGATAN" in gabungan, gabungan[-200:])
    check("kasus 6: exit non-nol karena tidak ada kill yang tercapai",
          kode != 0, str(kode))
    # Diperiksa pada string perintah, bukan pada keluaran:
    # perangkat palsu tidak menjalankan shell, jadi kalau perintah
    # masih membuang stderr, tidak ada lapisan lain yang menutupi.
    bertutup = [c for c in adb.perintah if "2>/dev/null" in c]
    check("kasus 6: TIDAK ADA perintah yang membuang stderr "
          "dengan 2>/dev/null",
          bertutup == [], str(bertutup[:2]))
    check("kasus 6: perintah benar-benar dikirim, tidak dilewati "
          "karena kosong",
          len(adb.perintah) > 0, str(len(adb.perintah)))


def test_id_checkpoint_sebagai_jam():
    """KASUS 7: id checkpoint dibaca sebagai jam.

    PEKERJAAN 67. Kemampuan tambahan, murni untuk log dan laporan -
    tidak ikut classify(), tidak memindahkan baseline, tidak mengubah
    syarat trigger dan tidak mengubah exit code. Yang diuji di sini
    fungsinya sendiri, tanpa perangkat, supaya tidak ada yang bisa
    membohongi diri sendiri lewat perangkat yang tidak ada.
    """
    print("")
    print("KASUS 7: id checkpoint dibaca sebagai jam")

    # Angka di bawah diambil dari folder yang MASIH ADA di perangkat pada
    # 9 Okt 2026. `source_mtime` dibaca dari manifest.json masing-masing,
    # bukan dikarang. Manifest tidak menyimpan waktu lain, jadi ini satu-
    # satunya acuan yang ada.
    nyata = [
        ("jmus5tq1m-1", 1791017915000),
        ("jmutn3m38-1", 1791107397000),
        ("jmutplwh4-1", 1791111610000),
        ("jmutqnl7v-2", 1791113368000),
        ("jmuv56t8m-1", 1791198246000),
    ]
    galat = []
    for folder, truth_ms in nyata:
        ms = kill_watch.dekode_jam_ms(folder)
        d = abs(ms - truth_ms) if ms is not None else None
        check("decode %s dalam 1200 ms dari source_mtime" % folder,
              d is not None and d <= 1200,
              "dapat %r, beda %r ms" % (ms, d))
        if d is not None:
            galat.append(d)

    # Ambang 1200 ms, bukan 300. Klaim 300 ms sempat ditulis dari dua
    # jangkar dan terbukti salah: diukur pada semua folder, galat
    # terbesar 1166 ms. Tes ini mengunci angka yang sudah diukur, bukan
    # angka yang terdengar rapi.
    check("galat terburuk <= 1200 ms", galat and max(galat) <= 1200,
          "galat %r" % (galat,))

    # Urutan id harus monoton dengan waktu. Ini yang menggantikan
    #kap yang hilang: dua folder bisa diurutkan tanpa isinya.
    urut = ["jmutn3m38-1", "jmutplwh4-1", "jmutqnl7v-2", "jmuv56t8m-1"]
    ms_urut = [kill_watch.dekode_jam_ms(f) for f in urut]
    check("semua id contoh bisa di-dekode",
          all(v is not None for v in ms_urut), repr(ms_urut))
    check("urutan id monoton naik", ms_urut == sorted(ms_urut),
          repr(ms_urut))

    # Folder yang HILANG dari perangkat harus tetap bisa dihitung
    # jamnya. Yang hilang di 9 Okt adalah foldernya, bukan jamnya -
    # itu justru alasan alat ini ditulis.
    check("id folder yang hilang masih terbaca jamnya",
          kill_watch.dekode_jam_ms("jmuv5gxjn-1") == 1791198717887,
          repr(kill_watch.dekode_jam_ms("jmuv5gxjn-1")))

    # Nama yang bukan id harus None, bukan angka karangan. None berarti
    # "tidak diketahui", yang berbeda dari "tidak ada".
    for buruk in ("", "assets", "checkpoints", "jm", "jmZ",
                  "run-as com.domark.domark", "jm!!!-1", "profileInstalled"):
        check("nama non-id %r ditolak" % (buruk,),
              kill_watch.dekode_jam_ms(buruk) is None,
              repr(kill_watch.dekode_jam_ms(buruk)))

    # Gallat di luar rentang harus ditolak, bukan diterjemahkan jadi
    # tahun 4000-an dan dilaporkan seolah jam yang sah.
    check("id dengan huruf besar ditolak",
          kill_watch.dekode_jam_ms("jmZZZZZZ-1") is None,
          repr(kill_watch.dekode_jam_ms("jmZZZZZZ-1")))
    check("id pendek tidak crash",
          kill_watch.dekode_jam_ms("jm-1") is None,
          repr(kill_watch.dekode_jam_ms("jm-1")))

    # Penjaga RENTANG, bukan penjaga alfabet. Semua input di atas ditolak
    # oleh alfabet (huruf besar, `!`) atau oleh panjang - jadi tidak
    # satu pun menyentuh _MS_MAKS. Tanpa kasus ini, penjaga rentang
    # tidak punya bukti dan terlihat aman padahal belum pernah diuji.
    check("id base36 valid tapi di luar rentang ditolak",
          kill_watch.dekode_jam_ms("jmzzzzzzzz") is None,
          repr(kill_watch.dekode_jam_ms("jmzzzzzzzz")))
    check("id base36 valid dan di dalam rentang diterima",
          kill_watch.dekode_jam_ms("jmuzz") is not None,
          repr(kill_watch.dekode_jam_ms("jmuzz")))

    # Batas bawah tidak bisa-fired dengan jangkar positif sekarang, dan
    # itu diketahui, bukan tersembunyi: angka hasil decode selalu >= 0
    # sehingga selalu > _MS_MIN. Tes ini mengunci pengetahuan itu
    # supaya Bounds bawah tidak dikira sudah teruji.
    check("batas bawah tidak terjangkau dengan jangkar positif",
          kill_watch.dekode_jam_ms("jm0") is not None,
          "kalau ini None, jangkar berubah sifat dan batas bawah "
          "mulai bisa tersentuh")


def main():
    print("Self-test watcher kill")
    print("")
    test_stale_never_triggers_and_watcher_survives_first_trigger()
    test_stale_manifest_in_new_folder_is_rejected()
    test_id_mismatch_is_rejected()
    test_baseline_is_captured_before_polling()
    test_folder_terlihat_tapi_manifest_belum_siap()
    test_perangkat_gagal_tidak_boleh_terlihat_sebiasa()
    test_id_checkpoint_sebagai_jam()

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (CHECKS[0], len(FAILURES)))
    if FAILURES:
        print("GAGAL:")
        for f in FAILURES:
            print("  - %s" % f)
        return 1
    print("SEMUA LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())