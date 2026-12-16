#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
run(){ blender -b "$1" -t 6 --python-exit-code 1 -P "G14/$2.py"; }
run "${1:?Provide absolute path to frozen P252 blend}" horn
run G14/PRR_GG1_4935_P253.blend export
run G14/PRR_GG1_4935_P253.blend sweep
