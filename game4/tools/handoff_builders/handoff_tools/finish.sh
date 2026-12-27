#!/bin/bash
# finish.sh outprefix NH frame.png... : clean cutouts -> pixel art -> despeck/outliers -> <outprefix>_native.png
set -e
out=$1; nh=$2; shift 2
tmp=$(mktemp -d); i=0; list=()
for f in "$@"; do PALE_OUTSIDE=${PALE_OUTSIDE:-} python3 /tmp/tools/clean_cut.py "$f" $tmp/c_$i.png; list+=($tmp/c_$i.png); i=$((i+1)); done
ERODE=${ERODE:-5} FW=${FW:-96} FH=${FH:-100} MINC=8 ATH=128 python3 /tmp/tools/pix.py $tmp/p $nh "${list[@]}" >/dev/null
FRONT=${FRONT:-0} FRONT=${FRONT:-0} python3 /tmp/tools/despeck.py $tmp/p_native.png $tmp/d.png ${FW:-96} >/dev/null
python3 /tmp/tools/outliers.py $tmp/d.png ${out}_native.png ${FW:-96}
if [ "${HEADBLUE:-1}" = 1 ]; then python3 /tmp/tools/headblue.py ${out}_native.png ${out}_native.png ${FW:-96}; fi
