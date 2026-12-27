#!/bin/bash
# finish.sh native.png out.png FW : despeck, outliers, grey-rim fringe pass
T=/c/Users/marti/Documents/MartinQuest4Ever_Handoff/tools; PY=/c/Users/marti/Documents/MartinQuest4Ever_work/artenv/Scripts/python.exe
W=/c/Users/marti/Documents/MartinQuest4Ever_work/dance/out
$PY $T/despeck.py $1 $W/_d.png $3 >/dev/null && $PY $T/outliers.py $W/_d.png $W/_o.png $3 >/dev/null && FMAXL=205 FRNG=40 $PY $T/fringe.py $W/_o.png $2
