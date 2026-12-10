import os
from pathlib import Path
import base64
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from install_matrix import changed_paths, matrix


class InstallMatrixTests(unittest.TestCase):
    def test_selects_each_supported_install(self):
        cases = [
            (["README.md", "docs/install.md", "CONTRIBUTING.md"], 0, 0),
            (["Casks/naonet.rb", "README.md"], 4, 0),
            (["tools/test_naonet.sh"], 4, 0),
            (["Formula/naome-protocol.rb"], 0, 2),
            (["Casks/naonet.rb", "Formula/naome-protocol.rb"], 4, 2),
            ([".github/workflows/sync-releases.yml"], 4, 2),
            (["tools/sync_releases.py"], 4, 2),
            (["future-shared-file"], 4, 2),
        ]
        for paths, casks, protocols in cases:
            with self.subTest(paths=paths):
                entries = matrix(paths)["include"]
                self.assertEqual(len(entries), max(casks, protocols))
                self.assertEqual(sum(row["cask"] for row in entries), casks)
                self.assertEqual({row["runner"] for row in entries if row["protocol"]},
                                 {"macos-15", "ubuntu-24.04"} if protocols else set())

    def test_pr_merge_and_multi_commit_push_include_the_complete_candidate(self):
        import json
        with tempfile.TemporaryDirectory() as tmp:
            git = lambda *args: subprocess.check_output(["git", "-C", tmp, *args])
            git("init", "--quiet", "-b", "main")
            git("config", "user.name", "Test")
            git("config", "user.email", "test@example.com")
            git("commit", "--allow-empty", "-qm", "base")
            before = git("rev-parse", "HEAD").decode().strip()
            git("switch", "--quiet", "-c", "candidate")
            for filename in ["Formula/naome-protocol.rb", "Casks/naonet.rb"]:
                p = Path(tmp, filename)
                p.parent.mkdir()
                p.touch()
                git("add", filename)
                git("commit", "-qm", filename)
            git("switch", "--quiet", "main")
            git("merge", "--no-ff", "--quiet", "-m", "merge for PR", "candidate")
            event = Path(tmp, "push.json")
            event.write_text(json.dumps({"before": before}))
            previous = os.getcwd()
            try:
                os.chdir(tmp)
                for name in ["pull_request", "push"]:
                    with patch.dict(os.environ, GITHUB_EVENT_NAME=name, GITHUB_EVENT_PATH=str(event), PACKAGE_PATCH=""):
                        self.assertCountEqual(changed_paths(), ["Casks/naonet.rb", "Formula/naome-protocol.rb"])
            finally:
                os.chdir(previous)

    def test_sync_uses_the_exact_candidate_patch(self):
        with tempfile.TemporaryDirectory() as tmp:
            git = lambda *args: subprocess.check_output(["git", "-C", tmp, *args])
            git("init", "--quiet")
            path = Path(tmp, "Casks", "naonet.rb")
            path.parent.mkdir()
            path.write_text("before\n")
            git("add", ".")
            git("-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-qm", "base")
            path.write_text("after\n")
            candidate = base64.b64encode(git("diff")).decode()
            git("restore", ".")
            previous = os.getcwd()
            try:
                os.chdir(tmp)
                with patch.dict(os.environ, PACKAGE_PATCH=candidate):
                    self.assertEqual(changed_paths(), ["Casks/naonet.rb"])
                    with self.assertRaises(subprocess.CalledProcessError):
                        changed_paths()
            finally:
                os.chdir(previous)
