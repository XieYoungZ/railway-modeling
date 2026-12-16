"""From a clean source directory run npm ci, then python build.py"""
from pathlib import Path
import os,subprocess
os.chdir(Path(__file__).parent)
blender=os.getenv('BLENDER','blender')
def batch(*args):
    subprocess.run([blender,'-b',*args[:-1],'-t','4','--python-exit-code','1','-P','src/'+args[-1]],check=True)
batch('model.py')
batch('out/TestLocomotive.blend','snapshot.py')
subprocess.run(['node','src/pack.cjs'],check=True)
