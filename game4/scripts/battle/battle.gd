extends CanvasLayer
## Turn-based party battle, no dice. Numbers live in data/rpg_stats.json.
## - Six stats in points, 0 to 20 (RPG.stat(), formulas in rpg_state.gd): HP, DEFENSE, ATTACK,
##   STAMINA, INTELLECT, MANA. HP / MANA / STAMINA bars are 2 + 2 per point (50 at 20).
## - Damage = move power x (ATTACK for physical, INTELLECT for magic: x1 + 0.1 per point)
##   x (1 - target's DEFENSE: 2% + 2% per point, 50% at 20), rounded up once, at least 1.
## - No timing presses: pick a move and it does exactly what its description says.
## - MAGIC costs MANA, PHYSICAL moves can cost STAMINA. GUARD braces until your next turn (damage
##   taken x0.5, after DEFENSE) and gives back 1 STAMINA. MANA carries over between fights and
##   only a long rest or a potion refills it (RPG.rest()). Winning gives XP (RPG.give_xp).
## - Ben's LONGBOW shoots arrows from the bag (pick which in an ARROWS menu); the arrow sets the
##   power. No arrows: LONGBOW (NO ARROWS), greyed out. After a win he gets back half of the arrows
##   he shot, rounded up. Trying a lost fight again gives back the ones shot in it.
## - The box at the bottom: when it isn't your turn it shows up to four party slots (portrait, HP,
##   MANA and STAMINA bars). On your turn: portrait on the left, the menu (ACTIONS > PHYSICAL / MAGIC,
##   ITEMS, GUARD) in the middle, and a box on the right describing what's picked. Targets are
##   picked with an arrow on the stage; items can go on either side (support items start on the
##   leftmost party member, damage items on the rightmost enemy).
## - Turn order: everyone is ranked by STAMINA points once at the start of the fight (ties decided at random)
##   and numbered 1 to n; each fighter has a little numbered triangle over their head, blue for the
##   party, red for enemies, green for whoever's turn it is.
## - Sanjeev's monkey meter fills when he gets hit (+1) and when Ben provokes him (+2). Full: three
##   turns of Monkey Mode.
## - Joseph: PRAY (free) kneels with the glizzy glowing until his next turn, then a star of David
##   spins over the target and sinks into them: ENDURANCE (+25% DEFENSE) or STRENGTH (+0.25 to the
##   ATTACK and INTELLECT multipliers) for 3 of the target's turns, or 2 STAMINA back. One active
##   prayer at a time. RIZZ (3 MANA): the enemy can't attack Joseph for 3 of its turns (pops if
##   he's the last one standing). Effects show as icons with turns left, in a row with the turn
##   triangle over the fighter's head.
## - ITEMS: one item a turn doesn't use the turn up; after it you still pick a move.
## - Everyone down = try again.
##
## Controls: W/S to pick, A/D (or W/S) to move the target arrow, U/E/Enter to confirm, Q/Esc to go back a menu.

signal finished
signal _picked(index: int)

## 2.5D stage, like Paper Mario: party on the left, enemies on the right, each side staggered in
## depth (further back = higher up and smaller). [x, feet y, scale]
## Up to 4 a side (a party can be 4). Filled from the front: three use the front three spots.
const PARTY_SPOTS := [[62.0, 340.0, 0.636], [180.0, 377.0, 0.71], [298.0, 414.0, 0.784], [416.0, 452.0, 0.86]]
## Where watchers stand (a tutorial's "watchers"): the far left corner, in front of the bleachers.
const WATCH_SPOTS := [[46.0, 318.0, 0.59], [104.0, 330.0, 0.61]]
const ENEMY_SPOTS := [[640.0, 452.0, 2.7], [752.0, 418.0, 2.49], [858.0, 385.0, 2.28], [958.0, 352.0, 2.07]]
## Where the spot scales would reach zero: every spot's scale is proportional to (y - DEPTH_Y0).
const DEPTH_Y0 := 22.0
## Enemies with finished animation strips instead of a token. Strips are rows of frames, facing
## right, 100 px tall, feet 2 px above the bottom; "scale" is art px -> screen px at the front party
## spot (same as the party, 2.75), so a spot's token scale is divided by ENEMY_TO_PARTY.
## Each anim: [texture, frame width, frames, fps, loops, faces_left]; a strip drawn facing left
## (the volleyball serves) gets a sixth entry true and is mirrored on load. "moves" picks the animation per attack,
## "hit" is the frame the damage lands on. "point" plays while the other enemies attack.
const ENEMY_TO_PARTY := 3.14
const ENEMY_ART := {
	# GHOST COC (the blue room, after the mother goblin): Coach's idle, see-through, a wisp for legs.
	"ghost_coc": {
		"scale": 2.75, "height": 76.0,
		"anims": {"idle": ["res://assets/enemies/ghost_coc_idle.png", 96, [0, 1, 2, 3], 1000.0 / 220.0, true]},
	},
	"coach": {
		"scale": 2.75, "height": 76.0,
		"anims": {
			# arms crossed, breathing; sits on the floor out of breath when he goes down
			"idle": ["res://assets/enemies/coach_idle.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 250.0, true],
			"down": ["res://assets/enemies/coach_down.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 220.0, true],
			"walk": ["res://assets/enemies/coach_walk.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 110.0, true],
			# gym scene: belly laugh facing the camera (loops under his lines), and a jog (faces right)
			"laugh": ["res://assets/enemies/coach_laugh.png", 96, [0, 1, 2, 3, 4, 5], 1000.0 / 130.0, true],
			"run": ["res://assets/enemies/coach_run.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 85.0, true],
			# ball throw: ready, wind-up, arm back, whip, release (ball flies), follow-through
			"throw": ["res://assets/enemies/coach_throw.png", 128, [0, 1, 2, 3, 4, 5], 1000.0 / 110.0, false],
			# whistle to his lips while he points, blows twice
			"whistle": ["res://assets/enemies/coach_whistle.png", 96, [0, 1, 2, 3, 4, 5, 4, 3, 4, 5], 1000.0 / 140.0, false],
			"point_up": ["res://assets/enemies/coach_whistle.png", 96, [0, 1, 2, 3], 1000.0 / 140.0, false],
			"point": ["res://assets/enemies/coach_whistle.png", 96, [3, 4, 5, 4], 1000.0 / 160.0, true],
		},
		"moves": {"DODGEBALL": ["throw", 4], "WHISTLE BLAST": ["whistle", 4]},
		# whistle sounds: [frame index in the animation, sounds to pick from] (see _enemy_sfx).
		# "whistle" is WHISTLE BLAST and calling Anne in; "point_up" is pointing while the team attacks.
		"sfx": {
			"whistle": [[3, ["res://assets/sfx/whistle_blast_1.wav", "res://assets/sfx/whistle_blast_2.wav", "res://assets/sfx/whistle_blast_3.wav", "res://assets/sfx/whistle_blast_4.wav"]]],
			"point_up": [[2, ["res://assets/sfx/whistle_point_1.wav", "res://assets/sfx/whistle_point_2.wav", "res://assets/sfx/whistle_point_3.wav", "res://assets/sfx/whistle_point_4.wav"]]],
		},
	},
	# The volleyball team: tosses the ball up, jumps, spikes it (hit frame 3, ball flies on 4).
	"mabel": {
		"scale": 2.75, "height": 76.0,
		"anims": {
			# ready stance, bouncing; Kevius takes a knee with a fist up when down, Mabel sits and cries
			"idle": ["res://assets/enemies/mabel_idle.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 250.0, true],
			"down": ["res://assets/enemies/mabel_down.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 220.0, true],
			"walk": ["res://assets/enemies/mabel_walk.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 110.0, true],
			# worried, scared sprint off screen when STAR PLAYER shows up
			"serve": ["res://assets/enemies/mabel_serve.png", 96, [0, 1, 2, 3, 4, 5], 1000.0 / 120.0, false, true],
			# gym encounter: chilling with hands behind her back (faces the camera), freaking out (loop),
			# snapping back upright at the whistle (plays once, ends standing), and a sprint (faces right)
			"stand": ["res://assets/enemies/mabel_stand.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 300.0, true],
			"freak": ["res://assets/enemies/mabel_freak.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 170.0, true],
			"freak_end": ["res://assets/enemies/mabel_freak.png", 96, [4, 5], 1000.0 / 200.0, false],
			"run": ["res://assets/enemies/mabel_run.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 75.0, true],
			# warming up with Kevius at the volleyball bin: forearm bump, faces right (no ball drawn)
			"warmup": ["res://assets/enemies/mabel_warmup.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 160.0, true],
			# cut down by the Warden in the gym: on her back in a pool of blood (tools/build_warden_victims.py)
			"dead": ["res://assets/enemies/mabel_dead.png", 96, [0], 1.0, false],
			# Memory Unlock (tools/build_memory_unlock.py): on their knees convulsing (arched / clutching
			# the head, alternated), collapsed on the floor, getting back up on one knee
			"kneel": ["res://assets/enemies/mabel_kneel.png", 96, [0, 1], 7.0, true],
			"collapse": ["res://assets/enemies/mabel_collapse.png", 96, [0], 1.0, false],
			"getup": ["res://assets/enemies/mabel_getup.png", 96, [0], 1.0, false],
			# Throat cut by the Warden (tools/build_bleed.py): hand to the neck, both hands on it,
			# staggering, slumped on the knees, lying on the side (the scene steps through the frames)
			"bleed": ["res://assets/enemies/mabel_bleed.png", 96, [0, 1, 2, 3, 4], 1.0, false],
			# fleeing when Anne Hacket walks in: panicked sprint, faces right
			"run_scared": ["res://assets/enemies/mabel_run_scared.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 75.0, true],
		},
		"moves": {"SPIKE": ["serve", 4]},
	},
	# Dr. Godwin, the shopkeeper in his physics room (assets/enemies/source/godwin): facing the camera,
	# hands together in front of his leather apron, breathing. Stands behind his counter, not a fighter.
	"bunn": {"scale": 2.75, "height": 60.0, "anims": {"idle": ["res://assets/enemies/bunn_stand.png", 96, [0, 1, 2, 3], 1000.0 / 420.0, true]}},
	"godwin": {
		"scale": 2.75, "height": 71.0,
		"anims": {
			"idle": ["res://assets/enemies/godwin_stand.png", 96, [0, 1, 2, 3], 1000.0 / 380.0, true],
		},
	},
	"kevius": {
		"scale": 2.75, "height": 76.0,
		"anims": {
			# ready stance, bouncing; Kevius takes a knee with a fist up when down, Mabel sits and cries
			"idle": ["res://assets/enemies/kevius_idle.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 250.0, true],
			"down": ["res://assets/enemies/kevius_down.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 220.0, true],
			"walk": ["res://assets/enemies/kevius_walk.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 110.0, true],
			# relaxed, facing the camera, breathing; used while Joseph talks to him
			"stand": ["res://assets/enemies/kevius_stand.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 300.0, true],
			"serve": ["res://assets/enemies/kevius_serve.png", 96, [0, 1, 2, 3, 4, 5], 1000.0 / 120.0, false, true],
			# warming up with Mabel at the volleyball bin: overhead set, faces LEFT (no ball drawn)
			"warmup": ["res://assets/enemies/kevius_warmup.png", 96, [0, 1, 2, 3, 2, 1], 1000.0 / 160.0, true],
			# fleeing when Anne Hacket walks in: panicked sprint, faces right
			"run_scared": ["res://assets/enemies/kevius_run_scared.png", 96, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 75.0, true],
	# cut down by the Warden in the gym: on his back in a pool of blood (tools/build_warden_victims.py)
			"dead": ["res://assets/enemies/kevius_dead.png", 96, [0], 1.0, false],
			# Memory Unlock (tools/build_memory_unlock.py): on their knees convulsing (arched / clutching
			# the head, alternated), collapsed on the floor, getting back up on one knee
			"kneel": ["res://assets/enemies/kevius_kneel.png", 96, [0, 1], 7.0, true],
			"collapse": ["res://assets/enemies/kevius_collapse.png", 96, [0], 1.0, false],
			"getup": ["res://assets/enemies/kevius_getup.png", 96, [0], 1.0, false],
			# Throat cut by the Warden (tools/build_bleed.py): hand to the neck, both hands on it,
			# staggering, slumped on the knees, lying on the side (the scene steps through the frames)
			"bleed": ["res://assets/enemies/kevius_bleed.png", 96, [0, 1, 2, 3, 4], 1.0, false],
		},
		"moves": {"SERVE": ["serve", 4]},
	},
	# THE WARDEN: the silver-armoured knight in the purple cape (Martin's reference; tools/build_warden.py).
	# 176 x 130 frames (room for the raised sword and the lunge), feet 2 px above the bottom, faces right.
	# Scale 2.27: 85 px helmet to soles x 2.27 = 193 px -> about 5'6" (Martin, 2026-12-29: he's Martin in
	# armour, so a little taller than Martin's 5'4"; party_member.gd's ~2.92 px per inch).
	"warden": {
		"scale": 2.27, "height": 84.0,
		"anims": {
			"idle": ["res://assets/enemies/warden_idle.png", 176, [0, 1, 2, 1], 1000.0 / 320.0, true],
			# one full stride of a normal walk from the video, legs alternating
			"walk": ["res://assets/enemies/warden_walk.png", 176, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 1000.0 / 100.0, true],
			# one-handed, one motion: sword low, point forward, up, overhead, the cut, held out
			"slash": ["res://assets/enemies/warden_slash.png", 176, [0, 0, 1, 2, 3, 4, 5, 6, 7, 7, 7, 7, 7, 7], 1000.0 / 80.0, false],
			# looking round over the bodies (tools/build_warden_look.py): head down, turning to us, looking
			# down behind him, straight again. Stepped by hand in the story, not played.
			"look": ["res://assets/enemies/warden_look.png", 176, [0, 1, 2, 3], 1.0, false],
		},
	},
	# STAR PLAYER (Anne Hacket): Coach O'Connor's last resort once the team is down. Strips are
	# 150 px tall (feet 2 px above the bottom, hence "offset"; the headroom is for Coach held overhead); normal Anne is 76 px, hulked out ~100.
	"star": {
		"scale": 2.75, "height": 108.0, "offset": -75.0,
		"anims": {
			"walk_in": ["res://assets/enemies/anne_walk.png", 128, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 170.0, true],
			"stand": ["res://assets/enemies/star_transform.png", 128, [0], 1.0, false],
			# hunches, swells, rips the jersey, roars in a double-biceps flex
			"transform": ["res://assets/enemies/star_transform.png", 128, [0, 0, 1, 2, 3, 4, 5, 6, 7, 7, 7, 7], 1000.0 / 260.0, false],
			"idle": ["res://assets/enemies/star_idle.png", 128, [0, 1, 2, 3, 2, 1], 1000.0 / 250.0, true],
			"walk": ["res://assets/enemies/star_walk.png", 128, [0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 120.0, true],
			# crouch, jump, cock the arm, SPIKE (frame 3), land, stand
			"spike": ["res://assets/enemies/star_spike.png", 128, [0, 1, 2, 3, 4, 5], 1000.0 / 130.0, false],
			# fists up, wind up, step in, big right hook (frame 3), follow through, back to stance; no ball
			"punch": ["res://assets/enemies/star_punch.png", 128, [0, 1, 2, 3, 3, 4, 5], 1000.0 / 110.0, false],
			"down": ["res://assets/enemies/star_down.png", 128, [0, 1, 2, 3, 2, 1], 1000.0 / 220.0, true],
			# grabs Coach, lifts him, swallows him, pats her stomach (Coach is drawn in, on her left)
			"eat": ["res://assets/enemies/star_eat.png", 220, [0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5], 1000.0 / 300.0, false],
		},
		"moves": {"MEGA SPIKE": ["spike", 3], "SHOCKWAVE SPIKE": ["spike", 3]},
	},
	# Dr. Monkey, the jungle boss, a were-monkey 1.7x the cast's size (160 x 170 frames, feet 3 px above the bottom,
	# hence "offset"; tools/build_dr_monkey.py, Diffus sheets in assets/enemies/source/dr_monkey):
	# a gorilla crouch with a banana, knuckle walk, chest bang (hit on the arms-up roar), the monkey dance,
	# a jumping ground pound (hit on the slam), a banana throw (hit on the follow-through).
	"dr_monkey": {
		"scale": 2.75, "height": 109.0, "offset": -85.0,
		"anims": {
			"idle": ["res://assets/enemies/dr_monkey_idle.png", 160, [0, 1, 2, 1], 1000.0 / 380.0, true],
			"walk": ["res://assets/enemies/dr_monkey_walk.png", 160, [0, 1, 2, 3], 1000.0 / 140.0, true],
			"chest_bang": ["res://assets/enemies/dr_monkey_chest_bang.png", 160, [0, 1, 2, 1, 2, 1, 2, 3, 3, 3], 1000.0 / 130.0, false],
			"dance": ["res://assets/enemies/dr_monkey_dance.png", 160, [0, 1, 2, 3, 0, 1, 2, 3], 1000.0 / 200.0, false],
			"pound": ["res://assets/enemies/dr_monkey_pound.png", 160, [0, 0, 1, 2, 3, 3, 3, 0], 1000.0 / 110.0, false],
			"throw": ["res://assets/enemies/dr_monkey_throw.png", 160, [0, 1, 1, 2, 3, 3], 1000.0 / 120.0, false],
			"punch": ["res://assets/enemies/dr_monkey_punch.png", 160, [0,1,2,2,2,3], 1000.0/110.0, false],
			# DIVERSITY DAY (diversity_day.gd): she leaps for the screen's cord, yanks it down, points and lectures
			"present_jump": ["res://assets/enemies/dr_monkey_present.png", 160, [0], 1.0, false],
			"present_pull": ["res://assets/enemies/dr_monkey_present.png", 160, [1], 1.0, false],
			"present_point": ["res://assets/enemies/dr_monkey_present.png", 160, [2,2,3,3,3,2], 1000.0/260.0, true],
			"eat": ["res://assets/enemies/dr_monkey_eat.png", 160, [0,0,1,2,1,2,1,2,3,3,3], 1000.0/220.0, false],
			"chest_punch": ["res://assets/enemies/dr_monkey_chest_punch.png", 160, [0,1,2,1,2,1,2,3,3,4,5,6,6,6,7], 1000.0/120.0, false],
			"hurt": ["res://assets/enemies/dr_monkey_hurt.png", 160, [0], 1.0, false],
			"down": ["res://assets/enemies/dr_monkey_down.png", 160, [0, 1, 2, 1], 1000.0 / 300.0, true],
			# her floor show in the jungle: beat the chest and roar, then dance, over and over
			"show": ["res://assets/enemies/dr_monkey_show.png", 160, [0, 1, 2, 1, 2, 1, 2, 3, 3, 3, 4, 5, 6, 7, 4, 5, 6, 7], 1000.0 / 170.0, true],
		},
		"moves": {"BANANA THROW": ["throw", 4], "GROUND POUND": ["pound", 4], "CHEST BEAT": ["chest_punch", 11],
			"MONKEY DANCE": ["dance", 7], "GORILLA RUSH": ["punch", 2]},
	},
	# The tunnel goblins (tools/build_goblin_tunnel.py): a dagger-ready crouch, a lunging STAB (hit on
	# frame 2), the nurse goblin's run to walk up and back. "dance" and "run_bag" are the thief in the
	# dirt tunnel, bopping with the stolen sack and getting away with it over his back.
	# Titan (the Goodwill, Martin 2026-12-28): in the turn-based half he's still Martin's drawing, a
	# cutout that doesn't move (assets/brawler/titan/cutout.png, 340x230, feet on the bottom edge). He
	# only comes alive in the beat 'em up (brawler.gd _comic_intro).
	"titan": {
		"scale": 1.15, "height": 230.0, "offset": -115.0,
		"anims": {
			"idle": ["res://assets/brawler/titan/cutout.png", 340, [0], 1.0, true],
		},
		"moves": {"FLEX SLAM": ["idle", 0], "BIG PUNCH": ["idle", 0]},
	},
	"goblin": {
		"scale": 2.75, "height": 44.0,
		"anims": {
			"idle": ["res://assets/enemies/goblin_idle.png", 96, [0, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/goblin_walk.png", 96, [0, 1, 2, 3], 1000.0 / 90.0, true],
			"stab": ["res://assets/enemies/goblin_stab.png", 96, [0, 1, 2, 3, 4], 1000.0 / 110.0, false],
			"hurt": ["res://assets/enemies/goblin_hurt.png", 96, [0], 1.0, false],
			"down": ["res://assets/enemies/goblin_down.png", 96, [0], 1.0, false],
			"dance": ["res://assets/enemies/goblin_dance.png", 96, [0, 1, 0, 2, 3, 1, 3, 2], 1000.0 / 190.0, true],
			"run_bag": ["res://assets/enemies/goblin_run_bag.png", 96, [0, 1, 2, 3], 1000.0 / 80.0, true],
		},
		"moves": {"STAB": ["stab", 2]},
	},
	# The goblins' mother (the blue room boss), from Martin's reference: tools/build_mother_goblin.py.
	# Ben & Sanjeev's AI master computer (tools/build_master_computer.py): arms sway, CLAW SLAM brings the upper
	# arms crashing down (hit on frame 3), SYSTEM SHOCK arcs bolts off the screen (hit on frame 2); "down" is the
	# wreck, screen smashed, arms dead, sparking.
	"ai_computer": {
		"scale": 2.75, "height": 70.0,
		"anims": {
			"idle": ["res://assets/enemies/ai_computer_idle.png", 128, [0, 1, 2, 3], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/ai_computer_walk.png", 128, [0, 1, 2, 3], 1000.0 / 110.0, true],
			"slam": ["res://assets/enemies/ai_computer_slam.png", 128, [0, 1, 2, 3, 4, 5], 1000.0 / 140.0, false],
			"shock": ["res://assets/enemies/ai_computer_shock.png", 128, [0, 1, 2, 3, 2, 3, 4], 1000.0 / 120.0, false],
			"hurt": ["res://assets/enemies/ai_computer_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/ai_computer_down.png", 128, [0, 1, 2, 3], 1000.0 / 160.0, true],
		},
		"moves": {"CLAW SLAM": ["slam", 3], "SYSTEM SHOCK": ["shock", 2]},
	},
	# DERA (the pickle room): Joseph's pissed-off roommate, soaked in pickle brine, a giant gold L chain
	# (tools/build_dera.py, originals in assets/enemies/source/dera). Faces right; wades in the juice.
	"dera": {
		"scale": 2.75, "height": 70.0,
		"anims": {
			"idle": ["res://assets/enemies/dera_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/dera_walk.png", 128, [0, 1, 2, 3], 1000.0 / 120.0, true],
			"punch": ["res://assets/enemies/dera_punch.png", 128, [0, 1, 2, 3], 1000.0 / 130.0, false],
			"throw": ["res://assets/enemies/dera_throw.png", 128, [0, 1, 2, 2], 1000.0 / 150.0, false],
			"hurt": ["res://assets/enemies/dera_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/dera_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
			"arms": ["res://assets/enemies/dera_arms.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
		},
		"moves": {"ANGRY PUNCH": ["punch", 2], "PICKLE TOSS": ["throw", 2]},
	},
	# MECHA KIRTI (floor 3 boss): suit and tie, mech arms, an arm cannon, tank treads (tools/build_mecha_kirti.py,
	# originals in assets/enemies/source/mecha_kirti). 160 x 120 frames, facing right.
	"mecha_kirti": {
		"scale": 2.75, "height": 84.0,
		"anims": {
			"idle": ["res://assets/enemies/mecha_kirti_idle.png", 160, [0, 1, 2, 1], 1000.0 / 280.0, true],
			"walk": ["res://assets/enemies/mecha_kirti_walk.png", 160, [0, 1], 1000.0 / 140.0, true],
			"cannon": ["res://assets/enemies/mecha_kirti_cannon.png", 160, [0, 1, 1, 2, 2, 3], 1000.0 / 130.0, false],
			"hurt": ["res://assets/enemies/mecha_kirti_hurt.png", 160, [0], 1.0, false],
			"down": ["res://assets/enemies/mecha_kirti_down.png", 160, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"ARM CANNON": ["cannon", 3]},
	},
	# KIRTINATOR (Act I): Joseph's cyborg, on the party's side (kirti_moves.gd) and on the map (the vat, his RC car).
	# tools/build_kirtinator.py, originals in assets/enemies/source/kirtinator. 128 x 100 frames, facing right.
	"kirtinator": {
		"scale": 3.0, "height": 78.0,
		"anims": {
			"idle": ["res://assets/enemies/kirtinator_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/kirtinator_stand.png", 128, [0], 1.0, true],
			"punch": ["res://assets/enemies/kirtinator_punch.png", 128, [0, 1, 2], 10.0, false],
			"laser": ["res://assets/enemies/kirtinator_laser.png", 128, [0], 1.0, false],
			# VISOR LASER, animated (tools/build_kirtinator_laser_anim.py): wind-up and charge, fire (flicker), cool-down
			"laser_charge": ["res://assets/enemies/kirtinator_laser_anim.png", 128, [0, 1, 2], 7.0, false],
			"laser_fire": ["res://assets/enemies/kirtinator_laser_anim.png", 128, [3, 4], 16.0, true],
			"laser_cool": ["res://assets/enemies/kirtinator_laser_anim.png", 128, [5], 1.0, false],
			"down": ["res://assets/enemies/kirtinator_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
			"stand": ["res://assets/enemies/kirtinator_stand.png", 128, [0], 1.0, true],
			"transform": ["res://assets/enemies/kirtinator_transform.png", 128, [0, 1, 2, 3], 6.0, false],
			"untransform": ["res://assets/enemies/kirtinator_transform.png", 128, [3, 2, 1, 0], 6.0, false],
			"car": ["res://assets/enemies/kirtinator_car.png", 128, [0, 1], 8.0, true],
		},
		"moves": {},
	},
	# ROBO KIRTI (floor 3 boss): hoodie, grin mask, robot arms, six scythe spider legs (tools/build_robo_kirti.py,
	# originals in assets/enemies/source/robo_kirti). 160 x 120 frames, facing right.
	"robo_kirti": {
		"scale": 2.75, "height": 86.0,
		"anims": {
			"idle": ["res://assets/enemies/robo_kirti_idle.png", 160, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/robo_kirti_walk.png", 160, [0, 1], 1000.0 / 130.0, true],
			"slash": ["res://assets/enemies/robo_kirti_slash.png", 160, [0, 1, 1, 2, 3, 3], 1000.0 / 110.0, false],
			"hurt": ["res://assets/enemies/robo_kirti_hurt.png", 160, [0], 1.0, false],
			"down": ["res://assets/enemies/robo_kirti_down.png", 160, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"SCYTHE LEGS": ["slash", 3]},
	},
	# The floor 3 robot people (regular enemies, tools/build_floor3_bots.py, originals in assets/enemies/source/<bot>).
	"firbot": {
		"scale": 2.75, "height": 68.0,
		"anims": {
			"idle": ["res://assets/enemies/firbot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/firbot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 120.0, true],
			"attack": ["res://assets/enemies/firbot_attack.png", 128, [0, 1, 1, 2, 2], 1000.0 / 140.0, false],
			"hurt": ["res://assets/enemies/firbot_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/firbot_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"ROBOT PUNCH": ["attack", 3]},
	},
	"irtijbot": {
		"scale": 2.75, "height": 68.0,
		"anims": {
			"idle": ["res://assets/enemies/irtijbot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/irtijbot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 120.0, true],
			"attack": ["res://assets/enemies/irtijbot_attack.png", 128, [0, 1, 1, 2, 2], 1000.0 / 140.0, false],
			"hurt": ["res://assets/enemies/irtijbot_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/irtijbot_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"WRENCH SMASH": ["attack", 3]},
	},
	"jakebot": {
		"scale": 2.75, "height": 68.0,
		"anims": {
			"idle": ["res://assets/enemies/jakebot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/jakebot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 120.0, true],
			"attack": ["res://assets/enemies/jakebot_attack.png", 128, [0, 1, 1, 2, 2], 1000.0 / 140.0, false],
			"hurt": ["res://assets/enemies/jakebot_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/jakebot_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"UPPERCUT": ["attack", 3]},
	},
	"jamesbot": {
		"scale": 2.75, "height": 68.0,
		"anims": {
			"idle": ["res://assets/enemies/jamesbot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/jamesbot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 120.0, true],
			"attack": ["res://assets/enemies/jamesbot_attack.png", 128, [0, 1, 1, 2, 2], 1000.0 / 140.0, false],
			"hurt": ["res://assets/enemies/jamesbot_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/jamesbot_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"ROBO HOOK": ["attack", 3]},
	},
	"kimreybot": {
		"scale": 2.75, "height": 68.0,
		"anims": {
			"idle": ["res://assets/enemies/kimreybot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 260.0, true],
			"walk": ["res://assets/enemies/kimreybot_idle.png", 128, [0, 1, 2, 1], 1000.0 / 120.0, true],
			"attack": ["res://assets/enemies/kimreybot_attack.png", 128, [0, 1, 1, 2, 2], 1000.0 / 140.0, false],
			"hurt": ["res://assets/enemies/kimreybot_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/kimreybot_down.png", 128, [0, 1, 2, 1], 1000.0 / 300.0, true],
		},
		"moves": {"EYE LASER": ["attack", 3]},
	},
	# Sanjeev's three guardian spirits (he picks one; tools/build_spirits.py). Not fighters yet: how they
	# join a fight is Martin's call. 144 x 110 frames, floating, facing right.
	"spirit_imaan": {
		"scale": 2.75, "height": 76.0,
		"anims": {
			"idle": ["res://assets/enemies/spirit_imaan_idle.png", 144, [0, 1], 1000.0 / 600.0, true],
			"cast": ["res://assets/enemies/spirit_imaan_cast.png", 144, [0, 1, 2, 2, 3, 3, 3], 1000.0 / 150.0, false],
		},
	},
	"spirit_katherine": {
		"scale": 2.75, "height": 76.0,
		"anims": {
			"idle": ["res://assets/enemies/spirit_katherine_idle.png", 144, [0, 1], 1000.0 / 600.0, true],
			"cast": ["res://assets/enemies/spirit_katherine_cast.png", 144, [0, 1, 2, 2, 3, 3, 3], 1000.0 / 150.0, false],
		},
	},
	"spirit_magna_carta": {
		"scale": 2.75, "height": 76.0,
		"anims": {
			"idle": ["res://assets/enemies/spirit_magna_carta_idle.png", 144, [0, 1], 1000.0 / 600.0, true],
			"cast": ["res://assets/enemies/spirit_magna_carta_cast.png", 144, [0, 1, 2, 2, 3, 3, 3], 1000.0 / 150.0, false],
		},
	},
	"mother_goblin": {
		"scale": 2.75, "height": 100.0,
		"anims": {
			"idle": ["res://assets/enemies/mother_goblin_idle.png", 128, [0, 1], 1000.0 / 700.0, true],
			"walk": ["res://assets/enemies/mother_goblin_walk.png", 128, [0, 1, 2, 3], 1000.0 / 200.0, true],
			"slam": ["res://assets/enemies/mother_goblin_slam.png", 128, [0, 1, 2, 3, 4], 1000.0 / 170.0, false],
			"stomp": ["res://assets/enemies/mother_goblin_stomp.png", 128, [0, 1, 2, 3, 4], 1000.0 / 170.0, false],
			"swipe": ["res://assets/enemies/mother_goblin_swipe.png", 128, [0, 1, 2], 1000.0 / 160.0, false],
			"flop": ["res://assets/enemies/mother_goblin_flop.png", 128, [0, 1, 2, 3, 4], 1000.0 / 170.0, false],
			"puke": ["res://assets/enemies/mother_goblin_puke.png", 128, [0, 1, 2, 3], 1000.0 / 220.0, false],
			"hurt": ["res://assets/enemies/mother_goblin_hurt.png", 128, [0], 1.0, false],
			"down": ["res://assets/enemies/mother_goblin_down.png", 128, [0], 1.0, false],
		},
		"moves": {"SWIPE": ["swipe", 1], "SLAM": ["slam", 2], "STOMP": ["stomp", 2], "BELLY FLOP": ["flop", 2], "ACID PUKE": ["puke", 1]},
	},
}
## Where STAR PLAYER stands (between the front and middle enemy spots), where she walks in from,
## and the back corner Coach O'Connor runs to once she's out. [x, feet y, depth scale]
const STAR_SPOT := [720.0, 432.0, 2.575]
const STAR_ENTRY := Vector2(1120.0, 432.0)
const COACH_CORNER := [985.0, 350.0, 2.06]
## In the "eat" strip Coach stands this many art px to her side (left, once she faces the party).
const EAT_COACH_DX := 85.0
## Where the back wall meets the floor, and the vanishing point of the floor boards.
const HORIZON_Y := 330.0
const VANISH := Vector2(512, 40)
const HP_COLOR := Color(0.9, 0.22, 0.2)
const MANA_COLOR := Color(0.35, 0.55, 1.0)
const STA_COLOR := Color(0.3, 0.85, 0.4)
const BOX_Y := 466.0
const BOX_H := 128.0
const PARTY_COLOR := Color(0.35, 0.6, 1.0)
const ENEMY_COLOR := Color(0.95, 0.35, 0.3)
const TURN_COLOR := Color(0.35, 1.0, 0.45)
## GRAVITY WELL (fx_gravity_well.png, tools: assets/fx/source/gravity_well/): 4 frames of GW_W x GW_H,
## ring centre (the target's feet) on row GW_FLOOR. Played [frame, seconds]; the slam lands on GW_SLAM.
## A pinned fighter keeps the last GW_LOOP_FRAMES frames (the fading ring) pulsing under their feet.
const GW_W := 96
const GW_FRAMES := 4
const GW_FLOOR := 88.0
const GW_SEQ := [[0, 0.12], [1, 0.16], [2, 0.38], [3, 0.2]]
const GW_SLAM := 2
const GW_LOOP_FRAMES := 1
const PIN_COLOR := Color(0.8, 0.45, 1.0)
## How a PINNED fighter is squished (x, y) for as long as the pin lasts.
const PIN_SQUISH := Vector2(1.08, 0.8)
const PIN_LINE_COLORS := [Color(1.0, 0.96, 1.0), Color(0.88, 0.67, 1.0), Color(0.8, 0.45, 1.0)]
## The NIGHT SHIFT look (menu option A): battle_hud.gd draws the whole battle UI from this script's
## state; the old blue windows, stage HP bars and turn triangles stay built but are never shown.
const NIGHT := true
## Plays under the victory screen (once, no loop). Lower is quieter.
const VICTORY_SONG := preload("res://assets/audio/victory_song.ogg")
const VICTORY_SONG_DB := -14.0
## Seconds of the song (fading in) before the victory screen opens; the cut starts this early.
const VICTORY_SONG_LEAD := 2.0

var battle_id := "gym"
## Lines said once the fight is up, before the first turn, in place of the battle's own "intro"
## (the story fills these in when they depend on who's leading: the mother goblin's).
var intro_lines: Array = []
## The GSSM level that started the battle (for its dialogue).
var level: Node

var data: Dictionary
var party: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
## Everyone, fastest first. Fixed for the whole fight.
var order: Array[Dictionary] = []
var _current: Dictionary = {}
var monkey_meter := 0
var monkey_turns := 0
var round_no := 0
# STAR PLAYER (the gym's second phase, "boss" in the battle's data)
var _boss_done := false
var _phase2_done := false
var _outro_done := false
## Kirtinator, behind Joseph (kirti_moves.gd), once he's online.
var kirti_node: AnimatedSprite2D = null
## Sanjeev's guardian spirit, hovering over him for the whole fight (once he's picked one).
var spirit_hover: AnimatedSprite2D = null
var _grunt_hits := {}   # party id -> the round a grunt last went for them (_grunt_victim)
var _eat_pending := false
var _feast_pending := {}       # Dr. Monkey just dropped low: she eats her banana pile between turns
var _finale_pending := false   # Dr. Monkey hit 0 after her feast: DIVERSITY DAY next (diversity_day.gd)
var _eaten := false
var _brawl_fizzles := 0       # attacks that did nothing in a "brawler" fight (_brawl_fizzle)
var _brawl_pending := false    # enough of them: Martin transforms after this turn (_brawl)
var _brawl_round_hit := -1     # the last round anyone hit him in ("comic": "YOU SCARED?" if not this one)
var _coach: Dictionary = {}
var _bonus_xp := 0
## Arrows shot this fight: item name -> count (half come back after a win).
var _arrows_shot: Dictionary = {}

var _bg: TextureRect
## The drawn floor, and how far (screen px) the camera has slid it with the wall during a pan.
var _floor: Node2D
var _floor_dx := 0.0
## The level's battle music (set by the level): paused while STAR PLAYER makes her entrance.
var music: AudioStreamPlayer = null
var _stage: Node2D
## A battle with "wade" ({"h": screen px at the front spot, "line": [r, g, b]}) is fought standing in something (the pickle room:
## shin deep in pickle juice). Every fighter's sprite is cut off "h" px (less further back) over their feet, with a pale
## waterline where it goes in and a ripple ring round them, following them as they move.
const WADE_SHADER := """shader_type canvas_item;
uniform float cut_y = 100000.0;
uniform vec4 line_col : source_color = vec4(0.84, 0.86, 0.6, 1.0);
varying float wy;
void vertex() {
	wy = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}
void fragment() {
	if (wy > cut_y + 1.0) {
		discard;
	}
	if (wy > cut_y - 2.0 && COLOR.a > 0.0) {
		COLOR.rgb = mix(COLOR.rgb, line_col.rgb, 0.55);
	}
}
"""
var _waders: Array = []   # [root (feet at its position), sprite, its material, ripple ring]
var _log: Label
var _turn_label: Label
# bottom box: party slots (not your turn) / portrait + menu + description (your turn)
var _slots: Array[Dictionary] = []
var _turn_box: Control
var _turn_portrait: Control
var _turn_name: Label
var _turn_bars: Dictionary = {}
var _menu_title: Label
var _menu_labels: Array[Label] = []
var _desc_title: Label
var _menu_desc: Label
var _desc_cost: Label
var _status: Label
## The classic blue look (Blue): the windows behind the menus, the menu trail and the cursor.
var _status_win: Blue.Win
var _turn_tab: Blue.Win
var _log_win: Blue.Win
var _who_win: Control
var _menu_win: Control
var _menu_tab: Blue.Win
var _parent_win: Control
var _desc_win: Control
var _desc_tab: Blue.Win
var _sel_win: Blue.Win
var _cursor: Blue.Painter
var _menu_costs: Array[Label] = []
var _back_label: Label
var _menu_trail: Array = []       # [{title, opts, index}] of the menus picked on the way here
var _boost: Dictionary = {}
var _turn_tab_text := "-"       # what the boost painter shows: {} or {"n", "act", "target"}
const MENU_ROWS := 4
const WHO_RECT := Rect2(8, 456, 256, 138)
var _boost_box: Control
var _boost_total: Label
var _boost_dmg: Label
var _boost_lines: Label
## The move being aimed (target picking shows what it will do to each target).
var _aiming: Dictionary = {}
var _arrow: Node2D
var _choosing := ""            # "", "menu" or "target"
var _can_back := false
var _options: Array = []
var _index := 0
var _targets: Array[Dictionary] = []
var _hit_sfx: AudioStreamPlayer
## The big moments of the gym fight: STAR PLAYER landing, eating Coach, her punch.
var _heavy_sfx: AudioStreamPlayer
## Joseph's prayer waiting to land at the start of his next turn: {"prayer": {...}, "target": c}.
var _prayer: Dictionary = {}
## Used this turn's free item already (ITEMS greys out until the next turn).
var _item_used := false
## Kirtinator acted this turn (one of his moves a turn is free: Joseph still gets his own action after it).
var _kirti_used := false
## Party member ids who've used their SPECIAL this fight (once a fight each).
var _specials_used := {}
## Lesson (data["lesson"] -> rpg_stats.json "lessons"): steps still to come; the one option the
## player may pick right now; the stat charts overlay and the highlight frames.
var _lesson: Array = []
var _lesson_done := false
var _lesson_only := ""
var _charts: Control = null
var _chart_nodes: Array = []
var _highlights: Array = []
var _preview_on := false
## Between a "free" step and the end of that turn the player picks anything (items aside).
var _lesson_free := false
## Watchers standing at the back: id -> {"node", "spot"}.
var _watchers: Dictionary = {}
## Name of the last move a party member used (for lesson branches).
var _last_move := ""
## Story lines waiting for the end of the turn (data["events"]), and the events already used.
var _event_queue: Array = []
var _events_done: Dictionary = {}
## The gym's chained exit door (shown when the camera pans to it).
var _door: Sprite2D = null
var _pray_glow: Node2D = null
## NIGHT: the HUD, what an enemy is about to do ({"atk", "t", "dmg"}), which ACTIONS tab a lesson
## preview is on, whether the party band shows, and the lesson frames the HUD pulses.
var _hud: Control = null
var _enemy_aim: Dictionary = {}
var _preview_kind := ""
var _show_band := true
var _hud_frames: Array = []
var _hud_hidden := false


func _ready() -> void:
	add_to_group(&"battle")   # the phone controls move up and fade while a battle is on
	layer = 6
	data = RPG.stats["battles"][battle_id]
	_build()
	_setup()
	_run()


# ------------------------------------------------------------------ building

func _build() -> void:
	var tex: Texture2D = load(data.get("bg", "res://assets/gssm/bg_gym.png"))
	var at := AtlasTexture.new()
	at.atlas = tex
	var bx := clampf(float(data.get("bg_x", 0)) / 4.0, 0.0, tex.get_width() - 256.0)
	at.region = Rect2(bx, 0, 256, 150)
	_bg = TextureRect.new()
	_bg.texture = at
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Only the back wall shows; the floor is drawn in perspective on top of it.
	_bg.position = Vector2(0, HORIZON_Y - 448.0)
	_bg.size = Vector2(1024, 600)
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_bg)
	var floor_node := Node2D.new()
	floor_node.draw.connect(_draw_floor.bind(floor_node))
	add_child(floor_node)
	_floor = floor_node
	# "props": pictures stood at the back of the floor behind the fight (the hot girl's cutout at
	# Titan's), drawn over the floor so their feet show: {"tex", "x" (screen px, its middle),
	# "y" (screen px, its feet), "scale"}
	# ("frames": looped at "fps", like the hot girl's idle)
	for pr: Dictionary in data.get("props", []):
		var ptex: Texture2D = load(String(pr["tex"]))
		var ps: Node2D
		if pr.has("frames"):
			var sf := SpriteFrames.new()
			sf.set_animation_speed(&"default", float(pr.get("fps", 4)))
			for fp: String in pr["frames"]:
				sf.add_frame(&"default", load(fp))
			var an := AnimatedSprite2D.new()
			an.sprite_frames = sf
			an.offset = Vector2(0, -ptex.get_height() / 2.0)
			an.play()
			ps = an
		else:
			var still := Sprite2D.new()
			still.texture = ptex
			still.offset = Vector2(0, -ptex.get_height() / 2.0)
			ps = still
		ps.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ps.scale = Vector2.ONE * float(pr.get("scale", 1.0))
		ps.position = Vector2(float(pr["x"]), float(pr["y"]))
		add_child(ps)
	_stage = Node2D.new()
	add_child(_stage)

	# the top line: whose turn it is on a tab, what's happening, and the bag
	_log_win = Blue.window(self, Rect2(14, 20, 676, 44))
	_log = _label(Vector2(10, 0), Vector2(656, 44), 20, _log_win)
	_turn_tab = Blue.window(self, Rect2(30, 2, 200, 30), Blue.TAB)
	_turn_label = _label(Vector2(0, 0), Vector2(200, 30), 20, _turn_tab)
	_turn_label.add_theme_color_override("font_color", Blue.GOLD)
	_status_win = Blue.window(self, Rect2(700, 20, 310, 44))
	Blue.painter(_status_win, _draw_status, Rect2(0, 0, 310, 44))
	_build_box()

	_status = _label(Vector2(680, 18), Vector2(330, 24), 11)
	_status.visible = false

	# the target cursor: the menu hand, its fingertip at the node's origin
	_arrow = Node2D.new()
	var hand := Sprite2D.new()
	hand.texture = Blue.hand_texture()
	hand.centered = false
	hand.offset = -Blue.HAND_TIP
	_arrow.add_child(hand)
	_arrow.z_index = 950
	_arrow.visible = false
	add_child(_arrow)

	_hit_sfx = AudioStreamPlayer.new()
	_hit_sfx.stream = load("res://assets/sfx/battle_hit.wav")
	_hit_sfx.volume_db = -4.0
	add_child(_hit_sfx)
	_heavy_sfx = AudioStreamPlayer.new()
	_heavy_sfx.stream = load("res://assets/sfx/heavy_impact.wav")
	_heavy_sfx.volume_db = -2.0
	add_child(_heavy_sfx)
	if NIGHT:
		for n: CanvasItem in [_log_win, _turn_tab, _status_win, _arrow, _turn_box]:
			n.modulate.a = 0.0
		for sl in _slots:
			(sl["panel"] as CanvasItem).modulate.a = 0.0
			(sl["tab"] as CanvasItem).modulate.a = 0.0
		_hud = preload("res://scripts/battle/battle_hud.gd").new()
		_hud.bt = self
		add_child(_hud)


## A stat gauge in the blue style: the tag, "6/8" and a framed bar. Returns the dict _set_bar fills.
func _bar(parent: Control, pos: Vector2, w: float, tag: String, color: Color) -> Dictionary:
	var b := {"v": 0, "m": 0, "show": true}
	var p := Blue.painter(parent, func(ci: CanvasItem) -> void:
		if b["show"]:
			Blue.gauge(ci, 0, 0, w, tag, b["v"], b["m"], color),
		Rect2(pos, Vector2(w, 30)))
	b["p"] = p
	return b


func _set_bar(b: Dictionary, v: int, m: int, show := true) -> void:
	b["v"] = v
	b["m"] = m
	b["show"] = show
	(b["p"] as CanvasItem).queue_redraw()


## A party member's panel: portrait, name, HP / STAMINA / MANA.
func _who_panel(parent: Node, r: Rect2) -> Dictionary:
	var win := Panel.new()
	win.position = r.position
	win.size = r.size
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(win)
	Blue.skin(win)
	var pb := Blue.Who.new()
	pb.position = Vector2(18, (r.size.y - 96) / 2.0)
	pb.size = Vector2(96, 96)
	win.add_child(pb)
	var tx := 128.0
	var gw := r.size.x - 96 - 50
	var nm := _label(Vector2(tx, 8), Vector2(gw, 24), 20, win)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nm.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var bars := {"hp": _bar(win, Vector2(tx, 32), gw, "HP", Blue.HP),
		"stamina": _bar(win, Vector2(tx, 62), gw, "STA", Blue.STA),
		"mana": _bar(win, Vector2(tx, 92), gw, "MANA", Blue.MANA)}
	return {"panel": win, "portrait": pb, "name": nm, "bars": bars}


func _build_box() -> void:
	# Not your turn: four slots, with what's going on with each on a tab above it.
	for i in 4:
		var sl := _who_panel(self, Rect2(6 + i * 254, 458, 250, 136))
		var tab := Blue.window(self, Rect2(20 + i * 254, 436, 120, 30), Blue.TAB)
		var note := _label(Vector2(0, 0), Vector2(120, 30), 20, tab)
		note.add_theme_color_override("font_color", Blue.UP)
		tab.visible = false
		sl["note"] = note
		sl["tab"] = tab
		_slots.append(sl)
	# Your turn: who, the menu (with the one it came from behind it), what the pick does.
	_turn_box = Control.new()
	_turn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_box.visible = false
	add_child(_turn_box)
	var who := _who_panel(_turn_box, WHO_RECT)
	_who_win = who["panel"]
	_turn_portrait = who["portrait"]
	_turn_name = who["name"]
	_turn_name.add_theme_color_override("font_color", Blue.UP)
	_turn_bars = who["bars"]
	_parent_win = Panel.new()
	_parent_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_box.add_child(_parent_win)
	Blue.skin(_parent_win)
	Blue.painter(_parent_win, _draw_parent_menu, Rect2(0, 0, 150, 116))
	_menu_win = Panel.new()
	_menu_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_box.add_child(_menu_win)
	Blue.skin(_menu_win)
	_sel_win = Blue.window(_menu_win, Rect2(18, 0, 200, 24), Blue.SEL)
	for i in MENU_ROWS:
		var l := _label(Vector2(48, 20 + i * 24), Vector2(180, 24), 20, _menu_win)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_menu_labels.append(l)
		var c := _label(Vector2(48, 20 + i * 24), Vector2(160, 24), 20, _menu_win)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_menu_costs.append(c)
	_back_label = _label(Vector2(48, 112), Vector2(100, 22), 20, _menu_win)
	_back_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_back_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_back_label.add_theme_color_override("font_color", Blue.DIM)
	_back_label.text = "Q: BACK"
	_cursor = Blue.painter(_menu_win, func(ci: CanvasItem) -> void:
		if _sel_win.visible:
			Blue.hand(ci, 42, _sel_win.position.y + 12),
		Rect2(0, 0, 240, 140))
	_menu_tab = Blue.window(_menu_win, Rect2(16, -14, 100, 30), Blue.TAB)
	_menu_title = _label(Vector2(0, 0), Vector2(100, 30), 20, _menu_tab)
	_menu_title.add_theme_color_override("font_color", Blue.GOLD)
	_desc_win = Panel.new()
	_desc_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_box.add_child(_desc_win)
	Blue.skin(_desc_win)
	_desc_cost = _label(Vector2(12, 8), Vector2(400, 22), 20, _desc_win)
	_desc_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_desc_cost.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_desc_cost.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	_menu_desc = _label(Vector2(24, 32), Vector2(394, 58), 20, _desc_win)
	_menu_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_menu_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_menu_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_desc.clip_text = true
	_menu_desc.add_theme_color_override("font_color", Color(0.86, 0.88, 0.96))
	_boost_box = Blue.painter(_desc_win, _draw_boost, Rect2(0, 0, 442, 138))
	_boost_box.visible = false
	_desc_tab = Blue.window(_desc_win, Rect2(16, -14, 100, 30), Blue.TAB)
	_desc_title = _label(Vector2(0, 0), Vector2(100, 30), 20, _desc_tab)
	_desc_title.add_theme_color_override("font_color", Blue.GOLD)
	_menu_layout(false)


## Where the menu windows sit: a submenu shows the menu it came from behind it.
func _menu_layout(sub: bool) -> void:
	_parent_win.visible = sub
	_parent_win.position = Vector2(252, 470)
	_parent_win.size = Vector2(150, 116)
	_menu_win.position = Vector2(346 if sub else 262, 456)
	_menu_win.size = Vector2(236, 138)
	var dx := 574.0 if sub else 492.0
	_desc_win.position = Vector2(dx, 456)
	_desc_win.size = Vector2(1016 - dx, 138)
	var w := _desc_win.size.x
	_desc_cost.size.x = w - 24
	_menu_desc.size.x = w - 48
	_boost_box.size.x = w


## A tab's width follows its label.
func _fit_tab(tab: Blue.Win, l: Label) -> void:
	var w := Blue.width(l.text) + 28.0
	w += fmod(w, 2.0)
	tab.win_size = Vector2(w, 30)
	l.size = Vector2(w, 30)
	tab.visible = l.text != ""


func _draw_status(ci: CanvasItem) -> void:
	var x := 16.0
	for it in [["banana", int(RPG.items.get("Banana", 0))], ["arrow", int(RPG.items.get("Arrow", 0))], ["silver", RPG.silver]]:
		var t := Blue.tex("res://assets/items/%s.png" % it[0])
		if t:
			ci.draw_texture_rect(t, Rect2(x, 9, 26, 26), false)
		x = Blue.text(ci, x + 30, 10, "x%d" % it[1]) + 14


## The menu this one came from, with the pick that led here in gold.
func _draw_parent_menu(ci: CanvasItem) -> void:
	if _menu_trail.is_empty():
		return
	var p: Dictionary = _menu_trail[-1]
	var opts: Array = p["opts"]
	for i in mini(opts.size(), 4):
		Blue.text(ci, 24, 14 + i * 24, String(opts[i]["name"]), 20, Blue.GOLD if i == int(p["index"]) else Blue.WHITE)


## The boost column: where the boost comes from (when aiming) and the damage sum.
func _draw_boost(ci: CanvasItem) -> void:
	if _boost.is_empty():
		return
	var n: Dictionary = _boost["n"]
	var act: Dictionary = _boost["act"]
	var aimed: bool = not (_boost["target"] as Dictionary).is_empty()
	var w := _boost_box.size.x
	if aimed:
		var y := 10.0
		for line: String in (n["lines"] as Array).slice(0, 4):
			var up := not line.begins_with("-")
			var col := Blue.UP if up else Blue.DOWN
			var sp := line.find(" ")
			var head := line.left(sp) if sp > 0 and line[0] in ["+", "-"] else ""
			var rest := line.substr(sp + 1) if head != "" else line
			if head != "":
				Blue.tri(ci, 24, y + 6, up, col)
				Blue.text(ci, 40, y, head, 20, col)
			Blue.text(ci, 92 if head != "" else 24, y, rest, 20, Blue.WHITE if head != "" else Blue.DIM)
			y += 19
	var ex := 18.0
	var ey := 90.0
	var ew := w - 36
	ci.draw_rect(Rect2(ex, ey, ew, 38), Color("0a0a1a"))
	ci.draw_rect(Rect2(ex, ey, ew, 2), Color.BLACK)
	ci.draw_rect(Rect2(ex, ey, 2, 38), Color.BLACK)
	ci.draw_rect(Rect2(ex, ey + 36, ew, 2), Color("9aa0c0"))
	ci.draw_rect(Rect2(ex + ew - 2, ey, 2, 38), Color("9aa0c0"))
	var e := Blue.text(ci, ex + 12, ey + 4, "%d" % int(act.get("power", 0)), 30, Blue.GOLD)
	e = Blue.text(ci, e + 6, ey + 10, "BASE POWER", 20)
	e = Blue.text(ci, e + 14, ey + 4, "%+d%%" % int(n["pct"]), 30, Blue.UP if int(n["pct"]) >= 0 else Blue.DOWN)
	e = Blue.text(ci, e + 5, ey + 10, "BOOST", 20)
	Blue.play_arrow(ci, e + 14, ey + 9)
	var tail := "DAMAGE" if aimed else "DMG BEFORE DEF"
	Blue.text(ci, ex, ey + 10, tail, 20, Blue.WHITE, 2, ew - 12)
	Blue.text(ci, ex, ey + 4, "%d" % int(n["dmg"]), 30, Blue.GOLD, 2, ew - 18 - Blue.width(tail))


func _show_turn_box(on: bool) -> void:
	_turn_box.visible = on
	for s in _slots:
		s["panel"].visible = not on
		s["tab"].visible = not on and String(s["note"].text) != ""


func _label(pos: Vector2, size: Vector2, font_size: int, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent == _stage:
		# name tags over the fighters keep the chunky outlined font
		l.add_theme_font_size_override("font_size", font_size)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		l.z_index = 500
	else:
		# old pixel-font sizes (8-16) all read as the menu size; 20 and 30 are taken as they are
		Blue.style_label(l, font_size if font_size >= 20 else 20)
	(parent if parent else self).add_child(l)
	return l


func _setup() -> void:
	for c in _stage.get_children():
		c.queue_free()
	party.clear()
	enemies.clear()
	monkey_meter = 0
	monkey_turns = 0
	round_no = 0
	_boss_done = false
	_grunt_hits = {}
	_eat_pending = false
	_eaten = false
	_coach = {}
	_bonus_xp = 0
	_arrows_shot = {}
	_watchers = {}
	_prayer = {}
	_brawl_fizzles = 0
	_brawl_pending = false
	_pray_glow = null
	# The player's character stands in front (rightmost). A battle can name its own "party" (they
	# fight, in front) and "watchers" (they stand at the back spots and only watch).
	var ids: Array = RPG.active_party()   # Chapter 1's three, or Martin and who's in with him
	ids.erase(level.player.id)
	ids.append(level.player.id)
	# only who's here (the leader who ran after the tunnel goblin isn't)
	if level.has_method("present_ids"):
		var here: Array = level.present_ids()
		ids = ids.filter(func(id: String) -> bool: return here.has(id))
	var watchers: Array = data.get("watchers", [])
	if data.has("party"):
		ids = watchers + data["party"]
	for i in ids.size():
		var id: String = ids[i]
		var spot: Array = PARTY_SPOTS[PARTY_SPOTS.size() - ids.size() + i] if ids.size() <= PARTY_SPOTS.size() else PARTY_SPOTS[i]
		if watchers.has(id):
			spot = WATCH_SPOTS[watchers.find(id)]   # off the battle area, in the corner
		elif data.has("party"):
			spot = PARTY_SPOTS[PARTY_SPOTS.size() - data["party"].size() + data["party"].find(id)]
		if not watchers.has(id):
			_shadow(spot)
		var m := PartyMember.new()
		m.id = id
		m.position = Vector2(spot[0], spot[1])
		m.scale = Vector2.ONE * spot[2]
		m.z_index = int(spot[1]) - 300
		_stage.add_child(m)
		m.set_physics_process(false)   # the battle drives their animations, not the walking code
		m.use_side_idle()
		m.face(1)
		if watchers.has(id):
			m.modulate = Color(0.8, 0.8, 0.85)
			_watchers[id] = {"node": m, "spot": spot}
			continue
		var c := _member_stats(id)
		c.merge({"side": "party", "node": m, "x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - 240.0 * spot[2]})
		c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
		party.append(c)
	kirti_node = KIRTI.spawn(self)
	_spawn_spirit_hover()
	var list: Array = data["enemies"]
	for i in list.size():
		var e: Dictionary = RPG.stats["enemies"][list[i]]
		# a battle's "spots" puts its enemies in other spots; otherwise they're spread round the middle
		# (one enemy in a middle slot, two in the middle two: Martin 2026-12-28)
		var first := maxi(0, (ENEMY_SPOTS.size() - list.size()) / 2)
		var spot: Array = ENEMY_SPOTS[int(data["spots"][i])] if data.has("spots") else ENEMY_SPOTS[mini(first + i, ENEMY_SPOTS.size() - 1)]
		var shadow := _shadow(spot, 1.0 / 3.0)
		var t: Node2D
		var height: float
		if ENEMY_ART.has(list[i]):
			var art: Dictionary = ENEMY_ART[list[i]]
			t = _enemy_sprite(art)
			t.scale = Vector2.ONE * float(art["scale"]) * spot[2] / ENEMY_TO_PARTY
			height = float(art["height"]) * t.scale.y
		else:
			var tok := Sprite2D.new()
			tok.texture = load("res://assets/gssm/tokens/%s.png" % e["token"])
			tok.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tok.scale = Vector2.ONE * spot[2]
			tok.centered = true
			tok.offset = Vector2(0, -tok.texture.get_height() / 2.0)
			t = tok
			height = tok.texture.get_height() * spot[2]
		t.position = Vector2(spot[0], spot[1])
		t.z_index = int(spot[1]) - 300
		_stage.add_child(t)
		var c := {"id": list[i], "name": e["name"], "side": "enemy", "hp": int(e["hp"]), "max": int(e["hp"]),
			"atk": int(e["atk"]), "def": int(e["def"]), "int": int(e.get("int", 0)),
			"spd": int(e.get("stamina", 0)), "attacks": e["attacks"],
			"mana": RPG.pool(int(e.get("mana", 0))), "mana_max": RPG.pool(int(e.get("mana", 0))),
			"stamina": RPG.pool(int(e.get("stamina", 0))), "sta_max": RPG.pool(int(e.get("stamina", 0))),
			"node": t, "down": false, "stun": false, "weak": false, "guard": false,
			"x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - height - 8.0}
		if e.get("smart", false):
			c["smart"] = true   # bosses plan their hits (_pick_attack); grunts swing at whoever
		if e.has("boss"):
			c["boss"] = e["boss"]   # Dr. Monkey's rage and banana feast (_boss_beat)
		c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
		c["shadow"] = shadow
		enemies.append(c)
	_waders.clear()
	if data.has("wade"):
		for c: Dictionary in party + enemies:
			var root: Node2D = c["node"]
			var spr: CanvasItem = root.get("sprite") if root.get("sprite") != null else root
			_wade(root, spr, c)
	_rank()
	_refresh()


func _wade(root: Node2D, spr: CanvasItem, c: Dictionary) -> void:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = WADE_SHADER
	mat.shader = sh
	var w: Dictionary = data["wade"]
	if w.has("line"):
		var l: Array = w["line"]
		mat.set_shader_parameter("line_col", Color(l[0], l[1], l[2]))
	spr.material = mat
	# The ripple rings are two half-ellipses each: the far half drawn just behind the fighter, the near half
	# just in front, so the ring goes round their legs instead of being painted across them.
	var ring := _wade_ring(2.0, Color(0.86, 0.88, 0.62, 0.7))
	var wave := _wade_ring(1.5, Color(0.86, 0.88, 0.62, 0.5))   # keeps spreading out from them and fading
	_waders.append([root, spr, mat, ring, wave, randf(), c])


## A wading ring: a Node2D holding the far half (z -1, behind the fighter) and the near half (z +1, in front).
## Its own z_index is set to the fighter's every frame (_sync_wade).
func _wade_ring(width: float, col: Color) -> Node2D:
	var holder := Node2D.new()
	for half in 2:   # 0: near (lower) half, 1: far (upper) half
		var pts := PackedVector2Array()
		for i in 11:
			var a := (i + half * 10) * PI / 10.0
			pts.append(Vector2(cos(a) * 26.0, sin(a) * 5.0))
		var l := Line2D.new()
		l.points = pts
		l.width = width
		l.default_color = col
		l.z_index = 1 if half == 0 else -1
		holder.add_child(l)
	_stage.add_child(holder)
	return holder


func _sync_wade() -> void:
	if _waders.is_empty():
		return
	var h := float(data["wade"].get("h", 44.0))   # screen px at the front spot (feet y 452)
	for wd: Array in _waders:
		var root: Node2D = wd[0]
		if not is_instance_valid(root):
			continue
		# everything shrinks toward the back in proportion to (y - DEPTH_Y0)
		var sc := (root.global_position.y - DEPTH_Y0) / (452.0 - DEPTH_Y0)
		# knocked down, they lie floating on top: only what's flat on the floor goes under
		var cut := root.global_position.y - (8.0 if (wd[6] as Dictionary).get("down", false) else h) * sc
		(wd[2] as ShaderMaterial).set_shader_parameter("cut_y", cut)
		var ring: Node2D = wd[3]
		ring.visible = root.visible and root.is_visible_in_tree()
		ring.global_position = Vector2(root.global_position.x, cut)
		ring.scale = Vector2.ONE * sc * 1.6
		ring.z_index = root.z_index
		var wave: Node2D = wd[4]
		var t := fmod(Time.get_ticks_msec() / 1600.0 + float(wd[5]), 1.0)
		wave.visible = ring.visible
		wave.global_position = ring.global_position
		wave.scale = ring.scale * (1.0 + 0.6 * t)
		wave.modulate.a = 1.0 - t
		wave.z_index = root.z_index


## A party member's fighting numbers: HP, MANA and STAMINA as they were left.
func _member_stats(id: String) -> Dictionary:
	var hp := RPG.pool(RPG.stat(id, "hp"))
	var sta := RPG.pool(RPG.stat(id, "stamina"))
	# "spd" is the turn-order value: STAMINA points.
	return {"id": id, "name": RPG.member(id)["name"], "hp": RPG.hp_now(id), "max": hp,
		"atk": RPG.stat(id, "atk"), "def": RPG.stat(id, "def"), "int": RPG.stat(id, "int"),
		"spd": RPG.stat(id, "stamina"),
		"mana": RPG.mana_now(id), "mana_max": RPG.pool_of(id, "mana"), "stamina": RPG.sta_now(id), "sta_max": sta,
		# Joseph + Kirtinator (once he's online): a 3rd bar, POWER, what Kirtinator's moves spend
		"pw": RPG.on_power(id), "pow_now": RPG.kirti_power(), "pow_max": RPG.KIRTI_POWER,
		"down": false, "guard": false, "dealt": 0}


## Fastest first; a tie is a coin flip (shuffle first, then a stable sort on speed).
func _rank() -> void:
	var all: Array[Dictionary] = []
	all.append_array(party)
	all.append_array(enemies)
	all.shuffle()
	var tagged: Array = []
	for i in all.size():
		tagged.append([all[i], i])
	tagged.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0]["spd"] > b[0]["spd"] or (a[0]["spd"] == b[0]["spd"] and a[1] < b[1]))
	if data.get("tutorial", false):
		# the tutorial starts with the party's turn
		tagged.sort_custom(func(a: Array, b: Array) -> bool:
			return (a[0]["side"] == "party" and b[0]["side"] != "party") or (a[0]["side"] == b[0]["side"] and a[1] < b[1]))
	if data.get("enemy_last", false):
		# a scripted fight: the party all go before the enemies (Titan)
		tagged.sort_custom(func(a: Array, b: Array) -> bool:
			return (a[0]["side"] == "party" and b[0]["side"] != "party") or (a[0]["side"] == b[0]["side"] and a[1] < b[1]))
	if data.get("enemy_first", false):
		# a scripted fight: the enemies go first, whatever their STAMINA (Dera's one punch)
		tagged.sort_custom(func(a: Array, b: Array) -> bool:
			return (a[0]["side"] == "enemy" and b[0]["side"] != "enemy") or (a[0]["side"] == b[0]["side"] and a[1] < b[1]))
	order.clear()
	for i in tagged.size():
		var c: Dictionary = tagged[i][0]
		c["num"] = i + 1
		order.append(c)
		c["badge"] = _badge(c)
		if party.size() == 1 and enemies.size() == 1:
			# one on one: no turn order to show
			for k in ["tri", "edge", "num"]:
				(c["badge"][k] as CanvasItem).visible = false
	Game.log_beat("battle: order " + ", ".join(order.map(func(c: Dictionary) -> String: return "%d %s (sta %d)" % [c["num"], c["name"], c["spd"]])))


## The little numbered triangle over a fighter's head.
func _badge(c: Dictionary) -> Dictionary:
	var at := Vector2(c["x"], c["top"] - 62.0)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(-13, -12), Vector2(13, -12), Vector2(0, 8)])
	tri.position = at
	tri.z_index = 502
	_stage.add_child(tri)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(-13, -12), Vector2(13, -12), Vector2(0, 8), Vector2(-13, -12)])
	edge.width = 2.0
	edge.default_color = Color(0, 0, 0, 0.85)
	edge.position = at
	edge.z_index = 503
	_stage.add_child(edge)
	var n := _label(at + Vector2(-12, -14), Vector2(24, 16), 11, _stage)
	n.z_index = 504
	n.text = str(c["num"])
	if NIGHT:
		for k: CanvasItem in [tri, edge, n]:
			k.visible = false
	return {"tri": tri, "edge": edge, "num": n}


func _color_of(c: Dictionary) -> Color:
	return PARTY_COLOR if c["side"] == "party" else ENEMY_COLOR


## Floor boards in perspective, running back to the wall.
func _draw_floor(n: Node2D) -> void:
	var bottom := 600.0
	# The gym's boards by default; a battle can give its own "floor" colour [r, g, b] (dirt in the
	# tunnel, tiles in the blue room), "boards": false for no seams and "court": false for no line.
	var base := Color(0.42, 0.29, 0.18)
	var band_a := Color(0.47, 0.33, 0.2)
	var band_b := Color(0.4, 0.27, 0.17)
	var seam := Color(0.3, 0.2, 0.12)
	if data.has("floor"):
		var f: Array = data["floor"]
		base = Color(f[0], f[1], f[2])
		band_a = base.lightened(0.07)
		band_b = base.darkened(0.06)
		seam = base.darkened(0.3)
	n.draw_rect(Rect2(0, HORIZON_Y, 1024, bottom - HORIZON_Y), base)
	# Bands get thinner towards the back.
	var y := bottom
	var h := 56.0
	var k := 0
	while y > HORIZON_Y and k < 40:
		var y0 := maxf(HORIZON_Y, y - h)
		n.draw_rect(Rect2(0, y0, 1024, y - y0), band_a if k % 2 == 0 else band_b)
		y = y0
		h = maxf(4.0, h * 0.8)
		k += 1
	# The boards slide with the wall when the camera pans (_floor_dx), so the floor stays put in
	# the room instead of the wall sliding over a floor that doesn't move.
	var vx := VANISH.x + _floor_dx
	var i0 := floori((-_floor_dx - 512.0) / 110.0) - 13
	var i1 := ceili((1024.0 - 512.0 - _floor_dx) / 110.0) + 13
	for i in range(i0, i1 + 1):
		if not data.get("boards", true):
			break
		var bx := 512.0 + _floor_dx + i * 110.0
		var t := (HORIZON_Y - VANISH.y) / (bottom - VANISH.y)
		var top_x := vx + (bx - vx) * t
		n.draw_line(Vector2(top_x, HORIZON_Y), Vector2(bx, bottom), seam, 2.0)
	# Under juice (the pickle room): glints on the surface and pickles floating, smaller toward the back,
	# sliding with the floor when the camera pans
	if data.has("wade"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 731
		for i in 70:
			var py := HORIZON_Y + pow(rng.randf(), 1.4) * (bottom - HORIZON_Y)
			var kd := (py - DEPTH_Y0) / (452.0 - DEPTH_Y0)
			var px := fposmod(rng.randf() * 1400.0 + _floor_dx * kd, 1400.0) - 180.0
			if i % 3 == 0:   # a pickle, its dark ring under it
				var pw := 16.0 * kd
				var ph := 6.0 * kd
				n.draw_rect(Rect2(px - 2.0 * kd, py + ph, pw + 4.0 * kd, 2.0 * kd), base.darkened(0.25))
				n.draw_rect(Rect2(px, py, pw, ph), Color(0.27, 0.38, 0.1))
				n.draw_rect(Rect2(px + 2.0 * kd, py, pw - 4.0 * kd, 2.0 * kd), Color(0.5, 0.6, 0.2))
			else:            # a glint
				n.draw_rect(Rect2(px, py, (20.0 + rng.randf() * 40.0) * kd, maxf(2.0, 3.0 * kd)), base.lightened(0.28))
	# Court line and the wall's skirting (under the juice, the foam line where it meets the wall instead).
	n.draw_rect(Rect2(0, HORIZON_Y - 4, 1024, 6), base.lightened(0.32) if data.has("wade") else Color(0.24, 0.22, 0.2))
	if data.get("court", true):
		n.draw_line(Vector2(0, 432), Vector2(1024, 432), Color(0.85, 0.82, 0.75, 0.7), 3.0)


func _shadow(spot: Array, mul := 1.0) -> Polygon2D:
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	var w: float = 60.0 * float(spot[2]) * mul
	for i in 16:
		var a := i * TAU / 16.0
		pts.append(Vector2(cos(a) * w, sin(a) * w * 0.22))
	sh.polygon = pts
	# no shadow on the floor when it's under juice (the pickle room): the ripple ring takes its place
	sh.color = Color(0, 0, 0, 0.0 if data.has("wade") else 0.45)
	sh.position = Vector2(spot[0], spot[1])
	_stage.add_child(sh)
	return sh


func _hp_bar(center: Vector2) -> Dictionary:
	center.y -= 6.0
	var name_l := _label(center + Vector2(-90, -34), Vector2(180, 18), 11, _stage)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.8)
	back.position = center + Vector2(-42, -14)
	back.size = Vector2(84, 10)
	back.z_index = 500
	_stage.add_child(back)
	var fill := ColorRect.new()
	fill.position = back.position + Vector2(2, 2)
	fill.size = Vector2(80, 6)
	fill.z_index = 501
	_stage.add_child(fill)
	var num := _label(center + Vector2(-60, -4), Vector2(120, 16), 10, _stage)
	if NIGHT:
		for n: CanvasItem in [name_l, back, fill, num]:
			n.visible = false
	return {"name": name_l, "back": back, "fill": fill, "num": num}


func _refresh() -> void:
	for c in party + enemies:
		_sync_flag_icons(c)
	for c in party + enemies:
		var b: Dictionary = c["bar"]
		b["name"].text = c["name"]
		var f := clampf(float(c["hp"]) / float(c["max"]), 0.0, 1.0)
		b["fill"].size.x = 80.0 * f
		b["fill"].color = HP_COLOR
		var tags := ""
		if c["guard"]:
			tags += "  GUARD"
		if c.get("gob") != null:
			tags += "  GOBLIN %d" % int(c["gob"]["hp"])
		if c.get("stun", false):
			tags += "  STUNNED" if c["side"] == "party" else "  GROVEL"
		b["num"].text = ("DOWN" if c["down"] else "%d / %d" % [c["hp"], c["max"]]) + tags
		b["name"].add_theme_color_override("font_color", _color_of(c).lightened(0.45))
		if c.has("badge"):
			var col := TURN_COLOR if is_same(c, _current) else _color_of(c)
			if c["down"]:
				col = Color(0.4, 0.4, 0.42)
			c["badge"]["tri"].color = col
			c["badge"]["tri"].scale = Vector2.ONE * (1.25 if is_same(c, _current) else 1.0)
	# party slots, in the order they stand (left to right); a fourth slot stays empty for now
	for i in _slots.size():
		var sl: Dictionary = _slots[i]
		if i >= party.size():
			sl["portrait"].set_who("")
			sl["name"].text = "EMPTY"
			sl["name"].add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
			for k in sl["bars"]:
				_set_bar(sl["bars"][k], 0, 0, false)
			sl["tab"].visible = false
			continue
		var c: Dictionary = party[i]
		sl["portrait"].set_who(c["id"])
		sl["portrait"].dim = c["down"]
		sl["name"].text = c["name"]
		sl["name"].add_theme_color_override("font_color", Blue.UP if is_same(c, _current) else Blue.PC.get(c["id"], PARTY_COLOR).lightened(0.5))
		_set_bar(sl["bars"]["hp"], c["hp"], c["max"])
		_set_bar(sl["bars"]["mana"], c["mana"], c["mana_max"])
		_set_bar(sl["bars"]["stamina"], c["stamina"], c["sta_max"])
		var note := "DOWN  " if c["down"] else ""
		if c["guard"]:
			note += "GUARD  "
		if c.get("gob") != null:
			note += "GOBLIN %d  " % int(c["gob"]["hp"])
		if c["id"] == "sanjeev":
			if _has_monkey():
				note += "MONKEY %s" % ("MODE!" if monkey_turns > 0 else "%d/%d" % [monkey_meter, _monkey()["meter"]])
		sl["note"].text = note.strip_edges()
		sl["note"].add_theme_color_override("font_color", Blue.DOWN if c["down"] else Blue.UP)
		_fit_tab(sl["tab"], sl["note"])
		sl["tab"].visible = sl["tab"].visible and sl["panel"].visible
	if not _current.is_empty() and _current["side"] == "party":
		_set_bar(_turn_bars["hp"], _current["hp"], _current["max"])
		_set_bar(_turn_bars["mana"], _current["mana"], _current["mana_max"])
		_set_bar(_turn_bars["stamina"], _current["stamina"], _current["sta_max"])
	_status.text = "BANANAS %d   ARROWS %d" % [int(RPG.items.get("Banana", 0)), int(RPG.items.get("Arrow", 0))]
	if _status_win:
		_status_win.get_child(0).queue_redraw()


func _monkey() -> Dictionary:
	return RPG.member("sanjeev").get("monkey", {})


## Monkey Mode only exists while Sanjeev has a "monkey" block in rpg_stats.json (moves are being redone).
func _has_monkey() -> bool:
	return not _monkey().is_empty()


# ------------------------------------------------------------------ flow

func _run() -> void:
	await level.say_lines(intro_lines if not intro_lines.is_empty() else data.get("intro", []))
	if data.has("lesson") and round_no == 0 and not _lesson_done:
		_lesson = (RPG.stats["lessons"][data["lesson"]] as Array).duplicate(true)
		if data.get("tutorial", false):
			await _tutorial_flow()
			return
		await _lesson_until_menu()
	while true:
		round_no += 1
		Game.log_beat("battle: round %d" % round_no)
		for oi in order.size():
			var c: Dictionary = order[oi]
			if c["down"] or _alive(party).is_empty() or _alive(enemies).is_empty():
				continue
			_current = c
			_refresh()
			if c["side"] == "party":
				await _party_turn(c)
			else:
				await _enemy_turn(c)
			await _tick_effects(c)
			await _play_events(_next_up_is_party(oi))
			if _eat_pending and not _alive(party).is_empty():
				await _coach_eats()
			if not _feast_pending.is_empty():
				var fe: Dictionary = _feast_pending
				_feast_pending = {}
				await _feast(fe)
			if _finale_pending:
				_finale_pending = false
				await preload("res://scripts/battle/diversity_day.gd").new().play(self, _finale_boss())
			if _brawl_pending:
				_brawl_pending = false
				await _brawl()
				return
		_current = {}
		if _alive(party).is_empty():
			if data.get("scripted_loss", false):
				await _end_scripted_loss()
				return
			await _defeat()
			return
		if _alive(enemies).is_empty():
			if data.has("phase2") and not _phase2_done:
				# a second wave, brought on by its own scene (the lab: the drones and Mecha Kirti's bench)
				_phase2_done = true
				_turn_label.text = ""
				_say("")
				await load(String(data["phase2"]["script"])).new().play(self)
				continue
			if data.has("phase2") and data["phase2"].get("outro", false) and not _outro_done:
				# the second wave's own ending before the victory (Martin: a drone carries Mecha Kirti off)
				_outro_done = true
				_turn_label.text = ""
				_say("")
				await load(String(data["phase2"]["script"])).new().outro(self)
			if data.has("boss") and not _boss_done:
				await _star_player_arrives()
				continue
			if data.get("explode", false):
				await _explode_into_treasure()
			await _victory()
			return


func _alive(list: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in list:
		if not c["down"]:
			out.append(c)
	return out


func _say(text: String) -> void:
	_log.text = text


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Waits for a tween to end, and doesn't wait at all if it already has. On a slow frame (a hitch,
## a slow machine) a short tween started in the same frame can finish before anything waits on it;
## a plain "await tw.finished" then waits forever and the fight freezes mid-move.
func _finished(x: Variant) -> void:
	if x is Tween:
		var t: Tween = x
		if t.is_valid() and t.is_running():
			await t.finished
	elif x != null:
		await x.finished


# ------------------------------------------------------------------ the beat 'em up switch
## A battle with a "brawler" block (Titan, Martin 2026-12-28): the party's attacks land and do
## nothing. After "fizzles" of them (default 2), the "lines" play, Martin transforms into the
## Masked Minion (scripts/brawler/transform.gd) and the fight turns into the side-scrolling
## beat 'em up stage named in "stage" (scripts/brawler/brawler.gd, data/brawler.json). Clearing it
## wins this battle: the usual victory screen and loot.

func _brawl_fizzle(t: Dictionary, hitter: Dictionary = {}) -> void:
	var spec: Dictionary = data["brawler"]
	# "zero": the hit lands for a big fat 0 instead of NO EFFECT (Titan, Martín's script)
	_float_number(t, "0" if spec.get("zero", false) else "NO EFFECT", Color(0.75, 0.75, 0.8))
	(t["node"] as Node2D).modulate = Color(1.6, 1.6, 1.6)
	create_tween().tween_property(t["node"], "modulate", Color.WHITE, 0.3)
	_say(("%s takes 0 damage." if spec.get("zero", false) else "%s doesn't even flinch.") % t["name"])
	await _wait(0.9)
	# "fizzle_lines": what the party says after each of those hits, in order. "{hitter}" is who just
	# hit him, "{other}" someone else in the fight.
	var said: Array = spec.get("fizzle_lines", [])
	if _brawl_fizzles < said.size():
		var who := String(hitter.get("id", level.player.id))
		var other := who
		for c: Dictionary in _alive(party):
			if String(c["id"]) != who:
				other = String(c["id"])
				break
		var lines: Array = []
		for l: Array in said[_brawl_fizzles]:
			var line := l.duplicate()
			line[0] = who if line[0] == "{hitter}" else other if line[0] == "{other}" else line[0]
			lines.append(line)
		_turn_label.text = ""
		_say("")
		await level.say_lines(lines)
	_brawl_fizzles += 1
	_brawl_round_hit = round_no
	if _brawl_fizzles >= int(spec.get("fizzles", 2)):
		_brawl_pending = true


## Titan's first turn (Martín's script, brawler "comic"): "YOU SCARED?" if nobody hit him this
## round ("no_hit_lines"), the comic-book-rules talk ("lines_a"), Martin walks up and punches him for
## 0 and walks back, more talk ("lines_b": "Minion Prism Power, Make Up!"), the camera zooms in on
## Martin and he transforms (_brawl).
func _brawl_comic(e: Dictionary) -> void:
	var cm: Dictionary = data["brawler"]["comic"]
	preload("res://scripts/brawler/transform.gd").warm()
	_say("")
	_turn_label.text = ""
	if _brawl_round_hit != round_no:
		await level.say_lines(_story_lines(cm.get("no_hit_lines", [])))
	await level.say_lines(_story_lines(cm.get("lines_a", [])))
	var m: Variant = _member("martin")
	if m != null:
		# a plain punch, no saber (Martín: "make him. punch.")
		var act := {"name": "PUNCH", "kind": "physical", "melee": true, "anim": "punch"}
		_say("PUNCH!")
		await _step_in(m, e)
		await _attack_anim(m, act, e)
		_float_number(e, "0", Color(0.75, 0.75, 0.8))
		(e["node"] as Node2D).modulate = Color(1.6, 1.6, 1.6)
		create_tween().tween_property(e["node"], "modulate", Color.WHITE, 0.3)
		_say("%s takes 0 damage." % e["name"])
		await _wait(0.9)
		await _step_back(m)
		_say("")
	# the music cuts dead on "Minion Prism Power, Make Up!" (the last line), and the magical-girl
	# theme starts as the camera zooms in on him
	var lb: Array = cm.get("lines_b", [])
	await level.say_lines(_story_lines(lb.slice(0, lb.size() - 1)))
	if is_instance_valid(music):
		if _music_tw:
			_music_tw.kill()
		music.stop()
	await level.say_lines(_story_lines(lb.slice(lb.size() - 1)))
	_brawl_track(MAGIC_GIRL_MUSIC, -11.5, false)
	# zoom in on Martin, ready for the transformation: the menus, portraits and health bars go first so
	# only he and the room fill the screen (Martín: the zoom blew the UI up with him)
	_zoom_hidden.clear()
	for ch: Node in find_children("*", "Control", true, false):
		var cc := ch as Control
		if cc.visible and not (cc.get_parent() is Control):
			cc.visible = false
			_zoom_hidden.append(cc)
	for c: Dictionary in party + enemies:
		if c.has("bar"):
			for k: String in c["bar"]:
				if c["bar"][k] is CanvasItem and (c["bar"][k] as CanvasItem).visible:
					(c["bar"][k] as CanvasItem).visible = false
					_zoom_hidden.append(c["bar"][k])
	if m != null:
		var at: Vector2 = (m["node"] as Node2D).position + Vector2(0, -90.0)
		var z := 2.4
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "scale", Vector2.ONE * z, 0.9)
		tw.tween_property(self, "offset", Vector2(512.0, 300.0) - at * z, 0.9)
		await _wait(0.55)   # the pink comes up while the zoom is still landing: no stop in between
	await _brawl()


const MAGIC_GIRL_MUSIC := "res://assets/audio/make_up_music.ogg"   # Martín's clip, from where the spoken call ends
const BRAWLER_MUSIC := "res://assets/audio/stage1.mp3"   # the prologue's fight track
var _brawl_player: AudioStreamPlayer = null
var _zoom_hidden: Array = []


## The Titan fight's own music: the magical-girl theme for the transformation, then the beat 'em up's
## loop (README: credits). Replaces whatever of these was playing.
func _brawl_track(path: String, db: float, loop: bool) -> void:
	if _brawl_player != null:
		_brawl_player.queue_free()
	var st: AudioStream = load(path)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = loop
	elif st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = loop
	_brawl_player = AudioStreamPlayer.new()
	_brawl_player.stream = st
	_brawl_player.volume_db = db
	add_child(_brawl_player)
	_brawl_player.play()


func _brawl() -> void:
	var spec: Dictionary = data["brawler"]
	_turn_label.text = ""
	_say("")
	_hide_menu()
	await level.say_lines(_story_lines(spec.get("lines", [])))
	var m: Variant = _member("martin")
	await preload("res://scripts/brawler/transform.gd").new().play(self, m["node"] if m != null else null)
	var b: CanvasLayer = preload("res://scripts/brawler/brawler.gd").new()
	if data["brawler"].has("comic"):
		_brawl_track(BRAWLER_MUSIC, 0.0, true)
	await b.play(self, String(spec["stage"]))
	if _brawl_player != null:
		create_tween().tween_property(_brawl_player, "volume_db", -60.0, 0.4)
	await Game.fade_to(1.0, 0.4)
	if _brawl_player != null:
		_brawl_player.queue_free()
		_brawl_player = null
	b.queue_free()
	scale = Vector2.ONE
	offset = Vector2.ZERO
	for n: Variant in _zoom_hidden:
		if is_instance_valid(n):
			(n as CanvasItem).visible = true
	_zoom_hidden.clear()
	for e in enemies:
		e["down"] = true
		(e["node"] as Node2D).visible = false
		if e.has("bar"):
			for k: String in e["bar"]:
				if e["bar"][k] is CanvasItem:
					(e["bar"][k] as CanvasItem).visible = false
		if e.has("shadow"):
			(e["shadow"] as CanvasItem).visible = false
	_refresh()
	await Game.fade_to(0.0, 0.4)
	await _victory()


# ------------------------------------------------------------------ party turns

func _party_turn(c: Dictionary) -> void:
	_turn_label.text = "ROUND %d  -  #%d %s'S TURN" % [round_no, c["num"], c["name"]]
	c["guard"] = false
	var gp: PartyMember = c["node"] as PartyMember
	if gp != null and gp.sprite.animation == &"guard":
		gp.sprite.play(&"idle")
	if c.get("stun", false):
		c["stun"] = false
		_say("%s is Stunned and can't move this turn." % c["name"])
		_refresh()
		await _wait(1.0)
		return
	if c["id"] == "joseph":
		if not _prayer.is_empty():
			await _bless(c)
	if c["id"] == "sanjeev" and _has_monkey() and monkey_turns == 0 and monkey_meter >= int(_monkey()["meter"]):
		monkey_turns = int(_monkey()["turns"])
		monkey_meter = 0
		(c["node"] as Node2D).modulate = Color(1.0, 0.75, 0.5)
		_say("SANJEEV GOES FULL MONKEY!")
		Game.log_beat("battle: monkey mode")
		await _shake(c["node"])
		await _wait(0.8)
	_refresh()
	var node: Node2D = c["node"]
	var bob := create_tween().set_loops()
	bob.tween_property(node, "position:y", c["y"] - 6.0, 0.25)
	bob.tween_property(node, "position:y", c["y"], 0.25)
	_turn_portrait.set_who(c["id"])
	_turn_name.text = c["name"]
	# One item a turn is free: use it, then still pick a move.
	_item_used = false
	_kirti_used = false
	var picked: Array = []
	while true:
		_show_turn_box(true)
		_refresh()
		picked = await _turn_menu(c)
		_show_turn_box(false)
		if String(picked[0].get("kind", "")) == "item" and data.has("no_items"):
			# the tutorial: save the bag for a real fight
			var no: Dictionary = data["no_items"]
			await level.say_lines(no.get(c["id"], no.get("_", [])))
			await get_tree().process_frame   # the key that closed the line isn't a menu pick
			await get_tree().process_frame
			continue
		if String(picked[0].get("kind", "")) == "special":
			await _do_special(c, picked[0])
			continue
		if picked[0].has("kirti") and not _kirti_used:
			# Kirtinator's move doesn't use up Joseph's turn: once a turn, then his moves gray out
			_kirti_used = true
			await _do_party_action(c, picked[0], picked[1])
			if c["down"] or _alive(enemies).is_empty() or _alive(party).is_empty():
				picked = []
				break
			continue
		if String(picked[0].get("kind", "")) == "item" and not _item_used:
			_item_used = true
			await _do_party_action(c, picked[0], picked[1])
			if c["down"] or _alive(enemies).is_empty() or _alive(party).is_empty():
				picked = []
				break
			continue
		break
	bob.kill()
	node.position.y = c["y"]
	if picked.is_empty():
		_refresh()
		return
	await _do_party_action(c, picked[0], picked[1])
	if picked[0].has("rizz"):
		await _rizz_check()   # rizzing with no one else standing pops it straight away
	if c["id"] == "sanjeev" and monkey_turns > 0:
		monkey_turns -= 1
		if monkey_turns == 0:
			(c["node"] as Node2D).modulate = Color.WHITE
			_say("Sanjeev calms down. He's a boy again.")
			await _wait(0.8)
	_refresh()


## The whole turn menu: ACTIONS (PHYSICAL / MAGIC > moves), ITEMS, GUARD, then a target.
## Returns [action, target]. I/Esc goes back a level.
## The "select" sound plays once, when the move is locked in, not on every cursor step.
func _turn_menu(c: Dictionary) -> Array:
	var pick: Array = await _turn_menu_pick(c)
	if not pick.is_empty():
		Game.play_select()
	return pick


func _turn_menu_pick(c: Dictionary) -> Array:
	while true:
		_say("%s: WHAT WILL YOU DO?" % c["name"])
		var root := [
			{"name": "ACTIONS", "desc": "Fight. PHYSICAL moves use STAMINA, MAGIC uses MANA."},
			{"name": "ITEMS", "desc": "Use something from the bag. One item a turn, and you still get to act after it."} if not _item_used else
				{"name": "ITEMS", "blocked": "Already used an item this turn.", "desc": "One item a turn. Pick a move now."},
			{"name": "GUARD", "kind": "guard", "desc": "Brace until your next turn: take half damage (after DEFENSE) and get back 1 STAMINA. (MANA only comes back with a long rest or a potion.)"},
			_special_option(c)]
		var r: int = await _choose_option(c["name"], root, false)
		if r == 2:
			return [root[2], {}]
		if r == 3:
			if root[3].has("blocked"):
				_say(root[3]["blocked"])
				continue
			return [root[3], {}]
		if r == 1 and root[1].has("blocked"):
			_say(root[1]["blocked"])
			continue
		if r == 1:
			var it: Variant = await _items_menu(c)
			if it != null:
				return it
			continue
		# ACTIONS
		# someone with no spells (Ben) sees MAGIC grayed out
		var moves: Array = RPG.moves_of(c["id"])
		if c["id"] == "sanjeev" and monkey_turns > 0:
			moves = _monkey()["moves"]
		var has_magic := moves.any(func(m: Dictionary) -> bool: return m.get("kind", "physical") == "magic")
		while true:
			var kinds := [{"name": "PHYSICAL", "desc": "Hits, pokes, arrows. Specials cost STAMINA."},
				{"name": "MAGIC", "desc": "Spells. They cost MANA."} if has_magic else
					{"name": "MAGIC", "blocked": "%s doesn't know any magic." % String(c["name"]).capitalize(), "desc": "Spells. They cost MANA."}]
			var k: int = await _choose_option("ACTIONS", kinds, true)
			if k < 0:
				break
			if kinds[k].has("blocked"):
				_say(kinds[k]["blocked"])
				continue
			var kind: String = ["physical", "magic"][k]
			var mv: Variant = await _moves_menu(c, kind)
			if mv != null:
				return mv
	return []


## SPECIAL, under GUARD: what the worn item gives (the crown's GOBLIN SHIELD). Grayed out with
## nothing worn that has one, or once it's been used this fight.
func _special_option(c: Dictionary) -> Dictionary:
	var sp := RPG.special_of(c["id"])
	var o := {"name": "SPECIAL", "kind": "special"}
	if sp.is_empty():
		o["blocked"] = "%s has no SPECIAL. Wear an item that has one (ITEMS in the menu)." % String(c["name"]).capitalize()
		o["desc"] = "Nothing worn gives %s a special move. Some items do: wear one in the menu (TAB, ITEMS, E)." % String(c["name"]).capitalize()
	elif _specials_used.has(c["id"]):
		o["blocked"] = "%s already used it this fight." % sp["name"]
		o["desc"] = "%s: once a fight, and it's been used." % sp["name"]
	else:
		o["special"] = sp
		o["desc"] = "%s (%s). %s" % [sp["name"], RPG.worn(c["id"]).to_upper(), sp.get("desc", "")]
	return o


## Uses a SPECIAL. It doesn't use the turn: the menu comes back after.
func _do_special(c: Dictionary, act: Dictionary) -> void:
	var sp: Dictionary = act.get("special", {})
	var t: Dictionary = {}
	if String(sp.get("kind", "")) == "lecture":
		var picked: Variant = await _choose_target(_alive(enemies))
		if picked == null:
			return   # went back: not used
		t = picked
	_specials_used[c["id"]] = true
	Game.log_beat("battle: %s special %s" % [c["id"], sp.get("name", "")])
	match String(sp.get("kind", "")):
		"goblin_shield":
			await _goblin_shield(c, sp)
		"lecture":
			await _lecture(c, sp, t)
	_refresh()


## LECTURE (the Diversity Day Slide Clicker): a projector screen rolls down (top centre, like her DIVERSITY DAY), flashes
## DEI three times, and their DEFENSE drops (sp "def_down", 0.3 = -30%) for sp "turns" of their turns.
func _lecture(c: Dictionary, sp: Dictionary, t: Dictionary) -> void:
	_say("%s clicks the Diversity Day Slide Clicker..." % String(c["name"]).capitalize())
	var click := AudioStreamPlayer.new()
	click.stream = load("res://assets/sfx/whoosh.wav")
	add_child(click)
	# the same screen as Dr. Monkey's DIVERSITY DAY: top centre, not over anyone
	var screen := Rect2(330, 6, 320, 176)
	var w := screen.size.x
	var h := screen.size.y
	var case := Node2D.new()
	case.z_index = 450
	case.position = Vector2(screen.position.x, -30.0)
	_stage.add_child(case)
	var bar := ColorRect.new()
	bar.color = Color(0.2, 0.2, 0.22)
	bar.size = Vector2(w + 16, 14)
	bar.position = Vector2(-8, 0)
	case.add_child(bar)
	var cloth := ColorRect.new()
	cloth.color = Color(0.95, 0.95, 0.92)
	cloth.size = Vector2(w, 0)
	cloth.position = Vector2(0, 12)
	cloth.clip_contents = true
	case.add_child(cloth)
	var rail := ColorRect.new()
	rail.color = Color(0.25, 0.25, 0.27)
	rail.size = Vector2(w + 6, 6)
	rail.position = Vector2(-3, 10)
	case.add_child(rail)
	var top_y := screen.position.y - 10.0
	var drop := create_tween()
	drop.tween_property(case, "position:y", top_y, 0.3).set_ease(Tween.EASE_OUT)
	await _finished(drop)
	click.play()
	var roll := create_tween().set_parallel()
	roll.tween_property(cloth, "size:y", h, 0.3).set_ease(Tween.EASE_IN)
	roll.tween_property(rail, "position:y", 10.0 + h, 0.3).set_ease(Tween.EASE_IN)
	await _finished(roll)
	_heavy_sfx.play()
	var dei := Label.new()
	dei.text = "DEI"
	dei.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dei.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dei.add_theme_font_size_override("font_size", 96)
	dei.add_theme_color_override("font_outline_color", Color.BLACK)
	dei.add_theme_constant_override("outline_size", 10)
	cloth.add_child(dei)
	dei.position = Vector2.ZERO
	dei.size = Vector2(w, h)
	var cols := [Color(0.9, 0.15, 0.15), Color(0.2, 0.45, 0.95), Color(0.95, 0.8, 0.15)]
	for i in 6:   # DEI, three times
		dei.visible = i % 2 == 0
		cloth.color = Color(0.95, 0.95, 0.92) if i % 2 == 0 else Color(0.15, 0.15, 0.18)
		if i % 2 == 0:
			dei.add_theme_color_override("font_color", cols[i / 2])
			_hit_sfx.pitch_scale = 1.4 + 0.1 * i
			_hit_sfx.play()
			_shake(t["node"])
		await _wait(0.3)
	await _rider({"name": "LECTURE", "def_down": float(sp.get("def_down", 0.3)), "turns": int(sp.get("turns", 2)),
		"wear": "lecture"}, t)
	_say("%s is being EDUCATED! DEFENSE -%d%% for %d turns." % [t["name"], int(round(float(sp.get("def_down", 0.3)) * 100.0)), int(sp.get("turns", 2))])
	await _wait(0.8)
	# rolls back up and away
	click.play()
	var up := create_tween().set_parallel()
	up.tween_property(cloth, "size:y", 0.0, 0.25)
	up.tween_property(rail, "position:y", 10.0, 0.25)
	await _finished(up)
	var gone := create_tween()
	gone.tween_property(case, "position:y", -40.0, 0.25)
	await _finished(gone)
	case.queue_free()
	click.queue_free()


## GOBLIN SHIELD (the Crown of the Mother Goblin): a goblin runs in and stands in front of them until
## it's knocked out, taking every enemy hit meant for them, whole, however big; then it runs.
func _goblin_shield(c: Dictionary, sp: Dictionary) -> void:
	var gob := _enemy_sprite(ENEMY_ART["goblin"])
	gob.scale = Vector2.ONE * 2.75 * float(c["s"])
	gob.z_index = int(c["node"].z_index) + 1
	_stage.add_child(gob)
	var floor_y: float = c["y"] + 6.0
	var spot := Vector2(c["x"] + 85.0 * float(c["s"]), floor_y)
	_say("%s raises the Crown of the Mother Goblin..." % String(c["name"]).capitalize())
	await _wait(0.6)
	# it comes running in from the left edge, past the party, and turns to face the enemies
	gob.position = Vector2(-80.0, floor_y)
	_face(gob, 1)
	gob.play(&"walk")
	gob.speed_scale = 1.8
	var run := create_tween()
	run.tween_property(gob, "position:x", spot.x, (spot.x + 80.0) / 750.0)
	await _finished(run)
	gob.speed_scale = 1.0
	var hop := create_tween()
	hop.tween_property(gob, "position:y", floor_y - 26.0, 0.1).set_ease(Tween.EASE_OUT)
	hop.tween_property(gob, "position:y", floor_y, 0.1).set_ease(Tween.EASE_IN)
	await _finished(hop)
	gob.play(&"idle")
	c["gob"] = {"hp": int(sp.get("hp", 3)), "max": int(sp.get("hp", 3)), "node": gob}
	_gob_float(c, "GOBLIN SHIELD  %d HP" % int(sp.get("hp", 3)), Color(0.6, 0.95, 0.4))
	_say("A goblin rushes in to guard %s! (%d HP, until it’s knocked out)" % [String(c["name"]).capitalize(), int(sp.get("hp", 3))])
	await _wait(1.0)


func _gob_float(c: Dictionary, text: String, color: Color) -> void:
	var g: Dictionary = c["gob"]
	var node: Node2D = g["node"]
	var l := _label(Vector2(node.position.x - 110, node.position.y - 150.0 * float(c["s"])), Vector2(220, 30), 22, _stage)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 50, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


## An enemy hit on someone with a goblin in front: the goblin takes all of it. At 0 HP (or below) it
## runs off, and the next hit (a move that hits more than once) goes through.
func _gob_take(t: Dictionary, dmg: int) -> void:
	var g: Dictionary = t["gob"]
	var node: AnimatedSprite2D = g["node"]
	g["hp"] = int(g["hp"]) - dmg
	t["blocked"] = true
	_gob_float(t, "-%d" % dmg, Color(1, 0.35, 0.3))
	_hit_sfx.pitch_scale = randf_range(1.05, 1.2)
	_hit_sfx.play()
	node.play(&"hurt")
	await _shake(node)
	if int(g["hp"]) <= 0:
		await _gob_leave(t, "The goblin takes the whole hit for %s and gets knocked out! It runs off." % String(t["name"]).capitalize())
	else:
		node.play(&"idle")
		_say("The goblin takes the hit for %s! (%d HP left)" % [String(t["name"]).capitalize(), int(g["hp"])])
		await _wait(0.4)


## The goblin shield runs off to the left and is gone.
func _gob_leave(t: Dictionary, line: String) -> void:
	var g: Dictionary = t["gob"]
	t["gob"] = null
	var node: AnimatedSprite2D = g["node"]
	if line != "":
		_say(line)
	_face(node, -1)
	node.play(&"walk")
	node.speed_scale = 2.0
	var run := create_tween()
	run.tween_property(node, "position:x", -120.0, (node.position.x + 120.0) / 800.0)
	run.parallel().tween_property(node, "modulate:a", 0.0, 0.25).set_delay(maxf(0.0, (node.position.x + 120.0) / 800.0 - 0.25))
	run.tween_callback(node.queue_free)
	await _wait(0.7)


## PRAY: pick a prayer. Returns the pray move with the prayer in it (aimed at the party), or null.
func _prayers_menu(pray: Dictionary, c: Dictionary) -> Variant:
	var opts: Array = []
	for pr: Dictionary in RPG.member(c["id"]).get("prayers", []):
		var o := pr.duplicate()
		o["name"] = "PRAY FOR " + String(pr["name"])
		o["cost"] = "ONE PRAYER AT A TIME"
		opts.append(o)
	var i: int = await _choose_option("PRAYERS", opts, true)
	if i < 0:
		return null
	var act := pray.duplicate()
	act["prayer"] = RPG.member(c["id"])["prayers"][i]
	act["ally"] = true
	return act


## Arrows in the bag, for Ben's LONGBOW: [item name, ...].
func _arrow_items() -> Array:
	var out: Array = []
	for item: String in RPG.items:
		if RPG.stats["items"].get(item, {}).get("arrow", false) and int(RPG.items[item]) > 0:
			out.append(item)
	return out


## LONGBOW: pick an arrow. Returns the bow move with the arrow's power, or null to go back.
func _arrows_menu(bow: Dictionary) -> Variant:
	var opts: Array = []
	for item: String in _arrow_items():
		var info: Dictionary = RPG.stats["items"][item]
		var shot := bow.duplicate()
		shot["power"] = int(info.get("power", 0))
		opts.append({"name": "%s  x%d" % [item.to_upper(), int(RPG.items[item])], "item": item,
			"desc": info.get("desc", ""), "cost": "%d BASE POWER" % int(info.get("power", 0)), "preview": shot})
	var i: int = await _choose_option("ARROWS", opts, true)
	if i < 0:
		return null
	var act := bow.duplicate()
	act["arrow"] = opts[i]["item"]
	act["power"] = int(RPG.stats["items"][opts[i]["item"]].get("power", 0))
	return act


func _moves_menu(c: Dictionary, kind: String) -> Variant:
	var moves: Array = RPG.moves_of(c["id"])
	if c["id"] == "sanjeev" and monkey_turns > 0:
		moves = _monkey()["moves"]
	var opts: Array = []
	for m: Dictionary in moves:
		if m.get("kind", "physical") != kind:
			continue
		var o := m.duplicate()
		o["preview"] = m
		var mana := int(m.get("mana", 0))
		var sta := int(m.get("stamina", 0))
		o["cost"] = ("COST %d MANA" % mana) if mana > 0 else (("COST %d STA" % sta) if sta > 0 else "FREE")
		if m.get("arrows", false):
			o["cost"] = "1 ARROW"
		if m.get("arrows", false) and _arrow_items().is_empty():
			o["name"] = "%s (NO ARROWS)" % m["name"]
			o["blocked"] = "No arrows left."
		elif mana > c["mana"]:
			o["blocked"] = "Not enough MANA for that."
		elif sta > c["stamina"]:
			o["blocked"] = "Not enough STAMINA for that."
		if m.has("kirti"):
			# Kirtinator's moves: Joseph's MANA to command him, Kirtinator's POWER cells to do it
			var pc := RPG.power_cost(m)
			o["pw_cost"] = pc
			o["cost"] = "COST %d MANA %d POWER" % [mana, pc]
			if _kirti_used:
				o["blocked"] = "Kirtinator already acted this turn."
			elif not o.has("blocked") and pc > int(c.get("pow_now", 0)):
				o["blocked"] = "Not enough POWER. A Power Cell or a long rest charges it."
		opts.append(o)
	if opts.is_empty():
		opts.append({"name": "(NOTHING)", "blocked": "No %s moves right now." % kind, "desc": "Nothing here."})
	while true:
		var i: int = await _choose_option(kind.to_upper(), opts, true)
		if i < 0:
			return null
		var act: Dictionary = opts[i]
		if act.has("blocked"):
			_say(act["blocked"])
			continue
		if act.get("arrows", false):
			var shot: Variant = await _arrows_menu(act)
			if shot == null:
				continue
			act = shot
		if act.get("pray", false):
			var pr: Variant = await _prayers_menu(act, c)
			if pr == null:
				continue
			act = pr
		var target: Variant = {}
		if act.get("revive_full", false):
			# RISE FROM BONES: only someone fully downed can be picked
			var downed: Array[Dictionary] = []
			for p: Dictionary in party:
				if p["down"]:
					downed.append(p)
			if downed.is_empty():
				_say("No one is fully downed. %s only works on someone who is." % act["name"])
				continue
			target = await _choose_target(_by_x(downed), 0)
		elif act.get("ally", false):
			target = await _choose_target(_by_x(_alive(party)), 0)
		elif not (act.get("all", false) or act.has("provoke") or act.get("spring_break", false)):   # SPRING BREAK: the whole party, no target (Martin)
			var pool := _by_x(_alive(enemies))
			_aiming = act
			target = await _choose_target(pool, pool.size() - 1)
			_aiming = {}
		if target == null:
			continue
		return [act, target]
	return null


func _items_menu(c: Dictionary) -> Variant:
	while true:
		var opts: Array = []
		for item: String in RPG.items:
			var info: Dictionary = RPG.stats["items"].get(item, {})
			if not info.has("battle"):
				continue
			opts.append({"name": "%s  x%d" % [RPG.item_label(item), int(RPG.items[item])], "item": item,
				"desc": RPG.item_desc(item), "kind": "item",
				"cost": "SUPPORT: starts on your side" if info["battle"] == "support" else "DAMAGE: starts on the enemies"})
		if opts.is_empty():
			opts.append({"name": "(EMPTY)", "blocked": "Nothing in the bag you can use in a fight.", "desc": "Nothing in the bag you can use in a fight."})
		var i: int = await _choose_option("ITEMS", opts, true)
		if i < 0:
			return null
		var o: Dictionary = opts[i]
		if o.has("blocked"):
			_say(o["blocked"])
			continue
		# Either side can be picked; support starts on the leftmost party member, damage on the
		# rightmost enemy.
		# A knocked-out ally can only be picked for an item marked "revive" (the Banana).
		var info: Dictionary = RPG.stats["items"][o["item"]]
		var pool: Array[Dictionary] = _by_x(party if info.get("revive", false) else _alive(party))
		pool.append_array(_by_x(_alive(enemies)))
		var support: bool = info["battle"] == "support"
		var t: Variant = await _choose_target(pool, 0 if support else pool.size() - 1)
		if t == null:
			continue
		return [o, t]
	return null


func _by_x(list: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = list.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["x"] < b["x"])
	return out


## Everything that goes into a party attack's damage, for the move menu's boost column and for the
## hit itself (so the menu always shows what really happens). t = the target, or {} for "before
## their DEFENSE". Returns {"pct": total boost %, "lines": [breakdown], "dmg": damage}.
func _attack_numbers(c: Dictionary, act: Dictionary, t: Dictionary = {}) -> Dictionary:
	var magic: bool = act.get("kind", "physical") == "magic"
	var pts: int = int(c.get("int", 0)) if magic else int(c.get("atk", 0))
	var stat_name := "INTELLECT" if magic else "ATTACK"
	if c.get("id", "") == "sanjeev" and monkey_turns > 0 and not magic:
		pts = int(_monkey()["atk"])
	var lines: Array = ["+%d%% %s (%d)" % [10 * mini(pts, RPG.MAX_POINTS), stat_name, pts]]
	var pct := 10 * mini(pts, RPG.MAX_POINTS)
	for e: Dictionary in _effects(c):
		if e.has("mult_bonus"):
			var p := int(round(float(e["mult_bonus"]) * 100.0))
			pct += p
			lines.append("%+d%% %s" % [p, String(e.get("label", "BLESSING"))])
		if e.has("dmg_x"):
			lines.append("x%d SPRING BREAK" % int(e["dmg_x"]))
	var flat := 0
	var power := int(act.get("power", 0))
	var dmg := _damage(power, pts, t if not t.is_empty() else {"def": -1}, act.get("pierce", false) or t.is_empty(), flat, c)
	if not t.is_empty() and not act.get("pierce", false):
		var cut := int(round(minf(0.9, RPG.defense_cut(int(t["def"])) + _effect_sum(t, "def_bonus")) * 100.0))
		lines.append("-%d%% THEIR DEFENSE" % cut)
	elif act.get("pierce", false):
		lines.append("IGNORES DEFENSE")
	return {"pct": pct, "lines": lines, "dmg": dmg}


## Damage multiplier while guarding (on top of DEFENSE).
func _guard_mult(_c: Dictionary) -> float:
	return 0.5


## The damage formula: power x ATTACK or INTELLECT multiplier x (1 - DEFENSE), rounded up, at
## least 1. pierce skips DEFENSE; flat is added after the multipliers (the darkness's -1 / +1).
func _damage(power: int, boost_points: int, t: Dictionary, pierce := false, flat := 0, attacker: Dictionary = {}) -> int:
	var d := float(power) * (RPG.power_mult(boost_points) + _effect_sum(attacker, "mult_bonus"))
	if not attacker.is_empty():
		for e: Dictionary in _effects(attacker):
			if e.has("dmg_x"):   # SPRING BREAK: double damage on their next turn
				d *= float(e["dmg_x"])
	if not pierce:
		d *= 1.0 - minf(0.9, RPG.defense_cut(int(t["def"])) + _effect_sum(t, "def_bonus"))
	return maxi(1, int(ceil(d - 0.0001)) + flat)


func _do_party_action(c: Dictionary, act: Dictionary, target) -> void:
	if String(act.get("kind", "")) != "item":
		_last_move = String(act.get("name", ""))
	_menu_desc.text = ""
	c["mana"] -= int(act.get("mana", 0))
	c["stamina"] -= int(act.get("stamina", 0))
	if act.has("kirti") and c.has("pow_now"):
		c["pow_now"] = maxi(0, int(c["pow_now"]) - RPG.power_cost(act))
		RPG.set_kirti_power(int(c["pow_now"]))
	_refresh()
	var kind: String = act.get("kind", "")
	if kind == "guard":
		c["guard"] = true
		var gpm: PartyMember = c["node"] as PartyMember
		if gpm != null and gpm.sprite.sprite_frames.has_animation(&"guard"):
			gpm.face(1)
			gpm.sprite.play(&"guard")   # braced until his next turn
		c["stamina"] = mini(c["sta_max"], c["stamina"] + 1)
		_say("%s braces and catches a breath. +1 STAMINA" % c["name"])
		_refresh()
		await _wait(0.7)
		return
	if kind == "item":
		var item: String = act["item"]
		var info: Dictionary = RPG.stats["items"][item]
		# Greyson's pistol with rounds in it: shoot, one round gone, and the pistol stays in the bag.
		# Empty, it gets thrown (and is gone) like any other damage item.
		if item == "Pistol" and RPG.pistol_rounds > 0:
			await _pistol_shot(c, target, int(info.get("shot_power", 15)))
			_refresh()
			return
		RPG.use_item(item)
		if item == "Power Cell" and RPG.kirti_on() and String(target.get("side", "")) == "party":
			await KIRTI.recharge(self, c)
			return
		if info["battle"] == "support":
			_say("%s gives %s %s." % [c["name"], target["name"], item.to_lower()])
			if int(info.get("heal", 0)) > 0 and (not target["down"] or info.get("revive", false)):
				await _heal(target, int(info["heal"]))
			# "mana": gets MANA back (Hennessy)
			if int(info.get("mana", 0)) > 0 and target.has("mana_max"):
				target["mana"] = mini(target["mana_max"], target["mana"] + int(info["mana"]))
				_float_number(target, "+%d MANA" % int(info["mana"]), Color(0.55, 0.7, 1))
			# "stamina": gets STAMINA back (Adderall); "cure": ends an effect of that kind (Nausea Tablets: SICK)
			if int(info.get("stamina", 0)) > 0:
				target["stamina"] = mini(target["sta_max"], target["stamina"] + int(info["stamina"]))
				_float_number(target, "+%d STAMINA" % int(info["stamina"]), Color(0.5, 1, 0.55))
			if info.has("cure"):
				var cured := false
				for e: Dictionary in _effects(target).duplicate():
					if e["kind"] == String(info["cure"]):
						_remove_effect(target, e)
						cured = true
				_float_number(target, "CURED" if cured else "FINE", Color(0.6, 0.9, 1))
				_say("%s isn't %s anymore." % [target["name"], String(info["cure"]).to_upper()] if cured else "%s wasn't %s." % [target["name"], String(info["cure"]).to_upper()])
			_refresh()
			await _wait(0.6)
		else:
			_say("%s throws a %s at %s!" % [c["name"], item.to_lower(), target["name"]])
			await _wait(0.3)
			await _hurt(target, int(info.get("power", 1)), c)
		_refresh()
		return
	if act.has("prayer"):
		await _kneel(c, act["prayer"], target)
		return
	if act.has("kirti"):
		await KIRTI.attack(self, c, act, target)
		return
	# Sanjeev's spirit spells (the spirit he picked in his dorm room grants one)
	if act.get("revive_full", false):
		_say(String(act["name"]) + "!")
		await _rise_from_bones(c, target)
		return
	if act.get("blood_pact", false):
		_say(String(act["name"]) + "!")
		await _blood_pact(c, target)
		return
	if act.get("spring_break", false):
		_say(String(act["name"]) + "!")
		await _spring_break(c)
		return
	if act.has("provoke"):
		var sj: Variant = _member("sanjeev")
		_say("Ben: \"Take 10 or give 10, Sanjeev.\"")
		if sj != null and not sj["down"] and _has_monkey() and monkey_turns == 0:
			monkey_meter = mini(int(_monkey()["meter"]), monkey_meter + int(act["provoke"]))
			_say("Ben: \"Take 10 or give 10, Sanjeev.\"  Sanjeev is getting angry.")
		_refresh()
		await _wait(1.0)
		return
	# An attack.
	var targets: Array[Dictionary] = []
	if act.get("all", false):
		targets = _alive(enemies)
	else:
		targets.append(target)
	var focus: Dictionary = targets[0] if targets.size() == 1 else enemies[1] if not enemies[1]["down"] else targets[0]
	if act.has("arrow"):
		RPG.use_item(act["arrow"])
		_arrows_shot[act["arrow"]] = int(_arrows_shot.get(act["arrow"], 0)) + 1
		_say("%s! (%d %s left)" % [act["name"], int(RPG.items.get(act["arrow"], 0)), "ARROW" if int(RPG.items.get(act["arrow"], 0)) == 1 else "ARROWS"])
	else:
		_say(act["name"].split("   ")[0] + "!")
	# Melee: walk over, attack, (hit), walk back. Ranged (Ben's bow) and magic: from where they stand.
	# Moves with their own animation ("anim") move the character themselves.
	var ranged: bool = not act.get("melee", false) and (act.get("ranged", false) or act.get("kind", "") == "magic" or act.has("anim"))
	if not ranged:
		await _step_in(c, focus)
	await _attack_anim(c, act, focus)
	for t in targets:
		if data.has("brawler"):
			await _brawl_fizzle(t, c)
			continue
		if act.get("stun", false):
			t["stun"] = true
			_say("%s gets on the floor and grovels." % t["name"])
			_refresh()
			continue
		if act.has("rizz"):
			await _rizz_heart(t, int(act["rizz"]))
			continue
		var dmg: int = _attack_numbers(c, act, t)["dmg"]
		await _hurt(t, dmg, c)
		if act.get("weaken", false) and not t["down"]:
			t["weak"] = true
		if act.get("pin", false) and not t["down"]:
			await _pin(t, _pin_turns(c, t))
	if c["node"] is PartyMember and String(act.get("anim", "")) in ["bash", "rizz"]:
		(c["node"] as PartyMember).sprite.play(&"idle")
		(c["node"] as PartyMember).rotation = 0.0
	if String(act.get("anim", "")) == "backshot" and c["node"] is PartyMember:
		await _shadow_home(c["node"] as PartyMember, c)
	elif not ranged:
		await _step_back(c)
	_refresh()
	await _wait(0.3)


func _member(id: String) -> Variant:
	for c in party:
		if c["id"] == id:
			return c
	return null


func _step_in(c: Dictionary, t: Dictionary) -> void:
	await _walk(c["node"], Vector2(t["x"] - 120.0, t["y"]), int(t["y"]) - 299)


func _step_back(c: Dictionary) -> void:
	await _walk(c["node"], Vector2(c["x"], c["y"]), int(c["y"]) - 300)
	_face(c["node"], 1)


## Walks a fighter to a spot, with the walk animation for party members.
func _walk(node: Node2D, to: Vector2, z: int, speed := 520.0) -> void:
	var dist := node.position.distance_to(to)
	if dist < 2.0:
		return
	var time := clampf(dist / speed, 0.25 * 520.0 / speed, 0.8)
	_face(node, 1 if to.x > node.position.x else -1)
	if node is PartyMember:
		(node as PartyMember).sprite.play(&"walk")
	elif node is AnimatedSprite2D and (node as AnimatedSprite2D).sprite_frames.has_animation(&"walk"):
		(node as AnimatedSprite2D).play(&"walk")
		(node as AnimatedSprite2D).speed_scale = speed / 520.0   # a charge (GORILLA RUSH) runs the walk faster
	node.z_index = z
	# Further back is smaller: the spot scales grow in step with the distance below DEPTH_Y0, so a
	# fighter walking forward or back to someone in another row grows or shrinks to match them.
	var tw := create_tween().set_parallel()
	tw.tween_property(node, "position", to, time)
	tw.tween_property(node, "scale", node.scale * (to.y - DEPTH_Y0) / (node.position.y - DEPTH_Y0), time)
	await _finished(tw)
	if node is PartyMember:
		(node as PartyMember).sprite.play(&"idle")
	elif node is AnimatedSprite2D:
		(node as AnimatedSprite2D).speed_scale = 1.0
		if (node as AnimatedSprite2D).sprite_frames.has_animation(&"idle"):
			(node as AnimatedSprite2D).play(&"idle")


func _face(node: Node2D, dir: int) -> void:
	if node is PartyMember:
		(node as PartyMember).face(dir)
	elif node is AnimatedSprite2D:
		(node as AnimatedSprite2D).flip_h = dir < 0   # enemy art faces right


## Plays the attack: the character's own animation when they have one ("attack" up close, "bow"
## for Ben's arrow, "cast" or Joseph's staff raise for magic), otherwise a quick lunge. Ben's arrow
## flies across the stage.
func _attack_anim(c: Dictionary, act: Dictionary, focus: Dictionary) -> void:
	var node: Node2D = c["node"]
	if node is PartyMember and String(act.get("anim", "")) == "bash":
		await _glizzy_bash(node as PartyMember)
		return
	if node is PartyMember and String(act.get("anim", "")) == "rizz":
		await _rizz_pose(node as PartyMember)
		return
	if node is PartyMember and String(act.get("anim", "")) == "gravity_well":
		await _gravity_well(node as PartyMember, focus)
		return
	# Moves with their own animation ("anim" in rpg_stats.json).
	if node is PartyMember and act.has("anim"):
		var pm := node as PartyMember
		var anim := StringName(act["anim"])
		if pm.sprite.sprite_frames.has_animation(anim):
			pm.face(1)
			match anim:
				&"firebolt":
					await _firebolt(pm, focus)
				&"crackle":
					await _crackle(pm)
				&"fireball":
					await _fireball(pm, focus)
				&"backshot":
					await _backshot(pm, focus)
					return   # he stays behind the target for the hit, then _shadow_home
				_:
					pm.sprite.play(anim)
					await pm.sprite.animation_finished
			pm.sprite.play(&"idle")
			return
	var magic: bool = act.get("kind", "") == "magic"
	var names: Array[StringName] = []
	if magic:
		names = [&"cast", &"staff_raise"]
	elif act.get("ranged", false):
		names = [&"bow"]
	else:
		names = [&"attack"]
	var played := false
	if node is PartyMember:
		var pm := node as PartyMember
		pm.face(1)
		for n in names:
			if pm.sprite.sprite_frames.has_animation(n):
				pm.sprite.play(n)
				played = true
				if n == &"bow":
					# frame 4 is full draw with the arrow on the string; it leaves from there the moment
					# he lets go (frame 5) and flies while he finishes the motion
					while pm.sprite.is_playing() and pm.sprite.frame < 5:
						await get_tree().process_frame
					await _arrow_shot(node, focus)
				if pm.sprite.is_playing():
					await pm.sprite.animation_finished
				break
	if not played:
		var x := node.position.x
		var tw := create_tween()
		if magic:
			tw.tween_property(node, "position:y", node.position.y - 14.0, 0.12)
			tw.tween_property(node, "position:y", node.position.y, 0.12)
		else:
			tw.tween_property(node, "position:x", x + 26.0, 0.08)
			tw.tween_property(node, "position:x", x, 0.14)
		await _finished(tw)
	if act.get("ranged", false) and not magic and not played:
		await _arrow_shot(node, focus)
	if node is PartyMember and played:
		(node as PartyMember).sprite.play(&"idle")


## Shows frames of a party member's strip one at a time: [[frame, seconds], ...].
func _frames(pm: PartyMember, anim: StringName, seq: Array) -> void:
	pm.sprite.play(anim)
	pm.sprite.pause()
	for step in seq:
		pm.sprite.frame = int(step[0])
		await _wait(float(step[1]))


## A point of a party member's art (strip px, feet on y=97, frame centre x=88) on the stage.
func _art_point(pm: PartyMember, px: Vector2) -> Vector2:
	return pm.position + Vector2(px.x - 88.0, px.y - 97.0) * PartyMember.pixel_scale(pm.id) * pm.scale.x


func _fx_sprite(tex_path: String, w: int, fps: float, loop: bool, scale_px: float) -> AnimatedSprite2D:
	var tex: Texture2D = load(tex_path)
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", fps)
	frames.set_animation_loop(&"default", loop)
	for i in tex.get_width() / w:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * w, 0, w, tex.get_height())
		frames.add_frame(&"default", at)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * scale_px
	s.z_index = 800
	_stage.add_child(s)
	s.play(&"default")
	return s


## FIREBOLT: Sanjeev charges a ball of fire at his hip, throws it, and it bursts on the target.
func _firebolt(pm: PartyMember, focus: Dictionary) -> void:
	await _frames(pm, &"firebolt", [[0, 0.12], [1, 0.13], [2, 0.13], [3, 0.11], [4, 0.11], [3, 0.11], [4, 0.11], [3, 0.11], [4, 0.16], [5, 0.0]])
	var start := _art_point(pm, Vector2(130, 40))
	var end := Vector2(focus["x"], (float(focus["top"]) + float(focus["y"])) / 2.0)
	var ball := _fx_sprite("res://assets/fx/fx_firebolt.png", 24, 16.0, true, 2.75)
	ball.offset = Vector2(-4, 0)   # the ball, not the tail, leads
	ball.position = start
	var tw := create_tween()
	tw.tween_property(ball, "position", end, clampf(start.distance_to(end) / 1300.0, 0.2, 0.45))
	await _wait(0.12)
	pm.sprite.frame = 6
	await _finished(tw)
	ball.queue_free()
	var boom := _fx_sprite("res://assets/fx/fx_explosion.png", 40, 11.0, false, 3.3)
	boom.position = end
	boom.animation_finished.connect(boom.queue_free)


## FIREBALL: Martín cups his palms at his hip and thrusts them out; the ball flies from his hands.
func _fireball(pm: PartyMember, focus: Dictionary) -> void:
	await _frames(pm, &"fireball", [[0, 0.1], [1, 0.3], [2, 0.0]])
	var start := _art_point(pm, Vector2(108, 42))
	var end := Vector2(focus["x"], (float(focus["top"]) + float(focus["y"])) / 2.0)
	var ball := _fx_sprite("res://assets/fx/fx_firebolt.png", 24, 16.0, true, 3.3)
	ball.offset = Vector2(-4, 0)
	ball.position = start
	var tw := create_tween()
	tw.tween_property(ball, "position", end, clampf(start.distance_to(end) / 1200.0, 0.2, 0.5))
	await _wait(0.12)
	pm.sprite.frame = 3
	await _finished(tw)
	ball.queue_free()
	var boom := _fx_sprite("res://assets/fx/fx_explosion.png", 40, 11.0, false, 3.6)
	boom.position = end
	boom.animation_finished.connect(boom.queue_free)


# ------------------------------------------------------------------ the spirit spells
# The spirit Sanjeev picked in his room (RPG flag sanjeev/spirit_<id>) shows up behind him for its
# spell, casting. FX strips: tools/build_spirit_spell_fx.py.
const SPELL_SPIRIT := {"rise_from_bones": ["spirit_katherine", Color(0.4, 1.0, 0.5)],
	"blood_pact": ["spirit_imaan", Color(1.0, 0.25, 0.2)],
	"spring_break": ["spirit_magna_carta", Color(1.0, 0.88, 0.5)]}


## Sanjeev's spirit (the one he picked, spirit_companion.gd) hovers over him all fight (Martin): its float_idle
## loop, bobbing, just above his HP tag. It steps aside while the big one casts (_spirit_cameo).
func _spawn_spirit_hover() -> void:
	var id: String = load("res://scripts/actors/spirit_companion.gd").picked()
	var c: Variant = _member("sanjeev")
	if id == "" or c == null:
		return
	var art: Array = load("res://scripts/actors/spirit_companion.gd").ART[id]
	var tex: Texture2D = load("res://assets/enemies/spirit_%s_float_idle.png" % art[0])
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 1000.0 / 380.0)
	frames.set_animation_loop(&"default", true)
	for f in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(f * 144, 0, 144, tex.get_height())
		frames.add_frame(&"default", at)
	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = frames
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.offset = Vector2(-72, -108)
	# about twice the size of his head, like on the map (spirit_companion.gd), hovering by his head, behind
	# him; she drifts around in a slow loop so it's clear she's his
	var s := float(c["s"])
	sp.scale = Vector2.ONE * 1.15 * s
	var home := Vector2(float(c["x"]) - 62.0 * s, float(c["top"]) + 95.0 * s)   # beside his head (his HP tag is above it)
	sp.position = home
	sp.z_index = (c["node"] as Node2D).z_index - 1
	sp.play()
	_stage.add_child(sp)
	var drift := sp.create_tween().set_loops()
	drift.tween_method(func(a: float) -> void:
		sp.position = home + Vector2(cos(a) * 30.0 * s, sin(a * 2.0) * 10.0 * s)
		sp.flip_h = sin(a) > 0.0, 0.0, TAU, 5.0)
	spirit_hover = sp


## Sanjeev raises his wand (his cast strip, held up) while his spirit fades in big behind him, casting.
## Returns the spirit for _spirit_gone.
func _spirit_cameo(c: Dictionary, spell: String) -> AnimatedSprite2D:
	var pm: PartyMember = c["node"]
	pm.face(1)
	if pm.sprite.sprite_frames.has_animation(&"cast"):
		pm.sprite.play(&"cast")
	var info: Array = SPELL_SPIRIT[spell]
	if is_instance_valid(spirit_hover):
		create_tween().tween_property(spirit_hover, "modulate:a", 0.0, 0.3)
	var sp := _enemy_sprite(ENEMY_ART[info[0]])
	sp.flip_h = false   # the art faces right: toward the enemies
	sp.scale = Vector2.ONE * 2.2 * float(c.get("s", 1.0))
	sp.position = Vector2(float(c["x"]) - 70.0, float(c["y"]) - 90.0)
	sp.z_index = (c["node"] as Node2D).z_index - 1
	sp.modulate = Color(info[1].r * 1.6, info[1].g * 1.6, info[1].b * 1.6, 0.0)
	_stage.add_child(sp)
	if sp.sprite_frames.has_animation(&"cast"):
		sp.play(&"cast")
	var tw := create_tween().set_parallel()
	tw.tween_property(sp, "modulate", Color(1, 1, 1, 0.9), 0.45)
	tw.tween_property(sp, "position:y", sp.position.y - 30.0, 0.6).set_trans(Tween.TRANS_SINE)
	var bob := sp.create_tween().set_loops()
	bob.tween_property(sp, "offset:y", sp.offset.y - 5.0, 0.5).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sp, "offset:y", sp.offset.y, 0.5).set_trans(Tween.TRANS_SINE)
	_sfx_play("res://assets/sfx/fairy_giggle.wav", -12.0, 1.1)
	await _wait(0.55)
	return sp


func _spirit_gone(c: Dictionary, sp: AnimatedSprite2D) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(sp, "modulate:a", 0.0, 0.5)
	tw.tween_property(sp, "position:y", sp.position.y - 40.0, 0.5)
	tw.chain().tween_callback(sp.queue_free)
	if is_instance_valid(spirit_hover):
		create_tween().tween_property(spirit_hover, "modulate:a", 1.0, 0.5)
	var pm: PartyMember = c["node"]
	pm.sprite.play(&"idle")


func _sfx_play(path: String, db: float, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


## A full-screen flash of colour over the stage.
func _stage_flash(col: Color, peak: float, t_in: float, t_out: float) -> void:
	var r := ColorRect.new()
	r.color = Color(col, 0.0)
	r.position = -_stage.position - Vector2(200, 200)
	r.size = Vector2(1500, 1100)
	r.z_index = 790
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color:a", peak, t_in)
	tw.tween_property(r, "color:a", 0.0, t_out)
	tw.tween_callback(r.queue_free)


## A spray of little square motes from p (confetti, sparks, bone dust).
func _motes(p: Vector2, cols: Array, n: int, spread: float, up: float, life: float, size := 5.0) -> void:
	for i in n:
		var m := ColorRect.new()
		m.color = cols[i % cols.size()]
		m.size = Vector2(size, size)
		m.pivot_offset = m.size / 2.0
		m.position = p + Vector2(randf_range(-spread, spread) * 0.3, randf_range(-10, 10))
		m.z_index = 801
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(m)
		var to := m.position + Vector2(randf_range(-spread, spread), -randf_range(up * 0.4, up))
		var tw := create_tween().set_parallel()
		tw.tween_property(m, "position", to, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "rotation", randf_range(-6.0, 6.0), life)
		tw.tween_property(m, "modulate:a", 0.0, life * 0.5).set_delay(life * 0.5)
		tw.chain().tween_callback(m.queue_free)


## RISE FROM BONES (the Spirit of the Boneyard): a green rune ring opens on the floor under the downed
## friend, a pillar of Boneyard light shoots up out of it with bones and motes spinning up the beam, they
## float up off the floor glowing green, and land back on their feet at full health.
func _rise_from_bones(c: Dictionary, t: Dictionary) -> void:
	var sp := await _spirit_cameo(c, "rise_from_bones")
	var ring := _fx_sprite("res://assets/fx/fx_rise_ring.png", 64, 8.0, false, 3.5 * float(t.get("s", 1.0)))
	ring.position = Vector2(t["x"], t["y"])
	ring.z_index = (t["node"] as Node2D).z_index - 1
	ring.animation_finished.connect(ring.queue_free)
	_sfx_play("res://assets/sfx/reveal.wav", -8.0, 1.2)
	await _wait(0.55)
	var pillar := _fx_sprite("res://assets/fx/fx_rise_pillar.png", 40, 9.0, false, 3.2 * float(t.get("s", 1.0)))
	pillar.centered = false
	pillar.offset = Vector2(-20, -112)
	pillar.position = Vector2(t["x"], float(t["y"]) + 6.0)
	pillar.animation_finished.connect(pillar.queue_free)
	_sfx_play("res://assets/sfx/whoosh.wav", -6.0, 0.7)
	_stage_flash(Color(0.4, 1.0, 0.5), 0.25, 0.15, 0.6)
	_motes(Vector2(t["x"], t["y"]), [Color(0.45, 1, 0.55), Color(0.9, 1, 0.85), Color(0.94, 0.92, 0.85)], 26, 90.0, 260.0, 1.2, 5.0)
	# they lift off the floor, glowing
	var node: Node2D = t["node"]
	var base := node.position
	var lift := create_tween()
	lift.tween_property(node, "modulate", Color(0.7, 1.8, 0.8), 0.3)
	lift.parallel().tween_property(node, "position:y", base.y - 40.0, 0.6).set_trans(Tween.TRANS_SINE)
	await _finished(lift)
	await _heal(t, int(t["max"]))
	_say("%s RISES FROM THE BONES! Full health!" % t["name"])
	var down := create_tween()
	down.tween_property(node, "position:y", base.y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_property(node, "modulate", Color.WHITE, 0.5)
	await _finished(down)
	_motes(Vector2(t["x"], t["y"]), [Color(0.45, 1, 0.55), Color(0.94, 0.92, 0.85)], 14, 60.0, 60.0, 0.7, 4.0)
	_spirit_gone(c, sp)
	_refresh()
	await _wait(0.9)


## BEAMER BLOOD PACT (the Spirit of the Beamer): her imp sigil burns itself in over the target and over
## Sanjeev, a red tether of blood snaps between them and pulses, the screen flushes red, and both of
## them lose half the health they have (rounded so it never knocks anyone out).
func _blood_pact(c: Dictionary, t: Dictionary) -> void:
	var sp := await _spirit_cameo(c, "blood_pact")
	var sigils: Array = []
	for who: Dictionary in [t, c]:
		var sg := _fx_sprite("res://assets/fx/fx_blood_sigil.png", 48, 10.0, false, 2.6 if who == t else 1.8)
		sg.position = Vector2(who["x"], float(who["top"]) - 30.0)
		sigils.append(sg)
	_sfx_play("res://assets/sfx/sting.wav", -6.0, 0.8)
	await _wait(0.6)
	# the tether: a wavy red line, chest to chest, with a bright pulse running along it
	var a := Vector2(c["x"], (float(c["top"]) + float(c["y"])) / 2.0)
	var b := Vector2(t["x"], (float(t["top"]) + float(t["y"])) / 2.0)
	var line := Line2D.new()
	line.width = 7.0
	line.default_color = Color(0.75, 0.05, 0.08)
	line.z_index = 799
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.add_child(line)
	var core := Line2D.new()
	core.width = 2.0
	core.default_color = Color(1.0, 0.55, 0.5)
	core.z_index = 800
	_stage.add_child(core)
	var pulse := ColorRect.new()
	pulse.size = Vector2(12, 12)
	pulse.color = Color(1, 0.85, 0.8)
	pulse.z_index = 801
	_stage.add_child(pulse)
	var wobble := func(k: float) -> void:
		var pts := PackedVector2Array()
		var n := 28
		var grow := clampf(k * 3.0, 0.0, 1.0)
		for i in n + 1:
			var f := float(i) / n
			if f > grow:
				break
			var amp := sin(f * PI) * 26.0 * (1.0 - k * 0.6)
			pts.append(a.lerp(b, f) + Vector2(0, sin(f * 9.0 + k * 22.0) * amp))
		line.points = pts
		core.points = pts
		if pts.size() > 1:
			var q := fmod(k * 2.2, 1.0)
			pulse.position = pts[int(q * (pts.size() - 1))] - Vector2(6, 6)
	_sfx_play("res://assets/sfx/heavy_impact.wav", -6.0, 0.6)
	var tw := create_tween()
	tw.tween_method(wobble, 0.0, 1.0, 1.4)
	await _wait(0.5)
	_stage_flash(Color(0.8, 0.0, 0.05), 0.35, 0.12, 0.7)
	_shake_small()
	await _finished(tw)
	# both bleed half
	for who: Dictionary in [t, c]:
		for i in 3:
			var d := _fx_sprite("res://assets/fx/fx_blood_drop.png", 8, 10.0, false, 3.0)
			d.position = Vector2(float(who["x"]) + randf_range(-30, 30), (float(who["top"]) + float(who["y"])) / 2.0 + randf_range(-10, 30))
			d.animation_finished.connect(d.queue_free)
		var hp := int(who["hp"])
		var loss := hp - int(ceil(hp / 2.0))
		if loss > 0:
			await _hurt(who, loss, c if who == t else {})
		_float_number(who, "HALF", Color(1, 0.3, 0.3))
	line.queue_free()
	core.queue_free()
	pulse.queue_free()
	for sg in sigils:
		var fade := create_tween()
		fade.tween_property(sg, "modulate:a", 0.0, 0.4)
		fade.tween_callback(sg.queue_free)
	_say("The pact is sealed: %s and %s are cut to half their health." % [c["name"], t["name"]])
	_spirit_gone(c, sp)
	_refresh()
	await _wait(1.0)


## SPRING BREAK (the Spirit of the Magna Carta): a party whistle, the bathroom steam rolls up off the
## floor, the Magna Carta unrolls in gold over the party with SPRING BREAK written on it, confetti, and
## everyone standing glows gold: double damage on their next turn (x2 badge; Sanjeev's lasts through his
## next turn too, since his own turn is ending now).
func _spring_break(c: Dictionary) -> void:
	var sp := await _spirit_cameo(c, "spring_break")
	_sfx_play("res://assets/sfx/whistle_blast_1.wav", -8.0, 1.15)
	var xs: Array = []
	for p: Dictionary in _alive(party):
		xs.append(float(p["x"]))
	var mid := 0.0
	for x: float in xs:
		mid += x
	mid /= maxf(1.0, xs.size())
	var floor_y := 0.0
	var top := 9999.0
	for p: Dictionary in _alive(party):
		floor_y = maxf(floor_y, float(p["y"]))
		top = minf(top, float(p["top"]))
	for i in 12:   # steam rolling up off the floor along the party
		var st := _fx_sprite("res://assets/fx/fx_spring_steam.png", 40, 9.0, false, 4.0)
		st.position = Vector2(xs[i % xs.size()] + randf_range(-90, 90), floor_y - randf_range(0, 40))
		st.animation_finished.connect(st.queue_free)
		if i % 4 == 3:
			await _wait(0.12)
	# the banner hangs over the party, but never up over the caption line at the top of the screen
	var sy := maxf(top - 150.0, 112.0)
	var scroll := _fx_sprite("res://assets/fx/fx_spring_scroll.png", 80, 12.0, false, 3.2)
	scroll.position = Vector2(mid, sy)
	_sfx_play("res://assets/sfx/whoosh.wav", -8.0, 1.3)
	await _wait(0.5)
	_sfx_play("res://assets/sfx/fireball_boom.wav", -14.0, 1.6)
	_stage_flash(Color(1.0, 0.9, 0.5), 0.3, 0.1, 0.6)
	_motes(Vector2(mid, sy), [Color(1, 0.85, 0.3), Color(1, 1, 1), Color(0.95, 0.45, 0.6), Color(0.45, 0.8, 1)], 60, 360.0, 220.0, 1.6, 6.0)
	_spring_text(Vector2(mid, sy + 64.0 + 46.0))   # the text message, right under the banner
	for p: Dictionary in _alive(party):
		var node: Node2D = p["node"]
		var g := create_tween()
		g.tween_property(node, "modulate", Color(1.7, 1.5, 0.8), 0.2)
		g.tween_property(node, "modulate", Color.WHITE, 0.6)
		for e: Dictionary in _effects(p).duplicate():
			if e["kind"] == "spring_break":
				_remove_effect(p, e)
		_add_effect(p, "spring_break", "spring_break", 2 if p == c else 1, {"dmg_x": 2.0})
		_float_number(p, "x2 DAMAGE", Color(1, 0.85, 0.35))
		await _wait(0.12)
	_say("SPRING BREAK! Everyone deals DOUBLE DAMAGE on their next turn!")
	await _wait(1.1)
	var fade := create_tween()
	fade.tween_property(scroll, "modulate:a", 0.0, 0.5)
	fade.tween_callback(scroll.queue_free)
	_spirit_gone(c, sp)
	_refresh()
	await _wait(0.6)


## SPRING BREAK's text message: "I cracked Katelyn" and a row of emojis (fx_spring_text.png, cut from
## Martin's screenshot by tools/build_spring_text.py) pops in right under the SPRING BREAK banner
## (p is on the stage) with a ding, lingers for a second, then fades away (Martin).
const SPRING_TEXT_SCALE := 0.85
func _spring_text(p: Vector2) -> void:
	var t := Sprite2D.new()
	t.texture = load("res://assets/fx/fx_spring_text.png")
	var half := t.texture.get_width() * SPRING_TEXT_SCALE / 2.0
	var at := _stage.position + p   # in screen space, over the name tags, and kept on screen
	t.position = Vector2(clampf(at.x, half + 8.0, 1016.0 - half), at.y)
	t.scale = Vector2(0.2, 0.2)
	t.modulate.a = 0.0
	t.z_index = 1000   # over the fighters and their name tags
	add_child(t)   # the battle screen itself is a CanvasLayer
	_sfx_play("res://assets/sfx/text_ding.wav", -6.0, 1.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(t, "modulate:a", 1.0, 0.12)
	tw.tween_property(t, "scale", Vector2.ONE * SPRING_TEXT_SCALE * 1.08, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(t, "scale", Vector2.ONE * SPRING_TEXT_SCALE, 0.1)
	tw.chain().tween_interval(1.0)   # linger
	tw.chain().tween_property(t, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(t.queue_free)
	var bob := create_tween().set_loops(3)   # a little buzz, like a phone getting the text
	bob.tween_property(t, "rotation", 0.03, 0.05)
	bob.tween_property(t, "rotation", -0.03, 0.05)
	bob.tween_property(t, "rotation", 0.0, 0.05)


## GRAVITY WELL: Sanjeev throws his arm out (his crackle pose) and a purple gravity ring opens on the
## floor under the target, then slams down: the target is squashed flat for a moment.
## fx_gravity_well.png: GW_W x GW_H frames, the ring centred on GW_FLOOR (floor row) in each frame.
func _gravity_well(pm: PartyMember, focus: Dictionary) -> void:
	if pm.sprite.sprite_frames.has_animation(&"crackle"):
		await _frames(pm, &"crackle", [[0, 0.25], [1, 0.1]])
	var node: Node2D = focus["node"]
	var ring := _gw_sprites(focus, 12.0, false, _gw_scale(focus), range(GW_FRAMES))
	var base_scale := node.scale
	var base_pos := node.position
	# frames: GW_SEQ = [[frame, seconds], ...]; the slam lands on GW_SLAM
	for step in GW_SEQ:
		for r: AnimatedSprite2D in ring:
			r.frame = int(step[0])
		if int(step[0]) == GW_SLAM:
			var tw := create_tween()
			tw.tween_property(node, "scale", Vector2(base_scale.x * 1.12, base_scale.y * 0.72), 0.06)
			tw.tween_property(node, "scale", Vector2(base_scale.x * 1.05, base_scale.y * 0.86), 0.12)
			_shake_small()
		await _wait(float(step[1]))
	var back := create_tween().set_parallel()
	back.tween_property(node, "scale", base_scale, 0.15)
	back.tween_property(node, "position", base_pos, 0.15)
	for r: AnimatedSprite2D in ring:
		r.queue_free()
	if pm.sprite.sprite_frames.has_animation(&"crackle"):
		pm.sprite.frame = 5
	await _wait(0.15)


## GRAVITY WELL's ring in two layers around a fighter: the back half (everything above the ring's
## centre row: the far rim and the columns) behind them, the near rim in front of their feet, so they
## stand inside it. Returns [back, front], stopped on the first of `frames` (strip frame numbers).
func _gw_sprites(t: Dictionary, fps: float, loop: bool, scale_px: float, frames: Array) -> Array[AnimatedSprite2D]:
	var tex: Texture2D = load("res://assets/fx/fx_gravity_well.png")
	var h := float(tex.get_height())
	var node: Node2D = t["node"]
	var out: Array[AnimatedSprite2D] = []
	for front in [false, true]:
		var sf := SpriteFrames.new()
		sf.set_animation_speed(&"default", fps)
		sf.set_animation_loop(&"default", loop)
		for i: int in frames:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * GW_W, GW_FLOOR if front else 0.0, GW_W, h - GW_FLOOR if front else GW_FLOOR)
			sf.add_frame(&"default", at)
		var s := AnimatedSprite2D.new()
		s.sprite_frames = sf
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.centered = false
		s.offset = Vector2(-GW_W / 2.0, 0.0 if front else -GW_FLOOR)
		s.scale = Vector2.ONE * scale_px
		s.position = Vector2(t["x"], t["y"])
		s.z_as_relative = false
		s.z_index = node.z_index + (1 if front else -1)
		_stage.add_child(s)
		s.animation = &"default"
		s.frame = 0
		out.append(s)
	return out


## The ring is drawn at the target's own pixel size (their art's scale on the stage), so it fits under
## a small goblin and a big boss alike.
func _gw_scale(t: Dictionary) -> float:
	var n: Node2D = t["node"]
	var sc := absf(n.scale.y)
	return 1.25 * (sc if sc >= 1.0 else 2.5)


## A quick, light camera shake (the gravity slam).
func _shake_small() -> void:
	var base := _stage.position
	var tw := create_tween()
	for i in 4:
		tw.tween_property(_stage, "position", base + Vector2(0.0, 6.0 if i % 2 == 0 else -3.0), 0.04)
	tw.tween_property(_stage, "position", base, 0.04)


## PINNED turns from GRAVITY WELL: the 1st is sure; the 2nd only if the caster's INTELLECT is
## higher than the target's ATTACK or INTELLECT, whichever of those is higher.
func _pin_turns(caster: Dictionary, t: Dictionary) -> int:
	var their := maxi(int(t.get("atk", 0)), int(t.get("int", 0)))
	return 2 if int(caster.get("int", 0)) > their else 1


## Pins a fighter for some of their turns (a fresh pin never shortens one already on them), with a
## small gravity ring looping under their feet while it lasts.
func _pin(t: Dictionary, turns: int) -> void:
	for e: Dictionary in _effects(t):
		if e["kind"] == "pin":
			e["turns"] = maxi(int(e["turns"]), turns)
			(e["num"] as Label).text = str(e["turns"])
			_float_number(t, "PINNED %d" % int(e["turns"]), PIN_COLOR)
			_say("%s is PINNED for %d %s." % [t["name"], int(e["turns"]), "TURN" if int(e["turns"]) == 1 else "TURNS"])
			return
	# the fading ring (the last GW_LOOP_FRAMES frames) pulsing around their feet
	var ring := _gw_sprites(t, 8.0, true, _gw_scale(t) * 0.85, range(GW_FRAMES - GW_LOOP_FRAMES, GW_FRAMES))
	var holder := Node2D.new()   # one node to free when the pin ends
	_stage.add_child(holder)
	for r: AnimatedSprite2D in ring:
		r.reparent(holder)
		r.play(&"default")
		var pulse := r.create_tween().set_loops()
		pulse.tween_property(r, "modulate:a", 0.45, 0.6)
		pulse.tween_property(r, "modulate:a", 0.9, 0.6)
	_add_effect(t, "pin", "pin", turns, {"ring": holder})
	# squished flat while pinned (feet stay planted: enemy art hangs from its feet)
	var tn: Node2D = t["node"]
	var sq := Vector2(tn.scale.x * PIN_SQUISH.x, tn.scale.y * PIN_SQUISH.y)
	var squash := create_tween()   # slams past flat, then settles
	squash.tween_property(tn, "scale", Vector2(sq.x * 1.06, sq.y * 0.82), 0.08)
	squash.tween_property(tn, "scale", sq, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pin_lines(t, holder, 6)   # a burst as it lands, then a steady press (runs until holder is freed)
	_float_number(t, "PINNED", PIN_COLOR)
	_say("%s is PINNED to the floor for %d %s!" % [t["name"], turns, "TURN" if turns == 1 else "TURNS"])
	_refresh()
	await _wait(0.6)


## Motion lines while PINNED: short pixel streaks (one art pixel wide, at the enemy's own pixel
## scale) keep shooting down onto their head and fading, like something heavy pressing on them.
## Lives in `holder` (the pin's node): stops by itself once the pin ends and holder is freed.
func _pin_lines(t: Dictionary, holder: Node2D, burst: int) -> void:
	var node: Node2D = t["node"]
	var px := maxf(3.0, roundf(_gw_scale(t) / 1.25) + 1.0)
	var first := true
	while is_instance_valid(holder) and is_instance_valid(node):
		var h := (float(t["y"]) - float(t["top"])) * PIN_SQUISH.y   # their squished height
		var half_w := (float(t["y"]) - float(t["top"])) * 0.32
		var head := float(t["y"]) - h
		for k in (burst if first else 3):
			# a bright streak with a dark rim so it reads on any background
			var line := ColorRect.new()
			var ln := px * float(randi_range(8, 14))
			line.size = Vector2(px + 2.0, ln + 2.0)
			line.color = Color(0.2, 0.05, 0.3, 0.85)
			var core := ColorRect.new()
			core.size = Vector2(px, ln)
			core.position = Vector2(1.0, 1.0)
			core.color = PIN_LINE_COLORS[randi() % PIN_LINE_COLORS.size()]
			line.add_child(core)
			line.z_as_relative = false
			line.z_index = node.z_index + 2
			# down the sides of the body (not over the face), snapped to the art-pixel grid
			var side := -1.0 if randf() < 0.5 else 1.0
			var x := roundf((float(t["x"]) + side * randf_range(0.45, 1.05) * half_w) / px) * px
			var y0 := head - px * float(randi_range(4, 12)) - ln * 0.5
			line.position = Vector2(x, y0)
			holder.add_child(line)
			var drop := h * randf_range(0.35, 0.5)
			var tw := line.create_tween().set_parallel()
			tw.tween_property(line, "position:y", y0 + drop, 0.3).set_ease(Tween.EASE_IN)
			tw.tween_property(line, "modulate:a", 0.0, 0.1).set_delay(0.2)
			tw.chain().tween_callback(line.queue_free)
		first = false
		await _wait(randf_range(0.12, 0.2))


## CRACKLE: lightning pours from Sanjeev's hand to every enemy at once, Palpatine style.
func _crackle(pm: PartyMember) -> void:
	await _frames(pm, &"crackle", [[0, 0.3], [1, 0.12]])
	var web := LightningWeb.new()
	web.z_index = 800
	web.from = _art_point(pm, Vector2(129, 40))
	var hit := _alive(enemies)
	for e in hit:
		web.targets.append(Vector2(e["x"], (float(e["top"]) + float(e["y"])) / 2.0))
	_stage.add_child(web)
	var was: Array[Color] = []
	for e in hit:
		was.append((e["node"] as Node2D).modulate)
	for k in 14:
		pm.sprite.frame = 2 + k % 3
		web.flicker()
		for i in hit.size():
			(hit[i]["node"] as Node2D).modulate = Color(2.2, 2.4, 3.0) if k % 2 else was[i]
		await _wait(0.06)
	for i in hit.size():
		(hit[i]["node"] as Node2D).modulate = was[i]
	web.queue_free()
	pm.sprite.frame = 5
	await _wait(0.25)


## Ben slides along the floor as a shadow pool (frames 7-8 of his "shadow" strip).
func _shadow_slide(pm: PartyMember, to: Vector2, z: int) -> void:
	pm.sprite.play(&"shadow")
	pm.sprite.pause()
	pm.z_index = z
	var time := clampf(pm.position.distance_to(to) / 900.0, 0.3, 0.7)
	var tw := create_tween().set_parallel()
	tw.tween_property(pm, "position", to, time)
	# grows or shrinks with depth on the way, like _walk, so he rises at the target's size
	tw.tween_property(pm, "scale", pm.scale * (to.y - DEPTH_Y0) / (pm.position.y - DEPTH_Y0), time)
	var k := 0
	while tw.is_running():
		pm.sprite.frame = 7 + k % 2
		k += 1
		await _wait(0.06)


func _sink(pm: PartyMember) -> void:
	await _frames(pm, &"shadow", [[0, 0.09], [1, 0.09], [2, 0.09], [3, 0.09], [4, 0.09], [5, 0.09], [6, 0.09]])


func _rise(pm: PartyMember) -> void:
	await _frames(pm, &"shadow", [[6, 0.08], [5, 0.08], [4, 0.08], [3, 0.08], [2, 0.08], [1, 0.08], [0, 0.08]])


## SHADOW BACKSHOT: Ben melts into his shadow, slides across the floor, rises behind the target
## and hits it with a powerful hip thrust (it gets shoved forward). The hit lands after this.
func _backshot(pm: PartyMember, focus: Dictionary) -> void:
	await _sink(pm)
	await _shadow_slide(pm, Vector2(focus["x"] + 78.0, focus["y"]), int(focus["y"]) - 298)
	pm.face(-1)
	await _rise(pm)
	var target: Node2D = focus["node"]
	var home := target.position
	for step in [[0, 0.11, 0.0], [1, 0.09, -6.0], [0, 0.11, 0.0], [1, 0.09, -6.0], [2, 0.18, 0.0], [3, 0.08, -18.0], [3, 0.22, -26.0], [4, 0.16, -10.0]]:
		pm.sprite.play(&"backshot")
		pm.sprite.pause()
		pm.sprite.frame = int(step[0])
		target.position = home + Vector2(float(step[2]), 0)
		await _wait(float(step[1]))
	var tw := create_tween()
	tw.tween_property(target, "position", home, 0.2)


## After the backshot: back into the shadow, slide home, rise facing the enemies.
func _shadow_home(pm: PartyMember, c: Dictionary) -> void:
	await _sink(pm)
	await _shadow_slide(pm, Vector2(c["x"], c["y"]), int(c["y"]) - 300)
	pm.face(1)
	await _rise(pm)
	pm.sprite.play(&"idle")


## Ben's arrow flies from the bow to the target with a faint trail of afterimages. The arrow is a
## pixelated realistic render, made once per flight angle (assets/fx/fx_arrow_angles.png: -24 to +24
## degrees in 3 degree steps, 40x24 cells), so it is never rotated in game and stays crisp.
const PISTOL_TEX := preload("res://assets/icons/pistol_16.png")
const PISTOL_FLASH := "res://assets/fx/pistol_flash.png"
const SHELL_TEX := preload("res://assets/fx/shell_casing.png")
const PISTOL_MUZZLE := Vector2(7.0, -2.5)   # from the middle of pistol_16.png to the end of the barrel
const PISTOL_GRIP := Vector2(-5.0, 3.0)     # ...and to the grip, where the hand holds it


## Greyson's pistol, loaded: the shooter faces the enemy, brings the pistol up from the hip and aims
## it, fires (muzzle flash, a bullet streak to the target, the gun kicks up), the spent casing flies
## out back and bounces on the floor, the target takes the hit, and the rounds left float up.
## The last round leaves it PISTOL (EMPTY), and after that it can only be thrown.
func _pistol_shot(c: Dictionary, target: Dictionary, power: int) -> void:
	RPG.pistol_rounds = maxi(0, RPG.pistol_rounds - 1)
	var node: Node2D = c["node"]
	var pm := node as PartyMember
	var px := 2.75 * absf(node.scale.x)
	if pm != null:
		pm.face(1)
		px = PartyMember.pixel_scale(pm.id) * absf(pm.scale.x)
	_say("%s fires Greyson's pistol at %s!" % [c["name"], target["name"]])
	# the hand: at the front edge of their body at chest height at full aim, down at the hip before that
	var aim_at: Vector2 = _front_of(pm, 0.42) + Vector2(1.0 * px, 0.0) if pm != null else node.position + Vector2(40.0, -120.0) * absf(node.scale.x)
	var hip: Vector2 = _front_of(pm, 0.62) + Vector2(-3.0 * px, 0.0) if pm != null else aim_at + Vector2(-20.0, 40.0)
	var tn: Node2D = target.get("node") as Node2D
	var end := Vector2(float(target["x"]) - 10.0, float(target["top"]) + 80.0)
	if tn != null:   # the middle of their body
		end = Vector2(tn.position.x - 10.0, lerpf(float(target["top"]) + 40.0, tn.position.y, 0.45))
	var aim := clampf((end - aim_at).angle(), -0.35, 0.35)
	var gun := Sprite2D.new()
	gun.texture = PISTOL_TEX
	gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gun.scale = Vector2.ONE * px
	gun.offset = -PISTOL_GRIP   # turns and kicks around the grip
	gun.z_index = node.z_index + 1
	gun.position = hip
	gun.rotation = 1.1
	gun.modulate.a = 0.0
	_stage.add_child(gun)
	var up := create_tween().set_parallel()
	up.tween_property(gun, "modulate:a", 1.0, 0.08)
	up.tween_property(gun, "position", aim_at, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(gun, "rotation", aim, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _finished(up)
	# the rounds in it, standing in a row over the gun: the last one goes when it fires
	var pips: Array[Sprite2D] = []
	for i in RPG.pistol_rounds + 1:
		var r := Sprite2D.new()
		r.texture = SHELL_TEX
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.scale = Vector2.ONE * px
		r.rotation = -PI / 2.0
		r.position = aim_at + Vector2((i * 4.0 + 2.0) * px, -12.0 * px)
		r.z_index = 900
		r.modulate.a = 0.0
		_stage.add_child(r)
		create_tween().tween_property(r, "modulate:a", 1.0, 0.12).set_delay(0.04 * i)
		pips.append(r)
	await _wait(0.35)   # a beat on target
	# BANG
	_sfx_play("res://assets/sfx/pistol_shot.wav", 0.0)
	var muzzle := gun.position + ((PISTOL_MUZZLE - PISTOL_GRIP) * px).rotated(gun.rotation)
	var flash := _fx_sprite(PISTOL_FLASH, 12, 30.0, false, 1.0)
	flash.reparent(gun, false)   # rides the kick with the barrel
	flash.centered = false
	flash.offset = Vector2(0.0, -4.5)
	flash.position = PISTOL_MUZZLE - PISTOL_GRIP + Vector2(0.5, 0.0)
	flash.z_index = 1
	flash.z_as_relative = true
	flash.animation_finished.connect(flash.queue_free)
	var streak := Line2D.new()
	streak.width = maxf(2.0, px)
	streak.default_color = Color(1.0, 0.93, 0.6, 0.95)
	streak.points = PackedVector2Array([muzzle + Vector2(4.0 * px, 0.0).rotated(gun.rotation), end])
	streak.z_index = 799
	_stage.add_child(streak)
	var fade := create_tween()
	fade.tween_property(streak, "modulate:a", 0.0, 0.12)
	fade.tween_callback(streak.queue_free)
	_stage_flash(Color(1.0, 0.95, 0.8), 0.18, 0.02, 0.12)
	# the kick: the muzzle jumps up and the gun comes back a little, then settles
	var kick := create_tween()
	kick.tween_property(gun, "rotation", aim - 0.55, 0.05)
	kick.parallel().tween_property(gun, "position", aim_at + Vector2(-3.0 * px, -1.0 * px), 0.05)
	kick.tween_property(gun, "rotation", aim, 0.2).set_trans(Tween.TRANS_SINE)
	kick.parallel().tween_property(gun, "position", aim_at, 0.2).set_trans(Tween.TRANS_SINE)
	if not pips.is_empty():
		var spent: Sprite2D = pips.pop_back()
		var pop := create_tween().set_parallel()
		pop.tween_property(spent, "position:y", spent.position.y - 10.0 * px, 0.25)
		pop.tween_property(spent, "modulate", Color(1, 1, 1, 0), 0.25)
		pop.chain().tween_callback(spent.queue_free)
	_eject_casing(gun.position + Vector2(1.0 * px, -4.0 * px).rotated(gun.rotation), node.position.y, px, gun.z_index)
	await _wait(0.05)
	await _hurt(target, power, c)
	var left := RPG.pistol_rounds
	_say("The pistol is EMPTY." if left == 0 else ("1 round left." if left == 1 else "%d rounds left." % left))
	await _wait(0.35)
	# gun down and away
	var down := create_tween().set_parallel()
	down.tween_property(gun, "position", hip, 0.2).set_trans(Tween.TRANS_SINE)
	down.tween_property(gun, "rotation", 1.1, 0.2)
	down.tween_property(gun, "modulate:a", 0.0, 0.2).set_delay(0.08)
	for r in pips:
		down.tween_property(r, "modulate:a", 0.0, 0.2)
	await _finished(down)
	gun.queue_free()
	for r in pips:
		r.queue_free()
	if pm != null:
		pm.sprite.play(&"idle")


## Where the front (right) edge of a party member's body is, a fraction of the way down from the top
## of their figure, on the stage: read off the frame they're showing now.
func _front_of(pm: PartyMember, frac: float) -> Vector2:
	var tex: Texture2D = pm.sprite.sprite_frames.get_frame_texture(pm.sprite.animation, pm.sprite.frame)
	if tex == null:
		return pm.position
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var top := -1
	var bot := -1
	for y in h:
		for x in range(0, w, 2):
			if img.get_pixel(x, y).a > 0.5:
				if top < 0:
					top = y
				bot = y
				break
	if top < 0:
		return pm.position
	var row := int(lerpf(top, bot, frac))
	var front := w / 2
	for x in w:
		var sx := (w - 1 - x) if pm.sprite.flip_h else x
		if img.get_pixel(sx, row).a > 0.5:
			front = x
	# frame px -> stage (the sprite is centred, offset by sprite.offset)
	var local := Vector2(front - w / 2.0, row - h / 2.0) + pm.sprite.offset
	return pm.position + (pm.sprite.position + local * pm.sprite.scale) * pm.scale   # party members live on _stage


## The spent casing: out of the top of the slide, up and back over the shooter's shoulder, spinning,
## then it bounces twice on the floor (with a tink each time) and fades out.
func _eject_casing(from: Vector2, floor_y: float, px: float, z: int) -> void:
	var shell := Sprite2D.new()
	shell.texture = SHELL_TEX
	shell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shell.scale = Vector2.ONE * px
	shell.position = from
	shell.z_index = z
	_stage.add_child(shell)
	var land_x := from.x - randf_range(70.0, 110.0)
	var peak := from.y - randf_range(60.0, 90.0)
	var tw := create_tween()
	tw.tween_property(shell, "position:y", peak, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(shell, "position:y", floor_y - px, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _sfx_play("res://assets/sfx/shell_casing.wav", -6.0))   # its bounces are in the sound
	tw.tween_property(shell, "position:y", floor_y - px - 18.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(shell, "position:y", floor_y - px, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(shell, "position:y", floor_y - px - 6.0, 0.05)
	tw.tween_property(shell, "position:y", floor_y - px, 0.05)
	tw.tween_interval(0.6)
	tw.tween_property(shell, "modulate:a", 0.0, 0.4)
	tw.tween_callback(shell.queue_free)
	var side := create_tween().set_parallel()
	side.tween_property(shell, "position:x", land_x, 0.4)
	side.tween_property(shell, "rotation", -TAU * 2.5, 0.4)
	side.chain().tween_property(shell, "position:x", land_x - 14.0, 0.28)
	side.chain().tween_property(shell, "rotation", -TAU * 2.5 - PI, 0.28)


func _arrow_shot(from: Node2D, focus: Dictionary) -> void:
	var tex: Texture2D = load("res://assets/fx/fx_arrow_angles.png")
	# the middle of the arrow on the string at full draw (frame 4 of ben_bow.png: x 48-77, row 44;
	# source px from the feet, x2.75 art scale)
	var start := from.position + Vector2(14.5, -66) * 2.75 * from.scale.x
	var end := Vector2(focus["x"] - 20.0, focus["top"] + 70.0)
	var t := clampf(start.distance_to(end) / 1400.0, 0.15, 0.4)
	var deg := clampf(rad_to_deg((end - start).angle()), -24.0, 24.0)
	var cell := AtlasTexture.new()
	cell.atlas = tex
	cell.region = Rect2(40 * int(round((deg + 24.0) / 3.0)), 0, 40, 24)
	var parts: Array[Sprite2D] = []
	# afterimages first (drawn under the arrow), each a little further behind and fainter
	for i in [2, 1, 0]:
		var s := Sprite2D.new()
		s.name = "Arrow" if i == 0 else "ArrowTrail%d" % i
		s.texture = cell
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * 2.75 * from.scale.x
		s.z_index = 800
		s.modulate.a = [1.0, 0.28, 0.12][i]
		s.position = start
		_stage.add_child(s)
		parts.append(s)
		var tw := create_tween()
		tw.tween_interval(0.035 * i)
		tw.tween_property(s, "position", end, t)
	await get_tree().create_timer(t).timeout
	for s in parts:
		s.queue_free()


# ------------------------------------------------------------------ enemy turns

## Where an enemy stops to hit t: 150 px in front of them, or, when a party member in a nearer row
## stands there (Joseph in front of Ben), just past that member, so it isn't hidden behind them.
## Returns [x, draw order].
func _attack_spot(t: Dictionary) -> Array:
	var x := float(t["x"]) + 150.0
	var z := int(t["y"]) - 299
	for p: Dictionary in party:
		if is_same(p, t) or p["down"] or float(p["y"]) <= float(t["y"]):
			continue
		if absf(float(p["x"]) - x) < 130.0:
			x = maxf(x, float(p["x"]) + 120.0)
			z = maxi(z, (p["node"] as Node2D).z_index + 1)
	return [x, z]


func _enemy_turn(e: Dictionary) -> void:
	_turn_label.text = "ROUND %d  -  #%d %s" % [round_no, e["num"], e["name"]]
	e["guard"] = false
	if data.has("brawler") and (data["brawler"] as Dictionary).has("comic"):
		await _brawl_comic(e)
		return
	if e["stun"]:
		e["stun"] = false
		_say("%s is still grovelling." % e["name"])
		_refresh()
		await _wait(0.9)
		return
	if _has_effect(e, "pin"):
		_say("%s is PINNED to the floor and can't move." % e["name"])
		_float_number(e, "PINNED", PIN_COLOR)
		_refresh()
		await _wait(1.0)
		return   # _tick_effects counts the pin down after this turn
	if e.has("boss") and await _boss_beat(e):
		return
	var pool := _alive(party)
	# Rizzed: leaves Joseph alone while anyone else is still up.
	if _has_effect(e, "rizz") and pool.size() > 1:
		pool = pool.filter(func(p: Dictionary) -> bool: return p["id"] != "joseph")
	var plan := _pick_attack(e, pool)
	var atk: Dictionary = plan["atk"]
	var targets: Array[Dictionary] = []
	if atk.get("all", false):
		targets = pool
	else:
		targets.append(plan["victim"])
	_say("%s uses %s!" % [e["name"], atk["name"]])
	var node: Node2D = e["node"]
	var art: Dictionary = ENEMY_ART.get(e["id"], {})
	var move: Array = art.get("moves", {}).get(atk["name"], [])
	var pointers := _point_along(e)
	if atk.has("birth"):
		for t in targets:
			if not t["down"]:
				await _birth(e, atk, t, move)
		targets.clear()
	if atk.get("in_place", false):
		await _in_place_move(e, atk, move, targets)
		targets.clear()
	# One target at a time: walk up to them, attack, the damage lands, then on to the next one
	# (a move that hits everyone visits each of them in turn), then back to his spot.
	for t in targets:
		if t["down"]:
			continue
		var dmg := _damage(int(atk.get("power", 0)), int(e["atk"]), t, false, 0, e)
		if e["weak"]:
			dmg = _rattled(dmg)
		if t["guard"]:
			dmg = int(ceil(dmg * _guard_mult(t)))
		if data.get("one_punch", false):
			dmg = maxi(dmg, int(t["hp"]))   # a scripted fight: the first hit knocks them out (Dera)
		_enemy_aim = {"atk": atk, "t": t, "dmg": dmg}
		var spot := _attack_spot(t)
		await _walk(node, Vector2(spot[0], t["y"]), spot[1], 1500.0 if atk.get("rush", false) else 520.0)
		_face(node, -1)
		if not move.is_empty() and node is AnimatedSprite2D and (node as AnimatedSprite2D).sprite_frames.has_animation(StringName(move[0])):
			var spr := node as AnimatedSprite2D
			spr.play(StringName(move[0]))
			while spr.is_playing() and spr.frame < int(move[1]):
				await get_tree().process_frame
			await _hurt(t, dmg, e)
			await _rider(atk, t)
			if spr.is_playing():
				await spr.animation_finished
			spr.play(&"idle")
		else:
			var lunge := create_tween()
			lunge.tween_property(node, "position:x", node.position.x - 30.0, 0.08)
			lunge.tween_property(node, "position:x", node.position.x, 0.14)
			await _finished(lunge)
			await _wait(0.15)
			await _hurt(t, dmg, e)
			await _rider(atk, t)
	e["weak"] = false
	_enemy_aim = {}
	await _walk(node, Vector2(e["x"], e["y"]), int(e["y"]) - 300)
	_face(node, -1)
	for p in pointers:
		(p as AnimatedSprite2D).play(&"idle")
	_refresh()


func _finale_boss() -> Dictionary:
	for c in enemies:
		if c.get("finale_done", false):
			return c
	return enemies[0]


## A move that doesn't walk up to anyone ("in_place": Dr. Monkey's MONKEY DANCE): the animation plays
## once from her own spot, then it lands on every target: its "power" as damage (if any), then its rider.
func _in_place_move(e: Dictionary, atk: Dictionary, move: Array, targets: Array[Dictionary]) -> void:
	var node: Node2D = e["node"]
	_face(node, -1)
	if not move.is_empty() and node is AnimatedSprite2D and (node as AnimatedSprite2D).sprite_frames.has_animation(StringName(move[0])):
		var spr := node as AnimatedSprite2D
		spr.play(StringName(move[0]))
		await spr.animation_finished
		spr.play(&"idle")
	else:
		await _wait(0.6)
	for t in targets:
		if t["down"]:
			continue
		if int(atk.get("power", 0)) > 0:
			var dmg := _damage(int(atk["power"]), int(e["atk"]), t, false, 0, e)
			if e["weak"]:
				dmg = _rattled(dmg)
			if t["guard"]:
				dmg = int(ceil(dmg * _guard_mult(t)))
			await _hurt(t, dmg, e)
		if not t["down"]:
			await _rider(atk, t)
	if atk.has("def_down"):
		_say("Everyone's DEFENSE drops %d%%!" % int(round(float(atk["def_down"]) * 100.0)))
		await _wait(0.7)


## A boss's extra beats at the start of its turn (data "boss", Dr. Monkey). Returns true when that
## used up the turn.
##   rage_at: f            below that share of her HP she goes into a RAGE, once: her "show" animation,
##                         and every cooldown is rage_cooldown_cut shorter from then on (free, she still attacks);
##                         then rage_lines are said
##   feast_at / feast_hp   once per fight, below that share of her HP, she eats her whole banana pile
##                         and gets feast_hp back (feast_share: that share of her max HP instead). Not here: it happens the moment she drops that low,
##                         between turns, where she stands, and uses nobody's turn (_hurt, _feast)
func _boss_beat(e: Dictionary) -> bool:
	var b: Dictionary = e["boss"]
	var node: Node2D = e["node"]
	var spr := node as AnimatedSprite2D
	var share := float(e["hp"]) / float(e["max"])
	if b.has("rage_at") and not e.get("raged", false) and share <= float(b["rage_at"]):
		e["raged"] = true
		e["rage_cut"] = int(b.get("rage_cooldown_cut", 1))
		_say("%s is ENRAGED!" % e["name"])
		node.modulate = Color(1.35, 0.75, 0.7)
		_rumble()
		if spr != null and spr.sprite_frames.has_animation(&"chest_bang"):
			spr.play(&"chest_bang")
			await spr.animation_finished
			spr.play(&"idle")
		else:
			await _wait(1.0)
		_float_number(e, "RAGE", Color(1, 0.35, 0.25))
		await _wait(0.6)
		await level.say_lines(b.get("rage_lines", []))   # Joseph: "SHE'S GOING MONKEY MODE!"
	return false


func _feast(e: Dictionary) -> void:
	if e["down"]:
		return
	var hp := int(e["boss"].get("feast_hp", 10))
	if e["boss"].has("feast_share"):   # a share of her max HP (Dr. Monkey: half)
		hp = int(round(float(e["max"]) * float(e["boss"]["feast_share"])))
	_say("%s eats her ENTIRE banana pile!" % e["name"])
	await _banana_feast(e)
	_heal(e, hp)
	_say("%s gets back %d HP!" % [e["name"], hp])
	await _wait(1.0)
	await level.say_lines(e["boss"].get("feast_lines", []))   # Sanjeev: "NOOOOOOOOOOOOOOOOO!"


## Dr. Monkey's feast: bananas stream off the pile (left, in the jungle background) into her mouth while
## she plays "eat" (her "throw" wind-up if there's no "eat").
func _banana_feast(e: Dictionary) -> void:
	var node: Node2D = e["node"]
	var spr := node as AnimatedSprite2D
	var mouth := Vector2(float(e["x"]) - 20.0, float(e["top"]) + 60.0)
	var anim := &"eat" if spr != null and spr.sprite_frames.has_animation(&"eat") else &"idle"
	if spr != null:
		spr.play(anim)
	for i in 28:
		var b := ColorRect.new()
		b.color = Color(1.0, 0.85, 0.2) if i % 3 else Color(0.95, 0.75, 0.1)
		b.size = Vector2(14, 6)
		b.pivot_offset = b.size / 2.0
		b.position = Vector2(randf_range(30.0, 230.0), randf_range(170.0, 250.0))
		b.z_index = 600
		_stage.add_child(b)
		var tw := create_tween().set_parallel()
		tw.tween_property(b, "position:x", mouth.x, 0.55)
		tw.tween_property(b, "position:y", mouth.y - 120.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "position:y", mouth.y, 0.27).set_delay(0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "rotation", randf_range(-8.0, 8.0), 0.55)
		tw.chain().tween_callback(b.queue_free)
		await _wait(0.07)
	# the pile's gone: the background without it fades in (data "feast_patch", the same patch the
	# jungle map shows after the fight)
	var fp: Dictionary = data.get("feast_patch", {})
	if not fp.is_empty() and _bg != null:
		var at := _bg.texture as AtlasTexture
		var k := _bg.size.x / at.region.size.x
		var patch := TextureRect.new()
		patch.texture = load(String(fp["tex"]))
		patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		patch.stretch_mode = TextureRect.STRETCH_SCALE
		patch.position = (Vector2(float(fp["x"]), float(fp["y"])) - at.region.position) * k
		patch.size = patch.texture.get_size() * k
		patch.modulate.a = 0.0
		_bg.add_child(patch)
		create_tween().tween_property(patch, "modulate:a", 1.0, 0.5)
	await _wait(0.6)
	if spr != null:
		if spr.is_playing() and not spr.sprite_frames.get_animation_loop(anim):
			await spr.animation_finished
		spr.play(&"idle")


## An enemy's turn, played to win: every ready move is tried on every target it could hit, scored,
## and the best one is used (with a little noise, so the same fight doesn't always go the same way).
## Returns {"atk": the move, "victim": who a one-target move goes for}. pool = who it may hit.
## What it goes for (_victim_score):
## - a knockout above all: a member who's down loses every turn after, so a hit that finishes
##   someone wins out, and the more dangerous they are the better
## - otherwise as much real damage as it can do: it sees DEFENSE, GUARD, the goblin
##   shield and its own weakness the way the hit will, so it hits the unguarded, unshielded ones
## - whoever is the biggest threat (_threat): who has done the most damage this fight, hits
##   hardest, is in Monkey Mode, or is praying; and whoever hit it last (payback)
## - the hurt ones: the lower someone's HP, the more it wants to finish them off
## - Stunned / SICK / -DEFENSE moves go on the ones that don't already have them, and a stun goes
##   on the biggest threat; MONKEY DANCE's -30% DEFENSE is worth more the more of the party it
##   catches and the more enemies are left to hit them
## A move with a "cooldown" can't be used again for that many of its turns after it's used (the
## mother goblin's big moves), and using one costs a little, so when the plain one (SWIPE) does the
## job just as well (it finishes someone off anyway) the big one is saved for later.
func _pick_attack(e: Dictionary, pool: Array[Dictionary]) -> Dictionary:
	if not e.has("cool"):
		e["cool"] = {}
	var cool: Dictionary = e["cool"]
	for k in cool.keys():
		cool[k] = int(cool[k]) - 1
		if int(cool[k]) <= 0:
			cool.erase(k)
	var ready: Array = (e["attacks"] as Array).filter(func(a: Dictionary) -> bool: return not cool.has(a["name"]))
	if ready.is_empty():
		ready = e["attacks"]
	var best: Dictionary = {}
	var best_score := -INF
	# Grunts (goblins, the volleyball team) don't plan: they pick someone more or less at random
	# (_grunt_victim) and only then their best move on them. Bosses ("smart") weigh every move on
	# every target.
	var grunt: bool = not e.get("smart", false)
	var grunt_pool: Array[Dictionary] = pool
	if grunt and pool.size() > 1:
		grunt_pool = [_grunt_victim(e, pool)]
	for a: Dictionary in ready:
		var plan := _move_plan(e, a, pool if a.get("all", false) else grunt_pool)
		var score: float = float(plan["score"]) * randf_range(0.9, 1.1) - 1.5 * int(a.get("cooldown", 0))
		if score > best_score:
			best_score = score
			best = plan
	var atk: Dictionary = best["atk"]
	if int(atk.get("cooldown", 0)) > 0:
		# counts down at the start of each of its turns; Dr. Monkey's rage makes them shorter
		cool[atk["name"]] = maxi(1, int(atk["cooldown"]) + 1 - int(e.get("rage_cut", 0)))
	if grunt and not atk.get("all", false) and best["victim"] is Dictionary and best["victim"].has("id"):
		_grunt_hits[String(best["victim"]["id"])] = round_no
	Game.log_beat("battle AI: %s -> %s%s (%.1f)" % [e["name"], atk["name"],
		"" if atk.get("all", false) else " on " + String(best["victim"].get("name", "?")), best_score])
	return best


## Who a grunt goes for: anyone standing, by a loose weighted roll. A little more likely to hit
## back at whoever hit it last, a little less likely to swing at someone guarding, and it spreads
## out: someone another grunt already went for this round is half as likely to be picked again.
## No finishing off the weakest, no ganging up.
func _grunt_victim(e: Dictionary, pool: Array[Dictionary]) -> Dictionary:
	var weights: Array[float] = []
	var total := 0.0
	for t in pool:
		var w := 1.0
		if String(e.get("hit_by", "")) == String(t["id"]):
			w += 0.6
		if t["guard"]:
			w *= 0.6
		if int(_grunt_hits.get(String(t["id"]), -1)) == round_no:
			w *= 0.5
		weights.append(w)
		total += w
	var roll := randf() * total
	for i in pool.size():
		roll -= weights[i]
		if roll <= 0.0:
			return pool[i]
	return pool[pool.size() - 1]


## One move's worth this turn: a one-target move is worth its best target, a move that hits
## everyone is worth all of them together. {"atk", "victim", "score"}
func _move_plan(e: Dictionary, atk: Dictionary, pool: Array[Dictionary]) -> Dictionary:
	if atk.get("all", false):
		var total := 0.0
		for t in pool:
			total += _victim_score(e, atk, t)
		if atk.has("def_down"):
			# a weaker party is worth more the more enemies are still up to hit it
			total *= 0.6 + 0.4 * _alive(enemies).size()
		return {"atk": atk, "victim": {}, "score": total}
	var victim: Dictionary = pool[0]
	var top := -INF
	for t in pool:
		var s := _victim_score(e, atk, t)
		if s > top:
			top = s
			victim = t
	return {"atk": atk, "victim": victim, "score": top}


## How much this enemy wants to use this move on t (see _pick_attack).
func _victim_score(e: Dictionary, atk: Dictionary, t: Dictionary) -> float:
	var hits := maxi(1, int(atk.get("birth", 1)))   # ACID PUKE's baby stabs 3 times
	var per_hit := _enemy_hit(e, atk, t)
	var dmg := per_hit * hits
	# the goblin shield takes whole hits until it runs off
	var gob: Variant = t.get("gob")
	if gob != null and per_hit > 0:
		var gob_hp := int((gob as Dictionary)["hp"])
		var wasted := 0
		var h := 0
		while h < hits and gob_hp > 0:
			gob_hp -= per_hit
			wasted += per_hit
			h += 1
		dmg -= wasted
	var left := int(t["hp"])
	var real := mini(dmg, int(t["hp"]))   # HP it actually takes off
	var threat := _threat(e, t)
	var score := 2.0 * real + threat
	var survives := dmg < left
	if dmg > 0 and not survives:
		score += 25.0 + 3.0 * threat                                      # KNOCKOUT
	else:
		score += 6.0 * float(real) / float(maxi(1, left))                 # a big bite out of what's left
		score += 4.0 * (1.0 - float(t["hp"]) / float(maxi(1, int(t["max"]))))   # finish off the hurt
	if survives:
		if atk.get("stun", false):
			score += -4.0 if t.get("stun", false) else 4.0 + 1.5 * threat
		if atk.has("sick"):
			score += 0.5 if _has_effect(t, "sick") else 1.5 * mini(int(atk["sick"]), int(t["hp"]) - real - 1)
		if atk.has("def_down"):
			score += 0.5 if _has_effect(t, "def_down") else 2.0 + 10.0 * float(atk["def_down"])
	if gob != null and per_hit > 0:
		score += 1.0   # knocking the goblin shield off is something, at least
	return score


## CRACKLE's rattle on an attack: 25% less damage (rounded), and always at least 1 less.
func _rattled(dmg: int) -> int:
	return maxi(0, dmg - maxi(1, int(round(dmg * 0.25))))


## The damage one hit of this enemy move does to t, worked out the way the hit itself will be
## (_enemy_turn): DEFENSE and -DEFENSE, the enemy's weakness, GUARD.
func _enemy_hit(e: Dictionary, atk: Dictionary, t: Dictionary) -> int:
	if int(atk.get("power", 0)) <= 0:
		return 0
	var dmg := _damage(int(atk["power"]), int(e["atk"]), t, false, 0, e)
	if e["weak"]:
		dmg = _rattled(dmg)
	if t["guard"]:
		dmg = int(ceil(dmg * _guard_mult(t)))
	return dmg


## How dangerous a party member looks to an enemy right now: damage done this fight, how hard they
## can hit, Sanjeev's Monkey Mode, Joseph's prayer, and payback for the last hit on it.
func _threat(e: Dictionary, t: Dictionary) -> float:
	var thr := 0.6 * float(t.get("dealt", 0)) + 0.4 * maxi(int(t.get("atk", 0)), int(t.get("int", 0)))
	if t["id"] == "sanjeev" and monkey_turns > 0:
		thr += 4.0
	if t["id"] == "joseph":
		if not _prayer.is_empty():
			thr += 1.5
	for fx: Dictionary in _effects(t):
		if fx.has("mult_bonus") and float(fx["mult_bonus"]) > 0.0:
			thr += 1.5   # blessed with STRENGTH
	if String(e.get("hit_by", "")) == String(t["id"]):
		thr += 2.0
	return thr


## The mother goblin, beaten ("explode" in the battle): she swells and shakes, blows up in a flash,
## and where she stood there's a pile of treasure (the loot). Sanjeev, Ben and Joseph react.
func _explode_into_treasure() -> void:
	var e: Dictionary = enemies[0]
	var node: Node2D = e["node"]
	await _wait(0.6)
	await level.say_lines([["sanjeev", "What’s happening to her..."]])
	_say("")
	# swelling, shaking, flashing
	var base := node.scale
	var x0 := node.position.x
	var tw := create_tween()
	for i in 10:
		var k := 1.0 + 0.03 * (i + 1)
		tw.tween_property(node, "scale", Vector2(base.x * k * 1.06, base.y * k), 0.09)
		tw.parallel().tween_property(node, "position:x", x0 + (6.0 if i % 2 == 0 else -6.0), 0.09)
		tw.parallel().tween_property(node, "modulate", Color(1.6, 1.6, 1.2) if i % 2 == 0 else Color.WHITE, 0.09)
	await _finished(tw)
	# the blast
	_hit_sfx.pitch_scale = 0.55
	_hit_sfx.play()
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 0.9, 1)
	flash.size = Vector2(4000, 4000)
	flash.position = Vector2(-1000, -1000)
	flash.z_index = 900
	_stage.add_child(flash)
	node.visible = false
	var feet := node.position
	var mid := feet + Vector2(0, -float(e["y"] - e["top"]) * 0.5)
	var fade := create_tween()
	fade.tween_property(flash, "modulate:a", 0.0, 0.5)
	fade.tween_callback(flash.queue_free)
	# she bursts: chunks of her own body (cut from her sprite), blood and gobs of flesh spray out,
	# blood splashes across the floor, and the treasure she was full of rains down into a pile
	var spr := node as AnimatedSprite2D
	var tex: Texture2D = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame) if spr != null else null
	var sc: Vector2 = node.scale
	var flying: Array = []
	var fly := create_tween().set_parallel()
	if tex != null:
		var img := tex.get_image()
		var used := img.get_used_rect()
		for i in 14:
			var w := randi_range(10, 22)
			var h := randi_range(10, 22)
			var rx := used.position.x + randi_range(0, maxi(0, used.size.x - w))
			var ry := used.position.y + randi_range(0, maxi(0, used.size.y - h))
			var piece := img.get_region(Rect2i(rx, ry, w, h))
			piece.convert(Image.FORMAT_RGBA8)
			# torn, not square: only a ragged blob of it, its edge darkened with blood
			var cx := w / 2.0
			var cy := h / 2.0
			for py in h:
				for px in w:
					var dd := Vector2((px - cx) / (w * 0.5), (py - cy) / (h * 0.5)).length() + randf_range(-0.18, 0.18)
					if dd > 0.95:
						piece.set_pixel(px, py, Color(0, 0, 0, 0))
					elif dd > 0.7 and piece.get_pixel(px, py).a > 0.0:
						piece.set_pixel(px, py, piece.get_pixel(px, py).lerp(Color(0.45, 0.02, 0.03), 0.7))
			if piece.get_used_rect().size.x < 4:
				continue
			var chunk := Sprite2D.new()
			chunk.texture = ImageTexture.create_from_image(piece)
			chunk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			chunk.scale = Vector2(absf(sc.x), sc.y)
			chunk.modulate = Color(1.0, 0.85, 0.82)   # bloodied
			chunk.position = mid + Vector2(randf_range(-30, 30), randf_range(-40, 40))
			chunk.z_index = int(node.z_index) + 2
			_stage.add_child(chunk)
			flying.append(chunk)
			# off to the sides, clear of the treasure pile that builds up where she stood
			var side := -1.0 if randf() < 0.5 else 1.0
			var land := Vector2(feet.x + side * randf_range(200, 340), feet.y - randf_range(10, 60))
			var peak := Vector2(lerpf(chunk.position.x, land.x, 0.5), mid.y - randf_range(80, 220))
			var t_air := randf_range(0.6, 0.9)
			var from := chunk.position
			fly.tween_method(func(k: float) -> void:
				chunk.position = from.lerp(peak, k).lerp(peak.lerp(land, k), k), 0.0, 1.0, t_air)
			fly.tween_property(chunk, "rotation", randf_range(-9.0, 9.0), t_air)
	var blood_cols := [Color(0.55, 0.02, 0.03), Color(0.42, 0.0, 0.02), Color(0.7, 0.06, 0.05), Color(0.3, 0.05, 0.03), Color(0.36, 0.5, 0.16)]
	for i in 90:
		var r := ColorRect.new()
		var sz := randf_range(4.0, 12.0)
		r.size = Vector2(sz, sz * randf_range(0.5, 1.0))
		r.color = blood_cols[randi() % blood_cols.size()]
		r.position = mid
		r.z_index = int(node.z_index) + 2
		_stage.add_child(r)
		flying.append(r)
		var out := mid + Vector2(randf_range(-340, 340), randf_range(-280, 20))
		var land := Vector2(out.x + randf_range(-40, 40), feet.y - randf_range(0, 60))
		fly.tween_property(r, "position", out, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(r, "position", land, 0.45).set_delay(0.3 + randf_range(0.0, 0.2)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(r, "size", Vector2(r.size.x * 2.2, r.size.y * 0.6), 0.1).set_delay(0.85)   # splats
	# a red mist where she stood
	for i in 60:
		var m := ColorRect.new()
		m.size = Vector2(6, 6)
		m.color = Color(0.5, 0.02, 0.03, 0.55)
		m.position = mid + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		m.z_index = int(node.z_index) + 3
		_stage.add_child(m)
		var mt := create_tween().set_parallel()
		mt.tween_property(m, "position", m.position + Vector2(randf_range(-160, 160), randf_range(-160, 60)), 0.9)
		mt.tween_property(m, "scale", Vector2.ONE * randf_range(0.5, 1.4), 0.9)
		mt.tween_property(m, "modulate:a", 0.0, 0.9)
		mt.chain().tween_callback(m.queue_free)
	# pools of blood on the floor
	for i in 7:
		var pool := Polygon2D.new()
		var pts := PackedVector2Array()
		var rad := randf_range(26.0, 70.0)
		for k in 14:
			var ang := TAU * k / 14.0
			pts.append(Vector2(cos(ang) * rad * randf_range(0.75, 1.2), sin(ang) * rad * 0.28 * randf_range(0.75, 1.2)))
		pool.polygon = pts
		pool.color = Color(0.38, 0.0, 0.02, 0.0)
		pool.position = Vector2(feet.x + randf_range(-220, 220), feet.y - randf_range(10, 50))
		pool.z_index = int(node.z_index) - 1
		_stage.add_child(pool)
		flying.append(pool)
		create_tween().tween_property(pool, "color:a", 0.85, 0.6).set_delay(0.6 + randf_range(0.0, 0.3))
	# the treasure (tools/build_treasure_pile.py, a Diffus render): bits of silver, potions and slime
	# spray up out of her, rain down, and the heap builds up from the floor where she stood, the crown on top
	var pile_tex: Texture2D = load("res://assets/fx/treasure_pile.png")
	var pile_img := pile_tex.get_image()
	var ps := absf(sc.x)
	var pile := Sprite2D.new()
	pile.texture = pile_tex
	pile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pile.centered = false
	pile.offset = Vector2(-pile_img.get_width() / 2.0, -pile_img.get_height())
	pile.position = feet + Vector2(0, -34)   # up off the bottom cards, like where the old coins landed
	pile.scale = Vector2(ps, 0.0)
	pile.z_index = int(node.z_index) + 1
	_stage.add_child(pile)
	var grow := create_tween()
	grow.tween_interval(0.5)
	grow.tween_property(pile, "scale", Vector2(ps, ps * 1.08), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	grow.tween_property(pile, "scale", Vector2(ps, ps), 0.12)
	var pw := pile_img.get_width() * ps
	var ph := pile_img.get_height() * ps
	for i in 46:
		# a little piece of the pile itself: a coin, a bit of potion glass, a smear of slime
		var w := randi_range(3, 6)
		var h := randi_range(2, 5)
		var bit := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for tries in 12:
			var rx := randi_range(0, pile_img.get_width() - w)
			var ry := randi_range(pile_img.get_height() / 3, pile_img.get_height() - h)
			bit = pile_img.get_region(Rect2i(rx, ry, w, h))
			if bit.get_pixel(w / 2, h / 2).a > 0.5:
				break
		var c := Sprite2D.new()
		c.texture = ImageTexture.create_from_image(bit)
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.scale = Vector2(ps, ps)
		c.position = mid
		c.z_index = int(node.z_index) + 2
		_stage.add_child(c)
		flying.append(c)
		var dx := randf_range(-1.0, 1.0)
		var land := Vector2(feet.x + dx * pw * 0.42, feet.y - (1.0 - absf(dx)) * ph * randf_range(0.2, 0.6))
		var out := mid + Vector2(randf_range(-200, 200), randf_range(-260, -60))
		fly.tween_property(c, "position", out, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(c, "rotation", randf_range(-8.0, 8.0), 0.9)
		fly.tween_property(c, "position", land, 0.5).set_delay(0.4 + randf_range(0.0, 0.3)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		# landed: it's part of the heap now
		fly.tween_property(c, "modulate:a", 0.0, 0.15).set_delay(0.95 + randf_range(0.0, 0.2))
	var quake := create_tween()
	var base_pos := _stage.position
	for q in 8:
		quake.tween_property(_stage, "position", base_pos + Vector2(randf_range(-10, 10), randf_range(-8, 8)), 0.05)
	quake.tween_property(_stage, "position", base_pos, 0.05)
	await _finished(fly)
	await _wait(0.5)
	await level.say_lines([["ben", "..."], ["joseph", "WE’RE RICH!"]])
	_say("")


## The mother goblin's ACID PUKE ("birth": stabs): from where she stands she pukes a baby goblin onto
## them; it clings on and stabs (1 each, "birth" times), jumps off and runs off the stage, and they're
## left with the move's rider (SICK). Her "puke" animation if she has one (its hit frame in "moves").
func _birth(e: Dictionary, atk: Dictionary, t: Dictionary, move: Array) -> void:
	var node: Node2D = e["node"]
	_face(node, -1)
	var spr := node as AnimatedSprite2D
	if spr != null and not move.is_empty() and spr.sprite_frames.has_animation(StringName(move[0])):
		spr.play(StringName(move[0]))
		while spr.is_playing() and spr.frame < int(move[1]):
			await get_tree().process_frame
	var mouth := node.position + Vector2(-0.18, -0.92) * float(ENEMY_ART.get(e["id"], {}).get("height", 44.0)) * node.scale.y
	var chest := Vector2(t["x"] + 26.0 * t["s"], t["y"] - 150.0 * t["s"])
	# the puke: a spray of green gobs in an arc, the baby riding in the middle of it
	var arc := func(p: Node2D, from: Vector2, to: Vector2, time: float, delay: float) -> Tween:
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_method(func(k: float) -> void:
			p.position = from.lerp(to, k) + Vector2(0, -70.0 * 4.0 * k * (1.0 - k)), 0.0, 1.0, time)
		return tw
	for i in 9:
		var gob := ColorRect.new()
		var sz := randf_range(7.0, 14.0)
		gob.size = Vector2(sz, sz)
		gob.pivot_offset = gob.size / 2.0
		gob.color = Color(0.55, 0.85, 0.2).lerp(Color(0.85, 0.95, 0.35), randf())
		var holder := Node2D.new()
		holder.z_index = 520
		holder.add_child(gob)
		_stage.add_child(holder)
		var to := chest + Vector2(randf_range(-30, 30), randf_range(-25, 40))
		var tw: Tween = arc.call(holder, mouth, to, 0.45, i * 0.025)
		tw.tween_property(gob, "modulate:a", 0.0, 0.35)
		tw.tween_callback(holder.queue_free)
	var baby := _enemy_sprite(ENEMY_ART["goblin"])
	baby.scale = Vector2.ONE * 2.75 * float(t["s"]) * 0.85
	baby.z_index = int(t["node"].z_index) + 2
	_stage.add_child(baby)
	_face(baby, -1)
	baby.play(&"idle")
	await _finished(arc.call(baby, mouth, chest, 0.45, 0.04))
	if spr != null:
		spr.play(&"idle")
	_say("A baby goblin clings to %s!" % t["name"])
	for i in int(atk["birth"]):
		if t["down"]:
			break
		baby.play(&"stab")
		while baby.is_playing() and baby.frame < 2:
			await get_tree().process_frame
		await _hurt(t, int(atk.get("power", 1)), e)
	# jumps off, and away off the stage
	var floor_y: float = t["y"] + 6.0
	var hop := create_tween()
	hop.tween_property(baby, "position", Vector2(baby.position.x + 40.0, floor_y - 60.0), 0.14).set_ease(Tween.EASE_OUT)
	hop.tween_property(baby, "position", Vector2(baby.position.x + 70.0, floor_y), 0.16).set_ease(Tween.EASE_IN)
	await _finished(hop)
	baby.play(&"walk")
	baby.speed_scale = 1.6
	var run := create_tween()
	run.tween_property(baby, "position:x", -120.0, (baby.position.x + 120.0) / 700.0)
	run.tween_callback(baby.queue_free)
	var blocked: bool = t.get("blocked", false)
	await _rider(atk, t)
	if not blocked:
		_event_check("birth", t, e, 1)


## What an enemy move leaves behind on whoever it hit (and didn't knock out):
## "stun": true   Stunned, they lose their next turn (the mother goblin's BELLY FLOP)
## "sick": n      SICK for n turns: 1 HP lost at the end of each of their turns; Nausea Tablets cure it
##                (her ACID PUKE)
## "def_down": f   DEFENSE cut by f (0.3 = -30%) for "turns" turns (Dr. Monkey's MONKEY DANCE)
func _rider(atk: Dictionary, t: Dictionary) -> void:
	if t["down"] or t.get("blocked", false):
		return
	if atk.get("stun", false) and t["side"] == "party":
		t["stun"] = true
		# flattened: down on the floor, then back up with the wake-up animation
		var pm := t["node"] as PartyMember
		if pm != null:
			pm.knock_down()
			await _wait(0.8)
			await pm.get_up()
		_float_number(t, "STUNNED", Color(1, 0.85, 0.3))
		_say("%s is Stunned!" % t["name"])
		_refresh()
		await _wait(0.6)
	if atk.has("sick"):
		for old_e: Dictionary in _effects(t).duplicate():
			if old_e["kind"] == "sick":
				_remove_effect(t, old_e)   # a fresh dose starts the count again
		_add_effect(t, "sick", "sick", int(atk["sick"]))
		_float_number(t, "SICK", Color(0.6, 0.95, 0.3))
		_say("%s is SICK!" % t["name"])
		_refresh()
		await _wait(0.6)
	if atk.has("def_down"):
		for old_e: Dictionary in _effects(t).duplicate():
			if old_e["kind"] == "def_down":
				_remove_effect(t, old_e)
		var pct := int(round(float(atk["def_down"]) * 100.0))
		_add_effect(t, "def_down", "def_down", int(atk.get("turns", 3)),
			{"def_bonus": -float(atk["def_down"]), "label": "%s" % atk["name"], "wear": String(atk.get("wear", "dizziness"))})
		_float_number(t, "-%d%% DEF" % pct, Color(0.85, 0.45, 1.0))
		_refresh()
		await _wait(0.25)


func _hold_point(spr: AnimatedSprite2D) -> void:
	if spr.animation == &"point_up":
		spr.play(&"point")


## Builds an animated enemy from its strips (see ENEMY_ART). Faces left, standing.
const KIRTI := preload("res://scripts/battle/kirti_moves.gd")
const BOT_BREAK := preload("res://scripts/battle/bot_break.gd")


func _enemy_sprite(art: Dictionary) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var anims: Dictionary = art["anims"]
	for n in anims:
		var a: Array = anims[n]
		if String(a[0]).ends_with("/"):
			_folder_anim(frames, n, a)
			continue
		if not ResourceLoader.exists(a[0]):
			continue   # an animation whose art isn't made yet
		var tex: Texture2D = load(a[0])
		var w: int = a[1]
		var mirrored: bool = a.size() > 5 and a[5]
		if mirrored:
			var img := tex.get_image()
			img.flip_x()
			tex = ImageTexture.create_from_image(img)
		frames.add_animation(n)
		frames.set_animation_speed(n, a[3])
		frames.set_animation_loop(n, a[4])
		for f in a[2]:
			var at := AtlasTexture.new()
			at.atlas = tex
			var col := int(f)
			if mirrored:
				col = tex.get_width() / w - 1 - col
			at.region = Rect2(col * w, 0, w, tex.get_height())
			frames.add_frame(n, at)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = true
	s.offset = Vector2(0, float(art.get("offset", -50.0)))   # 100 px strips: feet on the node's position
	s.flip_h = true
	if art.has("tint"):
		var tn: Array = art["tint"]
		s.self_modulate = Color(tn[0], tn[1], tn[2])
	var sfx: Dictionary = art.get("sfx", {})
	if not sfx.is_empty():
		var player := AudioStreamPlayer.new()
		player.volume_db = -6.0
		s.add_child(player)
		s.frame_changed.connect(_enemy_sfx.bind(s, player, sfx))
	s.play(&"idle")
	return s


## An ENEMY_ART animation drawn as a folder of numbered frames (0.png, 1.png ...; Titan) instead of
## a strip. An exported game lists them as .import files, so those count too.
func _folder_anim(frames: SpriteFrames, n: String, a: Array) -> void:
	var d := DirAccess.open(String(a[0]).trim_suffix("/"))
	if d == null:
		return
	var nums: Array[int] = []
	for f in d.get_files():
		var base := f.trim_suffix(".import")
		if base.get_extension().to_lower() == "png" and base.get_basename().is_valid_int() and not nums.has(base.get_basename().to_int()):
			nums.append(base.get_basename().to_int())
	if nums.is_empty():
		return
	nums.sort()
	frames.add_animation(n)
	frames.set_animation_speed(n, a[3])
	frames.set_animation_loop(n, a[4])
	for i in nums:
		frames.add_frame(n, load("%s%d.png" % [a[0], i]))


## Plays an enemy's sound when its animation reaches the frame listed in ENEMY_ART "sfx": one of
## the listed sounds at random, never the same one twice in a row.
func _enemy_sfx(s: AnimatedSprite2D, player: AudioStreamPlayer, sfx: Dictionary) -> void:
	for e in sfx.get(String(s.animation), []):
		if s.frame != int(e[0]):
			continue
		var pool: Array = e[1] if e[1] is Array else [e[1]]
		var last: String = player.get_meta(&"last_" + String(s.animation), "")
		var pick: String = pool.pick_random()
		while pool.size() > 1 and pick == last:
			pick = pool.pick_random()
		player.set_meta(&"last_" + String(s.animation), pick)
		player.stream = load(pick)
		player.play()


## While another enemy attacks, anyone with a "point" animation (Coach O'Connor) raises his arm and
## points at the party, mind-controlling them, until the attack is over.
func _point_along(attacker: Dictionary) -> Array:
	var out := []
	for o in enemies:
		if o == attacker or o["down"] or not (o["node"] is AnimatedSprite2D):
			continue
		var spr := o["node"] as AnimatedSprite2D
		if not spr.sprite_frames.has_animation(&"point"):
			continue
		spr.play(&"point_up")
		spr.animation_finished.connect(_hold_point.bind(spr), CONNECT_ONE_SHOT)
		out.append(spr)
	return out


# ------------------------------------------------------------------ damage

func _hurt(t: Dictionary, amount: int, source: Dictionary) -> void:
	if t.get("gob") != null and String(source.get("side", "")) == "enemy" and amount > 0:
		await _gob_take(t, amount)
		return
	t["blocked"] = false
	var dmg := amount
	t["hp"] = maxi(0, t["hp"] - dmg)
	if data.get("tutorial", false):
		t["hp"] = t["max"]   # sparring: the number shows, the HP bar doesn't move
	# STAR PLAYER can't go down before Coach O'Connor feeds himself to her: low HP sets it up.
	if t["id"] == _boss_id() and not _eaten and t["hp"] <= int(ceil(t["max"] * float(data["boss"].get("heal_at", 0.4)))):
		t["hp"] = maxi(1, t["hp"])
		_eat_pending = true
	# Dr. Monkey won't go down: knocked to 0 she's back on 1 HP, to eat her banana pile if she
	# hasn't yet, and after that for DIVERSITY DAY, her last move (diversity_day.gd)
	if t["hp"] <= 0 and t.has("boss") and t["boss"].has("feast_at") and not t.get("finale_done", false):
		t["hp"] = 1
		if t.get("feasted", false) or not t["boss"].has("feast_hp"):
			t["finale_done"] = true
			_finale_pending = true
	if t.has("boss") and t["boss"].has("feast_at") and not t.get("feasted", false) \
			and t["hp"] > 0 and float(t["hp"]) / float(t["max"]) <= float(t["boss"]["feast_at"]):
		t["feasted"] = true
		_feast_pending = t
	if t["side"] == "enemy" and String(source.get("side", "")) == "party" and dmg > 0:
		# what the enemy AI remembers: who's been doing the damage, and who hit it last
		source["dealt"] = int(source.get("dealt", 0)) + dmg
		t["hit_by"] = source["id"]
	_float_number(t, "-%d" % dmg if dmg > 0 else "0", Color(1, 0.35, 0.3) if dmg > 0 else Color(0.8, 0.8, 0.85))
	if dmg > 0:
		_hit_sfx.pitch_scale = randf_range(0.92, 1.06)
		_hit_sfx.play()
		var pm: PartyMember = t["node"] as PartyMember
		if pm != null and pm.sprite.sprite_frames.has_animation(&"hurt") and pm.sprite.animation in [&"idle", &"hurt"]:
			pm.sprite.play(&"hurt")   # head snaps back, staggers, catches himself
		await _shake(t["node"])
		if pm != null and pm.sprite.animation == &"hurt":
			if pm.sprite.is_playing():
				await pm.sprite.animation_finished
			if pm.sprite.animation == &"hurt":
				pm.sprite.play(&"idle")
	else:
		await _wait(0.25)
	_refresh()
	_event_check("first_hit", t, source, dmg)
	if t["side"] == "party" and dmg > 0:
		if t["id"] == "sanjeev" and _has_monkey() and monkey_turns == 0:
			monkey_meter = mini(int(_monkey()["meter"]), monkey_meter + 1)
	if t["hp"] <= 0 and not t["down"]:
		t["down"] = true
		if t.get("gob") != null:
			_gob_leave(t, "")
		_clear_effects(t)
		if t["side"] == "party":
			if data.get("kneel_down", false):
				(t["node"] as PartyMember).kneel()   # down on a knee, not out cold (Dera's one punch)
			else:
				(t["node"] as PartyMember).knock_down()
			if t["id"] == "joseph" and not _prayer.is_empty():
				_prayer = {}
				_end_glow()
			if t["id"] == "sanjeev" and monkey_turns > 0:
				monkey_turns = 0
				(t["node"] as Node2D).modulate = Color.WHITE
			_say("%s is knocked out!" % t["name"])
			if _alive(party).is_empty() and not data.get("tutorial", false) and not data.get("scripted_loss", false):
				_lights_out()   # the last one standing just went down: everything black, this frame
		else:
			var node: Node2D = t["node"]
			var tw := create_tween().set_parallel()
			if BOT_BREAK.STYLES.has(t["id"]) and node is AnimatedSprite2D:
				# the robot people come apart in pieces, each their own way (bot_break.gd)
				var brk: Node2D = BOT_BREAK.make(node as AnimatedSprite2D, t["id"])
				_stage.add_child(brk)
				t["break"] = brk
				tw.tween_interval(0.01)
				if t.has("shadow") and is_instance_valid(t["shadow"]):
					# nobody is standing there any more: the floor shadow fades with the body
					tw.tween_property(t["shadow"], "modulate:a", 0.0, 0.3)
				await brk.play(node)
			elif node is AnimatedSprite2D and (node as AnimatedSprite2D).sprite_frames.has_animation(&"down"):
				(node as AnimatedSprite2D).play(&"down")
				tw.tween_property(node, "modulate", Color(0.8, 0.8, 0.85), 0.35)
			else:
				tw.tween_property(node, "rotation", PI / 2.2, 0.35)
				tw.tween_property(node, "modulate", Color(0.45, 0.45, 0.5, 0.8), 0.35)
			_say("%s goes down!" % t["name"])
			if _alive(enemies).is_empty() and (not data.has("boss") or _boss_done) and (not data.has("phase2") or _phase2_done):
				_music_stop()   # the last enemy just dropped: the music cuts right here
		Game.log_beat("battle: %s down" % t["name"])
		_event_check("down", t, source, dmg)
		_refresh()
		await _rizz_check()
		await _wait(0.9)


func _heal(t: Dictionary, amount: int) -> void:
	var was_down: bool = t["down"]
	t["hp"] = mini(t["max"], t["hp"] + amount)
	t["down"] = false
	_float_number(t, "+%d" % amount, Color(0.4, 1, 0.5))
	if was_down and t["side"] == "party":
		(t["node"] as PartyMember).get_up(0.5)
		_say("%s gets back up!" % t["name"])
	_refresh()


func _float_number(t: Dictionary, text: String, color: Color) -> void:
	var l := _label(Vector2(t["x"] - 40, t["top"] + 20), Vector2(80, 30), 22, _stage)
	l.text = text
	l.add_theme_color_override("font_color", color)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 50, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


## Getting hit: the fighter flashes red and shakes, then fades back to normal.
func _shake(node: Node2D) -> void:
	var x := node.position.x
	var was := node.modulate
	node.modulate = Color(1.0, 0.15, 0.15)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(node, "position:x", x + (10.0 if i % 2 == 0 else -10.0) * (1.0 - i / 7.0), 0.04)
	tw.tween_property(node, "position:x", x, 0.04)
	tw.tween_property(node, "modulate", was, 0.25)
	await _finished(tw)


# ------------------------------------------------------------------ story events
## data["events"]: lines that play once, at the end of the turn they happen in.
##   "first_hit": {"by": [enemy ids], "lines": [...]}   the first time one of them hurts the party
##     ("after_enemies": true: the lines wait until the enemies have all had their go)
##   "down": {"who": [enemy ids], "lines": [...]}       the first time one of them goes down
## In the lines, a speaker "{victim}" / "{killer}" is the party member hit / who dealt the last hit,
## and {Name} / {NAME} is the enemy's name, {Other} another party member's name. A line can be {"if": flag, "line": [...]}.

func _event_check(kind: String, t: Dictionary, source: Dictionary, dmg: int) -> void:
	var ev: Dictionary = data.get("events", {}).get(kind, {})
	if ev.is_empty() or _events_done.has(kind) or source.is_empty():
		return
	var party_one: Dictionary
	var foe: Dictionary
	if kind in ["first_hit", "birth"]:   # birth: the mother goblin's ACID PUKE just happened to them
		if t["side"] != "party" or dmg <= 0 or not (ev.get("by", []) as Array).has(source.get("id", "")):
			return
		party_one = t
		foe = source
	else:
		if t["side"] != "enemy" or source.get("side", "") != "party" or not (ev.get("who", []) as Array).has(t["id"]):
			return
		party_one = source
		foe = t
	_events_done[kind] = true
	var nm := String(foe["name"]).capitalize()
	var lines: Array = []
	for l: Variant in ev.get("lines", []):
		var line: Array
		if l is Dictionary:
			if l.has("if") and not RPG.has_flag(String(l["if"])):
				continue
			# "if_item": only said when the bag has one (no "We have Nausea Tablets" once they're gone)
			if l.has("if_item") and int(RPG.items.get(String(l["if_item"]), 0)) <= 0:
				continue
			line = (l["line"] as Array).duplicate()
		else:
			line = (l as Array).duplicate()
		if line[0] in ["{victim}", "{killer}"]:
			line[0] = party_one["id"]
		elif line[0] == "{helper}":
			# someone else in the fight answers them: Sanjeev, or Joseph if it's Sanjeev, then Ben
			for id in ["sanjeev", "joseph", "ben"]:
				if id != party_one["id"] and party.any(func(p: Dictionary) -> bool: return p["id"] == id):
					line[0] = id
					break
			if line[0] == "{helper}":
				continue   # nobody else is here
		# {Other}: someone else in the fight, talked to by them (the leader, unless it's the leader)
		var other := ""
		for p in party:
			if p["id"] != party_one["id"] and (other == "" or p["id"] == level.player.id):
				other = String(p["name"]).capitalize()
		line[1] = String(line[1]).replace("{NAME}", nm.to_upper()).replace("{Name}", nm).replace("{Other}", other)
		lines.append(line)
	_event_queue.append({"lines": lines, "hold": bool(ev.get("after_enemies", false))})


## Plays the waiting event lines. Lines from an event with "after_enemies" wait until the enemies'
## run of turns is over (the next one up is the party's, or the round ends): the goblins all stab
## first, then the one hit first complains.
func _play_events(party_next := true) -> void:
	var keep: Array = []
	while not _event_queue.is_empty():
		var e: Dictionary = _event_queue.pop_front()
		if e["hold"] and not party_next:
			keep.append(e)
			continue
		_say("")
		await level.say_lines(e["lines"])
	_event_queue = keep


func _next_up_is_party(oi: int) -> bool:
	for k in range(oi + 1, order.size()):
		if not order[k]["down"]:
			return order[k]["side"] == "party"
	return true   # end of the round


## STAR PLAYER comes through the door (data["boss"]["door"]): the view slides left along the gym
## wall to the chained exit door, Coach yells for help (and runs to his corner, off screen), the
## door rattles and bursts open, and Anne Hacket fades in out of the dark doorway walking down to the
## floor. The view follows her back to the fight; Mabel and Kevius get up and run off scared as she
## gets close. Coach and the leader talk, she transforms with a roar. Returns her sprite.
func _door_entrance(boss: Dictionary, id: String, spot: Array) -> AnimatedSprite2D:
	var at: AtlasTexture = _bg.texture
	var from_x := at.region.position.x
	var door: Dictionary = boss["door"]
	var chain := Sprite2D.new()
	chain.texture = load(String(door["tex"]))
	chain.centered = false
	chain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chain.scale = Vector2.ONE * float(door.get("scale", 2.0))
	add_child(chain)
	move_child(chain, _bg.get_index() + 1)   # on the wall, under the fighters
	var hole := Sprite2D.new()
	hole.texture = load(String(door["open_tex"]))
	hole.centered = false
	hole.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hole.scale = Vector2.ONE * 4.0
	hole.visible = false
	add_child(hole)
	move_child(hole, _bg.get_index() + 1)
	_door = chain
	# Dr. Parshall's padlock on the chain (same sprite and spot as the map's), if there is one
	var lock_d: Dictionary = door.get("lock", {})
	var lock: Sprite2D = null
	if not lock_d.is_empty() and ResourceLoader.exists(String(lock_d["tex"])):
		lock = Sprite2D.new()
		lock.texture = load(String(lock_d["tex"]))
		lock.centered = false
		lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lock.scale = Vector2.ONE * float(lock_d.get("scale", 4.0))
		add_child(lock)
		move_child(lock, chain.get_index() + 1)
	var wall_y := _bg.position.y
	# The sprites go through a dictionary, not captured directly: once the chain and lock are freed
	# (the door bursts) a lambda that captured them would complain every frame of the pan back.
	var parts := {"chain": chain, "lock": lock, "hole": hole}
	var place := func(rx: float) -> void:
		at.region.position.x = rx
		var c: Variant = parts["chain"]
		if is_instance_valid(c):
			(c as Sprite2D).position = Vector2((float(door["x"]) - rx) * 4.0, float(door["y"]) * 4.0 + wall_y)
		var l: Variant = parts["lock"]
		if is_instance_valid(l):
			(l as Sprite2D).position = Vector2((float(lock_d["x"]) - rx) * 4.0, float(lock_d["y"]) * 4.0 + wall_y)
		var h: Variant = parts["hole"]
		if is_instance_valid(h):
			(h as Sprite2D).position = Vector2((float(door["open_x"]) - rx) * 4.0, float(door["open_y"]) * 4.0 + wall_y)
		_stage.position.x = (from_x - rx) * 4.0
		_floor_dx = (from_x - rx) * 4.0
		_floor.queue_redraw()
	var to_x := clampf(float(door["x"]) - 20.0, 0.0, from_x)
	place.call(from_x)
	var pan := create_tween()
	pan.tween_method(place, from_x, to_x, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _finished(pan)
	await _wait(0.2)
	await level.say_lines(boss.get("door_lines", []))
	# Coach heads for his corner now (off screen while we look at the door)
	if not _coach.is_empty():
		var cn := _coach["node"] as AnimatedSprite2D
		cn.flip_h = true
		cn.z_index = int(COACH_CORNER[1]) - 300
		cn.position = Vector2(COACH_CORNER[0], COACH_CORNER[1])
		cn.scale = Vector2.ONE * float(ENEMY_ART["coach"]["scale"]) * COACH_CORNER[2] / ENEMY_TO_PARTY
		cn.play(&"idle")
	# the door rattles: five bursts that build, each one longer and harder, the pauses between them
	# getting shorter (about four seconds in all), until it gives
	var sfx := AudioStreamPlayer.new()
	add_child(sfx)
	var home := chain.position
	var lock_home := lock.position if lock else Vector2.ZERO
	var shakes := [6, 6, 8, 10, 14]
	var gaps := [0.55, 0.45, 0.35, 0.25, 0.15]
	var force := [0.6, 0.8, 1.0, 1.2, 1.5]
	for burst in shakes.size():
		# three different takes of the doors slamming against the chain
		sfx.stream = load("res://assets/sfx/chain_rattle%s.wav" % ["", "_2", "_3", "_2", ""][burst])
		sfx.pitch_scale = randf_range(0.94, 1.04)
		sfx.volume_db = linear_to_db(clampf(float(force[burst]), 0.6, 1.0))
		sfx.play()
		for i in int(shakes[burst]):
			var jig := Vector2(randf_range(-5, 5), randf_range(-2, 2)) * float(force[burst])
			chain.position = home + jig
			if lock:
				lock.position = lock_home + jig * 1.4
			await _wait(0.05)
		chain.position = home
		if lock:
			lock.position = lock_home
		await _wait(float(gaps[burst]))
	sfx.volume_db = 0.0
	# it bursts open: the chain flies off, the doorway is dark
	sfx.stream = load("res://assets/sfx/door_bust.wav")
	sfx.pitch_scale = 1.0
	sfx.play()
	hole.visible = true
	var fly := create_tween().set_parallel()
	fly.tween_property(chain, "position", home + Vector2(30, 90), 0.6)
	fly.tween_property(chain, "rotation", 0.6, 0.6)
	fly.tween_property(chain, "modulate:a", 0.0, 0.6).set_delay(0.15)
	if lock:
		# the padlock snaps off and drops to the floor with the chain
		fly.tween_property(lock, "position", lock_home + Vector2(-20, 150), 0.6).set_ease(Tween.EASE_IN)
		fly.tween_property(lock, "rotation", -1.2, 0.6)
		fly.tween_property(lock, "modulate:a", 0.0, 0.6).set_delay(0.15)
	await _rumble()
	if fly.is_running():
		await _finished(fly)
	chain.queue_free()
	parts["chain"] = null
	if lock:
		lock.queue_free()
		parts["lock"] = null
	await _wait(0.6)
	# Anne Hacket, still herself, walks out of the dark and down onto the floor, fading in
	var art: Dictionary = ENEMY_ART[id]
	var t := _enemy_sprite(art)
	var door_x := (float(door["open_x"]) + float(door.get("open_w", 26)) / 2.0 - from_x) * 4.0
	var door_y := (float(door["open_y"]) + float(door.get("open_h", 41))) * 4.0 + wall_y - 6.0
	var scale_at := func(y: float) -> float:
		return float(art["scale"]) * float(spot[2]) / ENEMY_TO_PARTY * (y - DEPTH_Y0) / (float(spot[1]) - DEPTH_Y0)
	t.position = Vector2(door_x, door_y)
	t.scale = Vector2.ONE * scale_at.call(door_y)
	t.modulate.a = 0.0
	t.flip_h = false   # art faces right: she walks out toward the fight
	t.z_index = int(door_y) - 300
	_stage.add_child(t)
	_follow_shadow(_shadow(spot, 1.0 / 3.0), t, scale_at.call(float(spot[1])))
	t.play(&"walk_in")
	var down_y := float(spot[1])
	var step := create_tween().set_parallel()
	step.tween_property(t, "modulate:a", 1.0, 1.4)
	step.tween_property(t, "position:y", down_y, 2.0)
	step.tween_method(func(y: float) -> void: t.scale = Vector2.ONE * scale_at.call(y), door_y, down_y, 2.0)
	await _finished(step)
	t.z_index = int(down_y) - 300
	# then over to Coach's old spot, the view following her back to the fight
	var dist := float(spot[0]) - t.position.x
	var time := dist / 300.0
	var walk := create_tween().set_parallel()
	walk.tween_property(t, "position:x", float(spot[0]), time)
	walk.tween_method(place, to_x, from_x, time * 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Mabel and Kevius get up and run when she's close
	get_tree().create_timer(time * 0.72).timeout.connect(func() -> void: _lackeys_run_off(true))
	await _finished(walk)
	place.call(from_x)
	# at her post she turns around to face the party (she walked over facing Coach's corner)
	t.flip_h = true
	t.play(&"stand")
	await _wait(1.4)
	var arrive: Array = []
	for l: Array in boss.get("arrive", []):
		arrive.append([level.player.id if l[0] == "{leader}" else l[0], l[1]])
	await level.say_lines(arrive)
	t.play(&"transform")
	sfx.stream = load("res://assets/sfx/roar.wav")
	sfx.play()
	await t.animation_finished
	_heavy_sfx.play()
	await _rumble()
	t.play(&"idle")
	await level.say_lines(boss.get("after", []))
	hole.queue_free()   # the battle view goes back to the fight wall
	parts["hole"] = null
	return t


# ------------------------------------------------------------------ STAR PLAYER

func _boss_id() -> String:
	return String(data["boss"]["enemy"]) if data.has("boss") else ""


## Takes a fighter's HP bar and turn badge off the stage (Coach once he stops fighting).
func _hide_fighter_ui(c: Dictionary) -> void:
	for k in c["bar"]:
		(c["bar"][k] as CanvasItem).visible = false
	if c.has("badge"):
		for k in c["badge"]:
			(c["badge"][k] as CanvasItem).visible = false


## Coach has called his STAR PLAYER: the beaten volleyball players (Mabel, Kevius) scramble up and
## run off the right edge of the screen. They stay in the enemy list (down), just hidden.
func _lackeys_run_off(scared := false) -> void:
	var runners: Array = []
	for e in enemies:
		if e["id"] in ["mabel", "kevius"] and e.has("node"):
			runners.append(e)
	if runners.is_empty():
		return
	for e in runners:
		_hide_fighter_ui(e)
		var n := e["node"] as AnimatedSprite2D
		create_tween().tween_property(n, "modulate", Color.WHITE, 0.2)
		n.play(&"idle")
	await _wait(0.35)
	var run := create_tween().set_parallel()
	for e in runners:
		var n := e["node"] as AnimatedSprite2D
		n.flip_h = false   # art faces right: off they go
		if scared and n.sprite_frames.has_animation(&"run_scared"):
			n.speed_scale = 1.0
			n.play(&"run_scared")
		else:
			n.speed_scale = 1.8
			n.play(&"walk")
		var dist := 1180.0 - n.position.x
		run.tween_property(n, "position:x", 1180.0, dist / 560.0)
		if e.has("shadow"):   # the floor shadow runs off with them
			run.tween_property(e["shadow"], "position:x", 1180.0, dist / 560.0)
	await _finished(run)
	for e in runners:
		var n := e["node"] as AnimatedSprite2D
		n.visible = false
		if e.has("shadow"):
			(e["shadow"] as CanvasItem).visible = false
		n.speed_scale = 1.0
		n.stop()


## The whole team is down: Coach O'Connor gets back up, says he didn't want to do this, blows his
## whistle and calls his STAR PLAYER. Anne Hacket walks out slowly, stops, hulks out, and joins the
## fight; Coach runs to the back corner and stops being an enemy.
func _star_player_arrives() -> void:
	_boss_done = true
	var boss: Dictionary = data["boss"]
	_turn_label.text = ""
	_say("")
	Game.log_beat("battle: STAR PLAYER phase")
	_music_hold(true)   # the music stops for her entrance and picks back up when the fight does
	for e in enemies:
		if e["id"] == "coach":
			_coach = e
	if not _coach.is_empty():
		enemies.erase(_coach)
		order.erase(_coach)
		if _coach.has("shadow"):   # his shadow goes where he goes now (his corner, then her)
			var cnode := _coach["node"] as Node2D
			_follow_shadow(_coach["shadow"], cnode, absf(cnode.scale.y))
		_bonus_xp += int(RPG.stats["enemies"]["coach"].get("xp", 0))
		_hide_fighter_ui(_coach)
		var cn := _coach["node"] as AnimatedSprite2D
		create_tween().tween_property(cn, "modulate", Color.WHITE, 0.3)
		cn.play(&"idle")
		await _wait(0.5)
	var id: String = boss["enemy"]
	var e: Dictionary = RPG.stats["enemies"][id]
	var art: Dictionary = ENEMY_ART[id]
	var spot: Array = STAR_SPOT
	var t: AnimatedSprite2D
	if boss.has("door"):
		# She comes through the chained exit door and takes the middle enemy spot.
		spot = ENEMY_SPOTS[1]
		await level.say_lines(boss.get("whistle", []))
		t = await _door_entrance(boss, id, spot)
	else:
		await level.say_lines(boss.get("whistle", []))
		if not _coach.is_empty():
			var cn := _coach["node"] as AnimatedSprite2D
			cn.play(&"whistle")
			await cn.animation_finished
			cn.play(&"idle")
		await level.say_lines(boss.get("call", []))
		await _lackeys_run_off()

		# Anne Hacket walks in slowly from the right and stops at her spot.
		t = _enemy_sprite(art)
		t.scale = Vector2.ONE * float(art["scale"]) * spot[2] / ENEMY_TO_PARTY
		t.position = STAR_ENTRY
		t.z_index = int(spot[1]) - 300
		_stage.add_child(t)
		_follow_shadow(_shadow(spot, 1.0 / 3.0), t, absf(t.scale.y))
		t.play(&"walk_in")
		var walk := create_tween()
		walk.tween_property(t, "position", Vector2(spot[0], spot[1]), 3.2)
		await _finished(walk)
		t.play(&"stand")
		await _wait(0.9)
		await level.say_lines(boss.get("arrive", []))
		t.play(&"transform")
		await t.animation_finished
		_heavy_sfx.play()
		await _rumble()
		t.play(&"idle")

		# Coach runs to the back corner and just watches from there.
		if not _coach.is_empty():
			var cn := _coach["node"] as AnimatedSprite2D
			cn.speed_scale = 1.6
			cn.play(&"walk")
			cn.flip_h = false
			cn.z_index = int(COACH_CORNER[1]) - 300
			var run := create_tween().set_parallel()
			run.tween_property(cn, "position", Vector2(COACH_CORNER[0], COACH_CORNER[1]), 0.9)
			run.tween_property(cn, "scale", Vector2.ONE * float(ENEMY_ART["coach"]["scale"]) * COACH_CORNER[2] / ENEMY_TO_PARTY, 0.9)
			await _finished(run)
			cn.speed_scale = 1.0
			cn.flip_h = true
			cn.play(&"idle")
		await level.say_lines(boss.get("after", []))

	# She joins the fight: an HP bar, and a place in the turn order by SPEED.
	var height := float(art["height"]) * t.scale.y
	var c := {"id": id, "name": e["name"], "side": "enemy", "hp": int(e["hp"]), "max": int(e["hp"]),
		"atk": int(e["atk"]), "def": int(e["def"]), "int": int(e.get("int", 0)),
		"spd": int(e.get("stamina", 0)), "attacks": e["attacks"],
		"mana": RPG.pool(int(e.get("mana", 0))), "mana_max": RPG.pool(int(e.get("mana", 0))),
		"stamina": RPG.pool(int(e.get("stamina", 0))), "sta_max": RPG.pool(int(e.get("stamina", 0))),
		"node": t, "down": false, "stun": false, "weak": false, "guard": false,
		"x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - height - 8.0}
	c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
	enemies.append(c)
	var at := order.size()
	for i in order.size():
		if int(order[i]["spd"]) < int(c["spd"]):
			at = i
			break
	order.insert(at, c)
	for i in order.size():
		order[i]["num"] = i + 1
		if order[i].has("badge"):
			order[i]["badge"]["num"].text = str(i + 1)
	c["badge"] = _badge(c)
	_refresh()
	_music_hold(false)


## Someone new joins the fight as an enemy, already standing on the stage (node, at spot): an HP bar,
## a place in the turn order by STAMINA, a badge. (Mecha Kirti, off his bench: kirti_bench.gd)
func join_enemy(id: String, t: Node2D, spot: Array) -> Dictionary:
	var e: Dictionary = RPG.stats["enemies"][id]
	var art: Dictionary = ENEMY_ART.get(id, {})
	var height := float(art.get("height", 80.0)) * absf(t.scale.y)
	var c := {"id": id, "name": e["name"], "side": "enemy", "hp": int(e["hp"]), "max": int(e["hp"]),
		"atk": int(e["atk"]), "def": int(e["def"]), "int": int(e.get("int", 0)),
		"spd": int(e.get("stamina", 0)), "attacks": e["attacks"],
		"mana": RPG.pool(int(e.get("mana", 0))), "mana_max": RPG.pool(int(e.get("mana", 0))),
		"stamina": RPG.pool(int(e.get("stamina", 0))), "sta_max": RPG.pool(int(e.get("stamina", 0))),
		"node": t, "down": false, "stun": false, "weak": false, "guard": false,
		"x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - height - 8.0}
	if e.get("smart", false):
		c["smart"] = true
	c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
	c["shadow"] = _shadow(spot, 1.0 / 3.0)
	enemies.append(c)
	var at := order.size()
	for i in order.size():
		if int(order[i]["spd"]) < int(c["spd"]):
			at = i
			break
	order.insert(at, c)
	for i in order.size():
		order[i]["num"] = i + 1
		if order[i].has("badge"):
			order[i]["badge"]["num"].text = str(i + 1)
	c["badge"] = _badge(c)
	_refresh()
	return c


## Pauses the battle music (a quick fade, then paused where it was) or resumes it from there.
var _music_tw: Tween
var _music_db := 0.0
func _music_hold(on: bool) -> void:
	if not is_instance_valid(music):
		return
	if _music_tw:
		_music_tw.kill()
	_music_tw = create_tween()
	if on:
		if music.stream_paused:
			return
		_music_db = music.volume_db
		_music_tw.tween_property(music, "volume_db", _music_db - 30.0, 0.6)
		_music_tw.tween_callback(func() -> void: music.stream_paused = true)
	else:
		if not music.stream_paused:
			return
		music.volume_db = _music_db - 40.0
		music.stream_paused = false
		# fades back in from nothing as the fight starts
		_music_tw.tween_property(music, "volume_db", _music_db, 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


## Floor shadows that stay under someone who walks around (Coach and STAR PLAYER in her scenes):
## [shadow, node, node scale the shadow was made for]. The shadow follows the feet, shrinks with
## depth, fades with the sprite and goes when it does.
var _follow_shadows: Array = []
func _follow_shadow(sh: Polygon2D, node: Node2D, base_scale: float) -> void:
	_follow_shadows.append([sh, node, base_scale])
	_sync_shadows()


func _sync_shadows() -> void:
	for f: Array in _follow_shadows.duplicate():
		var sh: Variant = f[0]
		var n: Variant = f[1]
		if not is_instance_valid(sh):
			_follow_shadows.erase(f)
			continue
		if not is_instance_valid(n):
			(sh as Node).queue_free()
			_follow_shadows.erase(f)
			continue
		var node := n as Node2D
		var shadow := sh as Polygon2D
		shadow.position = node.position
		shadow.scale = Vector2.ONE * absf(node.scale.y) / float(f[2])
		shadow.visible = node.visible
		shadow.modulate.a = node.modulate.a
		shadow.z_index = node.z_index - 1


## Cuts the battle music (a very short fade so it doesn't click). For the end of a won fight.
func _music_stop() -> void:
	if not is_instance_valid(music) or not music.playing or music.stream_paused:
		return
	if _music_tw:
		_music_tw.kill()
	_music_tw = create_tween()
	_music_tw.tween_property(music, "volume_db", music.volume_db - 30.0, 0.25)
	_music_tw.tween_callback(music.stop)


## STAR PLAYER is low: Coach O'Connor comes over to check on her, she eats him and gets all her
## HP back. Happens once.
func _coach_eats() -> void:
	_eat_pending = false
	_eaten = true
	var star: Dictionary = {}
	for e in enemies:
		if e["id"] == _boss_id():
			star = e
	if star.is_empty() or _coach.is_empty():
		return
	var boss: Dictionary = data["boss"]
	var sn := star["node"] as AnimatedSprite2D
	var cn := _coach["node"] as AnimatedSprite2D
	_turn_label.text = ""
	_say("")
	await _wait(0.4)
	# Coach walks up to her side (her left as she faces the party), at her depth.
	cn.play(&"walk")
	cn.flip_h = true
	cn.z_index = int(star["y"]) - 299
	var to := Vector2(star["x"] - EAT_COACH_DX * sn.scale.x, star["y"])
	var walk := create_tween().set_parallel()
	walk.tween_property(cn, "position", to, 1.4)
	walk.tween_property(cn, "scale", Vector2.ONE * float(ENEMY_ART["coach"]["scale"]) * float(star["s"]) / ENEMY_TO_PARTY, 1.4)
	await _finished(walk)
	cn.flip_h = false
	cn.play(&"idle")
	await level.say_lines(boss.get("worried", []))
	# The "eat" strip draws Coach in, so the real one disappears as it starts.
	cn.visible = false
	sn.play(&"eat")
	await sn.animation_finished
	sn.play(&"idle")
	_heavy_sfx.play()
	_heal(star, int(star["max"]) - int(star["hp"]))
	Game.log_beat("battle: STAR PLAYER eats Coach O'Connor, back to full HP")
	cn.queue_free()
	_coach = {}
	_refresh()
	# Anyone knocked out who has a line here gets up for it (still on 0 HP) and stays standing.
	for line: Array in boss.get("eaten", []):
		for p in party:
			if p["id"] == String(line[0]) and p["down"] and (p["node"] as PartyMember).sprite.animation == &"down":
				await _wait(0.4)
				await (p["node"] as PartyMember).get_up(0.7)
				await _wait(0.2)
		await level.say_lines([line])
	if boss.has("punch"):
		await _star_punch(star, boss["punch"])


## After eating Coach, STAR PLAYER walks up to someone and punches them down to 1 HP. They fall
## all the way, then get back up (just for drama). boss["punch"] = {"who": id, "after": [lines]}.
## If they were knocked out (they only got up to say their line), she still punches them, they stay
## down on 0 HP and say the "after" lines from the floor.
func _star_punch(star: Dictionary, punch: Dictionary) -> void:
	var t: Dictionary = {}
	for p in party:
		if p["id"] == String(punch["who"]):
			t = p
	if t.is_empty():
		return
	var ko: bool = t["down"]
	if ko and (t["node"] as PartyMember).sprite.animation == &"down":
		# still lying there (no line to get up for): nothing to punch
		await level.say_lines(punch.get("after", []))
		return
	var sn := star["node"] as AnimatedSprite2D
	var home := sn.position
	# walk up to them (she faces left, toward the party)
	sn.play(&"walk")
	sn.flip_h = true
	sn.z_index = int(t["y"]) - 299
	var to := Vector2(t["x"] + 110.0, t["y"])
	var go := create_tween().set_parallel()
	go.tween_property(sn, "position", to, 1.1)
	go.tween_property(sn, "scale", sn.scale * (to.y - DEPTH_Y0) / (home.y - DEPTH_Y0), 1.1)
	await _finished(go)
	sn.play(&"punch" if sn.sprite_frames.has_animation(&"punch") else &"spike")
	await _wait(0.35)
	_heavy_sfx.play()
	if not ko:
		var dmg := maxi(0, int(t["hp"]) - 1)
		t["hp"] = 1
		_float_number(t, "-%d" % dmg, Color(1, 0.35, 0.3))
	var pm := t["node"] as PartyMember
	pm.knock_down()
	_refresh()
	if sn.is_playing():
		await sn.animation_finished
	sn.play(&"walk")
	sn.flip_h = false
	var back := create_tween().set_parallel()
	back.tween_property(sn, "position", home, 1.0)
	back.tween_property(sn, "scale", sn.scale * (home.y - DEPTH_Y0) / (to.y - DEPTH_Y0), 1.0)
	await _finished(back)
	sn.flip_h = true
	sn.z_index = int(home.y) - 300
	sn.play(&"idle")
	await _wait(0.8)
	if not ko:
		pm.get_up(0.7)
	await _wait(0.9)
	await level.say_lines(punch.get("after", []))


## Lights out over the whole fight (background, floor, fighters); the text and menus stay on top.
var _black: ColorRect = null

func _blackout(on: bool) -> void:
	if not on:
		if _black != null:
			_black.queue_free()
		_black = null
		return
	if _black != null:
		return
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.size = Vector2(1024, 600)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.z_index = 900   # over the fighters and their name tags too
	add_child(_black)
	move_child(_black, _stage.get_index() + 1)


## The party's last one just went down: the whole screen (menu, log, everything) goes black on
## this very frame, the music and room sound cut dead, and the death sound plays alone.
func _lights_out() -> void:
	Game.set_black(true)   # the top layer, over every menu
	_blackout(true)
	_hide_menu()
	if is_instance_valid(music):
		if _music_tw:
			_music_tw.kill()
		music.stop()
	if is_instance_valid(level) and level.get("_amb") is AudioStreamPlayer:
		(level.get("_amb") as AudioStreamPlayer).stop()
	_death_sound()


## The high school game's death sound (Springtrap), played the moment the last one goes down.
func _death_sound() -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = load("res://assets/gameover/death.mp3")
	add_child(sfx)
	sfx.play()


## A big moment: the stage shakes and flashes white.
func _rumble() -> void:
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.75)
	flash.size = Vector2(1024, 600)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var f := create_tween()
	f.tween_property(flash, "modulate:a", 0.0, 0.5)
	f.tween_callback(flash.queue_free)
	var tw := create_tween()
	var base := _stage.position   # the view may be panned (the door entrance): shake around it
	for i in 8:
		tw.tween_property(_stage, "position", base + Vector2((8.0 if i % 2 == 0 else -8.0) * (1.0 - i / 9.0), 0.0), 0.04)
	tw.tween_property(_stage, "position", base, 0.04)
	await _finished(tw)


# ------------------------------------------------------------------ Joseph: PRAY, GLIZZY BASH, RIZZ

## Effects on a fighter (blessings, rizz): {"kind", "turns", "def_bonus"/"mult_bonus", "node"}.
func _effects(c: Dictionary) -> Array:
	if not c.has("effects"):
		c["effects"] = []
	return c["effects"]


func _has_effect(c: Dictionary, kind: String) -> bool:
	for e: Dictionary in _effects(c):
		if e["kind"] == kind:
			return true
	return false


func _effect_sum(c: Dictionary, key: String) -> float:
	if c.is_empty():
		return 0.0
	var v := 0.0
	for e: Dictionary in _effects(c):
		v += float(e.get(key, 0.0))
	return v


## Puts an effect on a fighter, with its icon (and turns left) beside the turn triangle.
func _add_effect(c: Dictionary, kind: String, icon: String, turns: int, extra := {}) -> Dictionary:
	var holder := Node2D.new()
	holder.z_index = 505
	holder.visible = not NIGHT   # NIGHT: the HUD shows effects on the cards and enemy tags
	_stage.add_child(holder)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/fx/icon_%s.png" % icon)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2.ONE * 2.0
	holder.add_child(spr)
	var n := _label(Vector2(-2, -3), Vector2(24, 16), 11, holder)
	n.text = str(turns)
	n.add_theme_color_override("font_outline_color", Color.BLACK)
	n.add_theme_constant_override("outline_size", 4)
	var e := {"kind": kind, "turns": turns, "node": holder, "num": n}
	e.merge(extra)
	_effects(c).append(e)
	_layout_badge(c)
	return e


func _remove_effect(c: Dictionary, e: Dictionary) -> void:
	_effects(c).erase(e)
	if is_instance_valid(e["node"]):
		(e["node"] as Node).queue_free()
	if e.get("ring") != null and is_instance_valid(e["ring"]):
		(e["ring"] as Node).queue_free()
	if e["kind"] == "pin" and c.get("node") is Node2D:
		# un-squish (straight away if they're going down, their fall has its own tweens)
		var n: Node2D = c["node"]
		var to := Vector2(n.scale.x / PIN_SQUISH.x, n.scale.y / PIN_SQUISH.y)
		if c.get("down", false):
			n.scale = to
		else:
			create_tween().tween_property(n, "scale", to, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_layout_badge(c)


func _clear_effects(c: Dictionary) -> void:
	for e: Dictionary in _effects(c).duplicate():
		_remove_effect(c, e)


## The row over a fighter's head: turn triangle, then effect icons, centred together.
func _layout_badge(c: Dictionary, animate := true) -> void:
	if not c.has("badge"):
		return
	var effs := _effects(c)
	var w := 26.0 + effs.size() * 30.0
	var y := float(c["top"]) - 62.0
	var x := float(c["x"]) - w / 2.0 + 13.0
	var b: Dictionary = c["badge"]
	for k in ["tri", "edge"]:
		_slide(b[k], Vector2(x, y), animate)
	_slide(b["num"], Vector2(x - 12.0, y - 14.0), animate)
	for i in effs.size():
		var holder: Node2D = effs[i]["node"]
		_slide(holder, Vector2(x + 30.0 * (i + 1), y - 2.0), animate and holder.position != Vector2.ZERO)


func _slide(node: CanvasItem, to: Vector2, animate: bool) -> void:
	if not animate:
		node.set("position", to)
		return
	create_tween().tween_property(node, "position", to, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Stunned (loses their next turn) and attack down (CRACKLE's rattle: their next attack does 25% less, at least 1 less)
## are flags on the fighter, not counted effects; they get an icon by the turn badge while they're on.
func _sync_flag_icons(c: Dictionary) -> void:
	if not c.has("badge"):
		return
	for kind: String in ["stun", "weak"]:
		var on: bool = bool(c.get(kind, false)) and not bool(c.get("down", false))
		var have: Dictionary = {}
		for e: Dictionary in _effects(c):
			if e["kind"] == kind:
				have = e
		if on and have.is_empty():
			var e := _add_effect(c, kind, "stun" if kind == "stun" else "atk_down", 1, {"flag": true})
			(e["num"] as Label).text = ""
		elif not on and not have.is_empty():
			_remove_effect(c, have)


## End of a fighter's turn: their effects count down; at 0 they're gone.
func _tick_effects(c: Dictionary) -> void:
	for e: Dictionary in _effects(c).duplicate():
		if e.get("flag", false):
			continue   # Stunned / attack down: shown while the flag is on, gone with it (_sync_flag_icons)
		if e["kind"] == "sick" and not c["down"]:
			_say("%s feels SICK..." % c["name"])
			await _hurt(c, 1, {})
			if c["down"]:
				return   # knocked out: _hurt cleared the effects
		e["turns"] = int(e["turns"]) - 1
		if int(e["turns"]) <= 0:
			_remove_effect(c, e)
			if e["kind"] == "sick":
				_say("%s isn't SICK anymore." % c["name"])
			else:
				_say("%s's %s wears off." % [c["name"], {"rizz": "rizz", "def_down": String(e.get("wear", "dizziness")), "pin": "gravity well", "spring_break": "SPRING BREAK"}.get(e["kind"], "blessing")])
			await _wait(0.4)
		else:
			(e["num"] as Label).text = str(e["turns"])


## RIZZ pops the moment Joseph is the only one in the party still standing.
func _rizz_check() -> void:
	var up := _alive(party)
	if up.size() != 1 or up[0]["id"] != "joseph":
		return
	for e in enemies:
		for eff: Dictionary in _effects(e).duplicate():
			if eff["kind"] == "rizz":
				var holder: Node2D = eff["node"]
				var tw := create_tween().set_parallel()
				tw.tween_property(holder, "scale", Vector2.ONE * 1.8, 0.15)
				tw.tween_property(holder, "modulate:a", 0.0, 0.15)
				_float_number(e, "RIZZ POPS", Color(1, 0.5, 0.65))
				await _finished(tw)
				_remove_effect(e, eff)


## PRAY: Joseph kneels (he stays down there, the glizzy glowing, until his next turn).
func _kneel(c: Dictionary, prayer: Dictionary, target: Dictionary) -> void:
	var pm := c["node"] as PartyMember
	_prayer = {"prayer": prayer, "target": target}
	_say("JOSEPH KNEELS AND PRAYS FOR %s%s." % ["" if is_same(target, c) else target["name"] + "'S ", String(prayer["name"])])
	pm.face(1)
	pm.sprite.play(&"pray")
	await pm.sprite.animation_finished
	_pray_glow = _fx_sprite("res://assets/fx/fx_glow.png", 21, 6.0, true, 2.75)
	_pray_glow.z_index = pm.z_index + 1
	# on the hot dog of the last pray frame (x 86.5 of its 128 px frame, which is 70.5 on the 96 sheet)
	_pray_glow.position = _sheet_point(pm, Vector2(70.5, 77))
	_pray_glow.modulate.a = 0.0
	create_tween().tween_property(_pray_glow, "modulate:a", 0.85, 0.4)
	await _wait(0.8)


func _end_glow() -> void:
	if _pray_glow != null and is_instance_valid(_pray_glow):
		_pray_glow.queue_free()
	_pray_glow = null


## A point on the 96 x 120 party sheet frames (feet at y 117, centred) in stage coordinates.
func _sheet_point(pm: PartyMember, px: Vector2) -> Vector2:
	return pm.position + Vector2(px.x - 48.0, px.y - 117.0) * PartyMember.pixel_scale(pm.id) * pm.scale.x


## Start of Joseph's turn after a prayer: the star of David spins over the target, sinks into
## them and flashes; the blessing replaces any other active prayer.
func _bless(c: Dictionary) -> void:
	var prayer: Dictionary = _prayer["prayer"]
	var t: Dictionary = _prayer["target"]
	_prayer = {}
	_end_glow()
	(c["node"] as PartyMember).sprite.play(&"idle")
	(c["node"] as PartyMember).use_side_idle()
	if t["down"]:
		_say("The prayer for %s goes unanswered." % t["name"])
		await _wait(0.8)
		return
	var star := Sprite2D.new()
	star.texture = load("res://assets/fx/star_david.png")
	star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	star.z_index = 900
	star.scale = Vector2.ZERO
	var node: Node2D = t["node"]
	var mid := Vector2(t["x"], (float(t["top"]) + float(t["y"])) / 2.0)
	star.position = Vector2(t["x"], float(t["top"]) - 30.0)
	_stage.add_child(star)
	_say("A blessing comes down on %s." % t["name"])
	var tw := create_tween().set_parallel()
	tw.tween_property(star, "scale", Vector2.ONE * 3.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(star, "rotation", TAU * 2.0, 1.3)
	await _wait(1.0)
	var down := create_tween().set_parallel()
	down.tween_property(star, "position", mid, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_property(star, "scale", Vector2.ONE * 0.8, 0.35)
	await _finished(down)
	star.queue_free()
	var flash := create_tween()
	flash.tween_property(node, "modulate", Color(3.0, 3.0, 2.4), 0.05)
	flash.tween_property(node, "modulate", Color.WHITE, 0.3)
	# One prayer at a time: earlier blessings end.
	for p in party:
		for e: Dictionary in _effects(p).duplicate():
			if e["kind"] == "prayer":
				_remove_effect(p, e)
	if prayer.has("stamina"):
		t["stamina"] = mini(t["sta_max"], t["stamina"] + int(prayer["stamina"]))
		_float_number(t, "+%d STAMINA" % int(prayer["stamina"]), Color(0.5, 1, 0.55))
		_say("%s is blessed with STAMINA. +%d" % [t["name"], int(prayer["stamina"])])
	else:
		var extra := {}
		for k in ["def_bonus", "mult_bonus"]:
			if prayer.has(k):
				extra[k] = float(prayer[k])
		extra["label"] = "PRAYER: " + String(prayer["name"])
		_add_effect(t, "prayer", String(prayer.get("icon", "shield")), int(prayer.get("turns", 3)), extra)
		_say("%s is blessed with %s." % [t["name"], String(prayer["name"])])
	_refresh()
	await _wait(0.9)


## GLIZZY BASH: staff overhead, then slammed down on the floor (joseph_bash.png).
func _glizzy_bash(pm: PartyMember) -> void:
	pm.face(1)
	pm.sprite.play(&"bash")
	await pm.sprite.animation_finished
	pm.use_side_idle()
	pm.sprite.play(&"idle")


## RIZZ: leans on the staff with a smirk, finger gun and wink, hand through the hair, blows a kiss
## (joseph_rizz.png).
func _rizz_pose(pm: PartyMember) -> void:
	pm.face(1)
	pm.sprite.play(&"rizz")
	await pm.sprite.animation_finished
	pm.use_side_idle()
	pm.sprite.play(&"idle")


## The heart pops up over the rizzed enemy, then slides into the row beside its turn triangle.
func _rizz_heart(t: Dictionary, turns: int) -> void:
	for e: Dictionary in _effects(t).duplicate():
		if e["kind"] == "rizz":
			_remove_effect(t, e)
	var e := _add_effect(t, "rizz", "heart", turns)
	var holder: Node2D = e["node"]
	var final_pos := holder.position
	holder.position = Vector2(t["x"], float(t["top"]) + 10.0)
	holder.scale = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(holder, "scale", Vector2.ONE * 1.8, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", float(t["top"]) - 20.0, 0.35)
	tw.tween_interval(0.25)
	tw.set_parallel()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.3)
	tw.tween_property(holder, "position", final_pos, 0.3)
	_say("RIZZ! %s is smitten: won't attack Joseph for %d turns." % [t["name"], turns])
	await _finished(tw)
	_layout_badge(t, false)


# ------------------------------------------------------------------ lessons
## A lesson is a list of steps in rpg_stats.json "lessons". Each step can have:
##   "line": [speaker, text]       said in the talk box (the fight waits for it)
##   "show": "charts" / "no_charts" the three stat charts (names above, character select colours)
##   "highlight": "red" / "green" / "blue" (chart thirds), "hp_bar", "physical" / "magic" (the
##                ACTIONS tabs), "move_info" (cost, power and the boost column), or "" for none
##   "menu": "turn" / "ACTIONS" / "PHYSICAL" / "MAGIC" / ...  wait for that menu to open first
##   "press": option name           then only that option can be picked ("BACK": only backing out)
##   "auto": option name / "BACK"   the game picks it for them (after the line, if any)
##   "free": true                   from here the player picks any move (no items in a tutorial);
##                                  the steps after it run once that turn is over
##   "if_move": name, "then": [steps], "else": [steps]   branch on the last move used
##   "swap": id                     that watcher walks up front and the fighter goes to the back
##   "give": [[item, n]]            put items in the bag;  "return_arrows": true  hand back arrows
##   "shake": true                  shake the screen during the line;  "lines": [[speaker, text], ...]
## Steps without "menu" run straight after the one before. After the last step the fight carries
## on as normal.

const NO_AUTO := -99
## True while a real menu is open (also while Coach talks over it): his lines then sit on top of the
## menu, and the "here's what the tabs look like" preview never replaces it.
var _menu_up := false
## While Coach talks over an open menu: it stays drawn but takes no keys.
var _menu_paused := false


func _lesson_until_menu() -> void:
	if _lesson_free:
		return
	while not _lesson.is_empty() and not (_lesson[0] as Dictionary).has("menu"):
		await _lesson_step(_lesson.pop_front())
	if _lesson.is_empty() and not _lesson_done and data.has("lesson"):
		_lesson_done = true
		_set_highlight("")
		_show_charts(false)
		if data.get("tutorial", false) and not _tutorial:
			await _end_tutorial()


## The tutorial runs only on its steps: each "menu" step waits inside a turn of the party member in
## front, plain steps run between turns, and the enemy never acts. After the last step it ends.
var _tutorial := false

func _tutorial_flow() -> void:
	_tutorial = true
	round_no = 1
	while true:
		await _lesson_until_menu()
		if _lesson.is_empty():
			break
		var left := _lesson.size()
		_current = party[0]
		_refresh()
		await _party_turn(party[0])
		_lesson_free = false
		_set_highlight("")
		await _tick_effects(party[0])
		if _lesson.size() == left:
			push_warning("lesson step never matched a menu: %s" % str(_lesson[0]))
			_lesson.pop_front()
	_lesson_done = true
	_set_highlight("")
	_show_charts(false)
	await _end_tutorial()


## A menu just opened: run the lesson steps waiting for it. Returns an option the lesson picks by
## itself ("auto"; -1 = back), or NO_AUTO to let the player pick.
func _lesson_menu(title: String) -> int:
	if _lesson_free:
		return NO_AUTO
	while not _lesson.is_empty():
		var st: Dictionary = _lesson[0]
		var want := String(st.get("menu", ""))
		if want == "" or not (want == title or (want == "turn" and not _current.is_empty() and title == _current["name"])):
			return NO_AUTO
		_lesson.pop_front()
		var aim := String(st.get("press", st.get("auto", "")))
		var hl := String(st.get("highlight", ""))
		if aim == "" and hl.begins_with("option:"):
			aim = hl.substr(7)
		if aim != "" and aim != "BACK":
			for i in _options.size():
				if String(_options[i]["name"]) == aim:
					_index = i
		elif hl == "move_info":
			for i in _options.size():
				if _options[i].has("power"):
					_index = i
					break
		_draw_menu()
		# The menu stays on screen under Coach's line; it just ignores keys until he's done.
		_menu_paused = true
		await _lesson_step(st)
		# the key that closed the line must not also pick an option
		await get_tree().process_frame
		await get_tree().process_frame
		_menu_paused = false
		if st.has("free"):
			# from here the player picks the move
			_lesson_free = true
			_set_highlight("")
			return NO_AUTO
		if st.has("auto"):
			# the lesson moves the cursor and picks for them; Coach's box stays up meanwhile, so
			# his next line follows on in it instead of the box blinking out and back
			level._talk_box.hold(0.8)
			if aim != "BACK":
				_set_highlight("option:" + aim)
			await _wait(0.45)
			_set_highlight("")
			return -1 if aim == "BACK" else _index
		if st.has("press"):
			_lesson_only = String(st["press"])
			_set_highlight("back" if _lesson_only == "BACK" else "option:" + _lesson_only)
			return NO_AUTO
	_set_highlight("")
	await _lesson_until_menu()
	return NO_AUTO


func _lesson_step(st: Dictionary) -> void:
	match String(st.get("show", "")):
		"charts":
			_show_charts(true)
		"no_charts":
			_show_charts(false)
	if st.has("highlight") or st.has("press"):
		var p := String(st.get("press", ""))
		_set_highlight(String(st.get("highlight", "back" if p == "BACK" else "option:" + p)))
	for g: Array in st.get("give", []):
		RPG.add_item(String(g[0]), int(g[1]))
		level.toast("+%d %s" % [int(g[1]), String(g[0]).to_upper()])
	if st.get("return_arrows", false):
		# Coach hands back the arrows shot so far
		for item: String in _arrows_shot:
			RPG.add_item(item, int(_arrows_shot[item]))
			level.toast("+%d %s" % [int(_arrows_shot[item]), item.to_upper()])
		_arrows_shot = {}
	if st.get("shake", false):
		_shake_screen(0.9)
	if st.has("line"):
		await level.say_lines([st["line"]])
	if st.has("lines"):
		await level.say_lines(st["lines"])
	if st.has("if_move"):
		var branch: Array = st["then"] if _last_move == String(st["if_move"]) else st.get("else", [])
		_lesson = (branch as Array).duplicate(true) + _lesson
	if st.has("swap"):
		await _swap_in(String(st["swap"]))


## The fighter in front walks to the back, to where the watcher stood, and the watcher walks up
## and takes over (their own numbers, the same turn badge and HP bar).
func _swap_in(id: String) -> void:
	if not _watchers.has(id) or party.is_empty():
		return
	var f: Dictionary = party[0]
	var w: Dictionary = _watchers[id]
	var spot: Array = w["spot"]
	var old: Node2D = f["node"]
	var new: Node2D = w["node"]
	_clear_effects(f)
	_end_glow()
	_prayer = {}
	_watchers.erase(id)
	_watchers[f["id"]] = {"node": old, "spot": spot}
	new.modulate = Color.WHITE
	_walk(old, Vector2(spot[0], spot[1]), int(spot[1]) - 300)
	await _walk(new, Vector2(f["x"], f["y"]), int(f["y"]) - 300)
	await _wait(0.1)
	_face(old, 1)
	_face(new, 1)
	old.modulate = Color(0.8, 0.8, 0.85)
	f.merge(_member_stats(id), true)
	f["node"] = new
	_current = f
	_refresh()


## Shakes the whole battle screen for a moment (someone is yelling).
func _shake_screen(time: float) -> void:
	var tw := create_tween()
	var steps := int(time / 0.05)
	for i in steps:
		var k := 1.0 - float(i) / steps
		tw.tween_property(self, "offset", Vector2(randf_range(-9, 9), randf_range(-6, 6)) * k, 0.05)
	tw.tween_property(self, "offset", Vector2.ZERO, 0.05)


## A tutorial has no winner: after its last step the screen fades and the player is back on the
## map. Coach heals everyone up: HP, STAMINA and MANA spent here are never saved, and every arrow
## shot comes back.
func _end_tutorial() -> void:
	Game.log_beat("battle: tutorial %s done" % data["lesson"])
	for item: String in _arrows_shot:
		RPG.add_item(item, int(_arrows_shot[item]))
	_arrows_shot = {}
	_choosing = ""
	_hide_menu()
	await level.say_lines(data.get("win", []))
	await Game.fade_to(1.0, 0.5)
	visible = false
	finished.emit()
	Game.fade_to(0.0, 0.5)


## The three stat charts, like the character select, each in its colour with the name in its top
## left corner. They fill the space between Coach's line and the ACTIONS menu (y 246-414, under the portrait), so they
## never cover his words or the menu he is pointing at.
func _show_charts(on: bool) -> void:
	if not on:
		if _charts != null:
			_charts.queue_free()
		_charts = null
		_chart_nodes.clear()
		return
	if _charts != null:
		return
	_charts = Control.new()
	_charts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charts.z_index = 1000   # over the fighters
	add_child(_charts)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.08, 0.97)
	back.position = Vector2(96, 246)
	back.size = Vector2(832, 168)
	_charts.add_child(back)
	var colors := {"joseph": Color(0.95, 0.42, 0.36), "sanjeev": Color(0.42, 0.6, 1.0), "ben": Color(0.6, 0.78, 0.36), "martin": Color(0.9, 0.3, 0.34)}
	var ids := ["joseph", "sanjeev", "ben"]
	for i in ids.size():
		var id: String = ids[i]
		var x := 240.0 + i * 272.0
		var nm := _label(Vector2(x - 128.0, 250), Vector2(110, 18), 13, _charts)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.text = RPG.member(id)["name"]
		nm.add_theme_color_override("font_color", colors[id])
		var ch := StatChart.new()
		ch.radius = 56.0
		ch.font_size = 9
		ch.position = Vector2(x, 330)
		_charts.add_child(ch)
		var st := {}
		for k: String in RPG.STATS:
			st[k] = RPG.stat(id, k)
		ch.show_for(st, colors[id])
		_chart_nodes.append(ch)


## Puts a pulsing yellow frame on part of the screen (or several), or clears it ("").
func _set_highlight(what: String) -> void:
	# several at once: "red:hp+hp_bar" (a chart third with one stat lit, plus a frame)
	var parts := what.split("+")
	if _preview_on and not ("physical" in parts or "magic" in parts):
		_preview_on = false
		if _choosing == "" and not _menu_up:
			_show_turn_box(false)
	_set_highlight_one(parts[0])
	for i in range(1, parts.size()):
		_set_highlight_one(parts[i], true)


func _set_highlight_one(what: String, add := false) -> void:
	if not add:
		_clear_highlights()
	_frame_highlight(what)


func _clear_highlights() -> void:
	_hud_frames.clear()
	for h in _highlights:
		if is_instance_valid(h):
			(h as Node).queue_free()
	_highlights.clear()
	for ch in _chart_nodes:
		(ch as StatChart).highlight = -1
		(ch as StatChart).stat_highlight = ""


func _frame_highlight(what: String) -> void:
	var rects: Array = []
	var stat := ""
	if NIGHT and what != "" and not (what.get_slice(":", 0) in ["red", "green", "blue", "physical", "magic"]):
		_hud_frames.append(what)
		return
	if what.contains(":"):
		stat = what.get_slice(":", 1)
		what = what.get_slice(":", 0)
	match what:
		"red", "green", "blue":
			for ch in _chart_nodes:
				(ch as StatChart).highlight = ["red", "green", "blue"].find(what)
				(ch as StatChart).stat_highlight = stat
		"hp_bar":
			var slot: Panel = _slots[0]["panel"]
			rects.append(Rect2(slot.global_position + Vector2(122, 28), Vector2(118, 30)))
		"physical", "magic" when NIGHT:
			if _choosing == "" and not _menu_up:
				_preview_on = true
				_preview_kind = what
			_hud_frames.append(what)
			return
		"physical", "magic":
			# show the ACTIONS tabs as they'll look, and frame the one Coach is talking about
			if _choosing == "" and not _menu_up:
				_preview_on = true
				_turn_portrait.set_who("joseph")
				_turn_name.text = "JOSEPH"
				_show_turn_box(true)
				_menu_layout(false)
				_menu_title.text = "ACTIONS"
				_fit_tab(_menu_tab, _menu_title)
				_back_label.visible = false
				_sel_win.visible = false
				_cursor.queue_redraw()
				_menu_labels[0].text = "PHYSICAL"
				_menu_labels[1].text = "MAGIC"
				for i in _menu_labels.size():
					_menu_costs[i].text = ""
					_menu_labels[i].add_theme_color_override("font_color", Blue.WHITE)
				for i in range(2, _menu_labels.size()):
					_menu_labels[i].text = ""
				_desc_title.text = "PHYSICAL" if what == "physical" else "MAGIC"
				_fit_tab(_desc_tab, _desc_title)
				_menu_desc.text = "Hits, pokes, arrows. They cost STAMINA." if what == "physical" else "Spells. They cost MANA."
				_desc_cost.text = ""
				_boost_box.visible = false
			var l: Label = _menu_labels[0 if what == "physical" else 1]
			rects.append(Rect2(l.global_position + Vector2(-8, -2), Vector2(130, 26)))
		"back":
			rects.append(Rect2(_back_label.global_position + Vector2(-6, -2), Vector2(90, 26)))
		"badges":
			# the numbered turn-order triangles over every fighter
			for c: Dictionary in party + enemies:
				if c.has("badge") and not c["down"]:
					var tri: Node2D = c["badge"]["tri"]
					var at := tri.get_global_transform_with_canvas().origin
					rects.append(Rect2(at + Vector2(-20, -19), Vector2(40, 34)))
		"move_info":
			rects.append(Rect2(_desc_cost.global_position + Vector2(_desc_cost.size.x - 200, -3), Vector2(206, 26)))
			rects.append(Rect2(_boost_box.global_position + Vector2(12, 84), Vector2(_boost_box.size.x - 24, 50)))
		_:
			if what.begins_with("option:"):
				var name := what.substr(7)
				var first := _menu_first()
				for i in _menu_labels.size():
					var oi := first + i
					if oi < _options.size() and String(_options[oi]["name"]) == name:
						var l: Label = _menu_labels[i]
						rects.append(Rect2(l.global_position + Vector2(-8, -2), Vector2(184, 26)))
	for r: Rect2 in rects:
		var frame := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.85, 0.3, 0.08)
		sb.border_color = Color(1, 0.85, 0.3)
		sb.set_border_width_all(3)
		frame.add_theme_stylebox_override("panel", sb)
		frame.position = r.position
		frame.size = r.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(frame)
		var tw := frame.create_tween().set_loops()
		tw.tween_property(frame, "modulate:a", 0.35, 0.45)
		tw.tween_property(frame, "modulate:a", 1.0, 0.45)
		_highlights.append(frame)


# ------------------------------------------------------------------ the end

func _victory() -> void:
	_turn_label.text = ""
	# The last enemy is down: the battle music is already cut (_music_stop), and the quiet
	# lingers a moment before the victory screen.
	_music_stop()
	var xp := 0
	for e in enemies:
		xp += int(RPG.stats["enemies"][e["id"]].get("xp", 0))
	xp += _bonus_xp
	# NIGHT: no XP. Levels come from story moments.
	var ups: Array = [] if NIGHT else RPG.give_xp(xp)
	# Loot: what the fight's "loot" lists, then the arrows found again.
	var found: Array = []
	for pair: Array in data.get("loot", []):
		RPG.add_item(String(pair[0]), int(pair[1]))
		found.append([String(pair[0]), int(pair[1]), ""])
	for item: String in _arrows_shot:
		var back := _arrows_back(item, int(_arrows_shot[item]))
		if back > 0:
			RPG.add_item(item, back)
			found.append([item, back, "(recovered)"])
	_arrows_shot = {}
	# MANA carries over to the next fight (only a long rest or a potion refills it).
	for p in party:
		RPG.set_mana(p["id"], int(p["mana"]))
		# HP carries over as it is (no recovery; anyone downed comes back on 1, RPG.set_hp's floor).
		# STAMINA carries over too, but catching your breath gives back half of what's missing,
		# rounded up
		RPG.set_hp(p["id"], maxi(0, int(p["hp"])))
		var sta_missing := int(p["sta_max"]) - int(p["stamina"])
		RPG.set_stamina(p["id"], int(p["stamina"]) + (sta_missing + 1) / 2)
	_say("VICTORY!" if NIGHT else "VICTORY!   +%d XP" % xp)
	for p in party:
		var vp: PartyMember = p["node"] as PartyMember
		if vp != null and not p["down"] and vp.sprite.sprite_frames.has_animation(&"cheer"):
			vp.face(1)
			vp.sprite.play(&"cheer")   # fist up, then stands proud (holds the last frame)
	Game.log_beat("battle: victory in round %d, +%d xp, level ups %s, loot %s" % [round_no, 0 if NIGHT else xp, ups, found])
	var song: AudioStreamPlayer = null
	if NIGHT:
		# The quiet lingers a moment, then the victory song fades in under it, timed so it's at
		# full volume right as the victory screen opens on the "Bout to go back" line.
		await _wait(2.4 - VICTORY_SONG_LEAD)
		song = _victory_song()
		await _wait(VICTORY_SONG_LEAD)
	else:
		await _wait(1.4)
	if NIGHT:
		_hide_menu()
		await _victory_screen(found, song)
		if not found.is_empty():
			await level.say_lines(_story_lines(data.get("after_loot", [])))
		found = []
	if not ups.is_empty():
		var names: Array = ups.map(func(id: String) -> String: return RPG.member(id)["name"])
		_say("LEVEL UP: %s!   TAB TO SPEND POINTS" % ", ".join(names))
		await _wait(2.0)
	if not found.is_empty():
		_hide_menu()
		await _loot_screen(found)
		await level.say_lines(_story_lines(data.get("after_loot", [])))
	await level.say_lines(data.get("win", []))
	_hide_menu()
	await Game.fade_to(1.0, 0.5)
	visible = false
	finished.emit()
	Game.fade_to(0.0, 0.5)


## Martín's victory song. The cut (assets/audio/victory_song.ogg) starts at 1:33.9 in his mp3 and
## fades in from nothing over VICTORY_SONG_LEAD, so the beat drop (1:36.05) hits right as the
## victory screen opens (it opens about 2.15 s into the song). It plays once: if it ends, silence
## until they confirm.
var _song_fade: Tween
func _victory_song() -> AudioStreamPlayer:
	var song := AudioStreamPlayer.new()
	song.stream = VICTORY_SONG
	song.volume_db = -40.0
	add_child(song)
	song.play()
	_song_fade = create_tween()
	_song_fade.tween_property(song, "volume_db", VICTORY_SONG_DB, VICTORY_SONG_LEAD).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	return song


## NIGHT: the party dances under fireworks, what dropped is listed beside them.
func _victory_screen(found: Array, song: AudioStreamPlayer = null) -> void:
	var v: Control = preload("res://scripts/battle/victory_screen.gd").new()
	v.party = party.map(func(p: Dictionary) -> String: return String(p["id"]))
	var names: Array = []
	for e in enemies:
		# an enemy carried off before the victory (Mecha Kirti, under the drone) has no body left
		# by now: still list him as down, just don't touch the freed node
		var body: Variant = e["node"]
		if not is_instance_valid(body) or (body as CanvasItem).visible:
			names.append(String(e["name"]).to_upper())
	if names.size() > 1:
		v.beaten = "%s AND %s ARE DOWN" % [", ".join(names.slice(0, names.size() - 1)), names[-1]]
	elif names.size() == 1:
		v.beaten = "%s IS DOWN" % names[0]
	for f: Array in found:
		var item := String(f[0])
		var n := int(f[1])
		var info: Dictionary = RPG.stats["items"].get(item, {})
		var icon := "silver" if item == "Silver" else String(info.get("icon", ""))
		var shown := item.to_upper() + (" (RECOVERED)" if String(f[2]) != "" else "")
		v.found.append([icon, shown, "x%d" % n])
	add_child(v)
	_say("")
	_hud_hidden = true
	if song == null:
		song = _victory_song()
	await v.closed
	if _song_fade:
		_song_fade.kill()
	var out := create_tween()
	out.tween_property(song, "volume_db", -60.0, 0.6)
	out.tween_callback(song.queue_free)
	v.queue_free()
	_hud_hidden = false


## Lines from the data, ready for say_lines: "{leader}" becomes whoever the player is, and a line
## written as {"if": flag, "line": [...]} or {"unless": flag, "line": [...]} only plays when that
## flag is (or isn't) set.
func _story_lines(raw: Array) -> Array:
	var out: Array = []
	for l: Variant in raw:
		var line: Array
		if l is Dictionary:
			if l.has("if") and not RPG.has_flag(String(l["if"])):
				continue
			if l.has("unless") and RPG.has_flag(String(l["unless"])):
				continue
			line = (l["line"] as Array).duplicate()
		else:
			line = (l as Array).duplicate()
		if line[0] == "{leader}":
			line[0] = level.player.id
		out.append(line)
	return out


## How many of the `shot` arrows of one kind are found again after a won fight. Each arrow gets
## its own roll at the item's "recover" chance (plain arrows 0.5, rarer ones lower), and at most
## half of them come back (rounded down, but a single arrow can still be found).
func _arrows_back(item: String, shot: int) -> int:
	var chance := float(RPG.stats["items"].get(item, {}).get("recover", 0.5))
	var back := 0
	for k in shot:
		if randf() < chance:
			back += 1
	return mini(back, maxi(1, shot / 2))


## "LOOT FOUND": each item with its icon and count. The box is always wide enough for the longest
## line; more than LOOT_ROWS items go on pages, turned like the diary pages: E (or Enter, or right)
## for the next page and to close after the last one, Q (or left) to go back.
const LOOT_ROWS := 6

func _loot_screen(found: Array) -> void:
	var rows: Array = []
	for f: Array in found:
		var item := String(f[0])
		var n := int(f[1])
		var shown := item
		if item == "Silver":
			shown = "Silver Coin" + ("s" if n != 1 else "")
		elif n != 1 and not item.ends_with("s"):
			shown += "s"
		var info: Dictionary = RPG.stats["items"].get(item, {})
		var icon := "silver" if item == "Silver" else str(info.get("icon", ""))
		rows.append({"text": ("%dx %s %s" % [n, shown, String(f[2])]).strip_edges(), "icon": icon})
	var pages := ceili(rows.size() / float(LOOT_ROWS))
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.size = Vector2(1024, 600)
	dim.z_index = 1000   # over the fighters and their name tags
	add_child(dim)
	# measure the widest line so the box always fits it
	var probe := _label(Vector2.ZERO, Vector2(10, 10), 16, dim)
	var font := probe.get_theme_font("font")
	var widest := 260.0
	for r: Dictionary in rows:
		widest = maxf(widest, font.get_string_size(String(r["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, probe.get_theme_font_size("font_size")).x + 12.0)
	probe.queue_free()
	var w := minf(84.0 + widest + 40.0, 1000.0)
	var h := 64.0 + mini(rows.size(), LOOT_ROWS) * 40.0 + 34.0
	var box := Panel.new()
	box.size = Vector2(w, h)
	box.position = Vector2(512 - w / 2.0, 280 - h / 2.0)
	dim.add_child(box)
	Blue.skin(box)
	var title := _label(Vector2(0, 12), Vector2(w, 30), 30, box)
	title.add_theme_color_override("font_color", Blue.GOLD)
	var hint := _label(Vector2(0, h - 30), Vector2(w, 22), 11, box)
	hint.modulate = Color(1, 1, 1, 0.7)
	var page := 0
	var shown_nodes: Array[Node] = []
	while true:
		for n in shown_nodes:
			n.queue_free()
		shown_nodes.clear()
		title.text = "LOOT FOUND" + ("   %d/%d" % [page + 1, pages] if pages > 1 else "")
		for i in range(page * LOOT_ROWS, mini(rows.size(), (page + 1) * LOOT_ROWS)):
			var y := 56.0 + (i - page * LOOT_ROWS) * 40.0
			var icon_path := "res://assets/items/%s.png" % String(rows[i]["icon"])
			if ResourceLoader.exists(icon_path):
				var ic := TextureRect.new()
				ic.texture = load(icon_path)
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.size = Vector2(32, 32)
				ic.position = Vector2(40, y)
				box.add_child(ic)
				shown_nodes.append(ic)
			var l := _label(Vector2(84, y), Vector2(widest, 32), 16, box)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.text = String(rows[i]["text"])
			shown_nodes.append(l)
		var last := page >= pages - 1
		hint.text = ("[Q] BACK    " if page > 0 else "") + ("[E] CONTINUE" if last else "[E] NEXT PAGE")
		if Game.autopilot:
			await _wait(1.5)
			if last:
				break
			page += 1
			continue
		await _wait(0.3)
		var step := 0
		while step == 0:
			await get_tree().process_frame
			if _just(&"interact") or _just(&"confirm") or _just(&"ui_accept") or _just(&"move_right") or _just(&"ui_right"):
				step = 1
			elif page > 0 and (_just(&"back") or _just(&"move_left") or _just(&"ui_left")):
				step = -1
		if step == 1 and last:
			break
		page += step
	dim.queue_free()


## The party is wiped out: lights out, the death sound, then the game over countdown (copied from
## the high school game), which shows everyone who was in this fight beaten up. CONTINUE there puts
## the party back where they last entered a room.
## A fight you're meant to lose (Dera's one punch): a beat on the knocked out party, then the screen
## fades and you're back on the map where the story goes on. No game over, nothing saved: HP,
## MANA and STAMINA stay as they were before the fight.
func _end_scripted_loss() -> void:
	Game.log_beat("battle: scripted loss %s" % battle_id)
	_choosing = ""
	_hide_menu()
	await _wait(2.0)
	await Game.fade_to(1.0, 0.6)
	visible = false
	finished.emit()
	Game.fade_to(0.0, 0.6)


func _defeat() -> void:
	if not data.get("tutorial", false):
		_blackout(true)
		move_child(_black, get_child_count() - 1)   # over the log and menus too
		_hide_menu()
		_say("")
		Game.log_beat("battle: party wiped in round %d, game over" % round_no)
		await _wait(3.0)
		GameOverScreen.party = party.map(func(p: Dictionary) -> String: return String(p["id"]))
		Game.change_scene("res://scenes/game_over.tscn", 0.0, 0.3)
		return
	_say("THE PARTY HAS FALLEN.   PRESS E TO TRY THE FIGHT AGAIN")
	Game.log_beat("battle: party wiped in round %d" % round_no)
	_turn_portrait.set_who("")
	_turn_name.text = ""
	_show_turn_box(true)
	await _choose_option("", [{"name": "TRY AGAIN", "desc": "Start the fight over."}])
	_show_turn_box(false)
	await Game.fade_to(1.0, 0.4)
	# A fresh try: the arrows shot in the lost fight come back.
	for item: String in _arrows_shot:
		RPG.add_item(item, int(_arrows_shot[item]))
	# For now a retry also refills MANA, so nobody gets stuck with none (no potions or rests yet).
	RPG.rest()
	_blackout(false)
	_setup()
	await Game.fade_to(0.0, 0.4)
	_run()


# ------------------------------------------------------------------ menus

## Returns the picked index, or -1 if the player backed out (only when can_back).
func _choose_option(title: String, opts: Array, can_back := false) -> int:
	_menu_up = true
	_options = opts
	_index = 0
	# the cursor starts on the first option that can be picked (not LONGBOW with no arrows)
	for i in opts.size():
		if not (opts[i] as Dictionary).has("blocked"):
			_index = i
			break
	_can_back = can_back
	# the trail of menus that led here: drop this menu and anything after it, a root starts over
	if not can_back:
		_menu_trail.clear()
	for t in _menu_trail.size():
		if String(_menu_trail[t]["title"]) == title:
			_menu_trail.resize(t)
			break
	_menu_layout(can_back and not _menu_trail.is_empty())
	_parent_win.get_child(1).queue_redraw()
	_menu_title.text = title
	_fit_tab(_menu_tab, _menu_title)
	_back_label.visible = can_back
	_choosing = "menu"
	_draw_menu()
	var auto: int = await _lesson_menu(title)
	if _lesson_only != "":
		_back_label.visible = false   # no backing out while the lesson waits on one button
	var i: int
	if auto != NO_AUTO:
		_choosing = ""
		i = auto
	else:
		i = await _picked
	_choosing = ""
	if i >= 0:
		_menu_trail.append({"title": title, "opts": opts, "index": i})
	if _lesson_only != "":
		_lesson_only = ""
		_set_highlight("")
		await _lesson_until_menu()
	_menu_up = false
	return i


func _hide_menu() -> void:
	_show_turn_box(false)
	_choosing = ""


func _menu_first() -> int:
	return clampi(_index - (MENU_ROWS - 1), 0, maxi(0, _options.size() - MENU_ROWS))


## A move's cost in a few letters, for the right side of the menu.
func _short_cost(o: Dictionary) -> String:
	if not (String(o.get("kind", "")) in ["physical", "magic"]):
		return ""
	if o.get("arrows", false):
		return "ARROW"
	if o.has("pw_cost"):
		return "%d MANA %d PWR" % [int(o.get("mana", 0)), int(o["pw_cost"])]
	if int(o.get("mana", 0)) > 0:
		return "%d MANA" % int(o["mana"])
	if int(o.get("stamina", 0)) > 0:
		return "%d STA" % int(o["stamina"])
	return "FREE"


func _draw_menu() -> void:
	var first := _menu_first()
	for i in _menu_labels.size():
		var oi := first + i
		var l := _menu_labels[i]
		var c := _menu_costs[i]
		if oi >= _options.size():
			l.text = ""
			c.text = ""
			continue
		var o: Dictionary = _options[oi]
		l.text = o["name"]
		c.text = _short_cost(o)
		var cs := c.text
		var col := Blue.GOLD if oi == _index else Blue.WHITE
		var ccol := Blue.DIM if cs == "FREE" else (Color(0.55, 0.7, 1) if cs.ends_with("MANA") else Color(0.55, 0.95, 0.6))
		if o.has("blocked"):
			col.a = 0.45
			ccol.a = 0.45
		l.add_theme_color_override("font_color", col)
		c.add_theme_color_override("font_color", ccol)
	_sel_win.visible = true
	_sel_win.position = Vector2(18, 20 + (_index - first) * 24 - 1)
	_sel_win.win_size = Vector2(200, 24)
	_cursor.queue_redraw()
	var cur: Dictionary = _options[_index]
	_desc_title.text = cur["name"]
	_fit_tab(_desc_tab, _desc_title)
	var desc := String(cur.get("desc", ""))
	if cur.has("preview") and (cur["preview"] as Dictionary).has("power"):
		var pw := int(cur["preview"]["power"])
		desc = desc.replace(" %d BASE POWER." % pw, "").replace(" Power %d." % pw, "")
	_menu_desc.text = desc
	_desc_cost.text = cur.get("blocked", cur.get("cost", ""))
	_desc_cost.add_theme_color_override("font_color", Blue.DOWN if cur.has("blocked") else Color(0.55, 0.95, 0.6))
	_show_boost(cur.get("preview", {}))


## Fills the boost column for a move (or hides it): the damage sum (before the target's DEFENSE
## while picking, after it while aiming) and, while aiming, where the boost comes from.
func _show_boost(act: Dictionary, t: Dictionary = {}) -> void:
	if act.is_empty() or _current.is_empty() or _current.get("side", "") != "party" or not act.has("power"):
		_boost_box.visible = false
		_boost = {}
		_menu_desc.visible = true
		_menu_desc.size.y = 84
		return
	var n := _attack_numbers(_current, act, t)
	_boost = {"n": n, "act": act, "target": t}
	_boost_box.visible = true
	_boost_box.queue_redraw()
	_menu_desc.visible = t.is_empty()
	_menu_desc.size.y = 56


## Returns the picked combatant, or null if the player backed out. start = index the arrow starts on.
func _choose_target(pool: Array, start := 0) -> Variant:
	if pool.is_empty():
		return null
	_targets.assign(pool)
	_index = clampi(start, 0, pool.size() - 1)
	_choosing = "target"
	_say("PICK A TARGET   (A / D,  E to confirm,  Q to go back)")
	_place_arrow()
	var i: int = await _picked
	_arrow.visible = false
	_choosing = ""
	return null if i < 0 else _targets[i]


## Where the target hand points: just left of the fighter, at chest height.
func _hand_spot(t: Dictionary) -> Vector2:
	var top := float(t["top"])
	var feet := float(t["y"])
	# kept on screen: with four in the party the back one stands close to the left edge
	return Vector2(maxf(52.0, roundf(float(t["x"]) - 26.0 - 30.0 * float(t["s"]) / (2.5 if t["side"] == "enemy" else 0.8))), roundf(lerpf(top, feet, 0.38)))


func _place_arrow() -> void:
	var t: Dictionary = _targets[_index]
	_arrow.position = _hand_spot(t)
	_arrow.visible = true
	_desc_title.text = t["name"]
	_fit_tab(_desc_tab, _desc_title)
	_menu_desc.text = "HP %d/%d    ATTACK %d    DEFENSE %d    INTELLECT %d    STAMINA %d" % [t["hp"], t["max"], t["atk"], t["def"], t["int"], t["spd"]]
	_desc_cost.text = "DOWN" if t["down"] else ""
	_desc_cost.add_theme_color_override("font_color", Blue.DOWN)
	_show_boost(_aiming if t["side"] == "enemy" else {}, t)


func _process(_delta: float) -> void:
	_sync_shadows()
	_sync_wade()
	if _turn_tab and _turn_label.text != _turn_tab_text:
		_turn_tab_text = _turn_label.text
		_fit_tab(_turn_tab, _turn_label)
	if _choosing == "" or _menu_paused:
		return
	if _choosing == "menu":
		if _just(&"move_up") or _just(&"ui_up"):
			_index = wrapi(_index - 1, 0, _options.size())
			_draw_menu()
		elif _just(&"crouch") or _just(&"ui_down"):
			_index = wrapi(_index + 1, 0, _options.size())
			_draw_menu()
		elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
			if _lesson_only != "" and String(_options[_index]["name"]) != _lesson_only:
				return   # the lesson only lets this one option be picked
			_choosing = ""
			_picked.emit(_index)
		elif _can_back and (_lesson_only == "" or _lesson_only == "BACK") and (_just(&"back") or _just(&"ui_cancel")):
			_choosing = ""
			_picked.emit(-1)
	elif _choosing == "target":
		_arrow.position.x = _hand_spot(_targets[_index]).x + sin(Time.get_ticks_msec() / 120.0) * 4.0
		if _just(&"move_left") or _just(&"ui_left") or _just(&"move_up"):
			_index = wrapi(_index - 1, 0, _targets.size())
			_place_arrow()
		elif _just(&"move_right") or _just(&"ui_right") or _just(&"crouch"):
			_index = wrapi(_index + 1, 0, _targets.size())
			_place_arrow()
		elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
			_choosing = ""
			_picked.emit(_index)
		elif _just(&"back") or _just(&"ui_cancel"):
			_choosing = ""
			_picked.emit(-1)


func _just(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)
