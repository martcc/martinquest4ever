"""Sanjeev carrying the lit torch from the nurse's office (he takes it whoever leads).

  assets/party/sanjeev_torch_anims.png    24 frames 96x100, the same layout as sanjeev_anims.png
                                          (0-7 walk, 8-11 front idle, 12-15 crouch down, 16-23 crouch-walk),
                                          RE-RENDERED with him holding the unlit rag torch - not pasted on
  assets/party/sanjeev_torch_anchors.json per frame, the top of the rag head (+2 px) in frame px: where
                                          party_member.gd draws assets/party/torch_flame.png
  No flame is painted into the sprite; the game draws it so it flickers on its own clock.

How the sheet was made (2026-12-24; everything, hi-res renders included, is kept in
Documents/MartinQuest4Ever_work/sanjeev_torch_anims/, see SOURCES.md there):
 1. Diffus Edit Image, Seedream 5.0 Pro: image 1 = Sanjeev's original Diffus-dressed sheets
    (Handoff 2_project_files/party/work/san_wA_A, san_wB_A, san_front_A, san_cr_B, san_cwA_A, san_cwB_A),
    image 2 = the nurse-office torch (or a walk frame showing how he grips it). "Keep image 1 exactly the
    same ... the only change: his free hand holds the unlit rag torch upright, no flame."
 2. cut.py: rembg isnet cut-out of the 4 figures per sheet.
 3. build.py: each figure fitted to the matching frame of sanjeev_anims.png (one scale per sheet, feet on
    row 97), pixelated with pix.py's recipe and a shared 48-colour palette; torch anchors from the hi-res cut.
 4. Handoff tools despeck / outliers / headblue (the back D is the rendered one, no painted letter),
    finalize.py, check_frames.py (every frame on magenta and green).

Run from game4/ to copy a rebuilt sheet in:  python tools/build_sanjeev_torch.py [work folder]
"""
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORK = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Documents" / "MartinQuest4Ever_work" / "sanjeev_torch_anims"

if __name__ == "__main__":
    for name in ("sanjeev_torch_anims.png", "sanjeev_torch_anchors.json"):
        shutil.copy2(WORK / "out" / name, ROOT / "assets" / "party" / name)
        print("copied", name)
