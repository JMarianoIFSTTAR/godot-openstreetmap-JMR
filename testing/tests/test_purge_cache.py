import contextlib
import io
import os
from pathlib import Path
import tempfile
import unittest
from unittest import mock

from tools import purge_cache


class PurgeCacheTests(unittest.TestCase):
    def make_cache(self, root: Path) -> Path:
        cache = root / "tiles3d"
        (cache / "osm").mkdir(parents=True)
        (cache / "twm").mkdir()
        (cache / "osm" / "tile.osm").write_text("<osm/>", encoding="utf-8")
        (cache / "twm" / "tile.twm").write_bytes(b"twm")
        return cache

    def test_dry_run_preserves_cache(self):
        with tempfile.TemporaryDirectory() as temporary:
            cache = self.make_cache(Path(temporary))
            output = io.StringIO()
            with contextlib.redirect_stdout(output):
                removed = purge_cache.purge_cache(cache)
            self.assertFalse(removed)
            self.assertTrue((cache / "osm" / "tile.osm").exists())
            self.assertTrue((cache / "twm" / "tile.twm").exists())
            self.assertIn("Dry run", output.getvalue())

    def test_confirmed_purge_removes_only_cache(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            cache = self.make_cache(root)
            sibling = root / "keep.txt"
            sibling.write_text("keep", encoding="utf-8")
            with contextlib.redirect_stdout(io.StringIO()):
                removed = purge_cache.purge_cache(cache, confirmed=True)
            self.assertTrue(removed)
            self.assertFalse(cache.exists())
            self.assertEqual(sibling.read_text(encoding="utf-8"), "keep")

    def test_missing_cache_is_noop(self):
        with tempfile.TemporaryDirectory() as temporary:
            cache = Path(temporary) / "tiles3d"
            with contextlib.redirect_stdout(io.StringIO()):
                removed = purge_cache.purge_cache(cache, confirmed=True)
            self.assertFalse(removed)
            self.assertFalse(cache.exists())

    def test_rejects_unexpected_directory_name(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            important = root / "important"
            important.mkdir()
            with self.assertRaises(purge_cache.UnsafeCachePath):
                purge_cache.purge_cache(important, confirmed=True)
            self.assertTrue(important.exists())

    def test_rejects_symbolic_link(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            target = self.make_cache(root / "target")
            link = root / "link" / "tiles3d"
            link.parent.mkdir()
            link.symlink_to(target, target_is_directory=True)
            with self.assertRaises(purge_cache.UnsafeCachePath):
                purge_cache.purge_cache(link, confirmed=True)
            self.assertTrue((target / "osm" / "tile.osm").exists())

    def test_cli_uses_environment_and_requires_yes(self):
        with tempfile.TemporaryDirectory() as temporary:
            cache = self.make_cache(Path(temporary))
            with mock.patch.dict(os.environ, {"OSM_TILES3D": str(cache)}):
                with contextlib.redirect_stdout(io.StringIO()):
                    self.assertEqual(purge_cache.main([]), 0)
                self.assertTrue(cache.exists())
                with contextlib.redirect_stdout(io.StringIO()):
                    self.assertEqual(purge_cache.main(["--yes"]), 0)
            self.assertFalse(cache.exists())


if __name__ == "__main__":
    unittest.main()
