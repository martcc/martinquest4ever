# Dr. Godwin (shopkeeper), 2026-12-24

- `martin_reference.png`: Martín's design for him (his "godwin sales" picture).
- `godwin_idle_take1.jpg`, `godwin_idle_take2.jpg`: the two Diffus renders (Seedream 5.0 Pro, Edit Image,
  16:9, the reference as image 1; prompt in DIFFUS_PROMPTS style: "A 4-frame idle animation sheet of the
  exact same man from image 1 ... gentle breathing loop ..."). Take 1 is used.
- `cut_full.png`, `fig0-3.png`: take 1 cut out with rembg isnet-general-use, one figure per file (`cut.py`).
- `pix.py`: pixelates the four figures to 74 px tall in 96x100 frames, feet on row 97, shared palette.
- The Diffus frames jittered (face and arms moved between them), so the shipped breathing
  (`../../godwin_stand.png`) is frame 0 with the chest lifted 1 px and then the shoulders and head 1 px more:
  frames 0, 1, 2, 1. See `breathe.py`.
