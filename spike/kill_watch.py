"""Kill-on-manifest watcher for device measurement runs.

Run:
    python spike/kill_watch.py --max-kills 5 --timeout 900

WHY THIS IS PYTHON AND NOT POWERSHELL
--------------------------------------
The PowerShell version failed on 2026-10-03 and cost one quota. Two
defects, both of them traps that survive a careless patch:

  1. `$ignore = @{}` collided with the parameter `$Ignore`. PowerShell
     variable names are case-insensitive, so the parameter was
     overwritten by the local hashtable and the "ignore existing folders"
     filter never ran. The watcher fired on a STALE folder.
  2. The loop used `exit 0` after its first trigger, so the moment it
     fired wrongly it STOPPED WATCHING. The running job was never
     observed and finished 24 seconds later, charging a quota.

Defect 2 is the expensive one, and it is a design error, not a typo:
a watcher that leaves after one trigger cannot do the job it exists for.
Python has neither the case-folding trap nor an implicit `exit`, and the
"never fire on stale data" requirement is enforced by construction below
rather than by remembering to check.

HOW IT PROVES THE JOB IS THE RUNNING ONE
-----------------------------------------
Never firing on stale data is the whole requirement, so it is established
from three independent facts, each of which must hold:

  a. The folder was NOT present when the watcher started. Taken from a
     baseline listing captured before polling begins.
  b. The manifest inside it is self-consistent: its `id` field equals the
     folder name. A manifest from another job cannot satisfy this.
  c. The manifest's `updated_ms` is NEWER THAN THE WATCHER STARTED. A stale
     manifest was written before the run began, so this is what actually
     catches the case that defeated the old watcher - and it holds even if
     a folder somehow appears during polling with an old manifest in it.

If any of the three fails, the manifest is reported as SKIPPED with the
reason. It is never used as a kill trigger.

Every trigger prints its job id, the manifest's `updated_ms`, and the
watcher's own start time, so the run can be matched against logcat on the
device afterwards.

The only device mutation performed is `am force-stop`. It never starts the
app and never touches input.
"""

import argparse
import json
import os
import re
import subprocess
import sys
import time

PKG = "com.domark.domark"
CHECKPOINTS_DIR = "files/checkpoints"

_MANIFEST_ID_RE = re.compile(r'"id"\s*:\s*"([^"]+)"')
_MANIFEST_UPDATED_RE = re.compile(r'"updated_ms"\s*:\s*(\d+)')


class Adb(object):
    """Thin wrapper so the watcher logic can be tested without a device."""

    def __init__(self, serial=None):
        self.prefix = ["adb"]
        if serial:
            self.prefix += ["-s", serial]

    def shell(self, cmd):
        proc = subprocess.run(self.prefix + ["shell", cmd],
                              capture_output=True, text=True)
        return (proc.stdout or "") + (proc.stderr or "")

    def force_stop(self, pkg=PKG):
        self.shell("am force-stop %s" % pkg)

    def pid(self, pkg=PKG):
        out = self.shell("pidof %s" % pkg).strip()
        return out.split()[0] if out else None


class Watcher(object):
    def __init__(self, adb, started_at, timeout_s=900.0, poll_s=0.05,
                 max_kills=1, log=print, report_json=True):
        self.adb = adb
        self.started_at = float(started_at)
        self.started_wall_ms = int(started_at * 1000)
        self.timeout_s = timeout_s
        # Hard floor: a zero poll turns the loop into a busy spin, which is
        # how the dedupe bug above got found in the first place.
        self.poll_s = max(float(poll_s), 0.02)
        self.max_kills = max_kills
        self.log = log
        self.report_json = report_json
        self.baseline = set()
        # Folders this watcher has already killed. Kept SEPARATE from
        # `baseline` on purpose: merging them made the report say a job we
        # had just killed "existed before the watcher started", which is
        # exactly the kind of misleading line that caused the original
        # incident.
        self.killed = set()
        self.triggers = []
        self.skipped = []
        # A folder that keeps failing classification must not be appended on
        # every poll. With a 50 ms poll and a stale folder present, an
        # unbounded list filled 45 million rows in minutes during the
        # self-test. Deduped here; the report then stays readable.
        self._skip_seen = set()

    # -- device queries -------------------------------------------------
    def list_checkpoints(self):
        out = self.adb.shell(
            "run-as %s sh -c 'ls %s/ 2>/dev/null'" % (PKG, CHECKPOINTS_DIR))
        names = []
        for line in out.splitlines():
            line = line.strip()
            if line and not line.startswith("run-as") and "/" not in line:
                names.append(line)
        return set(names)

    def read_manifest(self, folder):
        out = self.adb.shell(
            "run-as %s sh -c 'cat %s/%s/manifest.json 2>/dev/null'"
            % (PKG, CHECKPOINTS_DIR, folder))
        return out

    # -- the gate -------------------------------------------------------
    def classify(self, folder, raw):
        """
        Decide whether this manifest may be used as a kill trigger.

        Returns (ok, job_id, updated_ms, reason). See the module docstring
        for the three independent facts required.
        """
        if folder in self.killed:
            return False, None, None, "sudah pernah di-kill oleh watcher ini"
        if folder in self.baseline:
            return False, None, None, "folder ada sebelum watcher mulai"
        m_id = _MANIFEST_ID_RE.search(raw)
        if not m_id:
            return False, None, None, "manifest tidak punya field id"
        job_id = m_id.group(1)
        if job_id != folder:
            return False, job_id, None, (
                "manifest id %r tidak sama dengan folder %r"
                % (job_id, folder))
        m_up = _MANIFEST_UPDATED_RE.search(raw)
        if not m_up:
            return False, job_id, None, "manifest tidak punya updated_ms"
        updated = int(m_up.group(1))
        if updated < self.started_wall_ms:
            return False, job_id, updated, (
                "updated_ms %d lebih tua dari watcher mulai %d - manifest basi"
                % (updated, self.started_wall_ms))
        return True, job_id, updated, "lolos ketiga syarat"

    # -- main loop ------------------------------------------------------
    def run(self):
        self.log("WATCHER mulai, %s" % time.strftime("%H:%M:%S"))
        self.log("  epoch %.3f -> updated_ms %d"
                 % (self.started_at, self.started_wall_ms))
        self.log("  max_kills=%d timeout=%.0fs poll=%.0fms"
                 % (self.max_kills, self.timeout_s, self.poll_s * 1000))

        # Baseline BEFORE any polling. This is fact (a) and it is captured
        # once, deliberately, before the first poll could see anything.
        self.baseline = self.list_checkpoints()
        self.log("  baseline: %d folder yang sudah ada -> %s"
                 % (len(self.baseline),
                    ", ".join(sorted(self.baseline)) or "(kosong)"))
        if not self.baseline:
            self.log("  CATATAN: baseline kosong. Kalau ternyata ada "
                     "checkpoint lama, baseline ini salah dan semua trigger "
                     "harus dipertanyakan.")

        deadline = time.monotonic() + self.timeout_s
        while time.monotonic() < deadline:
            if len(self.triggers) >= self.max_kills:
                self.log("  target %d kill tercapai" % self.max_kills)
                break
            for folder in sorted(self.list_checkpoints()):
                raw = self.read_manifest(folder)
                if '"committed"' not in raw:
                    continue
                ok, job_id, updated, reason = self.classify(folder, raw)
                if not ok:
                    key = (folder, reason)
                    if key not in self._skip_seen:
                        self._skip_seen.add(key)
                        self.log("  LEWATI %s: %s" % (folder, reason))
                        self.skipped.append(key)
                    continue
                self._kill(folder, job_id, updated)
                # Deliberately NO break and NO exit: the watcher stays up
                # for the next job. Leaving after one trigger is the defect
                # that cost a quota.
            time.sleep(self.poll_s)

        self._report()
        return 0 if len(self.triggers) >= self.max_kills else 2

    def _kill(self, folder, job_id, updated):
        pid = self.adb.pid()
        self.log("")
        self.log("  TRIGGER folder=%s jobId=%s updated_ms=%s pid=%s"
                 % (folder, job_id, updated, pid))
        self.log("  watcher mulai pada updated_ms=%d, jadi manifest ini "
                 "%s" % (self.started_wall_ms,
                          "LEBIH BARU" if updated >= self.started_wall_ms
                          else "LEBIH LAMA"))
        self.adb.force_stop()
        self.triggers.append({
            "folder": folder, "job_id": job_id, "updated_ms": updated,
            "pid_before_kill": pid,
            "watcher_started_wall_ms": self.started_wall_ms,
            "at": time.strftime("%H:%M:%S"),
        })
        self.log("  FORCE-STOP dikirim (kill attempt). Tidak keluar; "
                 "melanjutkan memantau.")
        time.sleep(0.4)
        after = self.adb.pid()
        self.log("  pid sesudah kill: %s" % (after or "mati"))
        # Record it as killed, NOT as baseline, so it cannot re-trigger
        # while the reason it is ignored stays truthful.
        self.killed.add(folder)

    def _report(self):
        self.log("")
        self.log("LAPORAN")
        self.log("  trigger: %d   lewati: %d" % (len(self.triggers),
                                                  len(self.skipped)))
        self.log("  baseline (diabaikan, tidak pernah jadi trigger): %d"
                 % len(self.baseline))
        for f in sorted(self.baseline):
            self.log("   - baseline %s" % f)
        self.log("  sudah di-kill oleh watcher ini: %d" % len(self.killed))
        for f in sorted(self.killed):
            self.log("   - killed %s (diabaikan supaya tidak memicu dua kali)"
                     % f)
        for t in self.triggers:
            self.log("   - jobId=%s folder=%s updated_ms=%s jam=%s "
                     "watcher_mulai=%d"
                     % (t["job_id"], t["folder"], t["updated_ms"], t["at"],
                        t["watcher_started_wall_ms"]))
        for folder, reason in self.skipped:
            self.log("   lewati %s: %s" % (folder, reason))
        if self.report_json:
            print(json.dumps({"triggers": self.triggers,
                              "skipped": self.skipped,
                              "baseline": sorted(self.baseline),
                              "killed": sorted(self.killed)},
                             ensure_ascii=False, indent=2))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--max-kills", type=int, default=1)
    ap.add_argument("--timeout", type=float, default=900.0)
    ap.add_argument("--poll", type=float, default=0.05)
    ap.add_argument("--serial", default=None)
    args = ap.parse_args()

    adb = Adb(serial=args.serial)
    if not adb.pid():
        # Not fatal: the app is expected to be stopped before the user
        # presses Convert. Just say so once.
        print("CATATAN: app tidak sedang jalan saat watcher dimulai "
              "(itu yang diharapkan)")
    w = Watcher(adb, time.time(), timeout_s=args.timeout,
                poll_s=args.poll, max_kills=args.max_kills)
    return w.run()


if __name__ == "__main__":
    sys.exit(main())