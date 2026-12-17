# martinquest4ever
movement:
A [<-], D [->], S [CROUCH]

melee:
U

magic:
I

dash:
L

combos:
A -> W -> D -> U/I [to the left]

D -> W -> A -> U/I [to the right]

## Editable project (`game/`)

The original Godot project folder was lost, so `game/` is a full project rebuilt from `MartinQuest4Ever_2.1.pck`.

**Open it:** install [Godot 3.4.1](https://github.com/godotengine/godot/releases/tag/3.4.1-stable) (a 3.x version, not Godot 4), choose *Import*, and pick `game/project.godot`. The main scene is `Intro.tscn`.

What was recovered:
- **Scenes (5):** `Intro`, `Node2D` (the fight), `Lore1`, `Gameover`, `Credits`. These are the original text files, unchanged.
- **Scripts (323):** decompiled from the exported bytecode. Each one compiles back to exactly the same tokens as the shipped game, so behavior is identical. Comments and the exact spacing inside lines were not stored in the build, so they are gone.
- **Images (324):** PNGs are pixel-identical to the originals. The 20 `Gameover/Timer/*.jpg` countdown frames were re-saved as JPG at quality 100 (at most a 4/255 color difference).
- **Sounds (20):** MP3s are the original files. WAV voice lines were rebuilt from Godot's imported audio.
- **Project settings:** window size, fullscreen, input map (keyboard and gamepad) and icon.

`export_presets.cfg` has a Windows preset. To build an `.exe` you need the Godot 3.4.1 export templates (Editor > Manage Export Templates).
