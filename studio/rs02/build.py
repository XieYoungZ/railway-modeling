"""Build the offline Studio in a scratch directory using the locked Viewer toolchain."""
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
with tempfile.TemporaryDirectory(prefix='rs02-') as folder:
    work = Path(folder)
    for file in ('Railway_Studio_v0_1.blend', 'Studio.json'):
        shutil.copy2(HERE.parent / file, work / file)
    subprocess.run(['blender', '-b', '--factory-startup', '--disable-autoexec',
                    str(work / 'Railway_Studio_v0_1.blend'), '-t', '4', '--python-exit-code', '1',
                    '-P', str(HERE / 'export.py'), '--', str(work / 'studio.glb')], cwd=work, check=True)
    subprocess.run(['node', 'pack.cjs', str(work / 'studio.glb')], cwd=HERE, check=True)
