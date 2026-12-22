extends Node
## Chapter 1, after the courtyard: the gym's caved-in way to the SAC, the tunnel someone dug
## through the rubble, and Dr. Parshall's office on the other side.
##   gym_enter     first time in the gym: Joseph (old face for one line), then Sanjeev spots the rubble
##   rubble        dig, the crack, the argument, "SHOULD WE GO INTO THE TUNNEL?", WHO SHOULD GO IN?,
##                 and that one crawls in; afterwards just "GO IN THE TUNNEL?"
##   rumble        a third of the way down the tunnel the roof shifts: the screen shakes, grit falls
##   office_enter  first time in the office
##   whiteboard    the cat cafe menu close-up
##   office_door   locked until you have Coach O'Connor's key
##   papers_a/b    the diary pages on either side of the door
## "player" in a line is whoever you play; in the tunnel and the office that's whoever went in.
## Whoever went in is remembered as the flag "gym/tunnel_<id>".

const LINES := {
	"gym_enter": [
		["joseph", "Bro, what happened to the school?", "joseph_old"],
		["sanjeev", "The entrance to the SAC should be right here, but there seems to be some rubble in the way…"],
	],
	"found": [["player", "Wait- it’s small but I think there’s enough room for one of us to squeeze through."]],
	"argue": [
		["sanjeev", "I don’t know if we should take it. The roof could collapse on us if we move things around too much."],
		["ben", "This gap is here for a reason, and whoever made it went through a lot to make sure it was hidden."],
		["sanjeev", "How do we know the person who dug this isn’t in there right now, crushed under the weight of their own tunnel?"],
		["sanjeev", "Or worse, waiting for us at the end."],
		["sanjeev", "That pile of rotting bodies didn’t just appear outside."],
		["ben", "We need answers, Sanjeev."],
		["sanjeev", "We have no guarantee it’s safe."],
		["joseph", "Dr. Parshall’s office is through here."],
		["joseph", "If there’s someone waiting for us in this school with bad intentions, there might be stuff we could use in there."],
	],
	"ask": [["player", "Should we go into the tunnel?"]],
	"yes_ben": [["ben", "We need answers. But the tunnel is a tight fit…"]],
	"yes_sanjeev": [["sanjeev", "You guys are right, we need answers. But the tunnel is a tight fit…"]],
	"yes_joseph": [["joseph", "We need to be ready for anything. But the tunnel is a tight fit…"]],
	"yes_after": [
		["player", "Sending in more than one person would probably make the tunnel cave in."],
		["sanjeev", "I don’t like this plan, but Joseph’s fat ass won’t fit. And I can’t let my little bro put himself in danger…"],
		["sanjeev", "…"],
		["sanjeev", "I guess I’ll have to be the one to go in."],
		["ben", "No, Sanjeev. I’m the one who suggested it, I should be the one to go."],
		["sanjeev", "Benjamin, I’ll be fine. If we need to take this risk, let me be the one to take it."],
		["joseph", "…"],
		["joseph", "Wait, you guys think I’m a fat ass?"],
	],
	# who goes in: [leader's line by leader id], then everyone's lines, then after the crawl
	"go_joseph_lead": {
		"joseph": [["joseph", "I know the layout of Dr. Parshall’s office, I’ll go in there and come back out with any supplies I find."]],
		"sanjeev": [["sanjeev", "Joseph, you know the layout of Dr. Parshall’s office, go in there and come back out with any supplies you find."]],
		"ben": [["ben", "Joseph, you know the layout of Dr. Parshall’s office, go in there and come back out with any supplies you find."]],
	},
	"go_joseph": [["ben", "We can keep guard out here."]],
	"go_joseph_ok": [["joseph", "Alright. I’ll try to be quick."]],
	"gone_joseph": [
		["sanjeev", "…"],
		["sanjeev", "Yeah, his fat ass is NOT coming back."],
	],
	"go_ben_lead": {
		"joseph": [["joseph", "Benjamin is the one who wanted to go in, Sanjeev. I think we should let him."]],
		"ben": [["ben", "I’m the one who said we should go in, I can’t expect you to take that risk on."]],
		"sanjeev": [],
	},
	"go_ben": [
		["sanjeev", "Fine. I’ll keep guard out here and make sure it’s safe."],
		["joseph", "Sanjeev and I got your back, man."],
		["sanjeev", "Joseph, shut your fat ass up."],
		["ben", "Hahaha, I’ll be in and out before you know it."],
		["sanjeev", "Alright, alright. Go."],
	],
	"go_sanjeev_lead": {
		"sanjeev": [["sanjeev", "Benjamin, I’ll be fine. If we need to take this risk, let me be the one to take it."]],
		"joseph": [["joseph", "Sanjeev has a point. If we have to go, let’s at least honor his request."]],
		"ben": [],
	},
	"go_sanjeev": [
		["ben", "Fine. I’ll keep guard with Joseph, go."],
		["sanjeev", "Alright, I’ll try to be quick."],
	],
	"gone_fat": [
		["joseph", "…"],
		["joseph", "Seriously, you guys don’t actually think I’m a fat ass, right?"],
	],
	"office_enter_joseph": [["joseph", "Bro… what happened to the school?", "joseph_old"]],
	"office_enter": [["player", "This seems to be the only place this tunnel leads. I guess the stairs to the SAC (under which Katherine Feng gave Adam head) aren’t an option."]],
	"door_locked": [["player", "I need a key to open this? I don’t remember Dr. Parshall having a lock on this door?"]],
	"whiteboard": [["player", "This is the menu from Martin’s cat café. How is this still up? It’s been years since we were in high school."]],
	"papers_a": [
		["player", "There are loose pages all over from some sort of diary?"],
		["player", "Most of these don’t seem to be about anything useful…"],
		["player", "Wait, what’s this?"],
	],
	"more": [["player", "There has to be more… it looks like some of the papers fell on [b]the other side of this door[/b]."]],
	"papers_b": [["player", "The rest of the journal entry is in here!"]],
	"papers_b_after": [
		["player", "This was Vishnu’s journal! But when did he come back to this school? We all graduated years ago…"],
		["player", "He talks about some warden keeping everyone here, but this school is empty. It definitely has been for a while."],
		["player", "Did their escape plan work?"],
		["player", "If they did, we have to figure out where they went."],
		["player", "They could be the key to figuring out what’s going on here."],
		["player", "I’m sure if we keep searching we can figure out where to find them."],
	],
}

## The diary: PAGES_A on the desk, PAGES_B (the rest, signed by Vishnu) in the back room.
const PAGES_A := [
	"Everyone in the camp is starving. The warden’s rations are just large enough to live, but small enough to constantly feel the effects of starvation. The forced labor he puts the men through is torture but compared to what he’s doing to the women, we’re getting off easy. He cuts them over and over, waiting for the cuts to begin healing only to open them up again. Layers and layers of scabs begging to close and begin scarring encompass the parts of their bodies that wouldn’t be lethal. That sick bastard wants them to feel every bit of the pain he causes them.",
	"Greyson is talking to a couple of us in his labor unit about making an escape. The warden made him a house slave when this all began. If the warden knew he was plotting like this behind his back, his punishment would probably leave him envying the women. We don’t even know what he does to the people who he thinks “wronged” him. After that initial round up, that group just… disappeared. And the few who were caught going against him disappeared in the same way. I’m scared. Most of us are. We don’t even know what our punishment will be if we get caught, but that almost makes it worse… am I even still alive?",
]
const PAGES_B := [
	"All the men met today, and we decided we’re going to attempt an escape tonight. We’re getting together all the supplies we can beforehand, but it’s not much. Between all of us all we were able to gather was a few arrows, some silver pieces, and a small vial of healing potion. We’re not looking to take the warden down, we’ve all seen what he’s capable of. Our plan is to make our way out under the cover of night carrying the women. I’m not sure what’s become of the outside world since the day the warden arrived, but hopefully we can find a safe place to lay low while everyone recovers. If you’re reading this it means that we’ve succeeded in our escape, and regardless of why you’ve come to this godforsaken prison, I implore you to leave while you still can.\n\n- Vishnu",
]

const WHITEBOARD := preload("res://assets/gssm/closeup_whiteboard.png")
const RUMBLE := preload("res://assets/sfx/rumble.wav")
const JOURNAL := preload("res://scripts/ui/journal.gd")

@export var walk_speed := 200.0
var level: Node


func run(scene: String, thing: Dictionary) -> void:
	match scene:
		"gym_enter":
			await level.say_lines(LINES["gym_enter"])
		"rubble":
			await _rubble(thing)
		"gym_return":
			await _gym_return()
		"rumble":
			await _rumble()
		"office_enter":
			if level.player.id == "joseph":
				await level.say_lines(LINES["office_enter_joseph"])
			await level.say_lines(LINES["office_enter"])
		"whiteboard":
			await _closeup(WHITEBOARD, LINES["whiteboard"])
		"office_door":
			await _office_door()
		"papers_a":
			if not RPG.has_flag("office/papers_a"):
				await level.say_lines(LINES["papers_a"])
				RPG.set_flag("office/papers_a")
			await JOURNAL.read(level, PAGES_A)
			if not RPG.has_flag("office/door_open"):
				await level.say_lines(LINES["more"])
		"papers_b":
			var first := not RPG.has_flag("office/papers_b")
			if first:
				await level.say_lines(LINES["papers_b"])
				RPG.set_flag("office/papers_b")
			await JOURNAL.read(level, PAGES_B)
			if first:
				await level.say_lines(LINES["papers_b_after"])


# ------------------------------------------------------------------ the rubble and the tunnel

static func tunnel_who() -> String:
	for id in ["joseph", "sanjeev", "ben"]:
		if RPG.has_flag("gym/tunnel_" + id):
			return id
	return ""


func _rubble(t: Dictionary) -> void:
	var rx := float(t["x"])
	var who := tunnel_who()
	if who != "":
		# They've been in before: no talk, just whether to go back in.
		if await level.dice.ask("GO IN THE TUNNEL?", ""):
			await _crawl_in(who, rx)
		return
	var lead: PartyMember = level.player
	var others: Array = level.followers
	if not RPG.has_flag("gym/rubble_dug"):
		_hold(true)
		# The leader goes up to it and digs; the other two step back to either side to watch.
		_walk_to(others[0], rx - 330.0)
		_walk_to(others[1], rx + 140.0)
		# He digs just left of where the crack opens, facing it, so you see it appear.
		await _walk_to(lead, rx - 90.0)
		lead.face(1)
		for o in others:
			o.face_towards(rx)
		_dig(lead)
		await get_tree().create_timer(3.2).timeout
		lead.sprite.play(&"idle")
		RPG.set_flag("gym/rubble_dug")
		level.refresh_decals()
		_dust(Vector2(rx, level.player.position.y - 30.0))
		await get_tree().create_timer(0.6).timeout
		await level.say_lines(LINES["found"])
		for o in others:
			o.face_towards(lead.position.x)
		lead.face_towards(others[0].position.x)
		await level.say_lines(LINES["argue"])
	else:
		_hold(true)
	await level.say_lines(LINES["ask"])
	if not await level.dice.ask("SHOULD WE GO INTO THE TUNNEL?", ""):
		_hold(false)
		return
	await level.say_lines(LINES["yes_" + lead.id])
	await level.say_lines(LINES["yes_after"])
	var ids: Array = [lead.id] + others.map(func(o: PartyMember) -> String: return o.id)
	var names: Array = ids.map(func(id: String) -> String: return Game.PARTY_INFO[id]["name"])
	var pick: int = await level.dice.choose("WHO SHOULD GO IN?", names)
	who = ids[pick]
	RPG.set_flag("gym/tunnel_" + who)
	Game.log_beat("gssm: %s goes into the tunnel" % who)
	await level.say_lines(LINES["go_%s_lead" % who][lead.id])
	match who:
		"joseph":
			await level.say_lines(LINES["go_joseph"])
			if lead.id != "joseph":
				await level.say_lines(LINES["go_joseph_ok"])
		"ben":
			await level.say_lines(LINES["go_ben"])
		"sanjeev":
			await level.say_lines(LINES["go_sanjeev"])
	await _crawl_in(who, rx, LINES["gone_joseph"] if who == "joseph" else LINES["gone_fat"])


## The one going in walks to the crack, crouches and crawls in out of sight (the other two step
## aside first); any lines after play while they're gone; then it's the tunnel.
func _crawl_in(who: String, rx: float, after: Array = []) -> void:
	_hold(true)
	var m := _member(who)
	var rest: Array = ([level.player] + level.followers).filter(func(o: PartyMember) -> bool: return o != m)
	_walk_to(rest[0], rx - 200.0)
	await _walk_to(rest[1], rx - 320.0)
	await _walk_to(m, rx + 4.0)   # lined up under the middle of the hole
	m.face(1)
	for o in rest:
		o.face_towards(rx)
	var frames := m.sprite.sprite_frames
	if frames.has_animation(&"crouch"):
		m.sprite.play(&"crouch")
		await m.sprite.animation_finished
	m.sprite.play(&"crouch_walk" if frames.has_animation(&"crouch_walk") else &"walk")
	var tw := create_tween().set_parallel(true)
	# Straight UP the screen into the hole (it sits above the floor line), shrinking a little as he
	# goes deeper, darkening and fading out.
	var y0 := m.position.y
	var s0 := m.scale
	tw.tween_property(m, "position:y", y0 - 78.0, 1.3)
	tw.tween_property(m, "scale", s0 * 0.8, 1.3)
	tw.tween_property(m, "modulate", Color(0.1, 0.1, 0.12, 0.0), 1.3).set_ease(Tween.EASE_IN)
	await tw.finished
	m.visible = false
	m.position.y = y0
	m.scale = s0
	await get_tree().create_timer(0.6).timeout
	if not after.is_empty():
		for o in rest:
			o.face_towards(rx)
		await level.say_lines(after)
	await Game.fade_to(1.0, 0.6)
	m.visible = true
	m.modulate = Color.WHITE
	_hold(false)
	await level.go_to("tunnel", "gym_exit", true)


## Back out in the gym after the office, journal read but the robotics room still locked: the one
## who went in tells the other two (p1/p2 = the two who stayed, in party order). Plays once.
func _gym_return() -> void:
	if not RPG.has_flag("office/papers_a") or RPG.has_flag("office/door_open") or RPG.has_flag("gym/return_talk"):
		return
	RPG.set_flag("gym/return_talk")
	var who := tunnel_who()
	var stayed: Array[String] = []
	for id: String in Game.PARTY:
		if id != who:
			stayed.append(id)
	if who == "" or stayed.size() < 2:
		return
	var p1 := stayed[0]
	var p2 := stayed[1]
	var lead: String = level.player.id
	_hold(true)
	var w := _member(who)
	for id in stayed:
		var m := _member(id)
		if m and w:
			m.face_towards(w.position.x)
	if w:
		w.face_towards(_member(p1).position.x)
	var found := RPG.has_flag("parshall_office/stash")
	var lines: Array = [
		[p1, "So, what did you find?"],
		[who, "The tunnel led to Dr. Parshall’s office, " + ("I found some supplies and there were some pages from a journal scattered everywhere." if found else "there were some pages from a journal scattered everywhere.")],
		[who, "There’s references to a guy they call [b]“the Warden.”[/b] I think he imprisoned everyone in the school and began torturing them."],
		[who, "It was talking about how he kept cut wounds open on all the women, this guy is seriously fucked up."],
		[p2, "Why would someone do that?"],
		[p1, "There’s lots of sick freaks out there, it could just be some psychopath."],
		[who, "I’m not sure about that. The author said that the day he arrived, he rounded up the people he felt “wronged him.”"],
		[who, "This might be personal."],
		[p1, "…"],
		[p1, "If he has something against this school, could he have something against us?"],
		[p1, "Is he the one who brought us here?"],
		[who, "I don’t know. It looked like there were more pages past the door to the robotics room, but it was locked."],
	]
	# Already carrying the Office Key: skip "keep an eye out for that key" (it wouldn't make sense).
	if int(RPG.items.get("Office Key", 0)) <= 0:
		lines.append([lead, "Let’s keep an eye out for that key. This is the closest thing we have to a lead."])
	lines.append(["sanjeev", "There must be more to this. If this really is just a prison, why is it so quiet?"])
	await level.say_lines(lines)
	_hold(false)


# ------------------------------------------------------------------ tunnel and office

func _rumble() -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = RUMBLE
	sfx.volume_db = -2.0
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)
	var p: PartyMember = level.player
	p.sprite.play(&"crouch_idle" if p.force_crouch else &"idle")   # in the tunnel he stays down
	# grit pouring down from the roof all along the screen
	for k in 4:
		_dust(Vector2(p.position.x - 360.0 + k * 240.0, 150.0), true)
	await level.shake(2.2, 9.0)
	await get_tree().create_timer(0.3).timeout


func _office_door() -> void:
	if RPG.items.get("Office Key", 0) > 0:
		RPG.use_item("Office Key")
		RPG.set_flag("office/door_open")
		level.toast("USED THE OFFICE KEY")
		Game.log_beat("gssm: opened Dr. Parshall's back room")
		level.refresh_decals()
		level._refresh_bag()
		return
	await level.say_lines(LINES["door_locked"])


## A picture cuts in over everything (like the Dr. Sris close-up), the lines play over it, cut back.
func _closeup(tex: Texture2D, lines: Array) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	var size: Vector2 = get_viewport().get_visible_rect().size
	pic.size = size
	pic.pivot_offset = size * 0.5
	layer.add_child(pic)
	add_child(layer)
	create_tween().tween_property(pic, "scale", Vector2(1.08, 1.08), 10.0)
	await get_tree().create_timer(2.2).timeout
	await level.say_lines(lines)
	layer.queue_free()


# ------------------------------------------------------------------ helpers

func _hold(on: bool) -> void:
	for f in level.followers:
		f.hold = on
	for m in [level.player] + level.followers:
		m.scripted = on
		if not on:
			m.sprite.play(&"crouch_idle" if m.force_crouch else &"idle")


func _member(id: String) -> PartyMember:
	if level.player.id == id:
		return level.player
	for f in level.followers:
		if f.id == id:
			return f
	return null


func _walk_to(m: PartyMember, x: float) -> void:
	x = clampf(x, m.min_x + 10.0, m.max_x - 10.0) if m == level.player else x
	var d := absf(x - m.position.x)
	if d < 4.0:
		return
	m.face(1 if x > m.position.x else -1)
	m.sprite.play(&"walk")
	var tw := create_tween()
	tw.tween_property(m, "position:x", x, d / walk_speed)
	await tw.finished
	m.sprite.play(&"idle")


func _dig(m: PartyMember) -> void:
	if m.sprite.sprite_frames.has_animation(&"rifle"):
		m.sprite.play(&"rifle")
	elif m.sprite.sprite_frames.has_animation(&"crouch_walk"):
		m.sprite.play(&"crouch_walk")   # stand-in until their digging strip is drawn


## A puff of grey grit (falling from above when `falling`).
func _dust(at: Vector2, falling := false) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = 70 if falling else 40
	p.lifetime = 1.4 if falling else 0.9
	p.one_shot = true
	p.explosiveness = 0.1 if falling else 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(120, 4) if falling else Vector2(40, 10)
	p.direction = Vector2(0, 1) if falling else Vector2(0, -1)
	p.spread = 10.0 if falling else 70.0
	p.gravity = Vector2(0, 500) if falling else Vector2(0, 120)
	p.initial_velocity_min = 10.0 if falling else 40.0
	p.initial_velocity_max = 60.0 if falling else 110.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.6, 0.56, 0.9))
	g.set_color(1, Color(0.5, 0.48, 0.45, 0.0))
	p.color_ramp = g
	level.add_child(p)
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)
