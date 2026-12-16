"""Build the combined edition from the frozen 0.9.4 sources and offline RS04."""
import base64
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
VIEWER = HERE.parent
STUDIO = VIEWER.parent / 'studio/rs04/RailwayStudio_v0.4.0.html'
OUTPUT = VIEWER / 'out/RailwayViewer_v0.9.6.html'
MODELS = ('TestLocomotive.glb', 'CNW1066_R12.glb', 'PRR_GG1_4935_P253.glb')


def insert_once(path, marker, replacement):
    source = path.read_text(encoding='utf-8')
    if source.count(marker) != 1:
        raise ValueError(f'Review integration point in {path.name}: {marker}')
    path.write_text(source.replace(marker, replacement), encoding='utf-8')


def build(work):
    # The unmodified packer writes to out/ in the temporary copy only.
    src = work / 'src'
    shutil.copytree(VIEWER / 'src', src)
    shutil.copytree(VIEWER / 'node_modules', work / 'node_modules')
    shutil.copy2(VIEWER / 'THREE-LICENSE.txt', work)
    (work / 'out').mkdir()
    for name in MODELS:
        shutil.copy2(VIEWER / 'out' / name, work / 'out')
    shutil.copy2(HERE / 'studio.js', src)
    page = src / 'template.html'
    html = page.read_text(encoding='utf-8').replace('0.9.4', '0.9.6')
    page.write_text(html, encoding='utf-8')
    insert_once(page, '<button id="import"', (HERE / 'entry.html').read_text(encoding='utf-8') + '<button id="import"')
    insert_once(page, '</head>', '<style>' + (HERE / 'viewer.css').read_text(encoding='utf-8') + '</style></head>')
    insert_once(page, '<script>/*APP*/', '<dialog id="photoStudio" aria-label="Railway Studio"></dialog>\n<script>/*APP*/')
    # The modal owns focus. Ignore parent shortcuts and audio unlocks during loading.
    insert_once(src / 'audio.js', ' function resumeOnAction(e){', """ function resumeOnAction(e){
   if(document.getElementById('photoStudio').open)return;""")
    insert_once(src / 'viewer.js', 'let started=false;', 'let started=false, studioInput;')
    insert_once(src / 'viewer.js', "  $('tris').textContent=", """  studioInput=builtin?{id:kind.id}:{id:'local',bytes:buffer};
  setVehicle(studioInput);
  $('tris').textContent=""")
    insert_once(src / 'viewer.js', ' const ticket=++serial;', """ $('openStudio').disabled=true;
 const ticket=++serial;""")
    insert_once(src / 'viewer.js', "if(ticket===serial)$('notice').hidden=true",
                "if(ticket===serial){$('notice').hidden=true;$('openStudio').disabled=!studioInput}")
    # Keep the original simulation state, including imported meshes, alive in memory.
    insert_once(src / 'viewer.js', 'function draw(now){', '''import {connectStudio} from './studio.js';
const {inStudio,setVehicle} = connectStudio(() => audio, () => {
  prev = fpsStart = frames = 0;
  dirty = true;
});
function draw(now){
  if(inStudio()){requestAnimationFrame(draw);return}''')
    insert_once(src / 'audio.js', '   stopAll,sync,', '''   stopAll,sync,
   studioMode(active){
     if(!bus)return;
     if(active){
       stopAll();dropDrive();dropRail();
       bus.ctx.suspend().catch(fail);
     }else if(prefs().enabled)unlock();
   },''')
    subprocess.run(['node', 'src/pack.cjs'], cwd=work, check=True)
    packed = work / 'out/RailwayViewer_v0.9.4.html'
    # Inert JSON keeps the second WebGL renderer dormant until first use.
    photo = STUDIO.read_text(encoding='utf-8')
    payload = json.dumps(photo, ensure_ascii=False).replace('<', r'\u003c')
    assert json.loads(payload) == photo
    insert_once(packed, '</body>', '<script id="studioPage" type="application/json">' + payload + '</script></body>')
    data = packed.read_bytes()
    for name in MODELS:
        assert base64.b64encode((VIEWER / 'out' / name).read_bytes()) in data, name
    OUTPUT.write_bytes(data)
    print(OUTPUT.name, len(data), 'bytes, three Viewer GLBs and Studio v0.4.0 embedded')


if __name__ == '__main__':
    with tempfile.TemporaryDirectory(prefix='railway-linked-') as folder:
        build(Path(folder))
