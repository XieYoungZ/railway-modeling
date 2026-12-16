"""Build v0.9.7 from the R24 integration in an isolated staging tree."""
import json
from pathlib import Path
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
STAGE = HERE / '.build'
PROJECT = Path('work/CNW1066_R24')
CAR = STAGE / PROJECT
OUTPUT = ROOT / 'viewer/out/RailwayViewer_v0.9.7.html'


def copy(name):
    source = ROOT / name
    target = STAGE / name
    target.parent.mkdir(parents=True, exist_ok=True)
    if source.is_dir():
        shutil.copytree(source, target, dirs_exist_ok=True, ignore=shutil.ignore_patterns('__pycache__', 'node_modules'))
    else:
        shutil.copy2(source, target)


def edit(file, before, after):
    text = file.read_text(encoding='utf-8')
    if text.count(before) != 1:
        raise ValueError(f'Review {file.name} integration point {before!r}')
    file.write_text(text.replace(before, after), encoding='utf-8')


def prepare():
    # Keep the v0.9.4, linked04 and R24 builders byte-for-byte reproducible.
    for item in ['src', 'linked04', 'package.json', 'package-lock.json', 'THREE-LICENSE.txt',
                 'test094.py', 'route094.py', 'sweep094.mjs', 'out/TestLocomotive.glb',
                 'out/PRR_GG1_4935_P253.glb']:
        copy(Path('viewer') / item)
    for item in ['studio/Studio.json', 'studio/rs04']:
        copy(Path(item))
    for item in ['integrate.py', 'Model/CNW1066_R24.glb', 'QA/R24_verify.json']:
        copy(PROJECT / item)
    for file in [STAGE / 'viewer/linked04/build.py', CAR / 'integrate.py']:
        edit(file, 'RailwayViewer_v0.9.6.html', OUTPUT.name)
    edit(STAGE / 'viewer/linked04/build.py', "'0.9.6'", "'0.9.7'")

    src = STAGE / 'viewer/src'
    shutil.copy2(HERE / 'speed.js', src)
    limits = json.loads((HERE / 'limits.json').read_text())
    for name in ['rs', 'gg1', 'vehicle']:
        file = src / (name + '.json')
        config = json.loads(file.read_text())
        config['maxSpeedKmh'] = limits[config['id']]
        file.write_text(json.dumps(config, ensure_ascii=False))

    settings = src / 'settings.js'
    edit(settings, '// Persist', "import {fleet, boundedSpeed} from './speed.js';\n// Persist")
    edit(settings, ",['previousSpeed',1,160]", "")
    edit(settings, '  o[i].direction=', '''  if (Number.isFinite(c.previousSpeed))
    o[i].previousSpeed = boundedSpeed(c.previousSpeed, fleet[i]) || 12;
  o[i].direction=''')

    app = src / 'viewer.js'
    edit(app, "import {settings}", "import {boundedSpeed, speedScale} from './speed.js';\nimport {settings}")
    edit(app, ' previousSpeed=last||12;', """ previousSpeed=boundedSpeed(last,C)||12;
 if(kind)speedScale($('speed'),$('speedTicks'),kind);""")
    edit(app, '  const pose=displayedPose();', """  state.speed=isStatic?0:boundedSpeed(state.speed,C);
  const pose=displayedPose();""")
    edit(app, "if(id==='speed'&&v)previousSpeed=v;", "if(id==='speed'&&v)previousSpeed=boundedSpeed(v,C)||12;")
    edit(app, " if(kind)facts.push(", " if(kind)facts.push(['最高速度',kind.maxSpeedKmh+' km/h'],")
    page = src / 'template.html'
    edit(page, 'max="160" value="0"><div class="legend"><span>0</span><span>40</span><span>80</span><span>120</span><span>160</span></div>',
         'step="0.1" value="0"><div id="speedTicks" class="legend" aria-hidden="true"></div>')
    edit(page, '</style>', '''#speedTicks{position:relative;font-variant-numeric:tabular-nums}
#speedTicks span:not(:first-child):not(:last-child){position:absolute;transform:translateX(-50%)}
#speedTicks span:last-child{color:var(--orange)}
.speedline>div:first-child{white-space:nowrap}
.speedline .seg button{padding-inline:7px}
.speedline #digits{font-size:32px}
</style>''')


if __name__ == '__main__':
    prepare()
    subprocess.run([sys.executable, 'integrate.py'], cwd=CAR, check=True)
    offline = CAR / 'preview/viewer/out' / OUTPUT.name
    assert 'Railway Viewer · v0.9.7' in offline.read_text(encoding='utf-8')
    shutil.copy2(offline, OUTPUT)
