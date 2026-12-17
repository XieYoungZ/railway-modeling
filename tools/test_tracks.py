"""Cross-check the reference index, staging data and model-scale recipes offline."""
import csv
import json
import math
from pathlib import Path
import unittest

TRACKS = Path(__file__).resolve().parents[1] / 'assets/tracks'


class TrackTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with (TRACKS / 'kato_catalog.csv').open(encoding='utf-8', newline='') as f:
            cls.rows = list(csv.DictReader(f))
        cls.index = {p['item']: p for p in cls.rows}
        cls.data = json.loads((TRACKS / 'kato_unitrack.json').read_text(encoding='utf-8'))

    def test_reference(self):
        self.assertEqual(len(self.rows), len(self.index))
        self.assertEqual(len(self.index), 356)
        self.assertEqual(sum(bool(p['length_mm'] or p['radius_mm'] or p['angle_deg'])
                             for p in self.rows), 149)
        for p in self.rows:
            self.assertTrue(p['name_ja'] and p['categories'] and p['sources'])
            for source in p['sources'].split():
                self.assertTrue(source.startswith(('https://unitrack.katomodels.com/products/',
                                                   'https://www.katomodels.com/product/')))
            for key in ('length', 'max_length', 'radius', 'inner_radius'):
                mm, m = p[key+'_mm'], p[key+'_m']
                self.assertEqual(bool(mm), bool(m))
                if mm:
                    self.assertAlmostEqual(float(mm) * .16, float(m))
            if p['inner_radius_mm']:
                self.assertEqual(float(p['radius_mm']) - float(p['inner_radius_mm']),
                                 self.data['parallel_centres_mm'])

    def test_geometry(self):
        self.assertEqual(self.data['model_gauge_mm'], 9)
        self.assertEqual(self.data['prototype_gauge_m'], 1.435)
        self.assertEqual(self.data['reference_scale_denominator'], 160)
        for code, piece in self.data['pieces'].items():
            row = self.index[piece['item']]
            self.assertEqual(code, row['code'])
            for key in ('length_mm', 'length_m', 'radius_mm', 'radius_m', 'angle_deg'):
                self.assertEqual(piece.get(key), float(row[key]) if row[key] else None, code)

    def test_ovals(self):
        pieces = self.data['pieces']
        for kit, layout in self.data['ovals'].items():
            self.assertEqual(kit, self.index[layout['item']]['code'])
            arcs = 2 * layout['pieces_per_end']
            curve = pieces[layout['curve']]
            self.assertEqual(curve['angle_deg'] * arcs, 360)
            near, far = layout['near_left_to_right'], layout['far_left_to_right']
            for run in near, far:
                self.assertEqual(sum(pieces[k]['length_mm'] for k in run), 682)
            if kit == 'M1-PC':
                codes = near + far + [layout['curve']] * arcs
                self.assertEqual(len(codes), 16)
                self.assertAlmostEqual(1364 * .16 + math.tau * curve['radius_m'], 534.91253948)
                self.assertEqual({k: codes.count(k) for k in codes},
                                 {p['code']: int(p['m1_qty']) for p in self.rows if p['m1_qty']})
