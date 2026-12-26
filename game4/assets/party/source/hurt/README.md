# Party hit reactions (Joseph, Ben, Sanjeev)

Diffus, Seedream 5.0 Pro, Edit Image, 16:9, 1.5K. Image 1 was each member's reference: `<who>_ref.png`
(their face from the tied render next to their side-on sprite); Joseph used `../joseph_moves/joseph_ref.png`.

- `<who>_hurt_sheet.png`: the 2048x1152 render, untouched: standing, head snapped back, staggering with a
  hand on the stomach, catching himself.
- `*_cut.png`: rembg (isnet-general-use) cut-outs at full size, before pixelation.
- `tools/build_party_poses.py` turns them into `assets/party/<who>_hurt.png`; battle.gd plays frames 1-3
  when they take damage.
