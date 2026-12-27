# Handoff sprite builders (copied from Martín's PC, 2026-12-27)

These are the scripts and notes that turned the original renders, video cut-outs and Diffus sheets into the
game strips. They were copied as they are, for the final polish re-cut. Paths inside the scripts still point at
the PC folders and at `/tmp/tools`, where they ran.

| Folder | From (on the PC) | What it is |
|---|---|---|
| `handoff_tools/` | `Documents/MartinQuest4Ever_Handoff/tools/` (same files as `2_project_files/party/tools/` plus a few later ones) | The general chain. `cut.py`/`cut1.py`/`cutmulti.py`/`split.py` do the rembg cut-outs. `strip.py`, `sheet.py`, `grid.py`, `row4.py` and `rowview.py` build contact sheets and Diffus input sheets. `pix.py` pixelates a strip and `portrait.py` a portrait. `finish.sh` runs clean_cut, then pix, despeck, outliers and headblue. The rest are clean-ups and per-character fixes. `brev/` holds the Brev GPU job scripts. |
| `ART_PIPELINE.md` | `Handoff/docs/ART_PIPELINE.md` | How the art is made: settings, pix.py parameters, sprite specs. |
| `dance/` | `MartinQuest4Ever_work/dance/scripts/` + `SOURCES.md` | Victory dances. `dpix.py` is pix.py with a fixed anchor (AX/AY). The exact frames and parameters for each strip are in `SOURCES.md`. |
| `sanjeev_torch/` | `MartinQuest4Ever_work/sanjeev_torch_anims/` | Sanjeev torch strips. `plan.json` maps each game frame to a (Diffus sheet, figure). `build.py` fits each figure to the matching frame of `sanjeev_anims.png`. |
| `goblin/` | `MartinQuest4Ever_work/goblin/tools/` + `SOURCES.md` | Goblin cut, finalize and checks. |

I found no saved frame lists for the base Ben, Joseph and Sanjeev strips (`*_anims.png`, attack, bow and the
rest). They were built in the cloud containers by calling `pix.py` / `finish.sh` with frame lists on the command
line. The frames in `cutouts.tar` are renumbered `f_1..f_N` per folder, so the names don't give the video
frame number.
