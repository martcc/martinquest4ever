extends Node2D
## Chapter 1: the ruined GSSM. One scene for the whole loop; each area (courtyard, gym, halls,
## rooms) is built from data/gssm_level.json when you walk through a door.
##
## E does everything: go through a door, look at something, loot it, or talk to whoever is next to
## you. Hidden things catch your eye when you walk by. No dice unless a thing is marked "roll": true
## in the level file; then it's a plain d20 with no bonuses. The gym fight is a turn-based battle (scripts/battle/battle.gd).

const SCALE := 4.0
const DARK_MASK := preload("res://shaders/dark_mask.gdshader")
## How far firelight reaches through a pitch-black room's darkness (world px).
const TORCH_REACH := 460.0
const DICE_UI := preload("res://scripts/ui/dice_roll.gd")
## Top of the black hint bar along the bottom of the screen.
const HINT_BAR_Y := 556.0
const GROUND_Y := 536.0
## Pressing E next to a friend talks to them. Off for now: they have nothing to say yet.
const FRIENDS_TALK := false
const WAKE_SCENE := preload("res://scripts/gssm/wake_scene.gd")
const FLIES := preload("res://scripts/gssm/flies.gd")
const PILE_SCENE := preload("res://scripts/gssm/pile_scene.gd")
const MONKEY_AMBUSH := preload("res://scripts/gssm/monkey_ambush.gd")
const SAC_STORY := preload("res://scripts/gssm/sac_story.gd")
## The Goodwill (after Chapter 1): its own story file, built on sac_story.gd's helpers.
const GOODWILL_STORY := preload("res://scripts/goodwill/goodwill_story.gd")
## Where the other two wake up in the courtyard, scattered away from you (x, from where you lie).
const WAKE_SPOTS := [-390.0, 260.0]
## How close you have to be to use something.
const USE_DISTANCE := 80.0
const TALK_DISTANCE := 150.0
## Hidden things catch your eye from this far away.
const NOTICE_DISTANCE := 260.0
const USABLE := ["door", "blocked", "inspect", "loot", "body", "stairs", "hidden"]

const TALK_BOX := preload("res://scripts/ui/talk_box.gd")
const BATTLE := preload("res://scripts/battle/battle.gd")
const BATTLE_INTRO := preload("res://scripts/ui/battle_intro.gd")
## People met outside the party who talk with a portrait (assets/party/portraits/<id>.png, or "face").
## Each one needs <id>_backdrop.png and <id>_frame.png in their colour too: add them to
## tools/build_npc_portrait_frames.py whenever someone new gets a line.
const NPC_INFO := {
	"mabel": {"name": "MABEL", "color": Color(0.86, 0.42, 0.62), "pitch": 1.15},
	"coach": {"name": "COACH O'CONNOR", "color": Color(0.78, 0.24, 0.2), "pitch": 0.6},
	"kevius": {"name": "KEVIUS", "color": Color(0.92, 0.56, 0.18), "pitch": 0.75},
	"godwin": {"name": "DR. GODWIN", "color": Color(0.72, 0.5, 0.3), "pitch": 0.7},
	"bunn": {"name": "MRS. BUNN", "color": Color(0.36, 0.74, 0.8), "pitch": 1.1},
	"dera": {"name": "DERA", "color": Color(0.45, 0.66, 0.2), "pitch": 0.7},  # pickle green
	"computer": {"name": "COMPUTER", "color": Color(0.45, 1.0, 0.55), "pitch": 1.5, "face": "ai_computer"},
	# Sanjeev's three guardian spirits (portraits assets/party/portraits/spirit_*.png)
	"spirit_katherine": {"name": "SPIRIT OF THE BONEYARD", "color": Color(0.35, 1.0, 0.45), "pitch": 1.3},
	"spirit_magna_carta": {"name": "SPIRIT OF THE MAGNA CARTA", "color": Color(1.0, 0.9, 0.6), "pitch": 1.15},
	"spirit_imaan": {"name": "SPIRIT OF THE BEAMER", "color": Color(1.0, 0.35, 0.3), "pitch": 1.4},
	# the mana, showing itself as Coach (tools/build_ghost_coc.py): his full name the first time
	"ghost_coach": {"name": "GHOST COACH O'CONNOR", "color": Color(0.55, 0.85, 1.0), "pitch": 0.6},
	"ghost_coc": {"name": "GHOST COC", "color": Color(0.55, 0.85, 1.0), "pitch": 0.6},
	# the robot people and the Kirtis of the 3rd floor lab (portraits from tools/build_floor3_portraits.py)
	"firbot": {"name": "FIRBOT", "color": Color(0.85, 0.2, 0.18), "pitch": 0.5},
	"irtijbot": {"name": "IRTIJBOT", "color": Color(0.85, 0.2, 0.18), "pitch": 0.55},
	"kimreybot": {"name": "KIMREYBOT", "color": Color(0.85, 0.2, 0.18), "pitch": 0.6},
	"mecha_kirti": {"name": "MECHA KIRTI", "color": Color(0.85, 0.2, 0.18), "pitch": 0.45},
	"kirtinator": {"name": "KIRTINATOR", "color": Color(0.95, 0.55, 0.15), "pitch": 0.5},
	# Martín, out of the crater at the end of Chapter 1 (portrait assets/party/portraits/martin.png)
	"martin": {"name": "MARTIN", "color": Color(0.9, 0.3, 0.34), "pitch": 0.85},
	# the Warden, before anyone says his name (the gym): portrait from tools/build_warden_portrait.py
	"???": {"name": "???", "color": Color(0.62, 0.1, 0.13), "pitch": 0.5, "face": "warden"},
	# the villain of Martin's old comic, The Masked Minion, on his pile of clothes in the Goodwill
	"lightbulb": {"name": "DR. LIGHTBULB", "color": Color(1.0, 0.82, 0.22), "pitch": 0.7},
	# Evie, in Dr. Lightbulb's bird cage (talk portrait: tools/build_goodwill.py, from her front idle)
	"evie": {"name": "EVIE", "color": Color(0.93, 0.86, 0.72), "pitch": 1.2},
	# the hot girl browsing the Goodwill racks, Titan's girlfriend (Martín's drawing: tools/build_hot_girl.py)
	"hot_girl": {"name": "HOT GIRL", "color": Color(0.95, 0.45, 0.7), "pitch": 1.25},
	# Titan, the first Masked Minion villain (talk portrait from his drawing: tools/build_titan_portrait.py)
	"titan": {"name": "TITAN", "color": Color(0.85, 0.2, 0.2), "pitch": 0.55},
	# the tunnel under the Goodwill (Martín's script, 2026-12-29). They only talk once they're real,
	# so they use the photoreal portraits (tools/build_real_portraits.py; Martín 2026-12-30: "you need a
	# real portrait whenever they aren't drawings"). The drawn ones stay as mirror_mary.png / jorja.png
	# (tools/build_tunnel_portraits.py). Mickey Liu is always real: mickey_lu.png is his photoreal one.
	# A line spoken while someone is real but normally drawn names the real face: ["hot_girl", "...", "hot_girl_real"]
	# (also titan_real.png for whenever Titan talks while he's real).
	"mirror_mary": {"name": "MIRROR MARY", "color": Color(0.72, 0.78, 0.9), "pitch": 1.2, "face": "mirror_mary_real"},
	"jorja": {"name": "JORJA", "color": Color(0.6, 0.32, 0.8), "pitch": 1.3, "face": "jorja_real"},
	"mickey_lu": {"name": "MICKEY LIU", "color": Color(0.3, 0.72, 0.42), "pitch": 0.8},
}
## Speaker names written out in older lines that mean one of NPC_INFO's people.
const NPC_ALIASES := {"COACH O'CONNOR": "coach", "COACH": "coach", "MABEL": "mabel", "KEVIUS": "kevius",
	"DR. GODWIN": "godwin", "MRS. BUNN": "bunn"}
## Plays on a loop through every fight. BATTLE_MUSIC_DB is how loud: lower is quieter (keep it under the hits and whistles).
const BATTLE_MUSIC := preload("res://assets/audio/infinite_darkness.ogg")
const BATTLE_MUSIC_DB := -20.0
const GAME_MENU := preload("res://scripts/ui/game_menu.gd")
const SHOP_MENU := preload("res://scripts/ui/shop_menu.gd")
const SPIRIT_COMPANION := preload("res://scripts/actors/spirit_companion.gd")
## Sanjeev's guardian spirit, floating along behind him once he's picked one (null before).
var spirit: Node2D
const VOICE_PITCH := {"joseph": 0.75, "sanjeev": 0.85, "ben": 0.65}

var area_id := ""
var area: Dictionary = {}
var player: PartyMember
var followers: Array[Follower] = []
## Kirtinator's RC car, following Joseph (scripts/gssm/rc_car.gd), once he's in RIDE MODE.
var rc_car: Node2D = null
## Called once when the next area is set up, before the fade in (sac_story.gd _elevator_ride).
var pre_fade_in := Callable()
const RC_CAR := preload("res://scripts/gssm/rc_car.gd")
var busy := true

var _bg: Sprite2D
var _fg: Sprite2D
var _marks: Node2D
var _decals: Node2D
var _front_decals: Node2D
## The black of a pitch-black room, over the wading rings too (so nobody's ring shows in the dark).
var _dark_layer: Node2D
## An area with "wade": {"y": bg px} (the pickle room, shin deep in juice): its front decal hides
## everyone's feet; these are the ripple rings round each of them at the surface, a still one and one
## that keeps spreading out.
var _wade_layer: Node2D
## The back halves of those rings, behind the party: the near half goes in front of their legs, the far
## half behind them, so a ring sits round the leg instead of being painted across it.
var _wade_back: Node2D
var _wade_rings: Array = []
## Drawn over everything in the room, darkness included: fire, the mana bar, HP bars (story scenes).
var fx_layer: Node2D
## The darkness of a pitch-black room (decals with "dark_mask"): torches and fire light holes in it.
var _dark_mat: ShaderMaterial
## Story fire that lights the dark for a while: {"node": Node2D, "r": reach in px}.
var extra_lights: Array = []
## 0..1: an explosion lighting the whole dark room for a moment.
var dark_flash := 0.0
var _floor_flame: Node2D
## Rooms whose art is baked dark (the Vishnu hallway): their normally lit art, shown only inside the
## torchlight ("lit_bg" in the area, "lit" on a decal).
var _lit_bg: Sprite2D
var _lit_mat: ShaderMaterial
var _party: Node2D
var _camera: Camera2D
var _ui: CanvasLayer
var _prompt: Label
var _prompt_name: Label
## Martin: no room names on screen (the corner banner on entering, the name boxes over doors). Kept
## behind a switch in case a room ever wants one back.
const SHOW_ROOM_NAMES := false
var _area_card: Label
var _area_box: ColorRect
var _area_tween: Tween
var _bag: Label
var _toast: Label
var _map: Control
var _talk_box: CanvasLayer
var _near: Dictionary = {}
var _near_friend: Follower = null
var _searched: Dictionary = {}
var dice: CanvasLayer
var _glints: Dictionary = {}
var _block_said := false
## Exits at the very edge of an area ("edge": "left"/"right" in the level file): a pulsing glow
## on that side of the screen, and the place's name on a black box that fades in as you get close.
var _edges: Array[Dictionary] = []
## The area's background loop ("ambience" in the level file), faded in and out between areas.
var _amb: AudioStreamPlayer
var _amb_path := ""
var _amb_db := -12.0
const EDGE_TITLE_DISTANCE := 320.0
const EDGE_GLOW_DISTANCE := 900.0
## Cold and dim, not cheerful: a pale, sickly blue-grey (a thing can set its own "glow": [r, g, b]).
const EDGE_GLOW_COLOR := Color(0.45, 0.6, 0.72)
const EDGE_WALK_OUT := 24.0
var _talk_turn := 0
## "solo" areas (the tunnel, Dr. Parshall's office): only whoever went into the tunnel is there.
var _solo := ""
var inn_props: Array = []   # things a story scene left up until the night is laid out (the cage bars)
var _away := ""   # who is off the party right now (SAC_STORY.away_who)
## The bottom-right key hint (no "S CROUCH" where you're crouched anyway).
var _keys_hint: Label
## While set, the camera follows this instead of the player (story scenes).
var cam_focus: Node2D
## While set to an exit's id, that exit glows at full strength (story scenes pointing the way on).
var glow_show := ""
## People standing around in the area ("npc" things), by id: AnimatedSprite2D using their battle art.
var npcs := {}
## This visit's spot for each trigger that has an "x_range".
var _away_from := {}
var _lv_badge: Control
var _trigger_x := {}
var _story: Node


## Autosave on the way out: closing the game keeps the room and where you stood, so CONTINUE boots
## right back here. (Mid-scene or mid-fight it keeps the last save instead: the room you came into.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player) and not busy:
		RPG.area_x = player.position.x
		RPG.save()


func _ready() -> void:
	Game.set_chapter("gssm")
	_bg = Sprite2D.new()
	_bg.centered = false
	_bg.scale = Vector2.ONE * SCALE
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_bg)
	_lit_bg = Sprite2D.new()
	_lit_bg.centered = false
	_lit_bg.scale = Vector2.ONE * SCALE
	_lit_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lit_mat = ShaderMaterial.new()
	_lit_mat.shader = DARK_MASK
	_lit_mat.set_shader_parameter("reveal", true)
	_lit_bg.material = _lit_mat
	add_child(_lit_bg)
	_decals = Node2D.new()
	add_child(_decals)
	_marks = Node2D.new()
	add_child(_marks)
	_wade_back = Node2D.new()   # far halves of the wading rings, behind everyone
	add_child(_wade_back)
	_party = Node2D.new()
	add_child(_party)
	# fg_<area>.png, if there is one: a layer drawn in front of the party (the main office's front desk)
	_fg = Sprite2D.new()
	_fg.centered = false
	_fg.scale = Vector2.ONE * SCALE
	_fg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_fg)
	_front_decals = Node2D.new()
	add_child(_front_decals)
	_wade_layer = Node2D.new()   # ripple rings round whoever's wading (an area with "wade")
	add_child(_wade_layer)
	_dark_layer = Node2D.new()
	add_child(_dark_layer)
	fx_layer = Node2D.new()
	add_child(fx_layer)
	_dark_mat = ShaderMaterial.new()
	_dark_mat.shader = DARK_MASK
	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_bottom = 600
	add_child(_camera)
	_camera.make_current()
	_build_ui()
	_make_party()
	make_spirit()

	var fresh: bool = RPG.area == "" or not RPG.level["areas"].has(RPG.area)
	var start: Dictionary = RPG.level["start"]
	var where: String = start["area"] if fresh else RPG.area
	var x: float = start["x"] if fresh else RPG.area_x
	_enter_area(where, x)
	var wake: Node = null
	if fresh:
		# No opening shot: everyone is lying scattered around the lawn when the black slowly
		# lifts, and you only see yourself through the darkness (scripts/gssm/wake_scene.gd).
		player.lie_down()
		for i in followers.size():
			followers[i].hold = true
			followers[i].position.x = clampf(player.position.x + WAKE_SPOTS[i % WAKE_SPOTS.size()],
					80.0, float(area["width"]) - 80.0)
			followers[i].face(1 if followers[i].position.x < player.position.x else -1)
			followers[i].lie_down()
		wake = WAKE_SCENE.new()
		wake.level = self
		add_child(wake)
	if where == "goodwill_outside" and not RPG.has_flag("goodwill/arrived"):
		# just walked over from the courtyard (start_goodwill): the picture, the title, the arrival
		await _run_story("goodwill_arrive", {})
		busy = false
		player.controllable = true
		return
	Game.fade_to(0.0, 3.5 if fresh else 0.6)
	Game.log_beat("gssm: %s in %s as %s" % ["woke up" if fresh else "continued", where, player.id])
	if fresh:
		await _wake_up(wake)
	busy = false
	player.controllable = true


# ------------------------------------------------------------------ building

func _make_party(solo := "") -> void:
	# who walks together: Chapter 1's three, or once Martin has joined, Martin (always leading)
	# and whoever is in the active party with him (RPG.active_party, swapped in the TAB menu)
	var ids: Array = RPG.active_party()
	var me: String = Game.player_character if ids.has(Game.player_character) else ids[0]
	if RPG.martin_leads():
		me = RPG.LEADER
	# someone off the party for a while (the leader who ran after the goblin thief in the dirt
	# tunnel): the next one along leads until they're back
	_away = SAC_STORY.away_who()
	if me == _away and not RPG.martin_leads():
		for id: String in ids:
			if id != _away:
				me = id
				break
	if solo != "":
		me = solo
	_solo = solo
	player = PartyMember.new()
	player.id = me
	player.name = me.capitalize()
	var prev: PartyMember = player
	for id: String in ids:
		if id == me or solo != "" or id == _away:
			continue
		var f := Follower.new()
		f.id = id
		f.name = id.capitalize()
		f.leader = prev
		f.gap = 95.0
		followers.append(f)
		_party.add_child(f)
		prev = f
	_party.add_child(player)  # drawn in front
	make_rc_car()


## Kirtinator's little car behind Joseph (after the lab: flag lounge3/kirti_ride). Made again with the party.
func make_rc_car(at_x := NAN) -> void:
	if rc_car != null and is_instance_valid(rc_car):
		rc_car.queue_free()
	rc_car = null
	if not (RPG.kirti_on() and RPG.has_flag("lounge3/kirti_ride")):
		return
	rc_car = RC_CAR.new()
	rc_car.setup(self)
	_party.add_child(rc_car)
	# in front of the party, so he's never hidden behind someone's legs (Martin), but on the party's own
	# layer (z 0, the last child of _party, rc_car.gd keeps him there), so the front desk and the other
	# "front" layers still cover him like they cover everyone (Martin, 2026-12-27)
	if is_nan(at_x):
		rc_car.call_deferred("snap")
	else:
		rc_car.position.x = at_x   # where he transformed: he drives over to Joseph from there


## Builds the party again where the leader stands (after someone leaves it or comes back), facing
## the same way, followers lined up behind.
func rebuild_party(at := Vector2.INF) -> void:
	if at == Vector2.INF:
		at = player.position
	var facing := player.facing
	for m in [player] + followers:
		m.queue_free()
	followers.clear()
	_make_party(_solo)
	player.position = at
	player.face(facing)
	player.min_x = _room_left() + 50.0
	player.max_x = float(area["width"]) - 50.0
	_apply_block()
	for f in followers:
		f.min_x = player.min_x
		f.snap()
		f.position.y = GROUND_Y
	player.controllable = not busy
	refresh_torch()


## Who's here and can fight: the leader first, then the followers.
func present_ids() -> Array:
	var ids: Array = [player.id]
	for f in followers:
		ids.append(f.id)
	return ids


## Sanjeev's spirit (if he's picked one), made fresh behind the party.
func make_spirit() -> void:
	if is_instance_valid(spirit):
		spirit.queue_free()
	spirit = null
	var id: String = SPIRIT_COMPANION.picked()
	if id == "":
		return
	spirit = SPIRIT_COMPANION.new()
	spirit.level = self
	spirit.spirit_id = id
	_party.add_child(spirit)
	_party.move_child(spirit, 0)


func _enter_area(id: String, x: float) -> void:
	area_id = id
	area = RPG.level["areas"][id]
	# Who's here: everyone, or just the one who crawled into the tunnel.
	var solo: String = SAC_STORY.tunnel_who() if area.get("solo", false) else ""
	if solo != _solo or SAC_STORY.away_who() != _away:
		var facing := player.facing
		for m in [player] + followers:
			m.queue_free()
		followers.clear()
		_make_party(solo)
		player.face(facing)
		make_spirit()
		player.controllable = not busy
	var width := float(area["width"])
	_bg.texture = load("res://assets/gssm/bg_%s.png" % id)
	_lit_bg.texture = load(String(area["lit_bg"])) if area.has("lit_bg") else null
	var fg_path := "res://assets/gssm/fg_%s.png" % id
	_fg.texture = load(fg_path) if ResourceLoader.exists(fg_path) else null
	_camera.limit_right = int(width)
	player.min_x = _room_left() + 50.0
	for f in followers:
		f.min_x = player.min_x
	player.max_x = width - 50.0
	if area.has("walk_min"):   # the floor stops short of the left edge (the 2nd floor's hole: no walking into it)
		player.min_x = float(area["walk_min"])
		for f in followers:
			f.min_x = player.min_x
	if area.has("walk_max"):   # the floor stops short of the right edge (the 2nd floor's rubble wall)
		player.max_x = float(area["walk_max"])
	_apply_block()
	# (inside a small room's bounds too: an edge door's x is out in the black bar)
	player.position = Vector2(clampf(x, player.min_x + 10.0, minf(width - 60.0, _room_right() - 50.0)), GROUND_Y)
	# "crouch" areas (the tunnel): the ceiling is too low to stand, so it's crouched the whole way
	player.force_crouch = area.get("crouch", false)
	if _keys_hint:
		_keys_hint.text = "TAB  MENU" if player.force_crouch else "S  CROUCH     TAB  MENU"
		_prompt_fit_text = ""
	if player.force_crouch and player.sprite and player.sprite.sprite_frames.has_animation(&"crouch_idle"):
		player.sprite.play(&"crouch_idle")
	for f in followers:
		f.hold = false
		f.snap()
		f.position.y = GROUND_Y
		f.position.x = clampf(f.position.x, _room_left() + 60.0, _room_right() - 60.0)   # never in a small room's black bars
	if rc_car != null and is_instance_valid(rc_car):
		rc_car.position.y = GROUND_Y + RC_CAR.Y_OFF
		rc_car.snap()
	_camera.position = Vector2(player.position.x, 300.0)
	_camera.reset_smoothing()
	_searched.clear()
	# Triggers with "x_range" land somewhere new every visit; with "chance" they may not happen at all.
	_trigger_x.clear()
	_away_from.clear()
	for t: Dictionary in area["things"]:
		if t["kind"] == "trigger":
			if t.has("x_range"):
				_trigger_x[t["id"]] = randf_range(float(t["x_range"][0]), float(t["x_range"][1]))
			if t.has("chance") and randf() >= float(t["chance"]):
				_searched[t["id"]] = true
	RPG.set_flag("visited/" + id)
	refresh_decals()
	_build_marks()
	build_npcs()
	_map.queue_redraw()
	RPG.set_place(id, player.position.x)
	if is_instance_valid(spirit):
		spirit.call_deferred("snap")
	_show_area_card(area["name"])
	_set_ambience(String(area.get("ambience", "")), float(area.get("ambience_db", -12.0)))
	Game.log_beat("gssm: entered %s" % id)


## A room narrower than the screen ("bounds": [left, right] in the level file, the rest of the screen
## black bars, like the boys' side office): the party walks, and the edge exits glow, inside them.
func _room_left() -> float:
	return float(area.get("bounds", [0.0, area["width"]])[0])


func _room_right() -> float:
	return float(area.get("bounds", [0.0, area["width"]])[1])


## "block": {"x", "unless"} in an area: you can't walk past x until the flag is set (the office's
## locked door).
func _apply_block() -> void:
	player.max_x = _room_right() - 50.0
	for f in followers:
		f.max_x = _room_right() - 50.0   # followers stay in a small room too (not out in its black bars)
	var b: Dictionary = area.get("block", {})
	if not b.is_empty() and not RPG.has_flag(String(b.get("unless", ""))):
		player.max_x = float(b["x"])


## "pitch_black" in an area: true (always), or a flag (black once it's set). The whole room goes black
## and only the torch (and any fire) lights it, like the nurse's office.
func is_pitch_black() -> bool:
	var pb: Variant = area.get("pitch_black", false)
	if pb is String:
		return RPG.has_flag(pb)
	return bool(pb)


## Sanjeev's torch, once he's lit it in the nurse's office (nurse/lit): he carries it everywhere, and in
## rooms marked "dark" its ring of light goes with him. Once he has PASSIVE LIGHT (Dr. Godwin's shop) the
## torch is gone: his own animations, and the same ring of light round him in the dark.
func refresh_torch() -> void:
	var aura := RPG.has_light_aura()
	var lit := RPG.has_flag("nurse/lit") and not aura
	var dark := bool(area.get("dark", false)) or is_pitch_black()
	for m in [player] + followers:
		if is_instance_valid(m) and m.sprite:
			if aura and m.id == "sanjeev":
				m.set_light_aura(dark)
			else:
				m.set_torch(lit, dark)
	# A torch burning on the floor (lit by the fireball, not picked up yet): "floor_torch" in the area.
	if is_instance_valid(_floor_flame):
		_floor_flame.queue_free()
	_floor_flame = null
	var ft: Dictionary = area.get("floor_torch", {})
	if not ft.is_empty() and _present(ft):
		_floor_flame = Node2D.new()
		_floor_flame.position = Vector2(float(ft["x"]), float(ft["y"]))
		var fl := Sprite2D.new()
		fl.texture = load("res://assets/party/torch_flame.png")
		fl.hframes = 6
		fl.offset = Vector2(0, -9)
		fl.scale = Vector2.ONE * 3.0
		fl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_floor_flame.add_child(fl)
		var tw := fl.create_tween().set_loops()
		tw.tween_property(fl, "frame", 5, 0.6).from(0)
		_floor_flame.add_child(fire_light(1.35 * 2.75))
		_decals.add_child(_floor_flame)


## A warm PointLight2D (additive): it lights up what's baked dark in the room art around it.
func fire_light(size: float) -> PointLight2D:
	var l := PointLight2D.new()
	var g := GradientTexture2D.new()
	g.width = 256
	g.height = 256
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.45, Color(1, 1, 1, 0.55))
	g.gradient = grad
	l.texture = g
	l.texture_scale = size
	l.color = Color(1.0, 0.72, 0.42)
	l.energy = 2.4
	l.position = Vector2(0, -24)
	return l


## Feeds the dark rooms' darkness where the fire is this frame.
func _update_dark() -> void:
	var ls: Array = []
	# "light_reach" in an area: firelight (the torch, PASSIVE LIGHT) reaches further there (Dera's room,
	# so they stay lit while Sanjeev backs away)
	var reach := float(area.get("light_reach", TORCH_REACH))
	for m in [player] + followers:
		if is_instance_valid(m) and m._flame and m._flame.visible:
			ls.append(Vector4(m._flame.global_position.x, m._flame.global_position.y - 20.0, reach, 0))
	if is_instance_valid(_floor_flame):
		ls.append(Vector4(_floor_flame.position.x, _floor_flame.position.y - 20.0, reach, 0))
	for e: Dictionary in extra_lights:
		if is_instance_valid(e["node"]):
			ls.append(Vector4(e["node"].global_position.x, e["node"].global_position.y, float(e["r"]), 0))
	while ls.size() < 6:
		ls.append(Vector4.ZERO)
	_dark_mat.set_shader_parameter("lights", ls.slice(0, 6))
	_dark_mat.set_shader_parameter("flash", dark_flash)
	_lit_mat.set_shader_parameter("lights", ls.slice(0, 6))


## Runs an area's "enter_scene" the first time you come in (after the fade in).
func _enter_scene() -> void:
	var sc := String(area.get("enter_scene", ""))
	if sc == "" or RPG.has_flag(area_id + "/enter_scene"):
		return
	RPG.set_flag(area_id + "/enter_scene")
	_begin()
	await _run_story(sc, {})
	_end()


## After Chapter 1's regroup (sac_story.gd, once the screen has gone black): Martin leads from here
## on, and the party is at the Goodwill. A fresh level is loaded there (nothing of the courtyard
## scene left over) and plays its arrival: the picture, the GOODWILL title, Martin's line.
func start_goodwill() -> void:
	RPG.join(RPG.LEADER)
	RPG.set_place("goodwill_outside", GOODWILL_START_X)
	Game.change_scene(Game.chapter_scene(), 0.0, -1.0)


const GOODWILL_START_X := 240.0


func _run_story(scene: String, t: Dictionary) -> void:
	if scene.begins_with("goodwill"):
		var gw := GOODWILL_STORY.new()
		gw.level = self
		add_child(gw)
		await gw.run(scene, t)
		gw.queue_free()
		return
	if _story == null:
		_story = SAC_STORY.new()
		_story.level = self
		add_child(_story)
	await _story.run(scene, t)


## Pictures laid over the background ("decals" in the area), each shown "if" a flag is set and/or
## "unless" one is. tex is a full-size layer (same size as the background) unless it gives "x"/"y".
## "add": true draws it as light, "pulse": true fades it in and out.
## "front": true draws it in front of the party, like fg_<area>.png (timber posts they walk behind).
func _make_wade_rings() -> void:
	for c in _wade_layer.get_children() + _wade_back.get_children():
		c.queue_free()
	_wade_rings.clear()
	if not area.has("wade"):
		return
	# each ring is two half-ellipses: the near half (in front of the legs) and the far half (behind them)
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	for i in 11:
		var a := i * PI / 10.0
		near.append(Vector2(cos(a) * 13.0, sin(a) * 2.4) * SCALE)
		far.append(Vector2(cos(a + PI) * 13.0, sin(a + PI) * 2.4) * SCALE)
	var waders: Array = [player] + followers
	for n in npcs.values():
		if n is AnimatedSprite2D:
			waders.append(n)   # someone standing in the juice (Dera)
	for m: Node2D in waders:
		var lines: Array = []
		for half: Array in [[near, _wade_layer], [far, _wade_back]]:
			var ring := Line2D.new()
			ring.points = half[0]
			ring.width = SCALE
			ring.default_color = Color(0.84, 0.86, 0.6, 0.75)
			(half[1] as Node2D).add_child(ring)
			var wave := Line2D.new()
			wave.points = half[0]
			wave.width = SCALE * 0.75
			wave.default_color = Color(0.84, 0.86, 0.6, 0.5)
			(half[1] as Node2D).add_child(wave)
			lines.append([ring, wave])
		_wade_rings.append([m, lines, randf()])


func _sync_wade_rings() -> void:
	if _wade_rings.is_empty():
		return
	var y := float(area["wade"]["y"]) * SCALE
	for r: Array in _wade_rings:
		var m: Node2D = r[0]
		if not is_instance_valid(m):
			continue
		var t := fmod(Time.get_ticks_msec() / 1600.0 + float(r[2]), 1.0)
		for pair: Array in r[1]:
			var ring: Line2D = pair[0]
			var wave: Line2D = pair[1]
			ring.visible = m.visible
			ring.position = Vector2(m.position.x, y)
			wave.visible = m.visible
			wave.position = ring.position
			wave.scale = Vector2.ONE * (1.0 + 0.7 * t)
			wave.modulate.a = 1.0 - t


func refresh_decals() -> void:
	for c in _decals.get_children() + _front_decals.get_children() + _dark_layer.get_children():
		c.queue_free()
	for d: Dictionary in area.get("decals", []):
		if d.has("if") and not RPG.has_flag(String(d["if"])):
			continue
		if d.has("unless") and (d["unless"] if d["unless"] is Array else [d["unless"]]).any(
				func(f: Variant) -> bool: return RPG.has_flag(String(f))):
			continue
		var sp: Node2D
		if d.has("frames"):
			# "frames": an animated picture (the hot girl's idle), looped at "fps" (default 4)
			var sf := SpriteFrames.new()
			sf.set_animation_speed(&"default", float(d.get("fps", 4)))
			for f: String in d["frames"]:
				sf.add_frame(&"default", load(f))
			var an := AnimatedSprite2D.new()
			an.sprite_frames = sf
			an.centered = false
			an.play()
			sp = an
		else:
			var still := Sprite2D.new()
			still.texture = load(String(d["tex"]))
			still.centered = false
			sp = still
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.scale = Vector2.ONE * float(d.get("scale", SCALE))   # world px per texture px
		sp.position = Vector2(float(d.get("x", 0)), float(d.get("y", 0))) * SCALE
		if d.get("dark_mask", false):
			sp.material = _dark_mat
		if d.has("lit"):
			# its normally lit look, shown inside the torchlight
			var lit := Sprite2D.new()
			lit.texture = load(String(d["lit"]))
			lit.centered = false
			lit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lit.material = _lit_mat
			sp.add_child(lit)
		# "add": drawn as light (added on top); "pulse": fades in and out, like a find calling to you
		# (the glow round the nurse's office torch)
		if d.get("add", false):
			sp.material = CanvasItemMaterial.new()
			(sp.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		if d.get("pulse", false):
			var tw := sp.create_tween().set_loops()
			tw.tween_property(sp, "modulate:a", 0.45, 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_property(sp, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		if d.get("front", false):
			_front_decals.add_child(sp)
		else:
			_decals.add_child(sp)
	if is_pitch_black():
		# "pitch_black": the whole room is black, in front of everything; only firelight shows it
		var black := Sprite2D.new()
		var img := Image.create(maxi(1, int(ceil(float(area["width"]) / SCALE))), 150, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.0, 0.0, 0.016, 1.0))
		black.texture = ImageTexture.create_from_image(img)
		black.centered = false
		black.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		black.scale = Vector2.ONE * SCALE
		black.material = _dark_mat
		_dark_layer.add_child(black)
	refresh_torch()
	_apply_block()


## Shakes the camera for `time` seconds, up to `amp` pixels, easing off.
func shake(time: float, amp: float) -> void:
	var t := 0.0
	while t < time:
		var k := amp * (1.0 - t / time)
		_camera.offset = Vector2(randf_range(-k, k), randf_range(-k, k) * 0.6)
		await get_tree().process_frame
		t += get_process_delta_time()
	_camera.offset = Vector2.ZERO


## Scripted move to another area's door (fades in from black; the caller fades out).
func go_to(target_area: String, door_id: String, faded := false) -> void:
	if not faded:
		await Game.fade_to(1.0, 0.35)
	await _arrive(target_area, door_id)


func _arrive(target_area: String, target_door: String) -> void:
	var from_area := area_id
	var x := 200.0
	for other: Dictionary in RPG.level["areas"][target_area]["things"]:
		if other["id"] == target_door:
			# "arrive_x": where you stand coming in, if not on the door itself, until the flag
			# "arrive_until" is set (the nurse's office: a step in, clear of the torch, until it's lit)
			x = other["x"]
			if other.has("arrive_x") and not RPG.has_flag(String(other.get("arrive_until", ""))):
				x = other["arrive_x"]
			elif _seamless(other):
				# came in off an edge: a few steps into the room, clear of the line that walks you out again
				var b: Array = RPG.level["areas"][target_area].get("bounds", [0.0, RPG.level["areas"][target_area]["width"]])
				x = maxf(x, float(b[0]) + 120.0) if String(other.get("edge", "left")) == "left" else minf(x, float(b[1]) - 120.0)
	var w := float(RPG.level["areas"][target_area]["width"])
	player.face(1 if x < w / 2.0 else -1)
	_enter_area(target_area, x)
	var climb_in: Array = []
	for other: Dictionary in area["things"]:
		if other["id"] == target_door and other.has("climb_in"):
			climb_in = other["climb_in"]
	if pre_fade_in.is_valid():
		# set the arrival up while it's still black (the elevator: the party waits in the car, doors shut)
		var hook := pre_fade_in
		pre_fade_in = Callable()
		hook.call()
	if climb_in.is_empty():
		await Game.fade_to(0.0, 0.35)
	else:
		# coming up out of the hole (or down off the heap): everyone starts at the path's first point
		var start := _climb_point(climb_in[0])
		for m: PartyMember in [player] + followers:
			m.position = start
		Game.fade_to(0.0, 0.35)
		await climb_party(climb_in, -1.0, true)
	await _enter_scene()
	# Back out of the tunnel: whoever went in tells the others (sac_story.gd decides if it plays).
	if from_area == "tunnel" and target_area == "gym":
		_begin()
		await _run_story("gym_return", {})
		_end()


## Someone from battle.gd's ENEMY_ART as a level sprite: same animations, the cast's pixel scale,
## feet on the floor at its position, facing right (flip_h faces left).
func make_actor(actor: String) -> AnimatedSprite2D:
	var art: Dictionary = BATTLE.ENEMY_ART[actor]
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: String in art["anims"]:
		var a: Array = art["anims"][anim]
		if not ResourceLoader.exists(String(a[0])):
			continue   # an animation whose art isn't made yet
		var tex: Texture2D = load(String(a[0]))
		var fw := int(a[1])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(a[3]))
		frames.set_animation_loop(anim, bool(a[4]))
		for i: int in a[2]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, tex.get_height())
			frames.add_frame(anim, at)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = frames
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	var fw0 := float(art["anims"]["idle"][1])
	var fh := float((load(String(art["anims"]["idle"][0])) as Texture2D).get_height())
	spr.offset = Vector2(-fw0 / 2.0, -fh + 2.0)
	var sc := float(art.get("scale", 2.75))
	spr.scale = Vector2(sc, sc)
	spr.position.y = GROUND_Y
	if art.has("tint"):
		var tn: Array = art["tint"]
		spr.self_modulate = Color(tn[0], tn[1], tn[2])
	spr.play(&"idle")
	return spr


## "npc" things: someone standing in the area (only while _present), drawn with their battle art
## (battle.gd ENEMY_ART[actor]) at the cast's pixel scale, feet on the floor. Story code moves them.
func build_npcs() -> void:
	for n in npcs.values():
		(n as Node).queue_free()
	npcs.clear()
	for t: Dictionary in area["things"]:
		if t["kind"] != "npc" or not _present(t):
			continue
		var spr := make_actor(String(t["actor"]))
		if t.has("scale"):   # smaller than their battle size (Sanjeev's spirits: about twice his head)
			spr.scale = Vector2.ONE * float(t["scale"])
		# "y": where their feet are, when they stand further back than the party (Godwin behind his counter)
		spr.position = Vector2(float(t["x"]), float(t.get("y", GROUND_Y)))
		spr.flip_h = int(t.get("face", 1)) < 0   # the art faces right
		spr.play(StringName(t.get("anim", "idle")))
		_party.add_child(spr)
		_party.move_child(spr, 0)   # behind the party
		npcs[t["id"]] = spr
		# "over": a full-size layer (like a decal) drawn over them but still behind the party: the
		# counter in front of Godwin
		if t.has("over"):
			var ov := Sprite2D.new()
			ov.texture = load(String(t["over"]))
			ov.centered = false
			ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ov.scale = Vector2.ONE * SCALE
			# "over_frames": the layer is a strip of that many frames side by side, looped at "over_fps"
			# (Godwin's experiments move: the cradle swings, the e/m beam pulses, the globe and spark flicker)
			if t.has("over_frames"):
				ov.hframes = int(t["over_frames"])
				var otw := ov.create_tween().set_loops()
				for f in ov.hframes:
					otw.tween_callback(ov.set.bind("frame", f))
					otw.tween_interval(1.0 / float(t.get("over_fps", 8.0)))
			_party.add_child(ov)
			_party.move_child(ov, 1)
			npcs[t["id"] + "_over"] = ov
	# "pass_ball": a volleyball looping in an arc between two of them (their "warmup" art has no ball)
	for t: Dictionary in area["things"]:
		if t["kind"] == "pass_ball" and _present(t) and npcs.has(t["a"]) and npcs.has(t["b"]):
			_pass_ball(npcs[t["a"]], npcs[t["b"]], float(t.get("period", 0.96)), float(t.get("start", 0.32)))
	_make_wade_rings()   # the party and anyone standing in the juice


func _pass_ball(a: Node2D, b: Node2D, half: float, _start: float) -> void:
	var ball := Sprite2D.new()   # tools/build_volleyball.py: 8 frames of a spin
	ball.texture = load("res://assets/gssm/volleyball.png")
	ball.hframes = 8
	ball.scale = Vector2(2, 2)
	ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_party.add_child(ball)
	_party.move_child(ball, maxi(a.get_index(), b.get_index()) + 1)   # in front of the two, behind the party
	npcs["_ball_%d" % npcs.size()] = ball   # cleared with them
	var ha := a.position + Vector2(55, -150)    # her forearms
	var hb := b.position + Vector2(-14, -215)   # his hands, overhead
	ball.position = ha
	# One round trip with no waiting: she bumps it at u = 0, he sets it back at u = half. Their
	# "warmup" frames are driven from the same clock (not free-running), so each of them swings
	# exactly once per pass, hitting (frame 2) as the ball arrives.
	var tw := ball.create_tween().set_loops()
	tw.tween_method(func(u: float) -> void:
		if u < half:
			var k := u / half
			ball.position = ha.lerp(hb, k) + Vector2(0, -130.0 * sin(PI * k))
			ball.frame = int(k * 12.0) % 8
		else:
			var k := (u - half) / half
			ball.position = hb.lerp(ha, k) + Vector2(0, -110.0 * sin(PI * k))
			ball.frame = 7 - int(k * 12.0) % 8
		if ball.visible:
			_bump_frame(a as AnimatedSprite2D, u, half)
			_bump_frame(b as AnimatedSprite2D, u - half, half), 0.0, 2.0 * half, 2.0 * half)


## Sets a passer's "warmup" frame from d, the time since their last touch of the ball (one round
## trip is 2 * half): ready, arms coming up, contact, follow-through, ready again.
## Leaves them alone once the story has them doing anything else.
func _bump_frame(spr: AnimatedSprite2D, d: float, half: float) -> void:
	if spr == null or not is_instance_valid(spr) or spr.animation != &"warmup":
		return
	if spr.is_playing():
		spr.pause()
	d = fposmod(d + half, 2.0 * half) - half   # -half..half around the touch
	var f := 0
	if d >= -0.30 and d < -0.12:
		f = 1
	elif d >= -0.12 and d < 0.14:
		f = 2
	elif d >= 0.14 and d < 0.30:
		f = 3
	spr.frame = f


## A glint over hidden things the party has found but not picked up. (No name tags over doors:
## the bottom bar already names whatever E would use.)
func _build_marks() -> void:
	for c in _marks.get_children():
		c.queue_free()
	_glints.clear()
	_edges.clear()
	_door_glows.clear()
	for t: Dictionary in area["things"]:
		# "after": a flag that has to be set first (the gym's way on only glows once the fight is won)
		if t.has("edge") and (not t.has("after") or RPG.has_flag(t["after"])):
			_add_edge_exit(t)
		if t["kind"] == "hidden" and _seen(t) and not _done(t):
			_add_glint(t)
		if t.get("door_glow", false):
			_add_door_glow(t)
		if t.get("flies", false):
			var fl := FLIES.new()
			fl.position = Vector2(float(t["x"]) + 40.0, GROUND_Y - 90)
			fl.quiet_until = String(t.get("flies_quiet_until", ""))
			_marks.add_child(fl)


func _add_edge_exit(t: Dictionary) -> void:
	var left: bool = t["edge"] == "left"
	var width := float(area["width"])
	# A soft radial light spilling out of the exit: brightest at the edge, nothing past ~2/3 of a screen.
	var grad := Gradient.new()
	var c := EDGE_GLOW_COLOR
	if t.get("at_door", false):
		c = Color(0.3, 0.55, 1.0)   # deeper blue, so it reads on a white wall
	if t.has("glow"):
		c = Color(t["glow"][0], t["glow"][1], t["glow"][2])
	grad.set_color(0, Color(c, 0.9))
	grad.set_color(1, Color(c, 0.0))
	grad.add_point(0.45, Color(c, 0.35))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.width = 128
	tex.height = 128
	# "at_door": the light comes out of a door drawn in the room instead of off the screen's edge.
	var at_door: bool = t.get("at_door", false)
	tex.fill_from = Vector2(0.5 if at_door else (0.0 if left else 1.0), 0.62)
	tex.fill_to = Vector2(1.0 if at_door or left else 0.0, 0.62)
	var glow := TextureRect.new()
	glow.texture = tex
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2(420, 560)
	glow.position = Vector2(_room_left() if left else _room_right() - 420.0, GROUND_Y - 420)
	if at_door:
		# Round the door itself. Mixed in rather than added, so it still shows on a white wall.
		glow.size = Vector2(520, 460)
		glow.position = Vector2(float(t["x"]) - 260.0, GROUND_Y - 170.0 - 0.62 * 460.0)
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MIX if at_door else CanvasItemMaterial.BLEND_MODE_ADD
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.add_child(glow)
	# The name, on the same kind of black box as the area title.
	var box := ColorRect.new()
	box.color = Color(0, 0, 0, 0.6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := _small_label(t.get("title", t["label"]), 20)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font := name_label.get_theme_font("font")
	var w := font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 48.0
	box.size = Vector2(w, 44)
	box.position = Vector2(_room_left() + 24.0 if left else _room_right() - 24.0 - w, GROUND_Y - 440)
	if at_door:
		box.position.x = clampf(float(t["x"]) - w / 2.0, 24.0, width - 24.0 - w)
	name_label.size = box.size
	box.add_child(name_label)
	box.modulate.a = 0.0
	# No name over the way into somewhere you've never been ("always_title": true overrides).
	var dest := String(t.get("to", "")).get_slice(":", 0)
	box.visible = SHOW_ROOM_NAMES and (dest == "" or RPG.has_flag("visited/" + dest) or t.get("always_title", false))
	_marks.add_child(box)
	_edges.append({"thing": t, "glow": glow, "box": box, "left": left, "at_door": at_door})


## "door_glow": a door drawn in the room that isn't an exit but should read as a way somewhere (the
## nurse's office). The same blue glow the "at_door" exits sit in, toned down ("door_glow_strength",
## default 0.6), plus a thin glowing outline round the door frame ("rim": [x0, y0, x1, y1] in level px).
var _door_glows: Array[Dictionary] = []


func _add_door_glow(t: Dictionary) -> void:
	var c := Color(0.3, 0.55, 1.0)
	if t.has("glow"):
		c = Color(t["glow"][0], t["glow"][1], t["glow"][2])
	var grad := Gradient.new()
	grad.set_color(0, Color(c, 0.9))
	grad.set_color(1, Color(c, 0.0))
	grad.add_point(0.45, Color(c, 0.35))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.width = 128
	tex.height = 128
	tex.fill_from = Vector2(0.5, 0.62)
	tex.fill_to = Vector2(1.0, 0.62)
	var glow := TextureRect.new()
	glow.texture = tex
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2(520, 460)
	glow.position = Vector2(float(t["x"]) - 260.0, GROUND_Y - 170.0 - 0.62 * 460.0)
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate.a = 0.0
	_marks.add_child(glow)
	# the outline: left, top and right of the frame, a bright core line and a soft halo outside it
	var rim := Control.new()
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.modulate.a = 0.0
	if t.has("rim"):
		var r: Array = t["rim"]
		var x0 := float(r[0]); var y0 := float(r[1]); var x1 := float(r[2]); var y1 := float(r[3])
		for layer in [[10.0, 0.22], [5.0, 0.45], [2.0, 1.0]]:
			var w: float = layer[0]
			var col := Color(c.lightened(0.15), layer[1])
			for box in [Rect2(x0 - w, y0 - w, w, y1 - y0 + w), Rect2(x1, y0 - w, w, y1 - y0 + w),
					Rect2(x0 - w, y0 - w, x1 - x0 + 2.0 * w, w)]:
				var cr := ColorRect.new()
				cr.color = col
				cr.position = box.position
				cr.size = box.size
				cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cr.material = CanvasItemMaterial.new()
				(cr.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				rim.add_child(cr)
	_marks.add_child(rim)
	_door_glows.append({"thing": t, "glow": glow, "rim": rim})

## Every way off the edge of a room is walked through now, no glow and no E (Martin): you reach the
## end, keep walking, and you're in the next room. Only doors drawn in the room ("at_door") use E.
func _seamless(t: Dictionary) -> bool:
	return t.get("seamless", false) or (t.has("edge") and not t.get("at_door", false))


func _update_edges(delta: float) -> bool:
	var px := player.position.x
	var width := float(area["width"])
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 350.0)
	for g: Dictionary in _door_glows:
		if not is_instance_valid(g["glow"]):
			continue
		# like the exits: brighter as you get close, pulsing; just weaker overall
		var gd := absf(px - float(g["thing"]["x"]))
		var gnear := 1.0 - smoothstep(80.0, EDGE_GLOW_DISTANCE, gd)
		var k: float = float(g["thing"].get("door_glow_strength", 0.6)) * (0.35 + 0.65 * pulse)
		g["glow"].modulate.a = gnear * k
		g["rim"].modulate.a = (0.3 + 0.7 * gnear) * k
	for e: Dictionary in _edges:
		var d: float = px - _room_left() if e["left"] else _room_right() - px
		if e["at_door"]:
			d = absf(px - float(e["thing"]["x"]))
		# The closer you are, the brighter it gets; it fades out as you walk away.
		var near := 1.0 - smoothstep(80.0, EDGE_GLOW_DISTANCE, d)
		if e["thing"]["id"] == glow_show:
			near = 1.0   # a story scene is showing this way off, wherever the party stands
		e["glow"].modulate.a = near * (0.35 + 0.65 * pulse)
		var target := 1.0 if d <= EDGE_TITLE_DISTANCE and not busy else 0.0
		e["box"].modulate.a = move_toward(e["box"].modulate.a, target, delta * 2.0)
		# "seamless": no glow, no name, no E: walk to the end of the room and you're through (the tunnel
		# out of the main office). The party can only get 50 px from the edge, so that's the line.
		var seamless := _seamless(e["thing"])
		if seamless and e["thing"]["id"] != glow_show:
			e["glow"].modulate.a = 0.0
			e["box"].modulate.a = 0.0
		# Walking into the edge goes through, same as pressing E.
		# (door exits are used with E, like any door: you arrive standing in them)
		if not e["at_door"] and d <= (52.0 if seamless else EDGE_WALK_OUT) and not busy and player.controllable:
			_use(e["thing"])
			return true
	return false


func _add_glint(t: Dictionary) -> void:
	# "no_glint": tucked away (in a drawer, under a bed), so no star: only things out in the open
	# twinkle (Martin). The E prompt still comes up when you're close.
	if t.get("no_glint", false):
		return
	var g := Label.new()
	g.text = "*"
	g.add_theme_font_size_override("font_size", 28)
	g.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	g.add_theme_color_override("font_outline_color", Color(0.3, 0.2, 0))
	g.add_theme_constant_override("outline_size", 6)
	# "glint_y": where it twinkles, if not on the floor (the caf's loose change sits on the tables)
	g.position = Vector2(t["x"] - 10, float(t.get("glint_y", GROUND_Y - 36)))
	_marks.add_child(g)
	_glints[t["id"]] = g


func _small_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.85, 0.82, 0.72))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_ui() -> void:
	_prompt = _small_label("E", 16)
	_prompt.add_theme_color_override("font_color", Color.WHITE)
	_prompt.size = Vector2(40, 24)
	_prompt.visible = false
	add_child(_prompt)

	dice = DICE_UI.new()
	add_child(dice)
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	# Black bar along the bottom: what E does right now in the middle, the bag on the left, the
	# always-on button hints on the right.
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.78)
	bar.position = Vector2(0, HINT_BAR_Y)
	bar.size = Vector2(1024, 600 - HINT_BAR_Y)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(bar)
	_prompt_name = _small_label("", 14)
	_prompt_name.position = Vector2(212, HINT_BAR_Y + 4)
	_prompt_name.size = Vector2(600, 36)
	_prompt_name.add_theme_color_override("font_color", Color.WHITE)
	_prompt_name.visible = false
	_ui.add_child(_prompt_name)
	var keys := _small_label("S  CROUCH     TAB  MENU", 11)
	_keys_hint = keys
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# wide enough for the whole hint, so the label never grows past the right edge and cuts off MENU
	keys.position = Vector2(566, HINT_BAR_Y + 4)
	keys.size = Vector2(414, 36)
	keys.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	_ui.add_child(keys)
	# A "!" after MENU while someone has level-up points to spend.
	_lv_badge = Control.new()
	_lv_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lv_badge.position = Vector2(998, HINT_BAR_Y + 22)
	_lv_badge.draw.connect(func() -> void: NightUI.alert_badge(_lv_badge, Vector2.ZERO, 10.0))
	_ui.add_child(_lv_badge)
	# Location title: white text on a semi-transparent black box; the two fade in and out together.
	_area_box = ColorRect.new()
	_area_box.color = Color(0, 0, 0, 0.6)
	_area_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area_box.modulate.a = 0.0
	_ui.add_child(_area_box)
	_area_card = _small_label("", 24)
	_area_card.add_theme_color_override("font_color", Color.WHITE)
	_area_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_area_box.add_child(_area_card)
	_bag = _small_label("", 11)
	_bag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_bag.position = Vector2(18, HINT_BAR_Y + 4)
	_bag.size = Vector2(200, 36)
	_bag.add_theme_color_override("font_color", Color(0.95, 0.85, 0.5))
	_bag.visible = false   # Martín: no running item count in the bar (the menu has the bag)
	_ui.add_child(_bag)
	_toast = _small_label("", 14)
	_toast.position = Vector2(112, HINT_BAR_Y + 4)
	_toast.size = Vector2(800, 36)
	_toast.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	_toast.modulate.a = 0.0
	_ui.add_child(_toast)
	_map = Control.new()
	_map.position = Vector2(1024 - 150, 14)
	_map.size = Vector2(136, 104)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	_ui.add_child(_map)
	_map.visible = false   # minimap off for now; the area name takes the top-right corner
	_talk_box = TALK_BOX.new()
	add_child(_talk_box)
	_refresh_bag()


## A little map of the U, with a dot where the party is.
func _draw_map() -> void:
	var s := _map.size
	_map.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.5))
	var line := Color(0.75, 0.7, 0.6, 0.8)
	var u := PackedVector2Array([
		Vector2(0.18, 0.95), Vector2(0.18, 0.15), Vector2(0.82, 0.15), Vector2(0.82, 0.95)])
	for i in u.size() - 1:
		_map.draw_line(u[i] * s, u[i + 1] * s, line, 5.0)
	_map.draw_rect(Rect2(Vector2(0.32, 0.32) * s, Vector2(0.36, 0.63) * s), Color(0.25, 0.3, 0.18, 0.8))
	for id: String in RPG.level["areas"]:
		var a: Dictionary = RPG.level["areas"][id]
		if String(a.get("region", "gssm")) != "gssm":
			continue   # somewhere off campus (the Goodwill)
		var p := Vector2(a["map"][0], a["map"][1]) * s
		var here := id == area_id
		var r := 5.0 if here else 2.5
		var col := Color(1, 0.85, 0.3) if here else Color(0.9, 0.9, 0.9, 0.6)
		if here and fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.0:
			col = Color(1, 0.4, 0.2)
		_map.draw_circle(p, r, col)


func _refresh_bag() -> void:
	var parts: Array[String] = []   # silver is still counted, just not shown for now
	for item: String in RPG.items:
		parts.append("%s x%d" % [item.to_upper(), RPG.items[item]])
	_bag.text = "   ".join(parts)


func _show_area_card(text: String) -> void:
	# Martin: no room names on screen anywhere (no corner banner on entering a room)
	if not SHOW_ROOM_NAMES:
		_area_box.visible = false
		return
	_area_box.visible = true
	_area_card.text = text
	var font := _area_card.get_theme_font("font")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 64.0
	_area_box.size = Vector2(w, 52)
	_area_card.position = Vector2.ZERO
	_area_card.size = _area_box.size
	# Slides in from the right into the top-right corner, sits there long enough to read, slides back out.
	var shown := Vector2(1024 - 18 - w, 18)
	var hidden := Vector2(1024 + 8, 18)
	if _area_tween:
		_area_tween.kill()
	_area_box.position = hidden
	_area_box.modulate.a = 1.0
	_area_tween = create_tween()
	_area_tween.tween_property(_area_box, "position", shown, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_area_tween.tween_interval(2.6)
	_area_tween.tween_property(_area_box, "position", hidden, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


## Short names for the pick-up box only ("3x Arrows"); the bag and fights keep the items' own names.
const LOOT_NAMES := {"Arrow": "Arrows", "Small Health Potion": "Small HP Potion", "Medium Health Potion": "Medium HP Potion"}


## A little box in the middle of the screen listing what was just picked up, one line each.
## It fades in, stays a moment and fades out; the game carries on underneath.
func _show_loot(lines: Array[String]) -> void:
	# Drawn in the game's own window style (the talk box's violet glass and gold), not a plain black box.
	var NUI := preload("res://scripts/ui/night_ui.gd")
	var T: Dictionary = NUI.PAL
	var box := PanelContainer.new()
	var style := StyleBoxEmpty.new()
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.draw.connect(func() -> void: NUI.panel(box, T, Rect2(Vector2.ZERO, box.size)))
	var font: Font = NUI.font(String(T["font"]))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var head := _small_label("YOU GOT", 26)
	head.add_theme_font_override("font", font)
	head.add_theme_color_override("font_color", T["accent"])
	head.add_theme_constant_override("outline_size", 0)
	head.add_theme_color_override("font_shadow_color", T["shadow"])
	col.add_child(head)
	for line in lines:
		var l := _small_label(line, 24)
		l.add_theme_font_override("font", font)
		l.add_theme_color_override("font_color", T["text"])
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_color_override("font_shadow_color", T["shadow"])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(l)
	box.add_child(col)
	box.modulate.a = 0.0
	_ui.add_child(box)
	await get_tree().process_frame
	var view := get_viewport().get_visible_rect().size
	box.position = Vector2((view.x - box.size.x) / 2.0, view.y * 0.3)
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(box.queue_free)


func toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.6)


# ------------------------------------------------------------------ the frame

func _process(delta: float) -> void:
	_update_dark()
	_sync_wade_rings()
	if _lv_badge:
		_lv_badge.visible = _keys_hint.visible and RPG.any_level_up()
		if _lv_badge.visible:
			_lv_badge.queue_redraw()
	var fx := cam_focus.position.x if is_instance_valid(cam_focus) else player.position.x
	_camera.position.x = lerpf(_camera.position.x, fx, 1.0 - exp(-6.0 * delta))
	_map.queue_redraw()
	for id in _glints:
		_glints[id].modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)
	if _update_edges(delta):
		return
	_near = {}
	_near_friend = null
	if busy or not player.controllable:
		_prompt.visible = false
		_prompt_name.visible = false
		return
	var px := player.position.x
	# "block" with "lines": every time the leader walks up to where you can't go on, they say why
	# and step back from it (so walking into it again says it again)
	var blk: Dictionary = area.get("block", {})
	if blk.has("lines") and not RPG.has_flag(String(blk.get("unless", ""))):
		if px >= float(blk["x"]) - 4.0 and not _block_said:
			_block_said = true
			_say_block(blk)
			return
	var best := USE_DISTANCE
	for t: Dictionary in area["things"]:
		if not _present(t):
			continue
		if t["kind"] == "trigger":
			# walking past it plays its story beat, once per visit
			var tx := float(_trigger_x.get(t["id"], t.get("x", 0.0)))
			# "dir": "left" fires walking left past it (px <= x); the default is walking right
			var passed := px <= tx if String(t.get("dir", "right")) == "left" else px >= tx
			if t.has("far_from"):
				# fires once the leader is "away" px from a fixed spot (out of someone's earshot)
				passed = absf(px - float(t["far_from"])) >= float(t["away"])
			elif t.has("away"):
				# fires once you've walked "away" px from where you stood when it showed up
				if not _away_from.has(t["id"]):
					_away_from[t["id"]] = px
				passed = absf(px - float(_away_from[t["id"]])) >= float(t["away"])
			if not _searched.has(t["id"]) and passed:
				_searched[t["id"]] = true
				_fire_trigger(t)
				return
			continue
		var d := absf(t["x"] - px)
		if t["kind"] == "battle":
			if not _done(t) and px <= t["x"]:
				_start_battle(t)
				return
			continue
		if t["kind"] == "hidden":
			_check_hidden(t, d)
		if not _usable(t):
			continue
		if d <= best:
			best = d
			_near = t
	if _near.is_empty() and FRIENDS_TALK:
		var fb := TALK_DISTANCE
		for f in followers:
			var d := absf(f.position.x - px)
			if d <= fb:
				fb = d
				_near_friend = f
	_prompt.visible = not _near.is_empty() or _near_friend != null
	_prompt_name.visible = _prompt.visible and _toast.modulate.a <= 0.0
	var bob := sin(Time.get_ticks_msec() / 150.0) * 3.0
	if not _near.is_empty():
		# Martin: no room names on the prompt either. A door with no verb of its own just opens.
		if _near["kind"] == "door" and not _near.has("verb") and not SHOW_ROOM_NAMES:
			_prompt_name.text = "[E]  OPEN THE DOOR"
		else:
			_prompt_name.text = "[E]  " + _verb(_near) + _near.get("label", "")
		_prompt.position = Vector2(_near["x"] - 20, GROUND_Y - 260 + bob)
	elif _near_friend:
		_prompt_name.text = "[E]  TALK TO " + Game.PARTY_INFO[_near_friend.id]["name"]
		_prompt.position = Vector2(_near_friend.position.x - 20, GROUND_Y - PartyMember.screen_height(_near_friend.id) - 36 + bob)
	if _prompt_name.visible and _prompt_name.text != _prompt_fit_text:
		_fit_prompt_name()


var _prompt_fit_text := ""


## Keeps what E does clear of the key hints on the right: centred on the screen when it fits,
## slid left when it's long, and a size smaller only when even that isn't enough.
func _fit_prompt_name() -> void:
	_prompt_fit_text = _prompt_name.text
	var font: Font = _prompt_name.get_theme_font(&"font")
	var keys_left := 980.0 - font.get_string_size(_keys_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x - 40.0
	var fs := 14
	var w := font.get_string_size(_prompt_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while fs > 9 and w > keys_left - 24.0:
		fs -= 1
		w = font.get_string_size(_prompt_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_prompt_name.add_theme_font_size_override("font_size", fs)
	_prompt_name.size = Vector2(w + 8.0, 36)
	_prompt_name.position.x = clampf(512.0 - (w + 8.0) / 2.0, 18.0, maxf(18.0, keys_left - w - 8.0))


## What E will do, for the hint bar.
func _verb(t: Dictionary) -> String:
	if t.has("verb"):
		return String(t["verb"]) + " "
	match t["kind"]:
		"door":
			return "GO TO "
		"stairs":
			return "GO UP: "
		"loot":
			return "SEARCH "
		"hidden":
			return "PICK UP "
		"blocked":
			return "LOOK AT "
	return "INSPECT "


func _say_block(blk: Dictionary) -> void:
	_begin()
	await say_lines(blk["lines"])
	# a step back from the dark
	player.face(-1)
	player.sprite.play(&"walk")
	var back := create_tween()
	back.tween_property(player, "position:x", float(blk["x"]) - 60.0, 60.0 / 220.0)
	await back.finished
	player.sprite.play(&"idle")
	_block_said = false
	_end()


func _fire_trigger(t: Dictionary) -> void:
	_begin()
	await _run_story(String(t["story"]), t)
	_end()


## "if"/"unless" on a thing: it's only there once a flag is set / until it is ("unless" can be a
## list: gone once any of them is set).
func _present(t: Dictionary) -> bool:
	if t.has("if") and not RPG.has_flag(String(t["if"])):
		return false
	if t.has("unless"):
		var un: Variant = t["unless"]
		for f in (un if un is Array else [un]):
			if RPG.has_flag(String(f)):
				return false
	return true


func _usable(t: Dictionary) -> bool:
	if _seamless(t):
		return false   # a "seamless" exit is walked through, never used with E
	match t["kind"]:
		"loot":
			return not _done(t)
		"hidden":
			return _seen(t) and not _done(t)
	return t["kind"] in USABLE


func _key(t: Dictionary, suffix := "") -> String:
	return "%s/%s%s" % [area_id, t["id"], suffix]


func _done(t: Dictionary) -> bool:
	return RPG.has_flag(_key(t))


func _seen(t: Dictionary) -> bool:
	return RPG.has_flag(_key(t, "/seen"))


func _unhandled_input(event: InputEvent) -> void:
	if busy or not player.controllable:
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_TAB, KEY_M, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_open_menu()
		return
	if event.is_action_pressed(&"interact") and not event.is_echo():
		if not _near.is_empty():
			get_viewport().set_input_as_handled()
			_use(_near)
		elif _near_friend:
			get_viewport().set_input_as_handled()
			_talk_to(_near_friend)


# ------------------------------------------------------------------ doing things

func _open_menu() -> void:
	_begin()
	Game.log_beat("gssm: menu")
	var menu = GAME_MENU.new()
	add_child(menu)
	await menu.closed
	await get_tree().process_frame
	_refresh_bag()
	_end()


## A shop thing ("shop": [[item, price], ...], "shop_title"): the buy screen, over the room.
func _open_shop(t: Dictionary) -> void:
	Game.log_beat("gssm: shop %s" % String(t.get("id", "")))
	var shop = SHOP_MENU.new()
	shop.title = String(t.get("shop_title", "SHOP"))
	shop.goods = t["shop"]
	shop.shop_id = String(t.get("id", ""))
	shop.keeper = String(t.get("label", ""))
	shop.keeper_lines = t.get("keeper_lines", {})
	shop.buys = t.get("buys", [])
	add_child(shop)
	var spell := [false, ""]   # the shop frees itself on close: note a bought spell first
	shop.closed.connect(func() -> void:
		spell[0] = shop.learned_spell
		spell[1] = shop.learned_passive)
	await shop.closed
	await get_tree().process_frame
	_refresh_bag()
	if spell[0]:
		await _run_story("spell_bought", t)
	if spell[1] == "light":
		await _run_story("passive_light", t)


## An inn ("inn": price in silver, in the level file): after the keeper's lines, REST HERE? If you
## take it and can pay, the silver goes, everyone sleeps (the SHORT REST screen, RPG.rest()) and
## "inn_after" plays; "inn_poor" if you can't pay, "inn_no" if you'd rather not.
func _inn(t: Dictionary) -> void:
	var price := int(t["inn"])
	if not await dice.ask(String(t.get("inn_ask", "REST HERE?")), String(t.get("inn_price", "%d SILVER  (YOU HAVE %d)")) % [price, RPG.silver]):
		await say_lines(t.get("inn_no", []))
		return
	if RPG.silver < price:
		await say_lines(t.get("inn_poor", []))
		return
	RPG.silver -= price
	Game.log_beat("gssm: inn rest for %d silver" % price)
	var order: Array = [player.id]
	for f in followers:
		order.append(f.id)
	var rest := RestScreen.new()
	rest.title_text = String(t.get("inn_title", "SHORT REST"))
	add_child(rest)
	var sleepers: Array = []
	if t.has("inn_story"):
		# a story scene walks everyone to their spot ("inn_story" in sac_story.gd); then they lie
		# down, the lights go off, and the rest starts
		await _run_story(String(t["inn_story"]), t)
		await rest.fade_out(0.5)
		sleepers = _tuck_in(t["inn_sleep"], order, false)
		for n: Node in inn_props:
			if is_instance_valid(n):
				n.queue_free()
		inn_props.clear()
		await rest.fade_in(0.5, false)
		await get_tree().create_timer(1.0).timeout
		await say_lines(t.get("inn_night", []))
		var night: CanvasModulate = sleepers[0]
		var click := AudioStreamPlayer.new()   # the light switch
		click.stream = load("res://assets/sfx/die_tick.wav")
		add_child(click)
		click.play()
		click.finished.connect(click.queue_free)
		night.color = Color(0.5, 0.55, 0.8)
		await get_tree().create_timer(2.5).timeout
	elif t.has("inn_sleep"):
		await rest.fade_out()
		sleepers = _tuck_in(t["inn_sleep"], order)
		await rest.fade_in(1.0, false)
		await get_tree().create_timer(4.0).timeout
	await rest.play(order)
	for n: Node in sleepers:
		n.queue_free()
	for f in followers:
		f.hold = false   # an "inn_story" keeps them held at their beds through the night (sac_story._bunn_bed)
	for m: PartyMember in [player] + followers:
		m.visible = true
		m.scripted = false
		m.sprite.play(&"crouch_idle" if m.force_crouch else &"idle")
		if m.has_meta("inn_floor"):   # out of the cage, back on the floor with everyone (in front of the desk)
			m.position = m.get_meta("inn_floor")
			m.remove_meta("inn_floor")
		if m.has_meta("inn_index"):   # back to his place in the draw order (sac_story._into_cage sent him behind)
			_party.move_child(m, mini(int(m.get_meta("inn_index")), _party.get_child_count() - 1))
			m.remove_meta("inn_index")
	refresh_torch()   # Sanjeev takes his torch back up (he left it outside the cage at Mrs. Bunn's)
	# the Duke Wizard picks his spells for tomorrow (only after a long rest, with Sanjeev along)
	if t.has("inn_spells") and order.has("sanjeev"):
		var prep: CanvasLayer = load("res://scripts/ui/spell_prep.gd").new()
		add_child(prep)
		await prep.done
	RPG.rest()
	_refresh_bag()
	await rest.fade_in()
	await say_lines(t.get("inn_after", []))


## The inn at night with the party asleep where "inn_sleep" puts them (Martin: in the beds, seen from
## the foot, not lying sideways). Each entry: {"who", "x", "y"} (screen px, top-left; y the bottom
## edge for a party sprite) and either "tex" (a breathing strip of "frames" at the party scale) or
## "anim" (one of their own party animations, feet at y; "head"/"head_x" put the Z's at the head), plus an optional "over" drawn on top (the
## cage's bars). Hides the party; returns the nodes to free in the morning.
func _tuck_in(spots: Array, order: Array, dark := true) -> Array:
	var made: Array = []
	for m: PartyMember in [player] + followers:
		m.visible = false
	var night := CanvasModulate.new()
	night.color = Color(0.5, 0.55, 0.8) if dark else Color.WHITE
	add_child(night)
	made.append(night)
	for s: Dictionary in spots:
		var who := String(s["who"])
		if not order.has(who):
			continue
		var head := Vector2(float(s["x"]), float(s["y"]))
		if s.has("tex"):
			var spr := Sprite2D.new()
			spr.texture = load(String(s["tex"]))
			spr.hframes = int(s.get("frames", 4))
			spr.centered = false
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2.ONE * PartyMember.pixel_scale(who)
			spr.position = head
			var tw := spr.create_tween().set_loops()
			for f in spr.hframes:
				tw.tween_callback(spr.set.bind("frame", f))
				tw.tween_interval(float(s.get("beat", 0.7)))
			_party.add_child(spr)
			made.append(spr)
			head += Vector2(spr.texture.get_width() / float(spr.hframes) * spr.scale.x * 0.5, 0)
		else:
			var a := AnimatedSprite2D.new()
			a.sprite_frames = PartyMember.make_frames(who)
			a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			a.scale = Vector2.ONE * PartyMember.pixel_scale(who)
			a.offset = Vector2(0, -float(PartyMember.ART[who]["h"]) / 2.0 + 2.0)   # feet on the spot
			a.position = head
			a.flip_h = bool(s.get("flip", false))
			a.play(StringName(s.get("anim", "crouch_idle")))
			if s.has("frame"):   # held on one frame (the "wake" strip's first: lying on his back)
				a.stop()
				a.frame = int(s["frame"])
			_party.add_child(a)
			made.append(a)
			head += Vector2(float(s.get("head_x", 0.0)), -float(s.get("head", 140.0)))   # where the Z's start
		if s.has("over"):
			var ov := Sprite2D.new()
			ov.texture = load(String(s["over"]))
			ov.centered = false
			ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ov.scale = Vector2.ONE * SCALE
			_party.add_child(ov)
			made.append(ov)
		made.append(_snore(head + Vector2(16, -16), randf() * 1.2))
	return made


## Z's drifting up off a sleeper.
func _snore(at: Vector2, delay: float) -> Node2D:
	var root := Node2D.new()
	root.position = at
	_party.add_child(root)
	for i in 3:
		var z := Label.new()
		z.text = "z" if i < 2 else "Z"
		z.add_theme_font_size_override("font_size", 18 + i * 6)
		z.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
		z.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.2))
		z.add_theme_constant_override("outline_size", 4)
		z.modulate.a = 0.0
		root.add_child(z)
		var tw := z.create_tween().set_loops()
		tw.tween_interval(delay + i * 0.8)
		tw.tween_callback(func() -> void: z.position = Vector2.ZERO; z.modulate.a = 0.0)
		tw.tween_property(z, "modulate:a", 1.0, 0.4)
		tw.parallel().tween_property(z, "position", Vector2(18 + i * 6, -50), 2.0)
		tw.tween_property(z, "modulate:a", 0.0, 0.4)
		tw.tween_interval(2.4 - i * 0.8 - delay)
	return root


func _begin() -> void:
	busy = true
	player.controllable = false


func _end() -> void:
	busy = false
	player.controllable = true


func _use(t: Dictionary) -> void:
	_begin()
	Game.log_beat("gssm: use %s (%s)" % [t["id"], t["kind"]])
	match t["kind"]:
		"door":
			# "holds": checked in order; the first one whose "until" isn't met yet plays its lines and
			# you stay put. "until" is a flag, or a list of flags where any one will do. A hold with an
			# "if" only counts once that flag is set (the lounge's shutters, once it's a lab).
			var held := false
			for h: Dictionary in t.get("holds", []):
				if h.has("if") and not RPG.has_flag(String(h["if"])):
					continue
				var until = h["until"]
				var met := false
				for f in (until if until is Array else [until]):
					met = met or RPG.has_flag(String(f))
				if not met:
					await say_lines(h["lines"])
					if h.has("set"):
						RPG.set_flag(String(h["set"]))   # a hold that only stops you once
					held = true
					break
			if not held:
				await _go_through(t)
		"inspect":
			if t.get("scene", "") == "pile":
				var scene := PILE_SCENE.new()
				scene.level = self
				scene.thing = t
				add_child(scene)
				await scene.play()
				scene.queue_free()
			elif t.get("scene", "") == "monkey_bananas":
				# Dr. Monkey's banana pile: rumbles, rumbles harder, then she jumps out (monkey_ambush.gd)
				var amb := MONKEY_AMBUSH.new()
				amb.level = self
				amb.thing = t
				add_child(amb)
				await amb.play()
				amb.queue_free()
			elif t.has("story"):
				await _run_story(String(t["story"]), t)
				_build_marks()
			await say_lines(t.get("lines", []))
			if t.has("shop"):
				await _open_shop(t)
			if t.has("inn"):
				await _inn(t)
			if t.has("check"):
				await _skill_check(t)
		"loot", "hidden":
			if t.has("tiers"):
				await _tier_roll(t)
				_end()
				return
			if t.get("roll", false) and not await _search_roll(t):
				_end()
				return
			await say_lines(t.get("lines", []))
			for it in t.get("items", []):
				RPG.add_item(it[0], int(it[1]))
			RPG.set_flag(_key(t))
			refresh_decals()   # what was picked up (the office stash) goes off the picture now
			if _glints.has(t["id"]):
				_glints[t["id"]].queue_free()
				_glints.erase(t["id"])
			var got: Array[String] = []
			for it in t.get("items", []):
				got.append("%dx %s" % [int(it[1]), LOOT_NAMES.get(it[0], it[0])])
			if not got.is_empty():   # a hidden thing that isn't an item (Ben and Sanjeev's ladder)
				_show_loot(got)
			_refresh_bag()
			if t.has("story"):   # something happens once it's picked up (the nurse's office torch)
				await _run_story(String(t["story"]), t)
		_:
			if t.has("story"):   # a talk instead of plain lines (the caf's back doors)
				await _run_story(String(t["story"]), t)
			await say_lines(t.get("lines", []))
	# "once": a flag set after the first look; with the same flag as its "unless" the thing is gone
	# after that (the hallway's caved-in classroom: just scenery once Joseph's said his piece)
	if t.has("once"):
		RPG.set_flag(String(t["once"]))
		_build_marks()
	_end()


## A closer look plays the "pass" lines. Nothing rolls unless the check is marked "roll": true in
## the level file (Martin picks which ones): then it's a plain d20 against "dc", no bonuses.
func _skill_check(t: Dictionary) -> void:
	var check: Dictionary = t["check"]
	if check.get("roll", false) and not RPG.has_flag(_key(t, "/passed")):
		if not await dice.ask("ROLL FOR IT?", "NEED %d OR HIGHER ON A d20" % int(check["dc"])):
			return
		if not await dice.check(t.get("label", "ROLL"), Dice.d20(), 0, int(check["dc"]), "DC"):
			await say_lines(check["fail"])
			return
	RPG.set_flag(_key(t, "/passed"))
	Game.log_beat("gssm: looked closer at %s" % t["id"])
	await say_lines(check["pass"])


## Walking near a hidden thing makes it catch your eye; E picks it up. Nothing rolls unless Martin
## marks the thing with "roll": true in the level file: then grabbing it is a plain d20 against its
## "dc", no bonuses, and a miss leaves it stuck until you come back to the room.
func _check_hidden(t: Dictionary, d: float) -> void:
	if _seen(t) or _done(t):
		return
	if d <= NOTICE_DISTANCE:
		_reveal(t)
		Game.log_beat("gssm: spotted %s" % t["id"])   # no line: the glint and the E prompt just come up


## A plain d20 (no bonuses) that decides how much you find: "tiers" in the level file is a list of
## [highest roll, how many, lines], checked in order. One roll per thing; saying no leaves it there.
func _tier_roll(t: Dictionary) -> void:
	if not await dice.ask(String(t.get("ask", "ROLL PERCEPTION?")), ""):
		return
	var tiers: Array = t["tiers"]
	var pick := func(n: int) -> Array:
		for tier: Array in tiers:
			if n <= int(tier[0]):
				return tier
		return tiers[-1]
	# Just "ROLLED n" under the die: what it gets you comes out in the character's lines after.
	var n: int = await dice.raw(String(t.get("roll_title", "PERCEPTION")))
	var tier: Array = pick.call(n)
	Game.log_beat("gssm: rolled %d for %s" % [n, t["id"]])
	if tier.size() > 2:
		await say_lines(tier[2])
	var amount := int(tier[1])
	if amount > 0:
		RPG.add_item(String(t.get("item", "Silver")), amount)
		toast("+ %d %s" % [amount, String(t.get("item", "Silver")).to_upper()])
		_refresh_bag()
	RPG.set_flag(_key(t))
	if _glints.has(t["id"]):
		_glints[t["id"]].queue_free()
		_glints.erase(t["id"])


func _search_roll(t: Dictionary) -> bool:
	if _searched.has(t["id"]):
		toast("NO LUCK. MAYBE LATER.")
		return false
	if not await dice.ask("ROLL TO GRAB IT?", "NEED %d OR HIGHER ON A d20" % int(t.get("dc", 12))):
		return false
	_searched[t["id"]] = true
	var ok: bool = await dice.check(t.get("label", "SEARCH"), Dice.d20(), 0, int(t.get("dc", 12)), "DC")
	Game.log_beat("gssm: rolled for %s: %s" % [t["id"], "got it" if ok else "missed"])
	if not ok:
		toast("IT WON'T COME LOOSE.")
	return ok


func _reveal(t: Dictionary) -> void:
	RPG.set_flag(_key(t, "/seen"))
	_add_glint(t)


func _go_through(t: Dictionary) -> void:
	var to: String = t["to"]
	var target_area := to.get_slice(":", 0)
	var target_door := to.get_slice(":", 1)
	if t.has("climb"):
		# the boys' dorm rubble: the party climbs up (or down into the hole) and the screen goes black
		# once the leader is far enough along
		await climb_party(t["climb"]["path"], float(t["climb"].get("fade_at", 0.75)))
	else:
		await Game.fade_to(1.0, 0.35)
	# Come out of the door facing into the room.
	await _arrive(target_area, target_door)


## A point of a climb path, [x, feet y] in background px, in level px.
func _climb_point(p: Array) -> Vector2:
	return Vector2(float(p[0]) * SCALE, GROUND_Y + (float(p[1]) - 134.0) * SCALE)


## The party climbs along a path ([x, feet y] background points; feet y 134 is the floor), one after
## another, walking, with a bob on the steep bits (hands and knees over the rubble). With fade_at >= 0
## the screen fades to black once the leader is that far along, and it returns then (the climb out of an
## area); otherwise it returns when the last one is off the path, back on their feet at the floor.
func climb_party(path: Array, fade_at := -1.0, arriving := false) -> void:
	var pts: Array[Vector2] = []
	for p in path:
		pts.append(_climb_point(p))
	var members: Array = [player] + followers
	player.scripted = true
	for f in followers:
		f.hold = true
	var tweens: Array[Tween] = []
	var speed := 230.0
	var lead_time := 0.0
	for i in members.size():
		var m: PartyMember = members[i]
		var route: Array[Vector2] = [m.position]
		route.append_array(pts)
		var lens: Array[float] = [0.0]
		for k in range(1, route.size()):
			lens.append(lens[k - 1] + route[k].distance_to(route[k - 1]))
		var total: float = lens[-1]
		var dur := maxf(0.2, total / speed)
		if i == 0:
			lead_time = dur
		m.sprite.play(&"walk")
		var tw := create_tween()
		if arriving:
			m.visible = false   # waiting their turn off screen (in the hole, up the heap)
		tw.tween_interval(i * 0.45)
		tw.tween_callback(func() -> void: m.visible = true)
		tw.tween_method(func(s: float) -> void:
			var k := 1
			while k < lens.size() - 1 and lens[k] < s:
				k += 1
			var a: Vector2 = route[k - 1]
			var b: Vector2 = route[k]
			var seg: float = maxf(0.001, lens[k] - lens[k - 1])
			var u := clampf((s - lens[k - 1]) / seg, 0.0, 1.0)
			var pos := a.lerp(b, u)
			var steep := absf(b.y - a.y) / maxf(1.0, absf(b.x - a.x))
			if steep > 0.25:
				pos.y -= absf(sin(s / 22.0)) * 10.0   # pulling up hand over hand
			m.position = pos
			if absf(b.x - a.x) > 1.0:
				m.face(1 if b.x > a.x else -1), 0.0, total, dur)
		tw.tween_callback(func() -> void: m.sprite.play(&"idle"))
		tweens.append(tw)
	if fade_at >= 0.0:
		await get_tree().create_timer(lead_time * fade_at).timeout
		await Game.fade_to(1.0, 0.35)
		for tw in tweens:
			tw.kill()
	else:
		await tweens[-1].finished
	for m: PartyMember in members:
		m.position.y = GROUND_Y
	player.scripted = false
	for f in followers:
		f.hold = false


func _talk_to(f: Follower) -> void:
	_begin()
	player.face_towards(f.position.x)
	f.face_towards(player.position.x)
	var info: Dictionary = Game.PARTY_INFO[f.id]
	await _talk_box.say(info["name"], info["color"], info["line"], VOICE_PITCH.get(f.id, 0.8), f.id)
	_end()


## Lines are [speaker, text]: player (whoever you play), a party member id or an npc id.
## There is no narrator: every line is said by a character.
## Party-dependent dialogue (Martin, 2026-12-28: the party is swappable once Martin leads, and who
## you bring changes the scene):
## - a line spoken by a party member who isn't in the active party is skipped by itself, so a
##   scene can give everyone a line and only the ones who are there speak;
## - {"if": ["evie", "ben"], "lines": [...]} plays its lines only when all of them are in the party,
##   {"unless": ["ben"], "lines": [...]} only when none of them are (both keys can be used together).
##   These nest, and work in the dialogue JSON too. See RPG.in_party().
func say_lines(lines: Array) -> void:
	for l in lines:
		if l is Dictionary:
			if RPG.party_fits(l):
				await say_lines(l.get("lines", []))
			continue
		var who: String = l[0]
		if not RPG.can_speak(who):
			continue
		if who == "player":
			who = player.id
		who = NPC_ALIASES.get(who, who)
		# optional third entry: a different portrait for this one line
		var face: String = String(l[2]) if l.size() > 2 else ""
		if NPC_INFO.has(who):
			var npc: Dictionary = NPC_INFO[who]
			await _talk_box.say(npc["name"], npc["color"], l[1], npc["pitch"], face if face != "" else npc.get("face", who))
		elif not Game.PARTY_INFO.has(who):
			# anyone outside the party (an enemy shouting mid-fight): their name as written, red tag
			await _talk_box.say(who, Color(0.75, 0.2, 0.18), l[1], 0.7, "")
		else:
			var info: Dictionary = Game.PARTY_INFO[who]
			await _talk_box.say(info["name"], info["color"], l[1], VOICE_PITCH.get(who, 0.8), face if face != "" else who)


# ------------------------------------------------------------------ wake up, battle

func _wake_up(wake: Node) -> void:
	# You come to in the dark (wake_scene.gd). At the end of the pull-back the other two get up
	# where they lay, walk over and the three of you talk; then they follow you.
	await wake.play()
	for f in followers:
		f.get_up(1.1)
		await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(1.0).timeout
	await wake.huddle()


func _set_ambience(path: String, db: float) -> void:
	if path == _amb_path:
		return
	_amb_path = path
	_amb_db = db
	if _amb:
		var old := _amb
		_amb = null
		var out := create_tween()
		out.tween_property(old, "volume_db", -60.0, 1.2)
		out.tween_callback(old.queue_free)
	if path == "":
		return
	var loop: AudioStreamWAV = (load(path) as AudioStreamWAV).duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)  # whole file (data is compressed, so not bytes / 2)
	_amb = AudioStreamPlayer.new()
	_amb.stream = loop
	_amb.volume_db = -40.0
	add_child(_amb)
	_amb.play()
	create_tween().tween_property(_amb, "volume_db", _amb_db, 2.0)


## Starts an area's battle from a story scene. opts are set on the battle before it starts (for
## example {"lesson": true} for Coach's tutorial spar), when battle.gd has that property; every
## opt is also left on it as metadata.
func start_battle_thing(id: String, opts := {}) -> void:
	for t: Dictionary in area["things"]:
		if t["kind"] == "battle" and t["id"] == id and _present(t):
			await _start_battle(t, opts)
			return


## Starts a battle that isn't one of the area's things (t like {"id": "spar", "battle": "gym_spar"};
## its flag is "<area>/<id>").
func start_battle_spec(t: Dictionary, opts := {}) -> void:
	await _start_battle(t, opts)


func _start_battle(t: Dictionary, opts := {}) -> void:
	_begin()
	# the screen freezes, flashes, gets slashed and splits open onto the fight (every fight;
	# scripts/ui/battle_intro.gd). "no_intro" in opts skips it.
	var intro: Node = null
	if not opts.get("no_intro", false):
		intro = BATTLE_INTRO.new()
		await intro.start(self)
	for n in npcs.values():
		(n as Node2D).visible = false
	Game.log_beat("gssm: battle %s" % t["battle"])
	var b := BATTLE.new()
	b.battle_id = t["battle"]
	b.level = self
	for k: String in opts:
		b.set_meta(k, opts[k])
		if k in b:
			b.set(k, opts[k])
	add_child(b)
	if intro != null:
		intro.split()
	if _amb:
		create_tween().tween_property(_amb, "volume_db", _amb_db - 14.0, 1.0)   # under the fight
	var music := AudioStreamPlayer.new()
	var track: AudioStreamOggVorbis = BATTLE_MUSIC.duplicate()
	track.loop = true
	music.stream = track
	music.volume_db = BATTLE_MUSIC_DB
	add_child(music)
	music.play()   # keeps going through a TRY AGAIN
	b.music = music   # the battle pauses it for STAR PLAYER's entrance
	await b.finished
	b.queue_free()
	var out := create_tween()
	out.tween_property(music, "volume_db", -60.0, 1.2)
	out.tween_callback(music.queue_free)
	if _amb:
		create_tween().tween_property(_amb, "volume_db", _amb_db, 2.0)
	RPG.set_flag(_key(t))
	for it in t.get("reward", []):
		RPG.add_item(String(it[0]), int(it[1]))
		toast("+ " + String(it[0]).to_upper())
	_refresh_bag()
	refresh_decals()   # the map as the fight left it (Dr. Monkey: the rubble, her eaten pile)
	_build_marks()   # exits that wait for this fight light up
	build_npcs()
	if RPG.any_level_up():
		toast("LEVEL UP!  TAB: MENU")
	_end()
