# Spirit spell icons

Icons for the three spells Sanjeev's guardian spirits grant. Same method as `../gravity_well/`.

| spell | spirit | file |
|---|---|---|
| RISE FROM BONES | Boneyard (green) | `diffus_rise_from_bones_icon.png` |
| BEAMER BLOOD PACT | Beamer (red) | `diffus_blood_pact_icon.png` |
| SPRING BREAK | Magna Carta (white/gold) | `diffus_spring_break_icon.png` |

Diffus, Seedream 5.0 Pro, Text to Image, 1:1 (1536 x 1536, kept at 768 px). Each prompt ended with
"plain pure white background, centered, game spell icon, photorealistic studio product photo".

- RISE FROM BONES: a cracked human skull with glowing green eyes rising out of a pile of bones, green ghost mist and leaves swirling up around it.
- BLOOD PACT: a human hand shaking a clawed black devil hand, a red blood-light vortex around them, devil horns and a pointed tail.
- SPRING BREAK: a golden Roman legion standard with an eagle and banner rising from a cloud of steam, a row of golden spear tips behind, cool black sunglasses hung on the pole, a golden sunburst halo.

`python cut_icons.py` writes `cut/<name>_cut.png` (full-res cut, for the final polish pass) and
`assets/icons/<name>_{16,24,32,64}.png`.
