"""Small FL06 failure cases independent of Godot and the staged models."""
import unittest

try:
    import numpy as np
except ModuleNotFoundError:
    np = None
else:
    from check_clearance import rolling, separation, sweep


@unittest.skipIf(np is None, 'FL06 requires NumPy')
class ClearanceTests(unittest.TestCase):
    def test_yaw_interference_in_straight_gap(self):
        # A gap exists at zero yaw. At +5 degrees the tip sweeps into the step.
        triangle = np.array([[2., 0., 0.], [1.95, 0., 0.], [2., .1, 0.]])
        groups = {'truck_A': {'brake': triangle}, 'truck_B': {},
                  'stairs': {'step': triangle + [0, 0, -.3]}}
        joints = {'FrameA': np.zeros(3), 'FrameB': np.zeros(3)}
        self.assertGreater(separation(groups, joints)['A']['stairs']['lower_bound_m'], .1)
        groups['stairs']['step'] = triangle + [0, 0, -.17]
        with self.assertRaisesRegex(ValueError, 'step / brake'):
            separation(groups, joints)

    def test_roll_covers_hidden_extents(self):
        center = np.array([3., .5, 0.])
        wheel = center + [[0., .6, .7], [0., .6, .8], [0., -.6, .8]]
        box = rolling(wheel, center)
        np.testing.assert_allclose(box.max(0), [3.6, 1.1, .8])
        np.testing.assert_allclose(box.min(0), [2.4, -.1, .7])

    def test_inside_edge_and_table_overrun(self):
        # The innermost point on a long chord is between the mesh vertices.
        mesh = np.array([[-2, 0, -1.], [2, 0, -1.], [1, 0, -.9]])
        pose = np.array([[0., 0., 0., 0., 50., 1., 0., 0., 1.]])
        meta = dict(radius=50., straight=0., length=100., joints={})
        board = np.array([[-1., 0., -60.], [1., 0., 60.]])
        result, _ = sweep('body', {'beam': mesh}, pose, meta, board)
        self.assertAlmostEqual(result['inside']['m'], 1.)
        self.assertAlmostEqual(result['edge_x_m'], -1.)
