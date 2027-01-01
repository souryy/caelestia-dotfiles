from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase

from quickshell_overlay import refresh


class OverlayTest(TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.args = [root / name for name in ("repo", "live", "upstream", "state", "backup")]
        self.repo, self.live, self.upstream, _, self.backup = self.args
        for directory in self.args[:3]:
            directory.mkdir()
        (self.upstream / "A.qml").write_text("v1")
        self.file = self.live / "A.qml"

    def test_upgrade_and_removal(self):
        refresh("install", *self.args)
        (self.upstream / "A.qml").write_text("v2")
        refresh("sync", *self.args)
        self.assertEqual(self.file.read_text(), "v2")
        self.assertFalse((self.repo / "A.qml").exists())
        (self.upstream / "A.qml").unlink()
        refresh("install", *self.args)
        self.assertFalse(self.file.exists())

    def test_local_edit_during_upgrade(self):
        refresh("install", *self.args)
        self.file.write_text("mine")
        (self.upstream / "A.qml").write_text("v2")
        refresh("sync", *self.args)
        self.assertTrue(self.file.is_symlink())
        self.assertEqual((self.repo / "A.qml").read_text(), "mine")

    def test_conflict_and_backup(self):
        refresh("install", *self.args)
        self.file.write_text("local")
        (self.repo / "A.qml").write_text("repo")
        refresh("sync", *self.args)
        self.assertEqual(self.file.read_text(), "local")
        refresh("install", *self.args)
        self.assertEqual((self.backup / "A.qml").read_text(), "local")
        self.assertEqual(self.file.read_text(), "repo")

    def test_unknown_version(self):
        self.file.write_text("unknown")
        for mode in ("install", "sync", "sync"):
            refresh(mode, *self.args)
            self.assertFalse(self.file.is_symlink())
            self.assertEqual(self.file.read_text(), "unknown")
            self.assertFalse((self.repo / "A.qml").exists())
