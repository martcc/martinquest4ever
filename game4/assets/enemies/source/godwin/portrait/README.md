Dr. Godwin's close-up for the shop screen (Martin, 2026-12-24: "generate a whole new close-up of his profile
with the whiteboard background, a more detailed then pixelated version of this avatar").

- godwin_portrait_diffus.jpg: the Diffus render (Seedream 5.0 Pro, Edit Image, his design as image 1, 4:3),
  screenshotted full window (the image sits at x 302..1266).
- raw_crop.png: just the render. mask_isnet.png: rembg isnet-general-use mask of him (used only to move
  him, not to cut him out: the portrait keeps its whiteboard).
- pixelate.py: crop (92, 40, 878, 560) -> 180 x 119, unsharp, 96 colours, then the breathing: the body
  rows above y 100 lift 1 px (frame 1), then above y 62 one more (frame 2). Frames 0,1,2,1 side by side ->
  assets/gssm/godwin_portrait.png, shown at 2x in the shop (scripts/ui/shop_menu.gd).
