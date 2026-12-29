extends "res://scripts/gssm/sac_story.gd"
## The Goodwill, the first location after Chapter 1 (Martin, 2026-12-28; docs/STORY.md). Uses
## sac_story.gd's helpers (_hold, _walk_to, _sfx, the sounds); level.gd sends every "goodwill_*"
## scene here.
##   goodwill_arrive     after the regroup: the Goodwill picture, the GOODWILL title, then the car park
##                       and Martin's "Alright, we're here." (level.start_goodwill loads the level for it)
##   goodwill_lightbulb  inside, walking under the pile of clothes: they stop, the chair on top turns
##                       round, and it's Dr. Lightbulb, the villain of Martin's old comic The Masked
##                       Minion. Martin explains the comic; they give up on him and walk back to the door;
##                       he shouts after them, a bird cage with Evie in it comes down from the ceiling;
##                       they turn round; Joseph's big rescue speech, Evie says take your time, and he
##                       flies off with her cage (no fight yet). Then free roam.
##   goodwill_girl_spotted  after Dr. Lightbulb has gone, heading in: Martin spots the hot girl by the
##                       racks, still just Martín's drawing standing there like a cutout. "!" over him,
##                       the party wonders what she is, Sanjeev says let's just go. (Martín's script)
##   goodwill_titan      once the whole party has walked well past her: the cutout says "Hi!", they back up to
##                       her and talk (she's from Martin's comic), Titan's cutout slides in between them and
##                       the Titan fight starts (battle "titan": the first two hits do 0, then the beat 'em up).
## Every mention of the Warden in dialogue is in [b]bold[/b].

const EXTERIOR := preload("res://assets/goodwill/exterior.png")   # tools/build_goodwill.py
const CHAIR_TURN := preload("res://assets/goodwill/chair_turn.png")
const CHAIR_FW := 64   # chair_turn.png frame width (and chair_back/chair_front.png): 0 back ... 4 front
const CHAIR_FH := 56
const CHAIR_AT := Vector2(212, 8)   # the chair decals' place in the level file (background px)
const GLOW := preload("res://assets/goodwill/bulb_glow.png")
const GLOW_AT := Vector2(212, -12)    # its place (background px): round the bulb in the front frame
const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const PILE_X := 976.0               # the middle of the pile of clothes (level px)
## Where they stand while he talks, Martin first: clear of the pile's middle either side, so he's never
## behind anyone (the trigger fires with Martin at 1076, the others 95 apart behind him).
const MARKS := [1136.0, 1068.0, 876.0, 788.0]
## Where they stop at the front door on the way out (left to right), and where the camera sits to keep
## them, the cage and him in one shot.
const DOOR_MARKS := [224.0, 319.0, 414.0, 509.0]
const SHOT_X := 620.0
const CAGE := preload("res://assets/goodwill/evie_cage.png")   # tools/build_goodwill.py
const CAGE_X := 740.0       # the middle of the cage (level px)
const CAGE_TOP := -25.0     # where the picture's top hangs once it's down (its chain runs off the top)
const CAGE_SCALE := 2.75    # the cast's pixel size
const CHAIN_RATTLE := preload("res://assets/sfx/chain_rattle.wav")
const CHAIR_FRONT := preload("res://assets/goodwill/chair_front.png")
const LIFTOFF := preload("res://assets/sfx/rumble.wav")
const GIRL_X := 2300.0              # the middle of the hot girl's decal (level px; data/gssm_level.json)
## Backing up to her after her "Hi!": everyone walks back past her to her left, still facing right,
## Martin closest (he talks to her from her left). They all step further back when Titan comes in.
const BACK_MARKS := [GIRL_X - 110.0, GIRL_X - 200.0, GIRL_X - 290.0, GIRL_X - 380.0]
const BACK_MORE := 230.0             # how much further back everyone steps for Titan
const TITAN_BODY := 48.0             # Titan's idle frame: his body starts 48 px in from the left edge
## Titan's cutout: his drawing (assets/brawler/titan/cutout.png, from tools/build_titan_drawn.py), shown 1:1.
const TITAN_IDLE := preload("res://assets/brawler/titan/cutout.png")
const TITAN_LEFT := GIRL_X - 165.0 - TITAN_IDLE_W / 2.0   # his picture's left edge: his middle just left of her
const TITAN_IDLE_W := 340.0
const TITAN_WALK := 120.0            # how fast his cutout slides in: walking pace


func run(scene: String, thing: Dictionary) -> void:
	match scene:
		"goodwill_arrive":
			await _arrive()
		"goodwill_lightbulb":
			await _lightbulb()
		"goodwill_girl_spotted":
			await _girl_spotted()
		"goodwill_titan":
			await _titan()
		_:
			await super(scene, thing)


# ------------------------------------------------------------------ the arrival

## The level has just loaded on the car park with the screen still black (level.start_goodwill).
## The picture of the Goodwill fades up, broken down like the school; GOODWILL slams on over it;
## then it's the car park and Martin says they're here.
func _arrive() -> void:
	Game.set_black(true)
	_hold(true)
	var vp := get_viewport().get_visible_rect().size
	var layer := CanvasLayer.new()
	layer.layer = 110   # over Game's fade (100)
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	var pic := TextureRect.new()
	pic.texture = EXTERIOR
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.size = vp
	pic.pivot_offset = vp / 2.0
	pic.modulate.a = 0.0
	layer.add_child(pic)
	Game.set_black(false)   # the picture's own black covers the level from here
	var amb: AudioStreamPlayer = level._amb
	var amb_db: float = level._amb_db
	if amb != null:
		amb.volume_db = -60.0
		create_tween().tween_property(amb, "volume_db", amb_db, 4.0)
	await get_tree().create_timer(1.2).timeout
	# a slow push in the whole time it's up
	create_tween().tween_property(pic, "scale", Vector2.ONE * 1.07, 11.0).set_trans(Tween.TRANS_SINE)
	await create_tween().tween_property(pic, "modulate:a", 1.0, 2.6).set_trans(Tween.TRANS_SINE).finished
	await get_tree().create_timer(1.3).timeout
	# GOODWILL, slammed on like the chapter card
	var title := Label.new()
	title.text = "GOODWILL"
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05))
	title.add_theme_constant_override("outline_size", 18)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	title.add_theme_constant_override("shadow_offset_x", 6)
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size = Vector2(vp.x, 120.0)
	title.position = Vector2(0.0, vp.y * 0.42 - 60.0)
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 2.2
	title.modulate.a = 0.0
	layer.add_child(title)
	_sfx(HEAVY_IMPACT, 0.0)
	var slam := create_tween().set_parallel()
	slam.tween_property(title, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slam.tween_property(title, "modulate:a", 1.0, 0.12)
	await slam.finished
	var shake := create_tween()
	for i in 6:
		shake.tween_property(title, "position:x", (8.0 if i % 2 == 0 else -8.0) * (1.0 - i / 6.0), 0.04)
	shake.tween_property(title, "position:x", 0.0, 0.04)
	await get_tree().create_timer(3.6).timeout
	# to black, and up on the car park
	var out := create_tween().set_parallel()
	out.tween_property(pic, "modulate:a", 0.0, 1.4)
	out.tween_property(title, "modulate:a", 0.0, 1.0)
	await out.finished
	await get_tree().create_timer(0.6).timeout
	var m: PartyMember = level.player
	m.face(1)
	for f in level.followers:
		f.snap()
	await create_tween().tween_property(black, "color:a", 0.0, 1.2).finished
	layer.queue_free()
	# a few steps in off the road, the others behind
	_hold(false)
	for f in level.followers:
		f.hold = false
	m.scripted = true
	await _walk_to(m, m.position.x + 170.0)
	await get_tree().create_timer(0.5).timeout
	await level.say_lines([["martin", "Alright, we're here. Let's find a way inside."]])
	m.scripted = false
	RPG.set_flag("goodwill/arrived")
	RPG.set_place(level.area_id, m.position.x)


# ------------------------------------------------------------------ Dr. Lightbulb

## The leader has just walked under the pile of clothes (the others under it, behind him). They stop;
## the chair on top swivels round; it's Dr. Lightbulb, his giant bulb flickering on.
func _lightbulb() -> void:
	_hold(true)
	var martin: PartyMember = level.player
	var others: Array = level.followers.duplicate()
	await get_tree().create_timer(0.9).timeout
	# the chair: the same place as its decal, turned by hand frame by frame
	var chair := Sprite2D.new()
	chair.texture = CHAIR_TURN
	chair.hframes = int(CHAIR_TURN.get_width() / CHAIR_FW)
	chair.frame = 0
	chair.centered = false
	chair.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chair.scale = Vector2.ONE * level.SCALE
	chair.position = CHAIR_AT * level.SCALE
	RPG.set_flag("goodwill/chair_turning")
	level.refresh_decals()   # the back-of-the-chair decal goes: this one takes its place
	level._decals.add_child(chair)
	# everyone stops dead, steps out from under it (so nobody stands in front of him) and looks up
	await get_tree().create_timer(0.5).timeout
	var people: Array = [martin] + others
	for i in people.size():
		_walk_to(people[i], MARKS[mini(i, MARKS.size() - 1)], 150.0)   # all at once (not awaited)
	await get_tree().create_timer(0.9).timeout
	for m: PartyMember in people:
		_side(m, PILE_X)
		await get_tree().create_timer(0.12).timeout
	await get_tree().create_timer(1.1).timeout
	# a creak, and it swivels round
	_sfx(CLOTH_TURN, -4.0)
	for f in [1, 2, 3, 4]:
		await get_tree().create_timer(0.16 if f < 4 else 0.2).timeout
		chair.frame = f
	# the bulb flickers on
	var glow := _bulb_glow()
	_sfx(REVEAL_SFX, -6.0)
	for a in [0.9, 0.1, 0.7, 0.0, 1.0]:
		glow.modulate.a = a
		await get_tree().create_timer(0.07).timeout
	var hum := glow.create_tween().set_loops()
	hum.tween_property(glow, "modulate:a", 0.8, 0.5).set_trans(Tween.TRANS_SINE)
	hum.tween_property(glow, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.6).timeout
	await level.say_lines([
		["lightbulb", "WELL, IF IT ISN'T THE MASKED MINION!"],
		["joseph", "..."],
		["joseph", "Is he talking to us."],
		["sanjeev", "Hi, sorry for barging in."],
		["sanjeev", "We sensed that there were people here, and we were hoping you might be able to help us?"],
		["sanjeev", "You see, we're looking for this evil guy-"],
		["lightbulb", "MASKED MINION! YOU'VE BROUGHT YOUR FRIENDS TO GET BACK YOUR MAGIC MINION WATCH?"],
	])
	# the evil laugh: big, and the room shakes with it
	level.shake(1.2, 6.0)
	await level.say_lines([["lightbulb", "[font_size=64]BWAHAHAHAHA![/font_size]"]])
	await level.say_lines([
		["lightbulb", "THE POWER OF THE MINION PROJECTIONS... ARE MINE!!!"],
		["ben", "..."],
		["ben", "Who are you talking to?"],
		["lightbulb", "MY NEMESIS, OF COURSE!"],
		["lightbulb", "THE MASKED MINION!"],
	])
	# everyone lingers in their idle a moment... then the three turn round to Martin
	for m: PartyMember in [martin] + others:
		m.sprite.play(&"idle")
	await get_tree().create_timer(2.4).timeout
	for m: PartyMember in others:
		_side(m, martin.position.x)
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(1.2).timeout
	await level.say_lines([
		["ben", "He's looking at you, Martin."],
		["martin", "..."],
		["martin", "What the fuck is going on..."],
		["ben", "Do you know this guy???"],
		["martin", "I mean-"],
		["martin", "Yeah? Kind of?"],
		["joseph", "Ok, so... is he chill?"],
		["martin", "Well, like, do you remember my first year of college?"],
		["martin", "How I made that comic book?"],
		["sanjeev", "Oh, yeah."],
		["sanjeev", "I remember that."],
		["sanjeev", "You never let us read it."],
		["martin", "Well, it was called \"The Masked Minion\" and Dr. Lightbulb was, like, the bad guy."],
		["martin", "And I was-"],
		["martin", "I was, ahem-"],
		["martin", "[font_size=17]The Masked Minion...[/font_size]"],
		["joseph", "..."],
		["joseph", "You were... The Masked Minion?"],
		["martin", "IT WAS A COMPLEX ANALOGY, OK?"],
		["sanjeev", "Ok, so... do you want to catch us up on the analogy?"],
		["martin", "LOOK THE MASKED MINION GETS HIS POWER FROM A MAGIC MINION WATCH."],
		["martin", "THE WATCH PROJECTS VARIOUS PICTURES OF MINIONS."],
		["sanjeev", "And the projections fight the bad guys?"],
		["martin", "Well, no, they're just normal projections."],
		["martin", "But they just kinda defeat the bad guys..."],
		["martin", "THE MAGIC SYSTEM IN THE WORLD IS COMPLICATED, OK?"],
		["sanjeev", "Ok, but. If it's just a comic book, why is this guy here?"],
		["martin", "I DIDN'T DO THIS!"],
		["martin", "It was probably, like, magic. Or some shit."],
		["ben", "Ok, well if this guy isn't going to help us I think we should bail."],
		["sanjeev", "Yeah, no offense Martin I'm sure your comic was awesome but we have to go kill the [b]Warden[/b]."],
		["martin", "No, I'm with you."],
		["martin", "We don't have time to waste, let's go."],
	])
	RPG.set_flag("goodwill/lightbulb_met")
	# they walk back to the front door and stop there (in the order they stand, so nobody walks through anyone)
	var by_x: Array = people.duplicate()
	by_x.sort_custom(func(p: PartyMember, q: PartyMember) -> bool: return p.position.x < q.position.x)
	for i in by_x.size():
		_walk_to(by_x[i], DOOR_MARKS[mini(i, DOOR_MARKS.size() - 1)])
	await get_tree().create_timer(absf(by_x[-1].position.x - DOOR_MARKS[-1]) / walk_speed + 0.3).timeout
	for m: PartyMember in people:
		m.sprite.play(&"idle")
	await get_tree().create_timer(0.5).timeout
	# he shouts after them: the camera goes back over so he's in shot with them
	var focus := Node2D.new()
	focus.position.x = level._camera.position.x
	level.add_child(focus)
	level.cam_focus = focus
	create_tween().tween_property(focus, "position:x", SHOT_X, 1.2).set_trans(Tween.TRANS_SINE)
	await level.say_lines([
		["lightbulb", "YEAH, THAT'S RIGHT!"],
		["lightbulb", "THE POWER OF MY BULB OVERWHELMS YOU ONCE MORE!"],
		["lightbulb", "AND DON'T THINK YOUR SPY FOOLED ME!"],
		["lightbulb", "I'LL KEEP THE LITTLE BIRDIE IN HER CAGE!"],
	])
	# a human-sized bird cage comes down on its chain from the ceiling: Evie, crouched in it
	await _cage_drop()
	await get_tree().create_timer(0.8).timeout
	# they stop and turn round to face him
	for m: PartyMember in people:
		_side(m, PILE_X)
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.8).timeout
	await level.say_lines([
		["ben", "..."],
		["ben", "Is that Evie?"],
		["joseph", "Ok let's kill him."],
		["lightbulb", "OH SO YOU'VE DECIDED TO FIGHT ME AFTER ALL!"],
		["joseph", "LET HER GO, DR. LIGHTBULB!"],
		["joseph", "AS LONG AS I LIVE I WON'T LET HARM FALL UPON HER!"],
		["martin", "Joseph, I'm the Masked Mini-"],
		["joseph", "WE'RE GOING TO KICK YOUR BULBY ASS!"],
		["lightbulb", "BWAHAHAHAHA!"],
		["lightbulb", "I'LL BE WAITING FOR YOU IN MY LAIR!"],
		["lightbulb", "OH WAIT NO I WON'T BECAUSE YOU'RE GONNA DIE BWAHAHAHAHAHAH!"],
		["joseph", "EVIE, DON'T WORRY WE'RE COMING TO SAVE YOU!"],
		["evie", "Don't worry guys Dr. Lightbulb is actually really chill, take your time."],
	])
	# and off he flies, chair and all, with Evie's cage after him
	await _fly_off()
	await get_tree().create_timer(0.6).timeout
	level.cam_focus = null
	focus.queue_free()
	for m: PartyMember in people:
		m.sprite.play(&"idle")
	_hold(false)
	level.refresh_decals()   # the front-facing decal, its glow and the cage (level file) take over from these


## The cage drops in from above the screen on its chain, jolts to a stop and swings a little.
## Same place and size as the level file's "evie_cage" decal, which shows it from then on.
func _cage_drop() -> void:
	var c := Sprite2D.new()
	c.texture = CAGE
	c.centered = false
	c.offset = Vector2(-CAGE.get_width() / 2.0, 0.0)   # hangs from the middle of its top
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.scale = Vector2.ONE * CAGE_SCALE
	var h := CAGE.get_height() * CAGE_SCALE
	c.position = Vector2(CAGE_X, CAGE_TOP - h)
	level._decals.add_child(c)
	_sfx(CHAIN_RATTLE, -2.0)
	var drop := create_tween()
	drop.tween_property(c, "position:y", CAGE_TOP, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await drop.finished
	_sfx(HEAVY_IMPACT, -10.0)
	level.shake(0.25, 3.0)
	var bob := create_tween()
	bob.tween_property(c, "position:y", CAGE_TOP + 14.0, 0.12).set_trans(Tween.TRANS_SINE)
	bob.tween_property(c, "position:y", CAGE_TOP, 0.35).set_trans(Tween.TRANS_SINE)
	var swing := create_tween()
	for i in 5:
		var a := deg_to_rad(1.6 * (1.0 - i / 5.0)) * (1.0 if i % 2 == 0 else -1.0)
		swing.tween_property(c, "rotation", a, 0.45).set_trans(Tween.TRANS_SINE)
	swing.tween_property(c, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	await swing.finished
	RPG.set_flag("goodwill/evie_caged")
	level.refresh_decals()   # the decal takes over (refresh frees this one)


## Dr. Lightbulb's chair lifts off the pile, wobbles, and shoots off up out of the top of the screen;
## Evie's cage goes up after it on its chain. Free roam after: the pile is empty and nothing hangs there.
func _fly_off() -> void:
	RPG.set_flag("goodwill/lightbulb_gone")
	level.refresh_decals()   # the decals go: these take their place
	var chair := _prop(CHAIR_FRONT, CHAIR_AT * level.SCALE, level.SCALE)
	var glow := _prop(GLOW, GLOW_AT * level.SCALE, level.SCALE)
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var cage := _prop(CAGE, Vector2(CAGE_X - CAGE.get_width() * CAGE_SCALE / 2.0, CAGE_TOP), CAGE_SCALE)
	await get_tree().create_timer(0.4).timeout
	# a shudder, a lift, a wobble in the air
	_sfx(LIFTOFF, -4.0)
	var lift := create_tween().set_parallel()
	for n in [chair, glow]:
		lift.tween_property(n, "position:y", n.position.y - 40.0, 0.6).set_trans(Tween.TRANS_SINE)
	await lift.finished
	var wob := create_tween()
	for i in 4:
		var a := deg_to_rad(4.0 if i % 2 == 0 else -4.0)
		wob.tween_property(chair, "rotation", a, 0.1)
	wob.tween_property(chair, "rotation", 0.0, 0.1)
	await wob.finished
	# and away, up and off the top, the cage yanked up after him
	_sfx(WHOOSH_SFX, -2.0)
	var away := create_tween().set_parallel()
	for n in [chair, glow]:
		away.tween_property(n, "position", n.position + Vector2(260.0, -900.0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	away.tween_property(chair, "rotation", deg_to_rad(18.0), 0.9)
	away.tween_property(cage, "position:y", cage.position.y - 900.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.25)
	_sfx(CHAIN_RATTLE, -4.0)
	await away.finished
	for n in [chair, glow, cage]:
		n.queue_free()


# ------------------------------------------------------------------ the hot girl and Titan

## Martin spots her by the racks: she's still the flat drawing (the "hot_girl" decal until
## goodwill/girl_alive). "!" over him and the cutout talk, then they carry on (Martín's lines).
func _girl_spotted() -> void:
	_hold(true)
	RPG.set_flag("goodwill/girl_spotted")
	var martin: PartyMember = level.player
	martin.face_towards(GIRL_X)
	await get_tree().create_timer(0.3).timeout
	await _pop(martin, "!", 300.0, CLOTH_TURN)
	# the camera slides over so she's in the shot with them
	var cam := Node2D.new()
	cam.position.x = level._camera.position.x
	level.add_child(cam)
	level.cam_focus = cam
	await create_tween().tween_property(cam, "position:x", (martin.position.x + GIRL_X) / 2.0, 1.2) \
			.set_trans(Tween.TRANS_SINE).finished
	await get_tree().create_timer(0.3).timeout
	await level.say_lines([
		["martin", "Guys..."],
		["martin", "Do you see that?"],
		["sanjeev", "..."],
		["sanjeev", "It's... a drawing?"],
		["ben", "I think it might just be a cutout?"],
		["joseph", "Should we get closer?"],
		["sanjeev", "If it's just a cutout why are we scared?"],
		["sanjeev", "Let's just go."],
	])
	level.cam_focus = null
	cam.queue_free()
	_hold(false)


## Once the last of the party is past her (the trigger, GIRL_X + 350), the cutout says "Hi!". They all
## stop, then back up (walking backwards, still facing right) until they're all on her left, Martin closest; the talk;
## Titan, a cutout too, slides in from the right and stops between them; and it's the Titan fight
## (battle "titan": he goes last, the first two hits do 0, then the beat 'em up). Martín's script.
func _titan() -> void:
	_hold(true)
	RPG.set_flag("goodwill/titan_met")
	var martin: PartyMember = level.player
	var people: Array = [martin] + level.followers
	for m: PartyMember in people:
		m.sprite.play(&"idle")
	await get_tree().create_timer(0.3).timeout
	await level.say_lines([["hot_girl", "Hi!"]])
	await get_tree().create_timer(1.6).timeout   # everyone stops for a while
	await level.say_lines([
		["martin", "..."],
		["sanjeev", "Did that cutout just... talk?"],
	])
	# everyone walks backwards until Martin's next to her
	var cam := Node2D.new()
	cam.position.x = level._camera.position.x
	level.add_child(cam)
	level.cam_focus = cam
	var longest := 0.0
	for i in people.size():
		var to: float = BACK_MARKS[mini(i, BACK_MARKS.size() - 1)]
		longest = maxf(longest, absf(people[i].position.x - to) / (walk_speed * 0.7))
		_backwards(people[i], to, walk_speed * 0.7)
	create_tween().tween_property(cam, "position:x", GIRL_X - 160.0, longest).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(longest + 0.3).timeout
	martin.face_towards(GIRL_X)
	await get_tree().create_timer(0.4).timeout
	await level.say_lines([
		["martin", "..."],
		["martin", "Do I know you?"],
		["hot_girl", "I don't think so... I'm just here doing some shopping!"],
		["sanjeev", "Ok I'm just gonna put two and two together-"],
		["sanjeev", "This is obviously a character from your comic."],
		["martin", "OH MY GOD YOU'RE RIGHT!"],
		["martin", "YEAH I REMEMBER DRAWING HER."],
		["martin", "Yeah cause I gave her giant breasts."],
		["martin", "Yeah I remember now."],
		["joseph", "I wasn't gonna say anything, because I didn't wanna be weird-"],
		["joseph", "But I saw her and I was like DAMN!"],
		["joseph", "Like I see what you were going for, and you totally nailed it."],
		["martin", "Yeah, thanks."],
		["martin", "It was hard cus like, I wanted her to have big boobs."],
		["martin", "But I also didn't want to make her FAT."],
		["martin", "So it was hard to find that right balance."],
		["joseph", "Well, you found it."],
		["joseph", "I'm incredibly horny."],
		["sanjeev", "Ok..."],
		["sanjeev", "I'm just gonna move right past that comment..."],
		["sanjeev", "Martin, if this is your comic. Then she has to be here for a reason, right?"],
		["sanjeev", "So what do we do here to move the story forward?"],
		["martin", "Uhhh fuck. I don't really remember."],
		["martin", "I remember the intro of my comic was based on a true story, from when Ethan and I were at Goodwill."],
		["martin", "We saw this hot girl, and..."],
		["martin", "Fuck, what was it?"],
		["martin", "How did I transition that into the Dr. Lightbulb plot?"],
	])
	# Titan, a cutout too (his drawing, no walk), slides in slowly from the right like he's walking,
	# with a little bob, past her, and stops between her and them; everyone backs up out of his way
	var t := Sprite2D.new()
	t.texture = TITAN_IDLE
	t.centered = false
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var top: float = level.GROUND_Y - TITAN_IDLE.get_height()
	t.position = Vector2(level._camera.position.x + 560.0, top)
	level._decals.add_child(t)
	var dist := t.position.x - TITAN_LEFT
	var dur := dist / TITAN_WALK
	var slide := create_tween()
	slide.tween_property(t, "position:x", TITAN_LEFT, dur)
	var bob := create_tween().set_loops(int(ceil(dur / 0.5)))
	bob.tween_property(t, "position:y", top - 6.0, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bob.tween_property(t, "position:y", top, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	create_tween().tween_property(cam, "position:x", GIRL_X - 260.0, dur).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(maxf(0.0, dur - 2.2)).timeout
	for i in people.size():
		var to: float = BACK_MARKS[mini(i, BACK_MARKS.size() - 1)] - BACK_MORE
		_backwards(people[i], to, walk_speed * 0.8)
	await slide.finished
	bob.kill()
	t.position.y = top
	await get_tree().create_timer(0.3).timeout
	martin.face_towards(GIRL_X)
	await get_tree().create_timer(0.4).timeout
	await level.say_lines([
		["titan", "HEY MAN."],
		["titan", "YOU TALKING TO MY GIRL?"],
		["martin", "OH, THAT'S RIGHT!"],
		["martin", "HER BOYFRIEND WAS THIS GINGER KID WITH CURLY HAIR!"],
		["martin", "And he reminded us of the Titan guy from Megamind."],
		["martin", "So I drew him in as Titan."],
		["martin", "And then, uhhh. And then..."],
		["sanjeev", "..."],
		["sanjeev", "You fought him?"],
		["martin", "YEAH, THAT'S RIGHT!"],
		["martin", "..."],
		["martin", "Oh..."],
	])
	await get_tree().create_timer(0.4).timeout
	level.cam_focus = null
	cam.queue_free()
	_hold(false)
	await level.start_battle_spec({"id": "titan", "battle": "titan"})
	t.queue_free()


## Someone walks backwards to x: the walk plays, but they keep facing the way they faced.
func _backwards(m: PartyMember, x: float, speed: float) -> void:
	var d := absf(x - m.position.x)
	if d < 4.0:
		return
	var was_scripted := m.scripted
	m.scripted = true
	var dir := m.facing
	m.sprite.play(&"walk")
	m.face(dir)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(m, "position:x", x, d / speed)
	await tw.finished
	m.sprite.play(&"idle")
	m.scripted = was_scripted


## A picture put up in the room (with the decals) at a world position and scale, for a moment of a scene.
func _prop(tex: Texture2D, at: Vector2, sc: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.scale = Vector2.ONE * sc
	sp.position = at
	level._decals.add_child(sp)
	return sp


## A party member turned side on, looking towards x (their side-on stance, held), like in a fight.
func _side(m: PartyMember, x: float) -> void:
	var pick: Array = PartyMember.SIDE_IDLE.get(m.id, [])
	m.scripted = true
	if not pick.is_empty() and m.sprite.sprite_frames.has_animation(StringName(pick[0])):
		m.sprite.play(StringName(pick[0]))
		m.sprite.pause()
		m.sprite.frame = int(pick[1])
	m.face_towards(x)


## Light round Dr. Lightbulb's bulb (added on top), with the room's decals. The same picture and place
## as the "bulb_glow" decal in the level file, which shows it once he's been met.
func _bulb_glow() -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = GLOW
	g.centered = false
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.scale = Vector2.ONE * level.SCALE
	g.position = GLOW_AT * level.SCALE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	g.modulate.a = 0.0
	level._decals.add_child(g)
	return g
