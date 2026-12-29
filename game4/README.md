# MartinQuest4Ever (Godot 4)

The new version of the game, rebuilt in **Godot 4.8** from the recovered Godot 3.4 project in `../game`.
Right now it contains the opening and the prologue/tutorial. The RPG part comes next.

Open `game4/project.godot` in Godot 4.8 (or newer 4.x) and press Play.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | A / D or arrows | Left stick or d-pad |
| Crouch | S or Down | Stick down |
| Punch (the "red button", prologue only; U does nothing after it) | U | A / bottom button |
| OK, advance dialogue, use, talk | E, Enter or Space (or click) | A or Y |
| Back | Q or Esc | B / right button |
| Fullscreen | F11 | |

There is no dash. On phones: a floating joystick (touch anywhere in the lower left), E, Q and MENU (plus U to punch in the prologue).

## What happens

1. **Screensaver.** The MQ disc logo bounces around and changes colour on every bounce. "PRESS ANY BUTTON" fades slowly in and out.
2. **Title.** The old title screen: Martin and the logo slide in, "press any button to play" blinks. Idle for 30 s and it goes back to the screensaver.
3. **Prologue.** Martin is lying in front of the school. Mary runs in, says her lines, he gets up and you can move. When you get close to Gangsta Jake she warns you and tells you to punch.
   - **First punch from far away** (more than 200 px from Jake): the "the enemy is over there..." easter egg. It only checks the first punch after her instructions.
   - **Not fighting:** after 25 s she gets impatient (first hint: her colours dull, no shine in her eyes). After 20 s more the music stops and she says "Doctor. Start the fight." After 18 s more, the last straw: each line she gets worse (portrait and in-game sprite), steps closer and the screen darkens. "I want your skin", silence, the skinwalker, then the game "crashes" to black.
   - **The fight** starts the moment you hit Jake; then he fights like in the old game.
   - **You die:** music cuts, Martin drops like dead weight with the gore sound and a pool of blood, then silence. Mary (slightly off) says her lines. Black.
   - **Jake dies:** same treatment for him. Mary praises you, then the choice "Will you do whatever it takes to protect her?" with the YES and NO endings. Black.

The ending is saved to `user://save.cfg` as `prologue_outcome` (`skinwalker`, `martin_died`, `protect_yes` or `protect_no`) so later chapters can react to it.

4. **After the intro.** The intro only ever plays once. Every ending (including the skinwalker one) crashes to black, the screen stays black for a few seconds, then three quotes are typed out in the game font, they fade, it's all black again, and then the **main menu**. Every launch after that opens straight on the main menu. The quote text and timings are at the top of `scripts/quotes.gd`.
5. **Main menu (placeholder).** One option: **NEW GAME** if no game has been started, **CONTINUE** if one has. NEW GAME leads to the character select; CONTINUE goes straight back into chapter 1 as whoever you picked.
6. **Character select (NEW GAME only).** Three floppy disks slide down into the screen one after another, each with a tiny pixel avatar on its label: Ben "The Shadow Born", Joseph "The Glizzy Rabi" and Sanjeev "The Duke Wizard" (Martin isn't in chapter 1). W/S (or A/D) to choose: the chosen disk sticks out and their starting stat chart shows on the right, with every spoke on one scale whose edge is the highest starting stat in the party. E or Enter picks (the disk gets "inserted"). Any confirm press during the slide-in finishes it. Disk art: `tools/build_floppies.py`.
7. **Chapter 1: the ruined GSSM.** It opens on the real campus from above, burning, and sinks down onto the courtyard lawn (any confirm key skips it). You wake up in the courtyard as whoever you picked; the other two follow you around. The school is a U around the courtyard, laid out after the D&D map: **courtyard** (pile of teachers blocking the front doors) → **gym** (first fight) → **Vishnu hallway** (Tobin, Varun, Vishnu; locker room, computer lab, robotics, the caf) → **main office** (another pile) → **east hall** (volley shop, Godwin, Greyson) → **south hall** (RA office, music room) → **stairs up to Dr. Monkey** (boss fight comes next). The little map in the top right shows where you are.
   - **E** does everything: go through a door, look at something, loot it, or talk to whoever is next to you. The black bar along the bottom says what E will do right now, and shows your bag.
   - **Skill checks on a d20.** Some things (the body piles) have an Investigation check: whoever you play rolls d20 + their Investigation from the D&D sheet vs a DC. Hidden things (marked with a twinkle once found) are spotted by the party's passive Perception (10 + the best Perception) when you walk by; if nobody notices, crouch (**S**) right on the spot to roll your own Perception.
   - **The gym fight** is a turn-based battle on a 2.5D stage (party on the left, enemies on the right), with no dice and no timing presses: pick a move and it does exactly what it says. Damage is move power + ATK - DEF (at least 1). Melee attackers walk over to their target, attack and walk back; Ben's bow and magic go off from where they stand (each uses the character's own "attack", "bow" or "cast" animation once those exist, and a quick lunge until then). Whoever gets hit flashes red and shakes. Turn order is by SPEED, ranked once when the fight starts (ties are random), with a numbered triangle over each fighter: blue for the party, red for enemies, green for whoever's turn it is.
   - **The battle box.** When it isn't a party member's turn, the bottom box shows four party slots (portrait, HP, MANA and STAMINA bars; empty slots stay empty). On your turn it shows your portrait on the left, the menu in the middle (ACTIONS > PHYSICAL or MAGIC > the move, ITEMS, GUARD) and a box on the right describing what's picked. An arrow over the stage picks the target: support items start on the leftmost party member, damage items on the rightmost enemy, and you can move to either side. MAGIC costs MANA, PHYSICAL specials cost STAMINA. GUARD braces until your next turn: half damage, and more DEFENSE blocks more (down to 20%), plus 2 STAMINA and 1 MANA back. I/Esc backs out of a menu.
   - The gym is dark, so everyone but Ben hits for 1 less (and his bow hits harder) until Sanjeev casts Light. The moves are being redone: for now Joseph has PUNCH, Sanjeev STAFF POKE, FIREBOLT and CRACKLE (every enemy it hits does 25% less on its next attack, always at least 1 less), plus GRAVITY WELL once he buys it from Dr. Godwin (18 silver) and prepares it at a Long Rest (power 3, 4 MANA: PINS one enemy, they lose their next turn, and a 2nd one if his INTELLECT beats the higher of their ATTACK or INTELLECT), Ben SHORTBOW and SHADOW BACKSHOT (Monkey Mode is off until Sanjeev gets a "monkey" block again). Bananas heal and get a knocked-out friend back up. If everyone goes down, you retry the fight. Winning gives XP.
   - **The game menu (TAB or M while walking around).** It opens on the PARTY list. **D** goes over to the tabs on the right (PARTY, ITEMS), **W/S** there picks a tab (the list behind it changes as you go), **A** or **E** goes back into that tab's list, and W/S scrolls it. PARTY tab: each member's JoJo-style stat chart (point-based, no letter grades), an XP bar and a LEVEL UP notice. E on a member opens their page (in STATS, the right panel spells out the picked stat: what it's for, what your points give now and with one more, and the exact rule; Coach's tutorial only says each stat in a few words, like "ATTACK = physical damage up"): big portrait, a bio that changes as the story goes on, their moves, and the stat chart where you spend level-up points (W/S pick a stat, D add, A remove, E confirm, Q back out without spending). Each level gives 3 points. ITEMS tab: every item's icon, what it does and how many you have. E on a healing item (Banana, potions, Fried Chicken, Hennessy, Adderall) opens USE ON WHO?: pick a party member and E uses one on them between fights (HP, MANA and STAMINA, the same amounts as in battle, up to their full bar). Someone already full gets nothing and the item isn't used up; the list stays open while you have more of it.
   - Battle controls: **W/S** pick a move, **A/D** pick a target, **E/Enter** confirm, **Q/Esc** back.
   - Everything is data: the level in `data/gssm_level.json`, the fight stats, enemies and the Perception/Investigation skills (from the D&D sheets) in `data/rpg_stats.json`. Backgrounds are pixel stand-ins from `tools/build_gssm_art.py` (the courtyard is drawn after the real front of the main building and the Center Lobby); the opening shot is the real overhead photo restyled by `tools/build_gssm_intro.py <photo>`; enemy tokens are pixelated from the D&D tokens.

## Save file

`user://save.cfg` (on Windows: `%APPDATA%\Godot\app_userdata\MartinQuest4Ever\save.cfg`):

| Key | Meaning |
|---|---|
| `story/prologue_outcome` | How the intro ended. Empty = intro not finished, so the game boots into it. |
| `progress/chapter` | Where CONTINUE goes (`courtyard` or `gssm`, both chapter 1). Empty = menu says NEW GAME. |
| `progress/character` | Who you play in chapter 1 (`joseph`, `sanjeev` or `ben`). |

Chapter 1's bag (items, silver), what's been found or looted, and where the party is are in `user://rpg.cfg`. NEW GAME empties it.

Delete the file (or use the test menu) to play the intro again.

### Chapter saves (carrying a save into the next chapter)

When a chapter ends, its last scene calls `Game.export_chapter_save(1)`. That marks the chapter finished and writes the whole save (prologue ending, who you play, party levels and stats, bag, flags) to a plain text file the player can keep:

- `Documents\MartinQuest4Ever Saves\MartinQuest4Ever - Chapter 1 save.txt` (a notice at the bottom of the screen says where it went)
- plus a backup copy, `chapter1_save.cfg`, in the game's data folder next to `save.cfg`

To load it into the next chapter, the player can do nothing (the new build finds it in Documents, next to the `.exe`, or in the data folder) or drag the file onto the game window. A save only loads into a build that has the next chapter: raise `LATEST_CHAPTER` in `scripts/game.gd` when Chapter 2 ships, add `"chapter2"` to `CHAPTER_SCENES`, and have the Chapter 2 start call `Game.import_chapter_save(1)` (returns false if there's no save). `Game.chapters_done` lists the finished chapters. Headless check: `godot --headless --path game4 -s res://scripts/dev/chapter_save_check.gd`.

## Audio

All sound goes through the audio manager, `scripts/audio.gd` (autoload `Audio`). It makes six buses at startup: **Master** and under it **Music**, **SFX**, **Voice**, **Ambience** and **UI**. Each has its own volume and mute (`Audio.set_volume("Music", 0.7)`, `Audio.set_muted("SFX", true)`), saved in `user://settings.cfg`, ready for a settings screen.

- **Old code keeps working.** Any `AudioStreamPlayer` (2D/3D too) that enters the game on the Master bus is moved to the right bus by what it plays: `assets/audio/` and `assets/gameover/` are Music, `*/voice/` and Coach's laughs are Voice, wind/flies/drones/hums are Ambience, the menu blips are UI, any other file over 30 s is Music, the rest is SFX. The table is `ROUTES` at the top of `audio.gd`. A player that sets its own bus is left alone; `player.set_meta("audio_bus", "Voice")` forces one.
- **New code should use the API** instead of making players by hand:
  - `Audio.play_music(stream, volume_db, fade)` one track at a time, crossfades, loops; calling it with the track already playing does nothing. `stop_music(fade)`, `pause_music()` / `resume_music()` (picks up where it was), `duck_music(true/false)` drops the music 9 dB under dialogue.
  - `Audio.play_sfx(stream, volume_db, pitch, bus, pitch_jitter)` fire and forget from a pool of 24 players (nothing to free). The same sound started more than 3 times in 50 ms is skipped, so a multi-hit doesn't blast. `Audio.play_sfx_at(stream, position)` for a sound placed in the 2D world.
  - `Audio.play_ambience(stream, volume_db, fade)` / `stop_ambience(fade)` one looping background bed.
  - `Audio.stop_all(fade)`.
- Headless check: `godot --headless --path game4 -s res://scripts/dev/audio_check.gd` (prints which bus every sound file lands on and tests the API).

## Test start (jump anywhere)

When you play from the Godot editor, press **F9** (or Select/Share on a pad) at any moment to open the **test menu**:

- Jump to: screensaver, title, the prologue from the start, the prologue at Jace (intro skipped), at Jace with Mary's waits cut to 3 s (skinwalker ending fast), next to Jace with him at 1 HP (win ending), next to Jace with Martin at 1 HP (death ending), the quotes transition, the main menu, chapter 1 (wake up, right before the gym fight, or any hall).
- Change the save: wipe it, pick a prologue ending, or set NEW GAME / CONTINUE.

It's only in debug runs, so it never ships in an exported game. From a terminal: `godot --path game4 -- --start=<point>` (ids are at the top of `scripts/dev/test_menu.gd`).

## Where things are

```
data/prologue_dialogue.json   All of Mary's lines, portrait (face) and corruption level per line. Edit freely.
scenes/boot.tscn              First scene: intro on the first launch, main menu after
scenes/quotes.tscn            Black screen + typed quotes between the intro and the main menu
scenes/main_menu.tscn         Placeholder main menu (NEW GAME / CONTINUE)
scenes/gssm.tscn              Chapter 1: the ruined GSSM (scripts/gssm/level.gd builds each area)
scripts/battle/battle.gd      Turn-based party battle: battle box, set moves (no dice)
scripts/battle/stat_chart.gd  The JoJo-style stat chart (game menu only)
scripts/ui/game_menu.gd       Game menu: PARTY (stats, XP, spending points) and ITEMS tabs
scripts/ui/portrait_box.gd    Portrait with its backdrop and frame, used by the box and menu
scripts/rpg/                  Dice, and the RPG autoload (bag, flags, stats, XP and levels)
assets/items/                 16x16 item icons for the ITEMS tab
data/gssm_level.json          Chapter 1 areas, doors, loot, checks, dialogue
data/rpg_stats.json           Party stats, moves, bios, leveling, items, enemies, battles
scenes/screensaver.tscn       Attract screen
scenes/title.tscn             Title screen
scenes/tutorial.tscn          The prologue level (move Jake/Martin here, tune timings in the Inspector)
scenes/ui/                    HUD and dialogue box
scripts/tutorial.gd           The story director: every beat and ending
scripts/brawler/            The beat 'em up (Titan fight): brawler.gd engine, brawl_fighter.gd, transform.gd; data/brawler.json; art in assets/brawler/ (README)
scripts/actors/fighter.gd     Shared fighter code (health, knockback, stun, death fall)
scripts/actors/martin.gd      Player moves and attack numbers
scripts/actors/jake.gd        Gangsta Jake's AI (ported from the old game)
scripts/actors/mary.gd        Mary following you, her corruption stages
shaders/                      Corruption effect (Mary) and the scary aura (whole screen)
scripts/game.gd               Save file, scene list, fades
scripts/dev/test_menu.gd      F9 test start menu
tools/build_assets.py         Rebuilds assets/ from ../game and makes the placeholders
```

Timings you may want to tune are exported on the `Tutorial` node: `approach_distance`, `whiff_distance`, `stall_times`, `linger_time`.

### What changed from the old project

- One sprite per character, flipped for left/right, instead of duplicated `_L` sprites, timers and scripts.
- Each fighter is one script with a small state machine instead of chains of timers and signals. Attack and AI numbers are the old ones (punch 15 dmg, crouch punch 10, Martin 188 HP, Jake 100 HP, same AI odds), except Jake's kick, raised from 10 to 47 so you go down in 4 kicks (he takes 7 punches).
- Sprite sheets are stored at half size (they were drawn at a quarter), so textures use about 4x less memory. Same look on screen.
- GL Compatibility renderer, so the same project can export to PC, Android, iPhone and web.

## Placeholders to replace

Everything below was made by `tools/build_assets.py` as a stand-in. Drop your real files in with **the same names** and the game picks them up; the script never overwrites files you have replaced.

**Mary portraits** (`assets/mary/portraits/`, any square size, transparent background, about 320 x 320 or larger):

| File | Used for |
|---|---|
| `scared_c0` | "Martin!", the Professor Lightbulb line, the warning about Jake |
| `teary_c0` | "You were out for a really long time..." (verge of tears) |
| `tsundere_c0` | "IT'S NOT LIKE I WAS WORRIED..." (tsundere pose, >M<) |
| `normal_c0` | "I'll be right behind you!", "press the red button" |
| `confused_c0` | The early punch easter egg (confused, embarrassed) |
| `annoyed_smile_c1` | First stall line (smiling, slightly annoyed, first hint something is wrong) |
| `annoyed_c2` | "Doctor. Start the fight." (more annoyed, a bit more wrong) |
| `blank_c3` to `blank_c8` | The six "Why won't you fight?" lines, each one more transformed |
| `cold_c1` | Martin died ending (subtly wrong) |
| `happy_c1`, `swoon_c1` | Jake died ending (happy / swooning, subtly wrong) |
| `happy_c2` | "I will never leave your side doctor." (a bit more transformation) |
| `sad_c1` | NO ending |

`cN` is how far gone she is: 0 normal, 1-2 subtle, 3-8 the skinwalker build-up. A missing file falls back to the same face at a lower `c`, and the corruption shader is drawn on top either way.

**Mary in-game sprite** (`assets/mary/sprite/`): `c0_idle`, `c0_walk1`, `c0_walk2` ... up to `c8_*`, plus `skinwalker_idle`, `skinwalker_walk1`, `skinwalker_walk2`. About 120 x 190 px, feet at the bottom.

**Sounds** (`assets/sfx/`): `gore_fall.wav` (the realistic body drop and blood splatter, most important), `drone.wav` (low drone under the skinwalker ending), `sting.wav` (skinwalker reveal), `hit.wav`, `whoosh.wav`, `blip.wav` (dialogue). Freesound.org has CC0 sounds for all of these.

**Martin's death** reuses his stun frame rotated to the floor. A real "falling" and "lying dead" frame would sell it better.

## Testing aid

`scripts/dev/autopilot.gd` plays the prologue by itself with fake key presses, for checking that every ending still works after a change:

```
godot --path game4 -- --autopilot=stall    # never fight (skinwalker)
godot --path game4 -- --autopilot=whiff    # early punch, win, YES
godot --path game4 -- --autopilot=win_no   # win, NO
godot --path game4 -- --autopilot=die      # lose the fight
```

It is only loaded when that argument is given.

## Fonts and licences

`assets/fonts/PressStart2P-Regular.ttf` is "Press Start 2P" by CodeMan38, SIL Open Font License (see `assets/fonts/OFL.txt`).

`assets/audio/infinite_darkness.ogg` (the battle theme) is "8-bit - Infinite Darkness" by HydroGene, CC0 (no credit required), from https://opengameart.org/content/8-bit-infinite-darkness, trimmed to loop cleanly. Its volume is `BATTLE_MUSIC_DB` in `scripts/gssm/level.gd`.

`assets/audio/what_is_left.ogg` (the music when the party finds Vishnu) is "Sad Scene Music (What is Left)" by Seka, CC0 (no credit required), from https://opengameart.org/content/sad-scene-music-what-is-left, converted to ogg. Its volume is `SAD_MUSIC_DB` in `scripts/gssm/sac_story.gd`.

`assets/audio/magical_girl.ogg` (the transformation music in the Titan fight) is "Play Now (anime-esque intro/outro theme)" by CleytonKauffman, CC0, from https://opengameart.org/content/anime-esque-intro-outro-theme. `assets/audio/make_up_call.ogg` is the "Make Up!" voice line Martín supplied, cut from `assets/audio/_source/make_up_full.mp3` where its music starts.
