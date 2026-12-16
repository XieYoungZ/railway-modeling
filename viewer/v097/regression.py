"""Run existing R24 path and offline Studio round-trip checks on the v0.9.7 build."""
import subprocess
import sys
from build import CAR, OUTPUT, edit

viewer = CAR / 'preview/viewer'
assert (viewer / 'out' / OUTPUT.name).read_bytes() == OUTPUT.read_bytes()
subprocess.run(['node', 'sweep094.mjs'], cwd=viewer, check=True)
test = viewer / 'linked04/test_linked.py'
current = test.with_name('test097.py')
current.write_bytes(test.read_bytes())
edit(current, 'RailwayViewer_v0.9.6.html', OUTPUT.name)
subprocess.run([sys.executable, '-u', current], cwd=viewer, check=True)
