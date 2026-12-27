# How the art is made

This is the method behind every character sprite, portrait and painted still in the game. Follow it for anything new so it matches what is already there.

## The style in one paragraph

Everything starts **realistic**. Each character and scene is first a photorealistic image, made in Diffus to match Martín's reference pictures as closely as possible (same face, hair, build, clothes). That image is then **cut out**, **pixelated** to the game's chunky pixel size with a limited palette, and **checked frame by frame** so no background pixel is left. Animations are the same thing done per frame. Real video of a person doing the move is the best source for motion; Diffus makes or dresses the look.

So the chain is always:

```
reference pictures / video  ->  Diffus (realistic render that matches the references)
                            ->  cut out (rembg, hard alpha)
                            ->  pixelate to game size (pix.py / portrait.py)
                            ->  clean edges and specks (peel_pale, despeck, outliers, dropspecks)
                            ->  frame-by-frame check on magenta and green (check_frames.py)
                            ->  strip into game4/assets + register in code
```

The scripts named here are in `tools/` next to this file. They read and write PNGs and run anywhere with Python 3.10+ and `pip install pillow numpy scipy rembg onnxruntime` (`mediapipe` only for `pose.py`). `ffmpeg` pulls frames from video.

## Project rules for art (from the project instructions)

- Check every final animation frame by frame.
- Remove the background from every pixel of every frame before showing or shipping it.
- Post previews often while working.
- After every change, push to GitHub and copy the game build to `Documents\MartinQuest4Ever` on Martín's PC.

## 1. Diffus (www.diffus.me)

Diffus is a web app with no API. It is driven in **Martín's Chrome, which is already signed in**, using the Claude in Chrome browser tools (`tabs_context_mcp`, `computer`, `browser_batch`, `javascript_tool`, `upload_image`). The cloud container's own network can't sign in there, so always go through his browser. Credits are on his account; top-ups are his.

### Settings that work

| Use | Mode | Model | Aspect | Cost |
|---|---|---|---|---|
| Portraits, single poses, fixes to one image | Create Image > **Edit Image** | **Seedream 5.0 Pro** | 1:1 | 84 credits per run, 2 images per run |
| Sprite sheets (walk, punch, idle, serve...) | Edit Image | Seedream 5.0 Pro | 16:9 | 84 credits per run |
| Real motion (a fall, a collapse) when no video exists | Image to Video | **Seedance 2.5**, start frame = a side-view still of the character | 5 s clip | about 875 credits (940 list), about 5 minutes |
| A made-up face or object from text only | Create Image | Flux.2 Klein | as needed | cheaper |

Notes from use:
- **One reference image, attached as "image 1".** Prompts say "the exact same man/woman from image 1" and then list face, hair, build and every clothing item by name. Listing them is what keeps the likeness and outfit.
- **Plain white or plain grey background, "no text, no shadows"**, so the cut-out is clean. Portraits: "plain medium grey studio background", chest-up, "some empty space above the head, the bottom edge cuts across the chest".
- **Sheets: about 4 frames per row work best.** Ask for "N frames in R rows, full body, strict side view facing right, same size and scale in every frame, feet on the same ground line, evenly spaced, nothing overlapping". Describe each frame's pose in order (see the walk prompts). Whole 8-frame walk sheets tend to shorten steps, so for walks the best result is real video legs plus a Diffus costume (section 3).
- Pose-skeleton / ControlNet / IP-Adapter routes ignored lying-down poses. Use image-to-video for falls.
- "Service unavailable" on a model just means pick another one.

### Clicking through it (what the browser steps are)

1. `tabs_context_mcp` and find the tab "Create Image | Diffus" at `https://www.diffus.me/app` (open it if missing).
2. **Getting a reference picture into Diffus.** The browser can't read container files, so the picture is shown on a page first: build a one-image HTML page (`<img>` filling the window, white background), publish it as a private artifact, open it in a second tab, take a screenshot of it, then `upload_image` with that screenshot's `imageId` into Diffus's image input (the `find` tool locates the hidden file input). Remove the previous reference first (the small x on the attached image).
3. Switch to **Edit Image**, open the model menu and pick **Seedream 5.0 Pro**, open the aspect menu and pick 1:1 or 16:9.
4. Click the prompt box, select all, type the prompt. Zoom on the form to check it before spending credits.
5. Click Generate. Wait about 40 to 60 seconds.
6. **Getting the result out.** Run `tools/diffus_viewer.js` in the tab with `javascript_tool`: it scrolls to the newest results, collects them and shows them full window. Take a screenshot with `save_to_disk: true` and crop the image area (for a 1:1 render in a 1568x772 screenshot the square is x 399-1170). The container network also allows `www.diffus.me` if a full-size download URL is available. Hide the viewer (`document.getElementById('__ov').style.display='none'`) before clicking anything else on the page.
7. Show both takes to Martín when the choice matters.

All prompts that were used are in `DIFFUS_PROMPTS.md`. Typical patterns:

- **Same person, new setup:** "Keep the exact same young woman from image 1 with an identical face: same face shape, same eyes, same nose, same freckles... Only change the photo setup: a cinematic studio portrait, chest-up..."
- **Change one thing:** "Keep everything in image 1 exactly the same (...) but REMOVE THE GLASSES completely..."
- **Animation sheet:** "Walk cycle sprite sheet of the exact same ... from image 1: ... 8 frames in 2 rows of 4, full body, strict side view facing right ... frame 1 right foot forward ... frame 3 passing pose ..."

## 2. Video frames (motion from real footage)

The party's walk, crouch and crouch-walk come from videos Martín filmed (in `1_sent_by_martin`). Side-on for walks, facing the camera for idles.

```
ffmpeg -ss <start> -i clip.mp4 -t <secs> -vf fps=12 work/f_%03d.png      # frames
python3 tools/cut.py work cut                                             # rembg cut-out of the largest person, every f_*.png
python3 tools/strip.py cut 0 40 2 pick.png                                # contact strip on magenta to pick the cycle frames
python3 tools/pose.py cut pose.json                                       # optional: body landmarks per frame (mediapipe)
python3 tools/sheet.py sheet.jpg 1920 1080 cut/f_004.png cut/f_008.png ...# frames side by side, feet aligned, on white: feed this to Diffus
python3 tools/grid.py  sheet.jpg 4 2 1920 1080 ...                        # same, as a grid of rows
```

## 3. Dressing real motion in a Diffus costume

1. Make a costume reference: one Seedream render of the character in full costume from a real frame.
2. Build a frame sheet from the video (4 frames per row), attach it, and prompt "dress every figure in the costume of image 2, keep each pose and leg position exactly".
3. Split the result back into frames: `python3 tools/split.py diffus_sheet.jpg 4 frames/` (or `tools/cutmulti.py sheet.png out_ N ROWS`).
4. If Diffus shortened the stride, keep the real legs: `merge_legs.py` / `merge_legs2.py` / `hybrid.py` put the Diffus upper body on the video's legs (recoloured to the costume).
5. Pixelate and clean (section 4).

`costume_ben.py` is the no-Diffus fallback: recolours real frames and paints the costume in at native size.

## 4. Cut out, pixelate, clean

**Cut-out.** `cut1.py in.png out.png` (rembg `birefnet-general`, keeps the main piece plus nearby parts). Multi-figure sheets: `cutmulti.py` or `split.py`. Then `clean_cut.py` drops pale background-blend pixels (keeps white shoes). Alpha must end up **0 or 255 only**.

**Pixelate a sprite strip** with `pix.py`:

```
NHLIST=73,73,73,73 ANCHOR=bottom ERODE=5 FW=96 FH=100 MINC=8 ATH=128 python3 tools/pix.py out 74 c0.png c1.png c2.png c3.png
```

- `74` (or `NHLIST` per frame) = figure height in game pixels (head top to soles). Party/enemy figures are about 73-77 px tall in 96x100 frames.
- `FW, FH` frame size; feet land 2 px above the bottom.
- `ERODE` trims the soft edge before shrinking; `ATH` alpha threshold; `MINC` drops stray pieces; `SAT`, `BRI` colour; `SC` fixed scale (for decals).
- Writes `out_native.png` (the strip), `out_x5.png` and a preview GIF. Uses a shared 48-colour palette so frames don't flicker.

`finish.sh outprefix NH frames...` runs the whole chain: clean_cut, pix, despeck, outliers, headblue.

**Pixelate a portrait** with `portrait.py cut.png out.png`: chest-up photo to 80x80 pixel art blown up to 320x320, hard alpha. In game it sits on `<id>_backdrop.png` with `<id>_frame.png` over it (240x240). Brightness can be matched to the existing portraits with `ImageEnhance.Brightness` before pixelating.

**Clean-up passes** (each takes `in out FW`):

| Script | Fixes |
|---|---|
| `peel_pale.py in out FW ymax` | pale grey background fringe on the outline |
| `defringe.py` | warm/light edge pixels recoloured from the inside |
| `despeck.py` | light specks inside dark areas (hair, cloak) |
| `outliers.py` | single odd pixels; jeans fringe; white spikes above shoes |
| `dropspecks.py in out FW MIN` | loose pieces smaller than MIN px |
| `fringe.py in out` | pale/white background rim on the outline, recoloured from just inside (alpha untouched). Photo portraits: `FTHICK=0 FB2=1`; battle strips: `FMAXL=205 FRNG=40` (grey rim only, white shoes/kippah/stole kept). Not for hand-drawn pixel art. Used in the 2026-12-23 sweep. |
| `headblue.py` | blue-grey specks in hair |
| `fillholes_dark.py` | fills holes in logos/numbers on dark shirts, leaves real gaps open |
| `dfix.py`, `fix_staff.py`, `staff_tips.py`, `glowtip.py`, `thicken.py`, `vball.py`, `evie_fx.py`, `aura.py` | character-specific fixes and effects (Duke D on Sanjeev's back, Joseph's rigid staff, glows, volleyball, aura bubble) |

## 5. Check every frame

```
python3 tools/check_frames.py assets/party/ben_anims.png 96 check.png
python3 tools/mkgif.py strip.png 96 0,1,2,3,4,5 110 preview.gif 4
```

`check_frames.py` prints, per frame: alpha values (must be only 0/255), number of pieces, bounding box, pale edge pixels, and whether anything touches the frame edge. It saves every frame 4x on magenta and on green: look at it. Any stray background shows up on one of the two. Then play the GIF to check motion, and look at it in the game (autopilot screenshots, see the technical breakdown).

## 6. Into the game

**Sprite specs**

| Thing | Size | Notes |
|---|---|---|
| Party / enemy frames | 96x100 (Joseph 96x120, star player 128x150) | face right, feet on row 97, figure about 75 px, shown at scale 2.75 |
| Attack / spell strips | 176x100 | wider frames for reach |
| Down / wake / rifle | 128, 144, 112 wide | |
| Portraits | 320x320 (80x80 x4) | backdrop and frame 240x240 |
| Backgrounds | 1/4 size, 150 px tall, shown 4x | `assets/gssm/bg_*.png` |
| Decals | drawn at 2 world px per pixel | lock, chain, volleyball, cart |

Heights: Sanjeev and Ben 6'0", Joseph 5'10", Martín 5'4", Kevius 5'8", Mabel 5'10", Evie 5'7", Mary taller than Martín.

**Registering**
- Party: `scripts/actors/party_member.gd`, `ART` dict: texture, frame w/h, scale, and per animation `[frames, fps, loops]`; extra strips under `"strips"` as `[path, frame width, frame order, fps, loops]`.
- Enemies: `scripts/battle/battle.gd`, `ENEMY_ART`: `"anims"` entries `[path, frame width, order, fps, loops, faces_left]`, `"moves"` maps a move to `[anim, hit frame]`, `"sfx"` plays sounds on frames.
- After adding files, run a Godot import (`godot --headless --path game4 --import`).

## 7. Other art

- **Backgrounds**: Python builders in `game4/tools/` draw at 1/4 size from Martín's photos (`build_gym.py`, `build_tunnel.py`, `build_office.py`, `build_gssm_courtyard_painted.py`, `build_gssm_intro.py <overhead photo>`, `build_gssm_art.py` for the stand-ins). Re-run after moving things in `data/gssm_level.json`.
- **Pixel-drawn pieces** (icons, lock, chain, volleyball, floppies, effects, the beat-up and dead versions): also builders in `game4/tools/`, each with a docstring saying what it makes.
- **Martín's own PC tools**: `5_game_art_and_sound/pc_only/tools/sd_closeup/{gen,inpaint,finish}.py` use a local Stable Diffusion setup on his PC.

## 8. Sound

- Effects and ambience are generated with numpy/scipy, deterministic: `game4/tools/build_*_sfx.py`, `build_*_sound*.py`, `build_*_ambience.py`, 22050 Hz mono 16-bit WAV.
- Music: CC0 tracks from OpenGameArt (battle theme "Infinite Darkness" by HydroGene, `assets/audio/infinite_darkness.ogg`). The container network allows opengameart.org, freepd.com, incompetech.com, archive.org and freemusicarchive.org.
- Voice lines are cut from recordings Martín sent (`1_sent_by_martin`).
