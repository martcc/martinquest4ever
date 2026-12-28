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
