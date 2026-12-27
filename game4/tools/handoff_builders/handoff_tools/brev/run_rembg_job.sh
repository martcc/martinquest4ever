#!/bin/bash
# Run inside WSL: bash run_rembg_job.sh <local_in_dir> <local_out_dir> [MODEL] [UP] [TYPE]
# Creates a GPU instance, cuts every f_*.png with rembg (cutall.py logic), copies results back,
# and ALWAYS deletes the instance at the end (even on error). Logs timings to stdout.
set -u
IN="$1"; OUT="$2"; MODEL="${3:-birefnet-general}"; UP="${4:-1}"; TYPE="${5:-hyperstack_A4000}"
NAME="mq-job-$(date +%s)"
HERE="$(cd "$(dirname "$0")" && pwd)"
CUT="/mnt/c/Users/marti/Documents/MartinQuest4Ever_work/dance/scripts/cutall.py"
cleanup() { echo "[$(date +%T)] deleting $NAME"; brev delete "$NAME" || brev delete "$NAME"; brev ls; }
trap cleanup EXIT
echo "[$(date +%T)] create $NAME ($TYPE)"
brev create "$NAME" --type "$TYPE" || exit 1
echo "[$(date +%T)] ready"
brev exec "$NAME" @"$HERE/setup_rembg.sh" || exit 1
echo "[$(date +%T)] setup done"
RH=$(brev exec "$NAME" 'echo $HOME' 2>/dev/null | grep "^/" | tail -1); J="${RH:-/home/ubuntu}/job"; echo "remote job dir $J"
brev exec "$NAME" "mkdir -p $J/in $J/out"
brev copy "$IN/" "$NAME:$J/in/" || exit 1
brev copy "$CUT" "$NAME:$J/cutall.py" || exit 1
echo "[$(date +%T)] upload done, cutting"
brev exec "$NAME" 'cd ~/job && D=$(dirname $(find in -name "f_*.png" | head -1)) && echo "input $D: $(ls $D | wc -l) files" && time MODEL='"$MODEL"' UP='"$UP"' THREADS=8 python3 cutall.py $D out 2>&1 | tail -5' || exit 1
echo "[$(date +%T)] cut done, downloading"
mkdir -p "$OUT"
brev copy "$NAME:$J/out/" "$OUT/" || exit 1
echo "[$(date +%T)] downloaded $(ls "$OUT" | wc -l) files"
