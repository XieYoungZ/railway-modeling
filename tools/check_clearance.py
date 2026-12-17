"""FL06 • Measure the imported R24 in the Godot M1-PC scene, in prototype metres.

Requires Godot 4.7.2, a prepared/imported simulator/ and Python with NumPy.
Run from anywhere: python3 tools/check_clearance.py [--report results.json]
"""
import argparse
from collections import defaultdict
import json
import os
from pathlib import Path
import subprocess
import tempfile

import numpy as np

PROJECT = Path(__file__).resolve().parents[1] / 'simulator'
STAIRS = set('StairCheeks StairClamps Steps StepBack StepBolts StepGrate StepLip CheekFlange Edges'.split())
YAW_LIMIT = 5.4  # Degrees. Encloses both M1 extremes, not a physical joint stop.
EDGE_STEP = 0.25
GROUPS = {'body': 53, 'chassis': 82, 'pilot': 60, 'stairs': 9, 'coupler': 22,
          'truck_A': 89, 'truck_B': 89}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def load_scene(folder):
    meta = json.loads((folder / 'scene.json').read_text(encoding='utf-8'))
    points = np.fromfile(folder / 'faces.bin', '<f4').reshape(-1, 3).astype(float)
    poses = np.fromfile(folder / 'poses.bin', '<f8').reshape(-1, 21)
    require(np.isfinite(points).all() and np.isfinite(poses).all(), 'Non-finite measurements')
    groups = defaultdict(dict)
    rails, tables = [], []
    for path, count in meta['meshes']:
        v, points = points[:count], points[count:]
        require(len(v) == count and count > 0 and count % 3 == 0, path)
        if path.startswith('rail/'):
            rails.append(v)
            continue
        if path == 'table':
            tables.append(v)
            continue
        _, root, parent, *rest = path.split('/')
        name = rest[-1]
        if parent in ('FrameA', 'FrameB'):
            key = 'truck_' + parent[-1]
        elif parent.startswith('Pilot'):
            key = 'pilot'
        elif parent.startswith('Coupler_'):
            key = 'coupler'
        else:
            key = 'stairs' if name in STAIRS else parent.lower()
        require(root == 'CNW1066' and name not in groups[key], path)
        groups[key][name] = v
    require(not len(points) and len(tables) == 1 and len(rails) == 32, 'Table/rail coverage')
    require({k: len(v) for k, v in groups.items()} == GROUPS, 'R24 groups changed, review coverage')
    require(set(groups['stairs']) == STAIRS, 'Incomplete steps')
    require(sum(len(v) for g in groups.values() for v in g.values()) == 3 * 167124, 'R24 face count')
    require(np.allclose([meta[k] for k in ('straight', 'radius', 'gauge')],
                        [109.12, 50.4, 1.435], atol=1e-6, rtol=0), 'Expected M1-PC dimensions')
    for sign in (-1, 1):
        stations = np.sort(sign * poses[sign * poses[:, 0] >= 0, 0])
        require(len(stations) > 5000 and np.diff(np.r_[0, stations, meta['length']]).max() <= .10001,
                'Missing signed lap or sampling gap')
    return meta, poses, groups, rails, tables[0]


def rolling(v, center):
    # A wheel turns about local Z. A circumscribed box covers every roll angle.
    r = np.linalg.norm((v - center)[:, :2], axis=1).max()
    return np.array([[center[0] + x*r, center[1] + y*r, z] for x in (-1, 1)
                     for y in (-1, 1) for z in (v[:, 2].min(), v[:, 2].max())])


def wheel_center(name, joints):
    if name.startswith(('Tyre_', 'Web_', 'Axle_')):
        return np.array(joints['Wheelset_' + name.split('_')[1][:2]])
    return None


def perimeter(v):
    # The distance to the stadium's spine is convex, so its maximum is at
    # vertices. Its minimum on a projected face disjoint from the spine is on
    # an edge. Subdivide long edges for the inward limit (see FL06 notes).
    face = v[:, [0, 2]].reshape(-1, 3, 2)
    other = np.roll(face, 1, axis=1)
    n = np.ceil(np.linalg.norm(face-other, axis=2)/EDGE_STEP).astype(int)
    out = [face.reshape(-1, 2)]
    for m in np.unique(n[n > 1]):
        t = np.arange(1, m)[None, :, None]/m
        mask = n == m
        out.append(((1-t)*face[mask, None] + t*other[mask, None]).reshape(-1, 2))
    return np.unique(np.vstack(out), axis=0)


def transform(t, x, z):
    return t[:, 0] + t[:, 2]*x + t[:, 4]*z, t[:, 1] + t[:, 3]*x + t[:, 5]*z


def signed(x, z, meta):
    return np.hypot(np.maximum(np.abs(x)-meta['straight']/2, 0), z) - meta['radius']


def sweep(group, vertices, poses, meta, table):
    joints = meta['joints']
    pivot = np.zeros(3)
    t = poses[:, 3:9]
    if group.startswith('truck_'):
        pivot = np.array(joints['Frame'+group[-1]])
        t = poses[:, 9:15] if group == 'truck_A' else poses[:, 15:21]
    names, geometry = [], []
    for name, v in vertices.items():
        center = wheel_center(name, joints)
        if center is None:
            pts = perimeter(v-pivot)
        else:
            pts = (rolling(v, center)-pivot)[:, [0, 2]]
        names.extend([name]*len(pts))
        geometry.append(pts)
    cloud = np.vstack(geometry)
    full = np.empty((len(t), 2))
    limits = [np.inf, np.inf]
    peaks = [{}, {}]
    lo = table.min(0)[[0, 2]]
    hi = table.max(0)[[0, 2]]
    # Limit working memory. Use the transforms captured from the engine in
    # both travel directions, without recomputing the bogie steering in Python.
    chunk = max(1, 300000 // len(cloud))
    for start in range(0, len(t), chunk):
        batch = t[start:start+chunk, :, None]
        x, z = transform(batch, *cloud.T)
        limits[0] = min(limits[0], x.min()-lo[0], hi[0]-x.max())
        limits[1] = min(limits[1], z.min()-lo[1], hi[1]-z.max())
        d = signed(x, z, meta)
        for i, find in enumerate((np.argmax, np.argmin)):
            idx = find(d, axis=1)
            ranges = d[np.arange(len(idx)), idx] * (1 if i == 0 else -1)
            full[start:start+len(idx), i] = ranges
            row = ranges.argmax()
            if not peaks[i] or ranges[row] > peaks[i]['m']:
                peaks[i] = dict(m=float(ranges[row]), node=names[idx[row]],
                                station_m=float(poses[start+row, 0] % meta['length']),
                                local_x_m=float(cloud[idx[row], 0]), local_z_m=float(cloud[idx[row], 1]))
    require(full.min() > -2 and full.max() < 4, 'Unexpected projection at '+group)
    return dict(outside=peaks[0], inside=peaks[1], edge_x_m=float(limits[0]),
                edge_z_m=float(limits[1]), half_width_m=float(abs(cloud[:, 1]).max())), full


def separation(groups, joints):
    """Conservative axis separation in body space for every yaw in ±5.4°."""
    u, v = np.sin(np.radians(YAW_LIMIT)), 1-np.cos(np.radians(YAW_LIMIT))
    fixed = {}
    for group, parts in groups.items():
        if not group.startswith('truck_'):
            for name, xyz in parts.items():
                triangles = xyz.reshape(-1, 3, 3)
                low, high = triangles.min(1), triangles.max(1)
                fixed[name] = (group, low.min(0), high.max(0), low, high)
    results = {}
    for end in 'AB':
        pivot = joints['Frame'+end]
        best = {}
        for part, xyz in groups['truck_'+end].items():
            center = wheel_center(part, joints)
            xyz = rolling(xyz, center) if center is not None else xyz
            x, _, z = abs(xyz-pivot).T
            delta = np.column_stack((x*v+z*u, np.zeros_like(x), z*v+x*u))
            low, high = xyz-delta, xyz+delta
            a, b = low.min(0), high.max(0)
            for name, (group, lower, upper, left, right) in fixed.items():
                # Pivot seat face is intentionally flush with the underframe.
                key = 'seat' if part.startswith('Pivot_seat') and name == 'Underframe' else group
                if np.maximum(a-upper, lower-b).max() > best.get(key, (np.inf,))[0]:
                    continue
                gap = np.maximum(a-right, left-b).max(1).min()
                if gap <= 0 and center is None:
                    # One mesh can span both sides of the locomotive. Refine
                    # unresolved pairs using its individual swept triangles.
                    gap = min(np.maximum(c-right, left-d).max(1).min() for c, d in zip(
                        low.reshape(-1, 3, 3).min(1), high.reshape(-1, 3, 3).max(1)))
                require(gap > 0 or (key == 'seat' and gap >= -1e-6),
                        f'Unresolved interference: {name} / {part} ({gap:.7f} m)')
                best[key] = min(best.get(key, (np.inf,)), (float(gap), name, part))
        results[end] = {k: dict(lower_bound_m=d, fixed=f, moving=m)
                        for k, (d, f, m) in best.items()}
    return results


def running_gear(meta, poses, groups, rails):
    # Measure the rail heads, including the inner face and the sagitta of the
    # chords used for rendering. Check the flange 5 mm below the running plane.
    half = meta['gauge']/2
    rail_error = 0.
    for rail in rails:
        x, y, z = rail.T
        require(abs(y.max()) < 1e-5 and y.min() < -.005, 'Railhead height')
        d = abs(signed(x, z, meta))
        require(abs(d.min()-half) < .0001 and abs(d.max()-half-.106) < .0001, 'Rail gauge/width')
        faces = rail.reshape(-1, 3, 3)
        chord = np.linalg.norm(faces-np.roll(faces, 1, axis=1), axis=2).max()
        # Only the two horizontal straights are entirely above the spine.
        curve_head = abs(x).max() > meta['straight']/2 + .001
        sag = chord**2/(8*(meta['radius']-1)) if curve_head else 0.
        gauge_face = d[d < half+.053]
        rail_error = max(rail_error, abs(gauge_face-half).max() + sag)
    error = skew = lateral = reach = 0.
    for end, frame in [('A', poses[:, 9:15]), ('B', poses[:, 15:21])]:
        pivot = np.array(meta['joints']['Frame'+end])
        for index in '12':
            axis = end+index
            center = np.array(meta['joints']['Wheelset_'+axis])
            x, _, z = center-pivot
            wx, wz = transform(frame, x, z)
            delta = wx-np.clip(wx, -meta['straight']/2, meta['straight']/2)
            radius = np.hypot(delta, wz)
            error = max(error, abs(radius-meta['radius']).max())
            skew = max(skew, abs((delta*frame[:, 2]+wz*frame[:, 3])/radius).max())
            for side in 'LR':
                vertices = groups['truck_'+end]['Tyre_'+axis+side] - center
                r = np.linalg.norm(vertices[:, :2], axis=1)
                depth = center[1]+.005
                require(r.max() > depth and (r < depth).any(), 'Missing flange profile')
                reach = max(reach, np.sqrt(r.max()**2-depth**2))
                # Radius is convex along each edge. Linear interpolation of r
                # therefore bounds the flange section from the outside.
                edge = np.column_stack([r, abs(vertices[:, 2])]).reshape(-1, 3, 2)
                a, b = edge, np.roll(edge, 1, axis=1)
                active = (a[:, :, 0] < depth) != (b[:, :, 0] < depth)
                a, b = a[active], b[active]
                frac = (depth-a[:, 0])/(b[:, 0]-a[:, 0])
                lateral = max(lateral, abs(vertices[r >= depth, 2]).max(),
                              (a[:, 1]+frac*(b[:, 1]-a[:, 1])).max())
    # Bound the additional curvature term in the track-normal projection.
    curve = (reach+skew*lateral)**2/(2*(meta['radius']-1))
    gap = half-lateral-error-reach*skew-curve-rail_error
    require(error < .0001 and gap > 0., f'Axle {error} or flange margin {gap} outside limits')
    return dict(axle_error_m=float(error), skew_deg=float(np.degrees(np.arcsin(skew))),
                flange_5mm_margin_m=float(gap), rail_error_bound_m=float(rail_error))


def pins(meta, poses):
    results = {}
    for end in 'AB':
        x, y, z = meta['joints']['Coupling_Point_'+end]
        dx, dz = transform(poses[:, 3:9], x, z)
        measured = signed(dx, dz, meta)
        results[end] = dict(local_x_m=x, height_m=y, outside_m=float(measured.max()))
    require(abs(results['A']['local_x_m']-results['B']['local_x_m']-16.75765) < .00001,
            'R24 coupler spacing')
    return results


def analyse(folder):
    meta, poses, groups, rails, table = load_scene(folder)
    angles = np.degrees(np.abs(poses[:, 1:3]))
    require(angles.max() <= YAW_LIMIT and angles.max(0).min() > 5.3, 'M1 truck travel')
    require((angles.min(1) < .001).any() and (angles.min(1) > 5.3).any(), 'Straight and bend')
    results = dict(godot=meta['version'], radius_m=meta['radius'], straight_m=meta['straight'],
                   length_m=meta['length'], poses=len(poses), triangles=167124,
                   meshes=sum(GROUPS.values()), yaw_deg=angles.max(0).tolist(),
                   pins=pins(meta, poses), gear=running_gear(meta, poses, groups, rails),
                   gaps=separation(groups, meta['joints']), groups={})
    # Reference maxima rounded to the nearest centimetre, not build-mode rules.
    baseline = {'body': (1.70, 1.85), 'chassis': (1.75, 1.70), 'pilot': (1.56, 1.21),
                'stairs': (1.77, 1.45), 'coupler': (.78, .38),
                'truck_A': (1.40, 1.40), 'truck_B': (1.40, 1.40)}
    series = {}
    for name, vs in groups.items():
        row, data = sweep(name, vs, poses, meta, table)
        require(min(row['edge_x_m'], row['edge_z_m']) > 0., 'Table overflow '+name)
        require(np.max(abs(data.max(0)-baseline[name])) < .006, 'Review changed envelope '+name)
        require(np.max(abs(data[poses[:, 0] >= 0].max(0)-data[poses[:, 0] <= 0].max(0))) < .001,
                'Forward/reverse extrema '+name)
        results['groups'][name] = row
        series[name] = data
        print(f"{name:9} outer {row['outside']['m']:.5f}   inner {row['inside']['m']:.5f} m", flush=True)
    # Representative measured positions on the near straight and right curve.
    # Column order is body-relative truck yaw, then outer/inner reach by group.
    start = meta['straight']
    stations = poses[:, 0]
    forward = np.flatnonzero((stations >= start-12.01) & (stations <= meta['length']/2+12.01))
    trace = []
    for s in np.arange(start-12, meta['length']/2+12, .25):
        index = forward[np.argmin(abs(stations[forward]-s))]
        trace.append([round(float(stations[index]-start), 4)] +
                     [round(float(n), 6) for n in poses[index, 1:3]] +
                     [round(float(n), 6) for name in GROUPS for n in series[name][index]])
    results['trace'] = trace
    results['trace_groups'] = list(GROUPS)
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--html', type=Path, help='Save the interactive offline chart')
    parser.add_argument('--report', type=Path, help='Save JSON including inspection profile')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='rail-fl06-') as tmp:
        run = subprocess.run(['godot', '--headless', '--script', 'tests/clearance_capture.gd'],
                             cwd=PROJECT, env=dict(os.environ, FL06_OUTPUT=tmp),
                             capture_output=True, text=True, timeout=120)
        require(run.returncode == 0 and 'ERROR:' not in run.stdout+run.stderr, run.stdout+run.stderr)
        result = analyse(Path(tmp))
    data = json.dumps(result, ensure_ascii=False, allow_nan=False)
    if args.html:
        template = Path(__file__).with_name('clearance.html').read_text(encoding='utf8')
        args.html.write_text(template.replace('__FL06__', data.replace('<', r'\u003c')), encoding='utf8')
    if args.report:
        args.report.write_text(data+'\n', encoding='utf8')
    del result['trace']
    del result['trace_groups']
    print(json.dumps(result, indent=2))
    print('FL06 passed')


if __name__ == '__main__':
    main()
