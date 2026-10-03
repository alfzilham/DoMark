"""Gate for the absolute checkpoint write budget (L1 / L2 / L3).

NOT spike code. These are permanent regression gates.

Two design choices that matter:

1. Deterministic clock. `_retune` and `due` read `time.perf_counter()`. On
   real time a test can only assert "some sane relationship held on this
   machine", which is exactly the kind of claim that passes on broken
   code. The fake clock makes the numbers exact.

2. Self-calibrating units. The tests do NOT assume how much fake time one
   commit costs. They measure it once (`calibrate`) and then express the
   ceiling in those units. Hardcoding "one commit == 1 ms" would encode a
   fragile assumption about how many times the implementation reads the
   clock, and would start failing for a reason unrelated to the rule.

None of these tests assert "eventually there is data". Each asserts a
specific mechanism, because "there is data" is also what a dead feature
produces - and a dead feature is precisely what L2 exists to prevent.
"""

import os
import shutil
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

_PROBE_HOME = tempfile.mkdtemp(prefix="domark_budget_test_")
os.environ["HOME"] = _PROBE_HOME

from domark import checkpoint as ckpt  # noqa: E402

_REAL_TIME = None
_SRC_SEQ = [0]


class FakeClock(object):
    """
    Every clock read advances by `step_ms`, so time is reproducible.

    `time()` must exist because `_commit_inner` stamps the manifest with
    `updated_ms: int(time.time() * 1000)`. Without it, every commit raises
    AttributeError, `commit()` swallows it, `writes` never increments, and
    the L2 gate (`writes > 0`) can never engage - a broken fake that makes
    the rule under test untestable. It deliberately does not advance, so
    it cannot distort the measured write cost.
    """

    def __init__(self, step_ms=1.0):
        self.step_ms = float(step_ms)
        self.t = 1000.0

    def perf_counter(self):
        self.t += self.step_ms / 1000.0
        return self.t

    def time(self):
        return self.t


def install_clock(step_ms=1.0):
    global _REAL_TIME
    if _REAL_TIME is None:
        _REAL_TIME = ckpt.time
    clock = FakeClock(step_ms)
    ckpt.time = clock
    return clock


def uninstall_clock():
    global _REAL_TIME
    if _REAL_TIME is not None:
        ckpt.time = _REAL_TIME
        _REAL_TIME = None


def _source():
    _SRC_SEQ[0] += 1
    p = os.path.join(_PROBE_HOME, "src%d.pdf" % _SRC_SEQ[0])
    with open(p, "wb") as fh:
        fh.write(b"%PDF-1.7\n%probe\n")
    return p


def make_writer(cid, src, max_write_ms, min_work_ms):
    return ckpt.CheckpointWriter(cid, "pdf", src, os.path.basename(src),
                                 element_unit="halaman",
                                 min_work_ms=min_work_ms,
                                 max_write_ms=max_write_ms)


def calibrate(min_work_ms=1.0):
    """
    Measure the fake-time cost of exactly one commit.

    Returns (unit_ms, step_ms). `unit_ms` is what one commit adds to
    `_write_ms`; every ceiling below is expressed as a multiple of it.

    Requires the fake clock to be installed already, because the unit is
    only meaningful in fake time - calibrating against real time and then
    asserting against fake time is a unit mismatch, not a strict test.
    """
    w = make_writer("calib", _source(), max_write_ms=1e9,
                    min_work_ms=min_work_ms)
    w.begin(total_elements=1000)
    w.set_total(1000)
    for _ in range(20):
        if w.due(1):
            break
    before = w._write_ms
    w.commit(1, {"blocks": ["b"], "page_info": None, "images": []}, {})
    w.close()
    unit = w._write_ms - before
    assert unit > 0, (
        "calibration produced a zero write cost; the fake clock is not "
        "driving the code under test")
    assert w.writes == 1, "calibration commit did not land"
    return unit, ckpt.time.step_ms


class Recorder(object):
    """Converter-shaped loop: due() then commit(), like every real one."""

    def __init__(self, writer, total_elements):
        self.w = writer
        self.w.set_total(total_elements)
        self.commits = []
        self.intervals = []
        self.write_ms = []

    def run(self, last_index):
        for i in range(1, last_index + 1):
            if self.w.due(i):
                self.w.commit(i, {"blocks": ["b%d" % i], "page_info": None,
                                   "images": []}, {})
                self.commits.append(i)
                self.intervals.append(self.w.interval)
                self.write_ms.append(self.w._write_ms)
        return self


def drive(cid, total_elements, max_write_ms, min_work_ms, last_index):
    w = make_writer(cid, _source(), max_write_ms=max_write_ms,
                    min_work_ms=min_work_ms)
    w.begin(total_elements=0)
    rec = Recorder(w, total_elements)
    rec.run(last_index)
    w.close()
    return w, rec


# ------------------------------------------------------------------ L1


def test_l1_ceiling_bounds_total_write():
    """
    The absolute ceiling must actually bound the total AND must change
    behaviour.

    Note what is deliberately NOT asserted: that the total reaches the
    ceiling. A correct controller aims to stay UNDER the budget, so it
    will normally stop writing long before touching it. Asserting a
    crossing would reward a controller that spends up to its last unit.

    What is asserted instead is monotonicity: a tighter ceiling must
    produce a strictly smaller total. Under the old percentage rule
    `max_write_ms` was not consulted at all, so both runs would produce
    identical totals and this test fails.
    """
    unit, _step = calibrate()

    results = {}
    for tag, budget_units in (("tight", 5.0), ("loose", 60.0)):
        N = budget_units * unit
        w, rec = drive("l1-%s" % tag, total_elements=4000,
                       max_write_ms=N, min_work_ms=1.0, last_index=800)
        assert rec.commits, "%s run produced no commits" % tag
        assert w._write_ms <= N + unit, (
            "%s run: write_ms %.3f broke its ceiling %.3f by more than one "
            "commit (%.3f)" % (tag, w._write_ms, N, unit))
        results[tag] = (w, rec, N)

    w_tight, rec_tight, n_tight = results["tight"]
    w_loose, rec_loose, n_loose = results["loose"]

    assert w_tight._write_ms < w_loose._write_ms, (
        "the ceiling did not steer anything: tight %.3f vs loose %.3f - "
        "this is what the old percentage rule would produce, since it "
        "never reads max_write_ms"
        % (w_tight._write_ms, w_loose._write_ms))

    assert rec_tight.intervals[-1] > 1, (
        "the tight ceiling never widened the interval: %s"
        % rec_tight.intervals)

    # The tight ceiling must have actively refused writes. The old
    # percentage rule had no absolute ceiling at all, so it could never
    # block anything - `budget_blocked` is the direct evidence that a
    # different rule is running, not merely that a total came out small.
    assert w_tight.budget_blocked > 0, (
        "the tight ceiling never blocked a write (%d blocked); the total is "
        "small only because the interval widened, which the old percentage "
        "rule does too" % w_tight.budget_blocked)

    assert w_tight._write_ms <= n_tight + unit
    assert w_loose._write_ms <= n_loose + unit


def test_l1_ceiling_is_absolute_not_relative_to_document_speed():
    """
    Two runs with the same per-commit cost but very different work speed
    must respect the SAME absolute ceiling.

    HONEST SCOPE: this test does NOT discriminate on its own. The negative
    control (revert to the percentage rule) leaves it green, because with
    these fixture shapes the percentage rule happens to land near the same
    totals. The assertions that DO fail under the negative control are:
      * test_l1_ceiling_bounds_total_write  (ceiling breached, and the
        tight/loose totals stop differing)
      * test_l2_tiny_budget_keeps_the_feature_alive_and_then_holds
        (budget_blocked stays 0, because no ceiling existed to block)

    So this test is kept as a cheap sanity check that a speed change does
    not silently move the ceiling, not as the proof that the rule is
    absolute. Do not cite it as that proof.
    """
    unit, _step = calibrate()
    N = 15.0 * unit
    totals = []
    for tag, min_work_ms in (("fast", 1.0), ("slow", 40.0)):
        w, rec = drive("abs-%s" % tag, total_elements=20000,
                       max_write_ms=N, min_work_ms=min_work_ms,
                       last_index=6000)
        totals.append((tag, w._write_ms, len(rec.commits)))
        assert rec.commits, "%s run produced no commits" % tag
        assert w._write_ms <= N + unit, (
            "%s run: write_ms %.3f above the shared ceiling %.3f"
            % (tag, w._write_ms, N))
    (_t1, w1, n1), (_t2, w2, n2) = totals
    assert n1 > 0 and n2 > 0
    # Same ceiling honoured by both regardless of speed.
    assert w1 <= N + unit and w2 <= N + unit


# ------------------------------------------------------------------ L2


def test_l2_zero_budget_still_writes_once():
    """
    A budget of exactly zero must still produce one commit.

    Without this, L1 is satisfiable by never writing anything, and a large
    document would look "cheap" while having no resume point at all.
    """
    w, rec = drive("l2zero", total_elements=500, max_write_ms=0.0,
                   min_work_ms=1.0, last_index=60)
    assert rec.commits, (
        "a zero budget blocked every commit: the ceiling was satisfied by "
        "switching the feature off")
    assert w.writes >= 1, "writer reports no successful write"


def test_l2_tiny_budget_keeps_the_feature_alive_and_then_holds():
    """
    With a budget of barely one commit: the feature must stay engaged, and
    then the ceiling must be what stops further writes.
    """
    unit, _step = calibrate()
    N = 1.5 * unit
    w, rec = drive("l2tiny", total_elements=500, max_write_ms=N,
                   min_work_ms=1.0, last_index=300)

    assert w.writes >= 1, "tiny budget killed the first commit"
    assert w.first_commit_element is not None, "no first commit recorded"
    assert w._write_ms <= N + unit, (
        "write_ms %.3f broke a %.3f ceiling by more than one commit"
        % (w._write_ms, N))
    assert w.budget_blocked > 0, (
        "the ceiling never blocked anything (%d blocked), so it is not what "
        "held the total down - the test would also pass on the old "
        "percentage rule" % w.budget_blocked)


# ------------------------------------------------------------------ L3


def test_l3_tighter_cap_does_not_delay_the_first_commit():
    """
    Tightening the cap must not buy the budget by pushing the first
    checkpoint further away.
    """
    firsts = {}
    for total in (100, 4000):
        w, rec = drive("l3-%d" % total, total_elements=total,
                       max_write_ms=1e9, min_work_ms=1.0,
                       last_index=min(total, 300))
        assert rec.commits, "total %d produced no commit" % total
        firsts[total] = w.first_commit_element
    assert firsts[100] == firsts[4000], (
        "first commit moved when the cap changed: tight cap %d vs loose cap "
        "%d - that is the L3 violation"
        % (firsts[100], firsts[4000]))


def test_l3_cap_still_bounds_the_interval():
    """
    `total / 8` still applies: it is what keeps resume useful.
    """
    w, rec = drive("l3cap", total_elements=400, max_write_ms=1e9,
                   min_work_ms=1.0, last_index=400)
    assert rec.commits, "no commits to bound"
    assert w.interval <= w._interval_cap(), (
        "interval %d above the cap %d under an unlimited budget"
        % (w.interval, w._interval_cap()))


TESTS = [
    test_l1_ceiling_bounds_total_write,
    test_l1_ceiling_is_absolute_not_relative_to_document_speed,
    test_l2_zero_budget_still_writes_once,
    test_l2_tiny_budget_keeps_the_feature_alive_and_then_holds,
    test_l3_tighter_cap_does_not_delay_the_first_commit,
    test_l3_cap_still_bounds_the_interval,
]


def main():
    # The fake clock is installed for the WHOLE run. Installing it only in
    # `calibrate` would calibrate in fake time and then measure in real
    # time - a unit mismatch that makes every ceiling assertion meaningless.
    install_clock(1.0)
    failures = []
    try:
        for fn in TESTS:
            try:
                fn()
            except AssertionError as exc:
                failures.append(fn.__name__)
                print("GAGAL %s\n      %s" % (fn.__name__, exc))
            except Exception as exc:  # noqa: BLE001
                failures.append(fn.__name__)
                print("ERROR %s\n      %s: %s"
                      % (fn.__name__, type(exc).__name__, exc))
            else:
                print("LOLOS %s" % fn.__name__)
    finally:
        uninstall_clock()
    print("")
    print("%d/%d lulus" % (len(TESTS) - len(failures), len(TESTS)))
    return 1 if failures else 0


if __name__ == "__main__":
    try:
        code = main()
    finally:
        shutil.rmtree(_PROBE_HOME, ignore_errors=True)
    sys.exit(code)