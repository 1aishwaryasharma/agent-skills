"""Exercise the tracked Thermos boundary without contacting its upstream."""

import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest


SKILL = Path(__file__).resolve().parents[1] / "skills" / "pr-review"
SPEC = importlib.util.spec_from_file_location("check_upstreams", SKILL / "scripts" / "check-upstreams.py")
checker = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(checker)


class UpdateScope(unittest.TestCase):
    def test_new_plugin_directory_changes_the_routine_thermos_check(self):
        watch = json.loads(checker.MANIFEST.read_text())["thermos"]
        self.assertTrue(watch["routine"])
        with tempfile.TemporaryDirectory() as temp:
            repo = Path(temp)

            def git(*args):
                return subprocess.run(
                    ["git", "-C", temp, "-c", "core.hooksPath=/dev/null", "-c", "user.name=Fixture",
                     "-c", "user.email=fixture@example.invalid", *args],
                    check=True, text=True, capture_output=True,
                ).stdout.strip()

            git("init", "--quiet", "--template=")
            rubric = repo / "thermos" / "skills" / "review.md"
            rubric.parent.mkdir(parents=True)
            rubric.write_text("Original rubric.\n")
            git("add", "thermos")
            git("commit", "-qm", "Baseline")
            baseline = checker.objects(repo, "HEAD", watch["paths"])

            extra = repo / "thermos" / "hooks" / "README.md"
            extra.parent.mkdir()
            extra.write_text("A new plugin component.\n")
            git("add", "thermos")
            git("commit", "-qm", "Add a plugin component")
            self.assertNotEqual(baseline, checker.objects(repo, "HEAD", watch["paths"]))


if __name__ == "__main__":
    unittest.main()
