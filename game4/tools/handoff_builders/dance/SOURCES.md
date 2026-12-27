# Victory dance sources (keep: for the final hi-res re-cut pass)

Original unpixelated frames, straight from the Seedance videos (frame grabs at full sheet resolution).
Re-cut later with a stronger background-removal model, then re-run dpix.py with the same params.

| Strip (game) | Raw frames | Frames used | dpix params |
|---|---|---|---|
| assets/party/sanjeev_dance.png (96x100, 42 fr) | san/raw/f_016..f_057 | all; holes refilled with scripts/fixholes.py | SC=0.0756 AX=307 AY=1135 ERODE=5 FW=96 FH=100 NH=84 |
| assets/party/joseph_dance.png (96x120, 42 fr) | jos/raw/f_012..f_053 | all; then scripts/straight_staff.py | SC=0.0791 AX=310 AY=1100 ERODE=5 FW=96 FH=120 NH=74 |
| assets/party/ben_dance.png (96x100, 55 fr) | ben/raw/f_006..f_060 (f_061 blank) | props re-added with scripts/addkey.py; shoes patched 16,17,19,20; shifted down 1 px | SC=0.278 AX=100 AY=373 ERODE=0 FW=96 FH=100 NH=76 SAT=1.15 |

Start stills / references: ref_*.jpg, ben_side_start.jpg. Cleanup: scripts/finish.sh.
