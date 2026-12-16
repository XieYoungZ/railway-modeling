"""Package R24 in a private copy of the 92a4fc8 Viewer + Studio."""
from pathlib import Path
import shutil, subprocess,base64,os,hashlib,json
P=Path(__file__).resolve().parent
os.chdir(P)
source=P.parents[1]
V=Path('preview/viewer')
S=Path('preview/studio/rs04')
(V/'out').mkdir(exist_ok=True,parents=True)
(V/'qa094').mkdir(exist_ok=True)
(S.parent).mkdir(exist_ok=True,parents=True)
def copy(src,dst):
 if src.is_dir():shutil.copytree(src,dst,dirs_exist_ok=True)
 else:shutil.copy2(src,dst)
for part in ['linked04','src','package.json','package-lock.json','THREE-LICENSE.txt','sweep094.mjs','test094.py','route094.py','out/TestLocomotive.glb','out/PRR_GG1_4935_P253.glb']:
 copy(source/'viewer'/part,V/part)
copy(source/'studio/rs04',S)
copy(source/'studio/Studio.json',S.parent/'Studio.json')
glb=Path('Model/CNW1066_R24.glb')
# Reject an in-progress export or a stale QA record before assembling web assets.
record=json.loads(Path('QA/R24_verify.json').read_text())[glb.name]
assert hashlib.sha256(glb.read_bytes()).hexdigest()==record['sha256']
copy(glb,V/'out'/glb.name)
for f in [V/'src'/i for i in ('template.html','viewer.js','pack.cjs')]+[V/'linked04/build.py',V/'linked04/test_linked.py',V/'sweep094.mjs',S/'profiles.json',*S.glob('presets/*.json'),V/'test094.py',V/'route094.py']:
 s=f.read_text().replace('R12','R24')
 if f.name=='profiles.json':
  assert s.count('Paint • CNW 1953 atlas')==1
  s=s.replace('Paint • CNW 1953 atlas','Paint • CNW early service atlas')
 if f.name in ['test094.py','route094.py']:
  s=s.replace("Path('out/RailwayViewer_v0.9.4.html').resolve().as_uri()","'http://127.0.0.1:3000/'")
 f.write_text(s)
# Classify the steel tread supports and three unpainted sill fittings as chassis.
weather=V/'src/weathering.js'
marker='  if(/^(glass|windshield|'
original=weather.read_text()
assert original.count(marker)==1
weather.write_text(original.replace(marker,"  if(['treadseats','sillstuds','sillknees','sillpad'].includes(id) && mesh.parent?.name==='Chassis' && body.parent?.name==='CNW1066')return 'chassis';\n"+marker))
def run(at,*args):subprocess.run(args,cwd=at,check=True)
if not (V/'node_modules/esbuild').exists():run(V,'npm','ci','--cache',os.environ.get('npm_config_cache',str(P/'preview/npm-cache')),'--no-audit','--no-fund')
run(S,'node','pack.cjs')
run(V,'python','linked04/build.py')
for f in [V/'out/RailwayViewer_v0.9.6.html',S/'RailwayStudio_v0.4.0.html']:
 assert base64.b64encode(glb.read_bytes()) in f.read_bytes()
 copy(f,Path(f.stem+'_CNW1066_R24.html'))
