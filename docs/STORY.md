# Story notes

Running notes on the story going forward. The scenes themselves live in the code
(`game4/scripts/gssm/sac_story.gd`, `game4/data/gssm_level.json`); this file is for the
decisions behind them.

## Structure: locations, not chapters (Martín, 2026-12-28)

- The game is no longer split into chapters. Each "chapter" is now a new **location**
  the party travels to.
- It all builds to the final fight at **the Warden's lair**.
- The ruined GSSM is the first location (the Warden kills Mabel and Kevius there,
  then Martin crashes into the courtyard and joins the party).
- **Next location: Goodwill**, where the party finds Evie, the first companion you can
  equip/swap into the party. Goodwill is a revamp of Martín's old comic book **The
  Masked Minion**, which opened in a Goodwill: its old characters come back as a
  reference to it, and Evie is there too.

## Party (Martín, 2026-12-28)

- **Martin is the fixed leader** once he joins. He is always in the party.
- Everyone else (Ben, Joseph, Sanjeev, then Evie and later recruits) can be benched
  or swapped in.
- Dialogue stays general where it has to, but scenes get **party-specific lines**
  where it's worth it (unique interactions depending on who's along). The dialogue
  system already supports this with `{"if"/"unless": [...]}` blocks, and lines from
  benched members are skipped.

## The mind lock (Martín, 2026-12-28)

- After the Warden came and killed everyone, he made sure nobody could ever give away
  who he is: he cast a **mind lock** spell on *everyone*.
- The mind lock is **far too high level for Sanjeev to undo**. Memory Unlock got Mabel
  and Kevius as far as starting to say his name ("THE WARDEN- IT WA"), and the Warden
  stopped time and cut them down himself. The mind lock is the wider, permanent version
  of that precaution.
- So **nobody the party meets can tell them who the Warden is**, and they can't break
  the lock. The party has to **work out his identity for themselves** from clues.
- This is the in-game reason, for a good while, that characters going forward don't
  know (or can't say) who the Warden is.
- Evie is the first person whose story is built around it.

## Goodwill: arrival and Dr. Lightbulb (Martín, 2026-12-28)

- After the regroup fades out, `level.start_goodwill()` makes Martin the leader (`RPG.join("martin")`) and
  loads the Goodwill car park: a picture of the broken-down Goodwill, the GOODWILL title, then Martin's
  "Alright, we're here."
- Inside, a pile of clothes with a chair on top, turned away, a giant lightbulb sticking out. Walking under
  it, the chair turns: **Dr. Lightbulb** (black bodysuit, giant lightbulb hat), the villain of Martin's old
  comic *The Masked Minion*. He thinks Martin is his nemesis, the Masked Minion (Martin was, in the comic).
- They give up on him and head for the door; he shouts after them, and a human-sized bird cage comes down
  with **Evie** crouched in it (her wings are the joke: "the little birdie in her cage", "your spy").
  Joseph's big rescue speech; Evie says Dr. Lightbulb is actually really chill, take your time. He flies off
  in his chair with her cage. No fight yet: back to free roam.
- Code: `game4/scripts/goodwill/goodwill_story.gd`, areas `goodwill_outside` / `goodwill_inside` in
  `gssm_level.json`, art from `tools/build_goodwill.py` (stand-ins until the Diffus renders).

## Titan and the beat 'em up (Martín, 2026-12-28)

- Past Dr. Lightbulb, a girl browsing the racks; while they talk, her boyfriend **Titan** walks in
  (the first Masked Minion villain: a dopey super-villain, hugely jacked up top on tiny legs).
- The fight starts as a normal turn-based battle, but the party's attacks do **NO EFFECT**. After
  two of them, Martin transforms into **the Masked Minion** (a magical-girl style transformation;
  the outfit is a sailor-scout style one, with no mask and no watch: Dr. Lightbulb stole his Magic Minion Watch) and the game turns into a **side-scrolling arcade beat
  'em up** for the rest of the fight. A theme break.
- Martín draws the beat 'em up frames himself, choppy on purpose.
- Code: battle `titan` in `rpg_stats.json` (its `brawler` block), `scripts/brawler/` (the engine,
  the fighters, the transformation stand-in), stages and moves in `data/brawler.json`, frames in
  `assets/brawler/` (see its README). F9 test points: `titan_fight`, `brawler_test`.
