"""Run with python3 -m unittest discover -s tools from the repository root."""
import json
from pathlib import Path
import shutil
import sys
import tempfile
import unittest

from rail_assets import ROOT, catalog, validate

sys.path.insert(0, str(ROOT / 'simulator'))
from prepare import prepare


class AssetTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        shutil.copytree(ROOT / 'assets', self.root / 'assets')
        for row in (self.root / 'assets/models.sha256').read_text().splitlines():
            src = Path(row.split(maxsplit=1)[1])
            (self.root / src.parent).mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / src, self.root / src)
        self.manifest = self.root / 'assets/rolling_stock/locomotives/cnw_1066/vehicle.json'
        self.vehicle = json.loads(self.manifest.read_text())
        self.staged = self.root / 'simulator/assets'
        self.staged.mkdir(parents=True)

    def test_limits_and_repeatable_preparation(self):
        limits = json.loads((ROOT / 'viewer/v097/limits.json').read_text())
        for _ in range(2):
            prepare(self.staged.parent)
        stock = json.loads((self.staged / 'stock.json').read_text())
        self.assertEqual([v['max_speed_kmh'] for v in stock], [limits['CNW1066'], limits['PRR4935']])
        for v in stock:
            self.assertTrue((self.staged / Path(v['model']).name).is_file())

    def test_metadata(self):
        for key, bad in [('max_speed_kmh', -1), ('gauge_mm', True), ('id', 'wrong'),
                         ('wheelsets', ['a', 'a']), ('schema_version', 2)]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                validate(dict(self.vehicle, **{key: bad}), self.manifest.parent)

    def test_rejects_missing_node_and_unlocked_path(self):
        for edit in [dict(wheelsets=['missing']), dict(model='../outside.glb')]:
            self.manifest.write_text(json.dumps(dict(self.vehicle, **edit)))
            with self.assertRaises(ValueError):
                catalog(self.root)

    def test_rejects_changes_to_source(self):
        (self.root / self.vehicle['model']).write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'source hash'):
            prepare(self.staged.parent)
        self.assertFalse(list(self.staged.iterdir()))

    def test_preserves_unrecognized_local_file(self):
        dest = self.staged / Path(self.vehicle['model']).name
        dest.write_bytes(b'local edits')
        with self.assertRaisesRegex(ValueError, 'overwrite'):
            prepare(self.staged.parent)
        self.assertEqual(dest.read_bytes(), b'local edits')
