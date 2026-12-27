# grab.sh NAME id0 id1 id2 id3 : copy the four 1:1 tile screenshots (tool-results blob ids, in tile order
# (0,0) (624,0) (0,346) (624,346)) into raw/tiles/NAME_t0..3.jpg and stitch raw/NAME.png
set -e
W=C:/Users/marti/Documents/MartinQuest4Ever_work/sanjeev_torch_anims
T="C:/Users/marti/.claude/projects/C--Users-marti-Documents-MartinQuest4Ever/c62dc339-4236-469a-8d11-b7277d1a3c51/tool-results"
PY="$LOCALAPPDATA/Programs/Python/Python312/python.exe"
n=$1; shift; i=0
for id in "$@"; do cp "$(ls "$T"/mcp-claude-in-chrome-blob-*-$id.jpg)" "$W/raw/tiles/${n}_t$i.jpg"; i=$((i+1)); done
cd "$W"; "$PY" -I stitch.py "raw/tiles/$n" "raw/$n.png"
