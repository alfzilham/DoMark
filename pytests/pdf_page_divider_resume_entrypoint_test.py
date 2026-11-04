"""Pastikan divider halaman identik lewat entry point convert/resume produksi."""

import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from domark import api
from domark import checkpoint


class SimulatedProcessDeath(BaseException):
    pass


class PdfPageDividerResumeTests(unittest.TestCase):
    def test_production_resume_keeps_page_dividers(self):
        source = os.path.join(ROOT, "spike_fixtures", "resume_proof_tables.pdf")
        self.assertTrue(os.path.isfile(source), source)
        temporary_home = tempfile.mkdtemp(prefix="domark-pdf-divider-resume-")
        previous_home = os.environ.get("HOME")
        os.environ["HOME"] = temporary_home
        checkpoint_id = "synthetic-page-divider-resume"
        original_commit = checkpoint.CheckpointWriter.commit
        stopped = {"count": 0}

        def commit_then_stop(writer, element_index, delta, collector_state):
            original_commit(writer, element_index, delta, collector_state)
            stopped["count"] += 1
            writer._close_segment()
            raise SimulatedProcessDeath()

        try:
            full = json.loads(api.convert_document(
                source,
                write_output=False,
                display_name="resume_proof_tables.pdf",
            ))
            self.assertTrue(full["ok"], full)

            checkpoint.CheckpointWriter.commit = commit_then_stop
            try:
                api.convert_document(
                    source,
                    write_output=False,
                    display_name="resume_proof_tables.pdf",
                    checkpoint_id=checkpoint_id,
                )
            except SimulatedProcessDeath:
                pass
            finally:
                checkpoint.CheckpointWriter.commit = original_commit

            self.assertGreater(stopped["count"], 0, "checkpoint tidak tercapai")
            resumed = json.loads(api.resume_parse(
                source,
                checkpoint_id,
                display_name="resume_proof_tables.pdf",
            ))
            self.assertTrue(resumed["ok"], resumed)
            self.assertEqual(resumed["data"]["markdown"],
                             full["data"]["markdown"])
            self.assertEqual(
                full["data"]["markdown"].count("\n---\n"),
                full["data"]["page_count"] - 1,
            )
        finally:
            checkpoint.CheckpointWriter.commit = original_commit
            if previous_home is None:
                os.environ.pop("HOME", None)
            else:
                os.environ["HOME"] = previous_home
            shutil.rmtree(temporary_home, ignore_errors=True)


if __name__ == "__main__":
    unittest.main()
