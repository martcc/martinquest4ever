# GUARD brace and victory cheer (Joseph, Ben, Sanjeev)

Diffus, Seedream 5.0 Pro, Edit Image, 16:9, 1.5K, one take each. Image 1 was the member's reference
(`../joseph_moves/joseph_ref.png`, `../hurt/ben_ref.png`, `../hurt/sanjeev_ref.png`).

- `<who>_guard_win_sheet.png`: the 2048x1152 render, untouched: ready, GUARD brace, fist-pump cheer,
  victory pose.
- `*_cut.png`: rembg (isnet-general-use) cut-outs at full size, before pixelation.
- `tools/build_party_poses.py` makes `assets/party/<who>_guard.png` ("guard" plays 0-1 and holds the brace
  until their next turn; "cheer" plays 2 then holds 3 when the fight is won). Two stray bits the cut gave
  the wrong frame are cleared there (ERASE).
