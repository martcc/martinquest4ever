extends Node2D
## Prologue / tutorial director. Runs the story around one fight with Gangsta Jake:
##
##   intro (Martin wakes up, Mary's lines) -> walk to the school -> Mary warns about Jake
##   -> first punch from far away: "the enemy is over there" easter egg
##   -> no fight for a while: Mary gets impatient (1), the music stops (2), then she turns (3)
##   -> fight: Martin dies, or Jake dies and Mary asks you to promise to protect her.
##
## Mary's lines live in data/prologue_dialogue.json. Timings are exported so they can be tuned
## from the editor's Inspector.

@export var approach_distance := 305.0
## The first punch after Mary's instructions counts as a "whiff" if Jake is farther than this.
@export var whiff_distance := 200.0
## Seconds without starting the fight before each of Mary's three interruptions.
@export var stall_times: Array[float] = [10.0, 10.0, 10.0]
## How long the camera lingers on a body before Mary speaks.
@export var linger_time := 6.0
@export var level_right := 4400.0
## Mary is a crow on Martin's shoulder and turns human to talk. Set this to keep her human
## (walking behind him) after she talks instead of turning back into a crow.
@export var mary_stays_human := false
## The "pacifist" route: once Martin keeps refusing to fight, she stays human from her first
## complaint on, and the corruption creeps in on her human form.
@export var pacifist_stays_human := true

enum Phase { INTRO, EXPLORE, WAIT_FIGHT, FIGHT, ENDING }
var phase := Phase.INTRO

var _lines: Dictionary
var _stall_level := 0
var _stall_timer := 0.0
var _whiff_checked := false
var _in_cutscene := false
var _corruption_floor := 0
var _camera_locked := false
var _shake := 0.0
var _ending := ""
var _cam_tween: Tween

@onready var martin: Martin = $Martin
@onready var jake: GangstaJake = $Jake
@onready var mary: Mary = $Mary
@onready var camera: Camera2D = $Camera
@onready var blood_layer: Node2D = $Blood
@onready var hud = $HUD
@onready var dialogue = $Dialogue
@onready var aura: ColorRect = $Aura/Rect
@onready var music: AudioStreamPlayer = $Music
@onready var drone: AudioStreamPlayer = $Drone
@onready var fall_sound: AudioStreamPlayer = $Fall
@onready var sting: AudioStreamPlayer = $Sting


func _ready() -> void:
	_lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/prologue_dialogue.json"))
	martin.targets = [jake]
	jake.target = martin
	mary.leader = martin
	martin.min_x = 60.0
	martin.max_x = jake.position.x - 70.0
	jake.min_x = 200.0
	jake.max_x = level_right
	martin.died.connect(_on_martin_died)
	jake.died.connect(_on_jake_died)
	jake.provoked.connect(_on_fight_started)
	jake.talking.connect(_on_jake_talking)
	martin.attack_started.connect(_on_martin_attack)
	martin.health_changed.connect(hud.set_health)
	martin.stamina_changed.connect(hud.set_stamina)
	dialogue.line_started.connect(_on_line_started)
	music.finished.connect(music.play)
	drone.finished.connect(drone.play)
	_set_aura(0.0)
	camera.position = Vector2(martin.position.x, 300.0)
	camera.reset_smoothing()
	var start := Game.test_start
	Game.test_start = ""
	if start == "":
		_intro()
	else:
		_test_start(start)


func _process(delta: float) -> void:
	if not _camera_locked:
		camera.position.x = lerpf(camera.position.x, martin.position.x, 1.0 - exp(-6.0 * delta))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 30.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	else:
		camera.offset = Vector2.ZERO

	match phase:
		Phase.EXPLORE:
			if martin.position.x >= jake.position.x - approach_distance:
				_approach()
		Phase.WAIT_FIGHT:
			if not _in_cutscene:
				_stall_timer += delta
				if _stall_level < stall_times.size() and _stall_timer >= stall_times[_stall_level]:
					_stall()


# ------------------------------------------------------------------ story beats

func _intro() -> void:
	phase = Phase.INTRO
	Game.log_beat("intro")
	hud.fade(false, 0.0)
	martin.lie_down(-1)
	mary.following = false
	mary.position.x = martin.position.x - 620.0
	Game.fade_to(0.0, 2.5)
	await _wait(2.0)
	await mary.walk_to(martin.position.x - 225.0)  # kneels by his head
	await _wait(0.4)
	await _say("intro", false)
	await martin.get_up()
	if not mary_stays_human:
		await mary.become_crow()
	hud.fade(true)
	music.play()
	await _wait(0.15)
	phase = Phase.EXPLORE
	_give_control()


## Test start (F9 menu): skip the intro and drop Martin near Jace, Mary already on his shoulder.
##   jace  - a bit before Mary's warning      stall - same, but her three waits are 3 s each
##   win   - next to Jace, who has 1 HP       lose  - next to Jace, Martin has 1 HP
func _test_start(start: String) -> void:
	Game.log_beat("test start: " + start)
	var near := start == "win" or start == "lose"
	martin.position.x = jake.position.x - (90.0 if near else approach_distance + 150.0)
	camera.position.x = martin.position.x
	camera.reset_smoothing()
	mary.position.x = martin.position.x - mary.follow_gap
	mary.set_form_now(Mary.Form.SHOULDER)
	if start == "stall":
		stall_times = [3.0, 3.0, 3.0]
	if start == "win":
		jake.health = 1
	if start == "lose":
		martin.health = 1
	hud.set_health(martin.health, martin.max_health)
	hud.fade(true, 0.0)
	music.play()
	Game.fade_to(0.0, 0.4)
	if near:
		# Mary's warning already happened: the punch hint is up and the fight starts on the first hit.
		phase = Phase.WAIT_FIGHT
		hud.show_hint("PUNCH:  " + Game.punch_button_name())
		_whiff_checked = true
	else:
		phase = Phase.EXPLORE
	_give_control()


func _approach() -> void:
	phase = Phase.WAIT_FIGHT
	Game.log_beat("approach")
	await _say("approach")
	if phase == Phase.WAIT_FIGHT:
		hud.show_hint("PUNCH:  " + Game.punch_button_name())


func _on_martin_attack(_kind: StringName) -> void:
	if phase != Phase.WAIT_FIGHT or _whiff_checked or _in_cutscene:
		return
	_whiff_checked = true
	if absf(martin.position.x - jake.position.x) > whiff_distance:
		await _wait(0.55)  # let the punch finish
		if phase == Phase.WAIT_FIGHT:
			Game.log_beat("whiff")
			await _say("whiff")


func _stall() -> void:
	_stall_level += 1
	Game.log_beat("stall %d" % _stall_level)
	if pacifist_stays_human:
		mary_stays_human = true
	match _stall_level:
		1:
			_corruption_floor = 1
			await _say("stall_1")
		2:
			_corruption_floor = 2
			music.stop()
			await _say("stall_2")
		3:
			_skinwalker_ending()


func _on_fight_started() -> void:
	if phase == Phase.ENDING:
		return
	phase = Phase.FIGHT
	Game.log_beat("fight started")
	hud.hide_hint()
	martin.max_x = level_right
	if not music.playing:
		music.play()


## The music ducks under Jace's voice so he sits in the mix, then comes back up.
var _music_db := 12.0
var _duck_tw: Tween

func _on_jake_talking(on: bool) -> void:
	if _duck_tw:
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.tween_property(music, "volume_db", _music_db - 9.0 if on else _music_db, 0.25 if on else 0.8)


# ------------------------------------------------------------------ endings

func _on_jake_died(_f: Fighter) -> void:
	phase = Phase.ENDING
	_ending = "jake_died"
	Game.log_beat("jake died")
	_lock_everyone()
	await _death_sequence(jake, martin.facing)
	await mary.walk_to(mary.talk_spot())
	await _wait(0.5)
	await dialogue.play(_lines["jake_died"])
	var c: Dictionary = _lines["choice_protect"]
	var pick: int = await dialogue.choose(c["question"], c["options"])
	if pick == 0:
		Game.set_prologue_outcome("protect_yes")
		await dialogue.play(_lines["protect_yes"])
	else:
		Game.set_prologue_outcome("protect_no")
		await dialogue.play(_lines["protect_no"])
	_cut_to_black_and_end(1.0)


func _on_martin_died(_f: Fighter) -> void:
	phase = Phase.ENDING
	_ending = "martin_died"
	Game.log_beat("martin died")
	_lock_everyone()
	jake.play_anim(&"idle")
	await _death_sequence(martin, jake.facing)
	# She comes to stand over his head.
	await mary.walk_to(martin.head_position().x + 40.0 * martin.down_side)
	await _wait(0.6)
	Game.set_prologue_outcome("martin_died")
	await dialogue.play(_lines["martin_died"])
	_cut_to_black_and_end(1.0)


func _skinwalker_ending() -> void:
	phase = Phase.ENDING
	_ending = "skinwalker"
	Game.log_beat("skinwalker ending")
	_in_cutscene = true
	_lock_everyone()
	hud.fade(false, 1.0)
	drone.volume_db = -40.0
	drone.play()
	_fade_audio(drone, -14.0, 4.0)
	_camera_locked = true
	await mary.walk_to(mary.talk_spot(110.0))
	await dialogue.play(_lines["stall_3"])
	# No jumpscare and no grey: the drone stops, she just stands there, cold, then the game "crashes".
	drone.stop()
	await Game.disc_crash()
	dialogue.close()
	Game.set_prologue_outcome("skinwalker")
	await _wait(3.0)
	# The fake out: as if the game crashed back to the start. The title now leads to the main
	# menu instead of the prologue, and the next launch opens straight on the main menu.
	Game.change_scene(Game.SCREENSAVER, 0.0, 2.5)


## The "realistic" death shared by both fight endings: music cuts, the last punch lands, the
## body drops with one plain fall sound, then silence while the camera stays where it is.
## Nothing else on purpose: no drips, stings or effects, so it reads as serious.
func _death_sequence(victim: Fighter, fall_dir: int) -> void:
	music.stop()
	hud.fade(false, 0.3)
	# The fall starts on the very frame the last punch lands, so that punch is what drops him.
	victim.fall_dead(fall_dir)
	await victim.impact
	fall_sound.play()
	# No blood pool: he was beaten, not stabbed. The blood is on the body itself.
	# No zoom, no filter, no drone: just silence while we look at the body.
	await _wait(linger_time)


func _cut_to_black_and_end(hold: float) -> void:
	Game.log_beat("black, outcome = " + Game.prologue_outcome)
	await Game.disc_crash()
	dialogue.close()
	music.stop()
	drone.stop()
	await _wait(hold)
	# The intro is over for good: the screen stays black, the quotes are typed out, then the
	# main menu. From now on the game opens on the main menu.
	Game.change_scene(Game.QUOTES, 0.0, -1.0)


# ------------------------------------------------------------------ helpers

func _say(key: String, mary_comes := true) -> void:
	_in_cutscene = true
	martin.controllable = false
	jake.frozen = true
	var had_hint: bool = hud.hint.visible
	hud.hide_hint()
	if mary_comes:
		await mary.walk_to(mary.talk_spot())
	if phase != Phase.INTRO:
		hud.fade(false, 0.2)
	await dialogue.play(_lines[key])
	if phase != Phase.INTRO and phase != Phase.ENDING:
		hud.fade(true, 0.3)
	mary.following = true
	if not mary_stays_human and phase != Phase.INTRO and phase != Phase.ENDING:
		mary.become_crow()  # back to his shoulder while he gets moving again
	_stall_timer = 0.0
	_in_cutscene = false
	if phase != Phase.INTRO and phase != Phase.ENDING:
		if had_hint and phase == Phase.WAIT_FIGHT:
			hud.show_hint(hud.hint.text)
		await _wait(0.15)  # the button that closed the box must not also throw a punch
		_give_control()


func _give_control() -> void:
	if phase == Phase.ENDING:
		return
	martin.controllable = true
	jake.frozen = false
	mary.following = true


func _lock_everyone() -> void:
	martin.controllable = false
	martin.frozen = true
	jake.frozen = true
	mary.following = false
	hud.hide_hint()


func _on_line_started(line: Dictionary, index: int) -> void:
	var c := int(line.get("c", 0))
	if phase != Phase.INTRO and _ending != "skinwalker":
		c = maxi(c, _corruption_floor)
	mary.set_corruption(c)
	if _ending == "skinwalker":
		# Every line she gets worse and comes a step closer. No red overlay: the world stays as it is.
		var side := signf(mary.position.x - martin.position.x)
		mary.position.x = martin.position.x + side * maxf(72.0, absf(mary.position.x - martin.position.x) - 8.0)
		var z := 1.0 + index * 0.1
		_move_camera(Vector2((mary.position.x + martin.position.x) * 0.5, 330.0 + index * 15.0), z, 0.6)


func _move_camera(pos: Vector2, zoom: float, time: float) -> void:
	_camera_locked = true
	if _cam_tween:
		_cam_tween.kill()
	if time <= 0.0:
		camera.position = pos
		camera.zoom = Vector2(zoom, zoom)
		return
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_cam_tween.tween_property(camera, "position", pos, time)
	_cam_tween.tween_property(camera, "zoom", Vector2(zoom, zoom), time)


func _set_aura(v: float) -> void:
	(aura.material as ShaderMaterial).set_shader_parameter(&"intensity", v)
	aura.visible = v > 0.001


func _fade_audio(player: AudioStreamPlayer, to_db: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(player, "volume_db", to_db, time)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
