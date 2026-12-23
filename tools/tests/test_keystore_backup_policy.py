"""Kontrak statis aturan backup bagi database dan kunci SQLCipher DoMark,
serta isi dokumen yang tidak boleh ikut cadangan atau pindah perangkat
(D-16, Issue #192)."""


import unittest
import xml.etree.ElementTree as ET
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
ANDROID = "http://schemas.android.com/apk/res/android"
ANDROID_NS = f"{{{ANDROID}}}"

DATABASE_FILES = {
    "domark.sqlite",
    "domark.sqlite-journal",
    "domark.sqlite-wal",
    "domark.sqlite-shm",
}
KEY_FILES = {
    ".domark_db_key",
    ".domark_db_key_v1.json",
    ".domark_db_key_v1.json.tmp",
}
RUNTIME_DIRECTORIES = {
    ("root", "app_flutter/flutter_assets"),
    ("file", "chaquopy"),
}
# Isi dokumen: salinan impor, hasil konversi (Markdown + gambar), dan
# checkpoint resume. Ketiganya berada di filesDir (domain "file").
DOCUMENT_CONTENT_DIRECTORIES = {
    ("file", "imported/"),
    ("file", "converted/"),
    ("file", "checkpoints/"),
}
ROOT_DATABASE_FILES = {
    ("root", f"app_flutter/{path}") for path in DATABASE_FILES
}
EXPECTED_EXCLUSIONS = {
    *(('database', path) for path in DATABASE_FILES),
    *(('file', path) for path in DATABASE_FILES | KEY_FILES),
} | RUNTIME_DIRECTORIES | ROOT_DATABASE_FILES | DOCUMENT_CONTENT_DIRECTORIES


def _exclusions(parent):
    return {
        (entry.attrib["domain"], entry.attrib["path"])
        for entry in parent.findall("exclude")
    }


class KeystoreBackupPolicyTests(unittest.TestCase):
    def test_manifest_references_both_android_backup_rule_formats(self):
        manifest = ET.parse(
            ROOT / "android/app/src/main/AndroidManifest.xml"
        ).getroot()
        application = manifest.find("application")

        self.assertIsNotNone(application)
        self.assertEqual(application.attrib[f"{ANDROID_NS}allowBackup"], "true")
        self.assertEqual(
            application.attrib[f"{ANDROID_NS}fullBackupContent"],
            "@xml/backup_rules",
        )
        self.assertEqual(
            application.attrib[f"{ANDROID_NS}dataExtractionRules"],
            "@xml/data_extraction_rules",
        )

    def test_legacy_backup_excludes_database_keys_and_bundled_runtime(self):
        rules = ET.parse(ROOT / "android/app/src/main/res/xml/backup_rules.xml").getroot()

        self.assertEqual(rules.tag, "full-backup-content")
        self.assertEqual(_exclusions(rules), EXPECTED_EXCLUSIONS)

    def test_android_12_cloud_and_device_transfer_exclude_database_keys_and_runtime(self):
        rules = ET.parse(
            ROOT / "android/app/src/main/res/xml/data_extraction_rules.xml"
        ).getroot()

        self.assertEqual(rules.tag, "data-extraction-rules")
        for backup_mode in ("cloud-backup", "device-transfer"):
            with self.subTest(backup_mode=backup_mode):
                section = rules.find(backup_mode)
                self.assertIsNotNone(section)
                self.assertEqual(_exclusions(section), EXPECTED_EXCLUSIONS)


if __name__ == "__main__":
    unittest.main()
