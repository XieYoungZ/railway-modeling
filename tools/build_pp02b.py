"""Build the RS-1 / M1-PC desktop benchmark in an isolated Godot project."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SIM = ROOT / 'simulator'
VERSION = '0.2.1-pp02b.1'
ENGINE = '4.7.2.stable'
# From the Godot 4.7.2 stable distribution, unmodified Windows release template.
TEMPLATE_SHA = 'd34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562'
NAME = 'Railway_PP02b'
INCLUDE = (
    'assets/CNW1066_R24*', 'assets/Label.otf*', 'assets/rail.svg*', 'assets/tracks.json',
    'assets/OFL.txt', 'assets/Godot-LICENSE.txt', 'scenes/starter.tscn',
    'scripts/audio/*.wav*', 'scripts/audio/SOURCES.txt', 'scripts/audio/train_audio.gd*',
    'scripts/core/starter*.gd*', 'scripts/core/layout_scale.gd*',
    'scripts/railway/pc_track.gd*', 'scripts/railway/starter_route.gd*',
    'scripts/ui/starter_hud.gd*', 'scripts/ui/power_pack.gd*',
    'scripts/vehicles/*.gd*', 'shaders/ash.gdshader*', 'shaders/ballast.gdshader*',
    'tests/pp02b.tscn', 'tests/pp02b.gd*', 'tests/pp02b_panel.gd*',
    'tests/pp02b_metrics.gd*', 'tests/pp02b_report.gd*', 'tests/photo_look.gd*',
    'tests/photo_camera.gd*', 'tests/photo_*.gdshader*',
)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def stage(project):
    subprocess.run([sys.executable, 'prepare.py'], check=True, cwd=SIM)
    for pattern in INCLUDE:
        matches = list(SIM.glob(pattern))
        if not matches:
            raise FileNotFoundError(pattern)
        for path in matches:
            dest = project / path.relative_to(SIM)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, dest)
    stock = json.loads((SIM / 'assets/stock.json').read_text())
    if stock[0]['id'] != 'cnw_1066' or stock[0]['revision'] != 'R24':
        raise ValueError('Expected RS-1 R24')
    (project / 'assets/stock.json').write_text(json.dumps(stock[:1], indent=2))
    config = (SIM / 'project.godot').read_text()
    for old, new in [('config/name="Railway Simulator"', 'config/name="Railway PP02b"'),
                     ('0.2.0-mvp', VERSION), ('scenes/starter.tscn', 'tests/pp02b.tscn'),
                     ('viewport_height=768', 'viewport_height=720'),
                     ('window_width_override=1200', 'window_width_override=1280'),
                     ('[display]', '[display]\nwindow/vsync/vsync_mode=0')]:
        if config.count(old) != 1:
            raise ValueError(f'Unexpected project settings for {old}')
        config = config.replace(old, new)
    (project / 'project.godot').write_text(config)
    (project / 'export_presets.cfg').write_text('''[preset.0]
name="PP02b Win64"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="assets/*.txt,scripts/audio/SOURCES.txt"
exclude_filter=""
export_path="Railway_PP02b.exe"
[preset.0.options]
binary_format/embed_pck=false
binary_format/architecture="x86_64"
application/modify_resources=false
debug/export_console_wrapper=0
''')


def check_engine(cwd, *args):
    result = subprocess.run(['godot', '--headless', *args], cwd=cwd, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=150)
    if result.returncode or 'ERROR:' in result.stdout or (
            '--verify' in args and 'PP02b package verified: true' not in result.stdout):
        raise RuntimeError(result.stdout)
    print('OK', *args)


def archive(path, folder):
    with zipfile.ZipFile(path, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as out:
        for src in sorted(folder.rglob('*')):
            if src.is_file() and '.godot' not in src.relative_to(folder).parts:
                out.write(src, src.relative_to(folder))
    with zipfile.ZipFile(path) as z:
        if z.testzip():
            raise ValueError(f'ZIP integrity error in {path}')


def build(template, output):
    if digest(template) != TEMPLATE_SHA:
        raise ValueError('Expected official Godot 4.7.2 Windows x86_64 release template')
    if not subprocess.check_output(['godot','--version'], text=True).startswith(ENGINE+'.official.'):
        raise ValueError('Use Godot 4.7.2 standard')
    output.mkdir(exist_ok=True, parents=True)
    win = output / f'{NAME}_Win64.zip'
    src = output / f'{NAME}_Godot.zip'
    with tempfile.TemporaryDirectory() as tmp:
        project = Path(tmp) / 'project'
        package = Path(tmp) / 'windows'
        package.mkdir()
        stage(project)
        check_engine(project, '--import')
        check_engine(project, '--', '--verify')
        archive(src, project)
        pack = package / (NAME + '.pck')
        check_engine(project, '--export-pack', 'PP02b Win64', str(pack))
        check_engine(package, '--main-pack', str(pack), '--', '--verify')
        shutil.copyfile(template, package / (NAME + '.exe'))
        for relative in ('assets/Godot-LICENSE.txt','assets/OFL.txt','scripts/audio/SOURCES.txt'):
            shutil.copyfile(project / relative, package / Path(relative).name)
        guide = (ROOT / 'docs/PP02b.txt').read_text(encoding='utf-8')
        (package / 'README.txt').write_text(guide,encoding='utf-8-sig')
        archive(win, package)
        print('Windows template', TEMPLATE_SHA, 'PCK', digest(pack))
    (output / 'SHA256SUMS.txt').write_text(''.join(
        digest(p)+'  '+p.name+'\n' for p in [win, src]))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('template', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    build(args.template.resolve(), args.output.resolve())
