"""Before/after clips for Martín, mixed the way the game plays them (same volume_db, pitch and timing)."""
import sys, os, subprocess, json
sys.path.insert(0, os.path.dirname(__file__))
from mix import *

OLD = GAME + "\\_to_delete\\2026-12-23_pre_sfx_rework\\assets\\sfx\\"
NEW = GAME + "\\assets\\sfx\\"
SEL = GAME + "\\assets\\audio\\selecting.mp3"
PAGE = ROOT + "\\page\\"
os.makedirs(PAGE + "audio", exist_ok=True)
db = lambda d: 10 ** (d / 20)


def o(n): return load(OLD + n)
def n(x): return load(NEW + x)


def seq(events, total):
    """events: (time, sound, gain_db, pitch, player). A new sound on the same player cuts the last one off."""
    buf = zeros(total)
    for i, (at, snd, g, p, player) in enumerate(events):
        snd = pitch(snd, p) if p != 1 else snd
        nxt = [e[0] for e in events[i + 1:] if player is not None and e[4] == player]
        if nxt:
            snd = fade(snd[:int((nxt[0] - at) * R)], 0, 0.004)
        place(buf, snd * db(g), at)
    return buf


def door_scene(r1, r2, r3, bust):
    ev = [(0.0, r1, 0, 1.03, "p"), (1.1, r2, 0, 0.97, "p"), (2.1, r3, 0, 1.0, "p"), (3.0, bust, 0, 1, "p")]
    return seq(ev, 6.0)


def game_loop(x, sec, frac=1.0):
    """What a looping ambience sounded like: the game looped only the first `frac` of the file."""
    part = x[:int(len(x) * frac)]
    reps = int(np.ceil(sec * R / len(part))) + 1
    return np.tile(part, reps)[:int(sec * R)]


CLIPS = [
    ("door", "Gym door: chained doors yanked, then burst open",
     door_scene(o("chain_rattle.wav"), o("chain_rattle.wav"), o("chain_rattle.wav"), o("door_bust.wav")),
     door_scene(n("chain_rattle.wav"), n("chain_rattle_2.wav"), n("chain_rattle_3.wav"), n("door_bust.wav"))),
    ("door_open", "The busted doors light up: the way into the school is open",
     o("reveal_sting.wav") * db(-6), n("door_open.wav") * db(-6)),
    ("reveal_sting", "Mabel: \"How can I be washed up at 18?\"", o("reveal_sting.wav") * db(-3), n("reveal_sting.wav") * db(-3)),
    ("alerts", "The ! and ? over Mabel's head",
     seq([(0, o("alert_exclaim.wav"), -4, 1, None), (1.4, o("alert_question.wav"), -4, 1, None)], 2.6),
     seq([(0, n("alert_exclaim.wav"), -4, 1, None), (1.4, n("alert_question.wav"), -4, 1, None)], 2.6)),
    ("riser", "\"Where did everyone…\" building until Coach's whistle",
     seq([(0, o("suspense_riser.wav"), -6, 1, None), (5.6, o("whistle_blast_1.wav"), 0, 1, None)], 7.0),
     seq([(0, n("suspense_riser.wav"), -6, 1, None), (5.6, n("whistle_blast_1.wav"), 0, 1, None)], 7.0)),
    ("battle_hits", "Battle: three hits land (this used to be the menu blip, slowed down)",
     seq([(t, load(SEL), -10, 0.5, "h") for t in (0, 0.9, 1.8)], 3.0),
     seq([(t, n("battle_hit.wav"), -4, p, "h") for t, p in ((0, 1.0), (0.9, 0.95), (1.8, 1.04))], 3.0)),
    ("star", "STAR PLAYER transforms: the roar, then the heavy landing",
     seq([(0, o("roar.wav"), 0, 1, None), (2.6, load(SEL), -10, 0.35, None)], 5.0),
     seq([(0, n("roar.wav"), 0, 1, None), (2.9, n("heavy_impact.wav"), -2, 1, None)], 6.0)),
    ("dice", "Dice: the d20 clacking around the tray",
     seq([(t, load(SEL), -10, p, "k") for t, p in ((0, 0.9), (0.35, 0.75), (0.6, 0.95), (0.8, 0.8), (0.93, 0.7))], 1.6),
     seq([(t, n("die_knock.wav"), -10, p, "k") for t, p in ((0, 1.0), (0.35, 0.9), (0.6, 1.08), (0.8, 0.95), (0.93, 0.88))], 1.6)),
    ("pile", "Courtyard pile: Dr. Sris revealed, Ben throws up",
     seq([(0, o("reveal.wav"), 0, 1, None), (5.6, o("puke.wav"), 0, 1, None)], 7.6),
     seq([(0, n("reveal.wav"), 0, 1, None), (5.6, n("puke.wav"), 0, 1, None)], 7.6)),
    ("rumble", "Tunnel: the ceiling shifts overhead", o("rumble.wav"), n("rumble.wav")),
    ("prologue", "Prologue fight: a swing, a punch, the body drops",
     seq([(0, o("whoosh.wav"), -10, 1, None), (0.15, o("hit.wav"), -4, 1, None), (1.0, o("body_fall.wav"), -2, 1, None)], 2.6),
     seq([(0, n("whoosh.wav"), -10, 1, None), (0.15, n("hit.wav"), -4, 1, None), (1.0, n("body_fall.wav"), -2, 1, None)], 2.6)),
    ("drone", "Prologue skinwalker ending: the cold drone", game_loop(o("drone.wav"), 12), game_loop(n("drone.wav"), 12)),
    ("wind", "Wake-up: wind as the camera pulls back", o("wind.wav") * db(-8), n("wind.wav") * db(-8)),
    ("courtyard", "Courtyard background (the old one only looped its first 2 seconds, a bug now fixed)",
     game_loop(o("ambience.wav"), 12, 0.2) * db(-20) * 4, game_loop(n("ambience.wav"), 12) * db(-20) * 4),
    ("gym", "Gym background (the old one only looped its first 4 seconds, now the whole 20)",
     game_loop(o("gym_drip.wav"), 20, 0.2) * db(-18) * 4, game_loop(n("gym_drip.wav"), 20) * db(-18) * 4),
]

FF2 = FF
meta = []
for key, label, before, after in CLIPS:
    for tag, x in (("before", before), ("after", after)):
        wav = ROOT + f"\\out\\_clip.wav"
        save(wav, limit(x, 0.97))
        mp3 = PAGE + f"audio\\{key}_{tag}.mp3"
        subprocess.run([FF2, "-v", "error", "-y", "-i", wav, "-b:a", "128k", mp3], check=True)
    meta.append({"key": key, "label": label})
json.dump(meta, open(PAGE + "clips.json", "w", encoding="utf8"), ensure_ascii=False, indent=1)
print(len(meta), "clips")
