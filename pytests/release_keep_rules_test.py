"""R8 mengganti nama kelas pada build release. Kelas Kotlin yang diimpor
Python lewat nama harus dipertahankan, kalau tidak progress mati diam-diam
hanya di build release."""

import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PYTHON = os.path.join(ROOT, "android", "app", "src", "main", "python")
RULES = os.path.join(ROOT, "android", "app", "proguard-rules.pro")


class ReleaseKeepRulesTest(unittest.TestCase):
    def test_every_class_python_imports_is_kept(self):
        imported = set()
        for folder, _, files in os.walk(PYTHON):
            for name in files:
                if name.endswith(".py"):
                    with open(os.path.join(folder, name), encoding="utf-8") as f:
                        for package, cls in re.findall(
                            r"^\s*from (com\.domark[\w.]*) import (\w+)", f.read(), re.M
                        ):
                            imported.add(package + "." + cls)
        self.assertIn("com.domark.domark.ProgressBridge", imported)
        rules = ""
        if os.path.exists(RULES):
            with open(RULES, encoding="utf-8") as f:
                rules = f.read()
        for cls in imported:
            self.assertIn("-keep class %s { *; }" % cls, rules)

    def test_room_databases_keep_their_constructor(self):
        # WorkManager membuka databasenya lewat refleksi saat aplikasi mulai.
        with open(RULES, encoding="utf-8") as f:
            self.assertIn("-keep class * extends androidx.room.RoomDatabase { <init>(); }", f.read())


if __name__ == "__main__":
    unittest.main()
