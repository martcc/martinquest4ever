# Beat 'em up art (scripts/brawler/, data/brawler.json)

Drop Martín's hand-drawn frames for the **enemies** here and the game picks them up on the next run.
The Masked Minion himself is photographic-then-pixelated like the rest of the cast: his strips
go in `masked_minion/` and are listed under "hero" → "art" in data/brawler.json (a folder of
numbered frames works for him too).

## Fighters: one folder per character, one folder per move

    assets/brawler/masked_minion/idle/0.png, 1.png, 2.png ...
    assets/brawler/masked_minion/walk/0.png ...
    assets/brawler/titan/punch/0.png ...

- Folder names: `idle`, `walk`, `punch`, `punch2`, `punch3`, `kick`, `jump`, `jump_kick`,
  `slam` (Titan's heavy hit), `hurt`, `down` (knocked down), `getup`, `win`.
- Frames are numbered `0.png`, `1.png`, ... and play in that order. Any count works: a missing
  move falls back to a near one (`punch2` uses `punch`, `getup` uses `idle` and so on).
- Draw them **facing right**, feet on the **bottom edge**, background transparent. Any size: they
  are scaled so `idle` is `drawn_height` screen pixels tall (data/brawler.json: 190 for the
  Masked Minion, 230 for Titan). Keep every frame of a character the same canvas size.
- Speed: 8 frames a second by default (choppy on purpose). Per move: `"fps": {"punch": 6}` in that
  character's entry in data/brawler.json.
- Where a hit lands is timed in data/brawler.json (`hit` for the hero's moves, `hit_frame` for foes).

## The transformation

    assets/brawler/transform/0.png, 1.png ...

Full-screen frames (1024x600 or any 16:9-ish size) played at 8 fps over the pink background
(scripts/brawler/transform.gd). Until there are any, a stand-in plays: his silhouette spinning
in ribbons and sparkles, a flash, MASKED MINION!

Keep the original high-res drawings and renders in a `source/` folder next to the frames.
