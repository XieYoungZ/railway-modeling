#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export REV="${1:?specify 15, 16, 17, 18, 19, 20, 21, 22, 23 or 24}"
base=QA/R$REV
asset=Model/CNW1066_R$REV.glb
tools=../../.agents/skills/railway-modeling/scripts
for op in build verify; do
 blender -b --factory-startup --disable-autoexec -t 4 --python-exit-code 1 -P Model/$op.py > ${base}_$op.log 2>&1 || { tail -25 ${base}_$op.log; exit 1; }
done
python "$tools/check_glb.py" "$asset" > ${base}_nodes.log
python "$tools/audit_mesh.py" "$asset" --depth 2 --geometry --strict-normals --closed > ${base}_audit.log
head -c 450 ${base}_audit.log
