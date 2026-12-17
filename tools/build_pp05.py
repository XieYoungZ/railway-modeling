"""Build and verify Railway_BB02_Win64.zip with the unmodified Godot player."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SIM = ROOT / 'simulator'
NAME = 'Railway_BB02'
ZIP = NAME + '_Win64.zip'
# templates/windows_release_x86_64.exe from the verified 4.7.2 TPZ (Godot 4.7.2 standard export templates).
TEMPLATE_SHA = 'd34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562'
NOTICES = ('assets/Godot-LICENSE.txt', 'assets/OFL.txt', 'assets/Barlow-OFL.txt', 'scripts/audio/SOURCES.txt')

# Run outside res:// so the verifier itself never ships in the game.
PROBE = '''extends SceneTree
func _initialize() -> void:
    var ok: bool = ProjectSettings.get_setting("application/config/version") == "0.4.4-bb02.1"
    ok = ok and ProjectSettings.get_setting("application/config/name") == "Railway Simulator"
    ok = ok and ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/railway.tscn"
    ok = ok and not DirAccess.dir_exists_absolute("res://tests")
    for path in ["scenes/railway.tscn","scripts/core/board_library.gd","scripts/ui/home.gd",
            "assets/home/rs1.jpg","scripts/ui/home_collection.gd","scenes/workshop.tscn", "scenes/main.tscn", "assets/stock.json",
            "assets/maple_loop.json", "assets/tracks.json", "assets/Label.otf", "assets/BarlowCondensed-SemiBold.ttf",
            "scripts/ui/ground_style.gd", "shaders/ash.gdshader", "scripts/construction/baseboards.gd", "scripts/ui/board_editor.gd",
            "scripts/core/display_preferences.gd", "scripts/ui/display_settings.gd",
            "scripts/ui/dcc_handset.gd", "scripts/ui/dcc_dock.gd", "scripts/audio/train_audio.gd",
            "scripts/audio/brake.wav", "scripts/construction/vehicle_placement.gd",
            "scripts/construction/scenery_catalog.gd","scripts/construction/build_tool.gd",
            "scripts/railway/scenery.gd","scripts/ui/scenery_art.gd",
            "scripts/construction/train_snap.gd", "scripts/ui/rs1_badge.gd"]:
        if not ResourceLoader.exists("res://" + path):
            push_error("Missing BB02 resource: " + path)
            ok = false
    print("BB02 pack verified: ", ok)
    quit(0 if ok else 1)
'''


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def godot(cwd, *args, expect='', env=None):
    result = subprocess.run(['godot', '--headless', *args], cwd=cwd, text=True, env=env,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
    if result.returncode or 'ERROR:' in result.stdout or expect not in result.stdout:
        raise RuntimeError(result.stdout)
    print('OK', *args)


def archive(path, files):
    # Fixed ZIP headers keep the wrapper independent of local timestamps.
    with zipfile.ZipFile(path, 'w') as z:
        for source in files:
            entry = zipfile.ZipInfo(source.name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            entry.compress_type = zipfile.ZIP_DEFLATED
            with source.open('rb') as src, z.open(entry, 'w') as dst:
                shutil.copyfileobj(src, dst)
    with zipfile.ZipFile(path) as z:
        if z.namelist() != [p.name for p in files]:
            raise ValueError('Unexpected ZIP contents')
        for source in files:
            with z.open(source.name) as member:
                if hashlib.file_digest(member, 'sha256').hexdigest() != digest(source):
                    raise ValueError(f'ZIP verification failed for {source.name}')


def build(template, output):
    if digest(template) != TEMPLATE_SHA:
        raise ValueError('Expected the official Godot 4.7.2 Windows x86_64 release template')
    if not subprocess.check_output(['godot', '--version'], text=True).startswith('4.7.2.stable.official.'):
        raise ValueError('Use Godot 4.7.2 standard')
    guide = ROOT / 'docs/play/controls.txt'
    if not guide.read_text(encoding='utf-8-sig').strip():
        raise ValueError('Missing BB02 instructions')
    subprocess.run([sys.executable, 'prepare.py'], cwd=SIM, check=True)
    godot(SIM, '--import')
    output.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(dir=output) as tmp:
        folder = Path(tmp)
        player = folder / (NAME + '.exe')
        pack = folder / (NAME + '.pck')
        probe = folder / 'verify.gd'
        probe.write_text(PROBE, encoding='utf-8')
        godot(SIM, '--export-pack', 'Windows x64', str(pack))
        godot(folder, '--main-pack', str(pack), '--script', str(probe), expect='BB02 pack verified: true')
        godot(folder, '--main-pack', str(pack), '--script', str(SIM / 'tests/inspect.gd'), expect='PASS GD01-03')
        # A fresh launch may autosave. Isolate it from the builder's real user data.
        env = dict(os.environ, XDG_DATA_HOME=str(folder / 'local'), APPDATA=str(folder / 'local'))
        godot(folder, '--main-pack', str(pack), '--quit-after', '5',env=env)
        shutil.copyfile(template, player)
        if digest(player) != TEMPLATE_SHA:
            raise ValueError('Windows player differs from the official template')
        archive(folder / ZIP, [player, pack, guide, *(SIM / p for p in NOTICES)])
        checksums = folder / 'SHA256SUMS.txt'
        checksums.write_text(f'{digest(folder / ZIP)}  {ZIP}\n', encoding='ascii')
        print('Windows template', TEMPLATE_SHA, 'PCK', digest(pack))
        print(checksums.read_text().strip())
        (folder / ZIP).replace(output / ZIP)
        checksums.replace(output / checksums.name)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('template', type=Path, help='Official windows_release_x86_64.exe')
    parser.add_argument('output', type=Path, help='Directory for the ZIP and SHA256SUMS.txt')
    args = parser.parse_args()
    build(args.template.resolve(), args.output.resolve())
