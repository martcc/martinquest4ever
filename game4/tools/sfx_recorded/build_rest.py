"""The rest of the sound sweep, from CC0 recordings (Freesound + VSCO 2 CE). See LICENSES."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from mix import *

OUT = ROOT + "\\out\\"
os.makedirs(OUT, exist_ok=True)
semi = lambda n: 2 ** (n / 12)
only = set(sys.argv[1:])


def want(name):
    return not only or name in only


def room(x, rt=0.6, wet=0.15, seed=5):
    return reverb(x, rt=rt, wet=wet, pre=0.01, dark=5000, seed=seed)


# ---- alert_exclaim "!": a low cello section stab, two notes a half step apart, with a soft timpani.
if want("alert_exclaim"):
    a = src("vsco/spic_C1_v2_RR1.wav", 0.0, 0.9)
    b = pitch(src("vsco/spic_C1_v2_RR2.wav", 0.0, 0.95), semi(1))
    t = src("vsco/Timpani2_Hit_v4_rr1_Sum.wav", 0.0, 1.0)
    x = zeros(1.0)
    place(x, a, 0.0, 1.0); place(x, b, 0.0, 0.8); place(x, lp(t, 600), 0.0, 0.5)
    x = room(fade(x, 0.002, 0.45), rt=1.0, wet=0.18)[:int(1.0 * R)]
    save(OUT + "alert_exclaim.wav", fade(match(x, old("alert_exclaim.wav"), win=0.15, db=-3), 0.001, 0.3))

# ---- alert_question "?": the same cello, a low note then the tritone above it, unresolved.
if want("alert_question"):
    a = src("vsco/spic_C1_v2_RR2.wav", 0.0, 0.5)
    b = pitch(src("vsco/spic_C1_v2_RR1.wav", 0.0, 1.0), semi(6))
    x = zeros(1.1)
    place(x, fade(a, 0.002, 0.15), 0.0, 0.8); place(x, fade(b, 0.002, 0.4), 0.17, 0.9)
    x = room(x, rt=1.0, wet=0.18)[:int(1.1 * R)]
    save(OUT + "alert_question.wav", fade(match(x, old("alert_question.wav"), win=0.15, db=-3), 0.001, 0.3))

# ---- hit / whoosh: Martin's and Jake's punches in the prologue.
if want("hit"):
    p = src("fight/244513.mp3", 0.0, 0.32)
    f = lp(src("fight/522091.mp3", 0.0, 0.32), 900)
    x = zeros(0.4); place(x, p, 0.0, 1.0); place(x, f, 0.005, 0.5)
    x = room(fade(x, 0.001, 0.1), rt=0.5, wet=0.12)[:int(0.4 * R)]
    save(OUT + "hit.wav", fade(match(drive(x, 2.5), old("hit.wav"), win=0.1), 0.001, 0.1))
if want("whoosh"):
    x = fade(src("fight/60013.mp3", 0.0, 0.36), 0.003, 0.12)
    save(OUT + "whoosh.wav", match(lp(x, 6000), old("whoosh.wav"), win=0.1))

# ---- battle_hit: a punch landing on a body (replaces the pitched-down menu sound in battle).
if want("battle_hit"):
    p = src("fight/94778.mp3", 0.19, 0.35)
    t = lp(src("fight/276600.mp3", 0.19, 0.4), 700)
    x = zeros(0.6); place(x, p, 0.0, 1.0); place(x, t, 0.0, 0.7)
    x = room(fade(x, 0.001, 0.1), rt=1.2, wet=0.14, seed=9)[:int(0.7 * R)]
    save(OUT + "battle_hit.wav", fade(match(drive(x, 2.5), old("hit.wav"), win=0.1, db=-1), 0.001, 0.2))

# ---- heavy_impact: the big moments in the gym fight (STAR PLAYER lands, eats Coach, the punch).
if want("heavy_impact"):
    b = src("boom/201571.mp3", 0.0, 2.6)
    p = src("fight/94778.mp3", 0.19, 0.35)
    x = zeros(2.8); place(x, fade(b, 0.001, 1.0), 0.0, 1.0); place(x, p, 0.0, 0.35)
    place(x, lp(src("fight/417994.mp3", 0.38, 0.6), 400), 0.0, 0.6)
    x = reverb(x, rt=1.7, wet=0.2, pre=0.03, dark=3500, seed=7)[:int(2.8 * R)]
    save(OUT + "heavy_impact.wav", fade(match(x, old("door_bust.wav"), win=0.3, db=-1), 0.001, 0.8))

# ---- body_fall: the prologue death. One real body dropping, nothing else.
if want("body_fall"):
    x = fade(src("fight/417994.mp3", 0.24, 1.2), 0.004, 0.4)
    x = x + lp(x, 150) * 1.5
    x = room(x, rt=0.8, wet=0.12, seed=4)[:int(1.4 * R)]
    save(OUT + "body_fall.wav", fade(match(x, old("body_fall.wav"), win=0.2), 0.001, 0.3))

# ---- roar: STAR PLAYER transforming. Her scream gives way to a beast's roar.
if want("roar"):
    sc = fade(src("beast/333832.mp3", 0.1, 1.6), 0.05, 0.7)
    ro = fade(src("beast/398908.mp3", 1.45, 2.7), 0.25, 0.8)
    x = zeros(3.4)
    place(x, sc, 0.0, 0.55)
    place(x, ro, 0.6, 1.0)
    place(x, lp(pitch(ro, 0.75), 250), 0.6, 0.9)     # chest under it
    x = reverb(x, rt=1.7, wet=0.25, pre=0.03, dark=3500, seed=8)[:int(3.4 * R)]
    save(OUT + "roar.wav", fade(match(drive(x, 3.0), old("roar.wav"), win=0.5, db=-4), 0.001, 0.5))

# ---- rumble: the tunnel shifting overhead, grit trickling down.
if want("rumble"):
    r = fade(src("rumble/184936.mp3", 0.1, 3.3), 0.15, 1.2)
    g = fade(src("rumble/179341.mp3", 2.25, 1.3), 0.005, 0.5)
    g2 = fade(src("rumble/179341.mp3", 0.32, 1.0), 0.005, 0.4)
    x = zeros(3.4)
    place(x, lp(r, 1200), 0.0, 1.0)
    place(x, lp(g2, 5000), 0.7, 0.25); place(x, lp(g, 5000), 1.6, 0.3)
    x = reverb(x, rt=0.9, wet=0.15, dark=3000, seed=12)[:int(3.4 * R)]
    save(OUT + "rumble.wav", fade(match(x, old("rumble.wav"), mode="rms"), 0.01, 0.6))

# ---- puke: Ben throwing up at the pile.
if want("puke"):
    x = fade(src("puke/232540.mp3", 4.42, 1.9), 0.01, 0.5)
    save(OUT + "puke.wav", match(room(x, rt=0.5, wet=0.08)[:int(1.9 * R)], old("puke.wav"), win=0.3))

# ---- suspense_riser: the slow "Where did everyone…" / "It's—" lines, cut off by Coach's whistle.
if want("suspense_riser"):
    s = src("strings/684802.mp3", 0.0, 3.6)       # strings crescendo
    d = src("strings/683667.mp3", 0.0, 4.0)       # dark riser
    x = zeros(6.0)
    place(x, fade(pitch(s, semi(-3)), 0.8, 0.05), 0.4, 0.9)   # stretched a little lower and longer
    place(x, fade(d, 0.5, 0.02), 2.0, 0.8)
    place(x, lp(fade(src("vsco/trem_C1_v2_1.wav", 0.4, 6.0), 1.5, 0.05), 1500), 0.0, 0.35)
    x = x * np.linspace(0.35, 1.0, len(x)) ** 1.5
    save(OUT + "suspense_riser.wav", fade(match(x, old("suspense_riser.wav"), mode="rms"), 0.3, 0.02))

# ---- drone: the prologue's cold, dark loop (skinwalker ending).
if want("drone"):
    x = src("amb/195137.mp3", 0.0, 12.0)
    x = loop_xfade(x, 10.0, 1.6)
    save(OUT + "drone.wav", match(lp(x, 3000), old("drone.wav"), mode="rms"))

# ---- wind: the gust as the camera pulls back over the courtyard (fades in and out).
if want("wind"):
    x = src("amb/405601.mp3", 19.5, 7.0)
    x = x * np.sin(np.linspace(0, np.pi, len(x))) ** 0.8
    save(OUT + "wind.wav", match(x, old("wind.wav"), mode="rms"))

# ---- ambience: the courtyard's background wind, a quiet loop.
if want("ambience"):
    x = src("amb/159509.mp3", 12.0, 12.0)
    x = loop_xfade(x, 10.0, 1.8)
    save(OUT + "ambience.wav", match(lp(x, 5000), old("ambience.wav"), mode="rms"))

# ---- gym_drip: the wrecked gym. Slow drips echoing in a big empty room, a low room hum, one
# far-off metal creak.
if want("gym_drip"):
    dr = src("amb/162116.mp3", 20.0, 21.6)
    hum = lp(src("rumble/524307.mp3", 1.0, 21.6), 140)
    cr = fade(src("door/637583.mp3", 0.3, 2.4), 0.3, 0.8)
    x = zeros(21.6)
    place(x, dr, 0.0, 1.0)
    place(x, hum, 0.0, 0.5)
    place(x, reverb(lp(hp(cr, 300), 2500), rt=2.2, wet=0.7, dark=2200, seed=15, tail=False), 9.0, 0.07)
    x = loop_xfade(x, 20.0, 1.6)
    save(OUT + "gym_drip.wav", match(x, old("gym_drip.wav"), mode="rms"))
print("rest done")

# ---- reveal: Dr. Sris seen in the pile. A dramatic low hit, then dissonant cellos that swell and die.
if want("reveal"):
    h = fade(src("boom/222517.mp3", 0.0, 5.4), 0.001, 1.5)
    c = fade(src("strings/405612.mp3", 0.1, 5.0), 0.3, 1.8)
    x = zeros(5.5)
    place(x, h, 0.0, 1.0); place(x, lp(c, 3000), 0.35, 0.45)
    save(OUT + "reveal.wav", fade(match(x, old("reveal.wav"), win=0.5), 0.001, 0.5))
    print("reveal")

# ---- die_knock / die_tick: the d20 hitting the tray, and the quick tick while the number flickers
# (both used to be the menu blip, pitched).
if want("dice"):
    sel = load(GAME + "\\assets\\audio\\selecting.mp3")
    k = fade(src("dice/661935.mp3", 0.025, 0.11), 0.001, 0.05)
    k2 = fade(src("dice/558204.mp3", 0.285, 0.12), 0.001, 0.05)
    x = zeros(0.14); place(x, k, 0.0, 1.0); place(x, k2, 0.0, 0.6)
    save(OUT + "die_knock.wav", match(room(x, rt=0.3, wet=0.1)[:int(0.2 * R)], sel, win=0.05, db=-2))
    t = fade(hp(src("dice/661935.mp3", 0.135, 0.06), 600), 0.001, 0.03)
    save(OUT + "die_tick.wav", match(t, sel, win=0.03, db=-6))
    print("dice")

# ---- tv_static: Mabel's freakout and the other "something is wrong with my head" moments. Analog
# TV static that creeps in muffled and opens up, louder and harsher, with the CRT's whine and hum
# under it; then it holds (the scene cuts it off or fades it out).
if want("tv_static"):
    L = 16.0
    a = src("static/546047.mp3", 2.0, L)
    b = src("static/478760.mp3", 0.5, 10.5); b = np.tile(b, 2)[:len(a)]
    h = src("static/818513.mp3", 1.0, 11.0); h = np.tile(h, 2)[:len(a)]
    t = np.arange(len(a)) / R
    rise = np.clip(t / 6.5, 0, 1)
    env_ = 0.04 + 0.96 * rise ** 2.2
    env_ *= 1 + 0.12 * np.sin(2 * np.pi * 0.37 * t) + 0.06 * np.sin(2 * np.pi * 1.9 * t)   # analog drift
    # the picture "opens up": blend from a muffled copy to the full-band static as it rises
    muff = lp(a, 900)
    st = muff * (1 - rise) + a * rise
    x = (st + 0.5 * b * rise) * env_ + 0.6 * h * (0.3 + 0.7 * rise)
    x = fade(x, 0.4, 0.3)
    ref = load(GAME + "\\_to_delete\\2026-12-23_pre_sfx_rework\\assets\\sfx\\suspense_riser_strings_version.wav")
    held = np.sqrt((x[int(7 * R):int(12 * R)] ** 2).mean())
    peak_old = np.sqrt((ref[int(4.5 * R):] ** 2).mean())     # where the old riser was loudest
    save(OUT + "tv_static.wav", x * peak_old / held * 10 ** (-3 / 20))
    print("tv_static")

# ---- coach_laugh_1..4: Coach O'Connor's old-man belly laugh, takes played back to back under his
# lines while the laugh animation runs (OLD MISER LAUGH). coach_laugh_alt_* are a second voice
# (Five Hearty Laffs) kept for comparison.
if want("coach_laugh"):
    ref = load(GAME + "\\assets\\sfx\\sniff.wav")
    for tag, f, cuts in (("", "laugh/545479.mp3", [(0.3, 2.9), (3.7, 2.8), (6.5, 2.6), (12.3, 2.9)]),
                         ("_alt", "laugh/463816.mp3", [(0.05, 2.7), (3.65, 1.75), (6.55, 1.9), (8.85, 2.2)])):
        for i, (a, d) in enumerate(cuts, 1):
            x = fade(src(f, a, d), 0.02, 0.35)
            x = hp(x, 80)
            x = reverb(x, rt=1.7, wet=0.18, pre=0.03, dark=3500, seed=60 + i)[:int((d + 0.6) * R)]
            save(OUT + f"coach_laugh{tag}_{i}.wav", fade(match(x, ref, win=0.5, db=-2), 0.001, 0.4))
    print("coach_laugh")
