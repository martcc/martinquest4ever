extends Node
## The audio manager (autoload "Audio"). Everything the game plays goes through here, one way or another.
##
## BUSES. Master > Music, SFX, Voice, Ambience, UI. They're made here at startup, so nothing in the
## editor has to be set up. Each bus has its own volume and mute, saved in user://settings.cfg, so a
## settings screen only needs Audio.set_volume("Music", 0.8) and friends.
##
## AUTO-ROUTING. The game has a lot of old-style `AudioStreamPlayer.new()` calls. Every player that
## enters the tree still on the Master bus is moved onto the right bus by what it plays (see
## bus_for_stream: assets/audio is music, */voice/ is voice, wind/flies/drone... are ambience, the menu
## blips are UI, anything else over 30 s is music, the rest is SFX). So every old call keeps working exactly as it did, and still obeys
## the volume sliders. A player that picks its own bus (anything but Master) is left alone, and
## `player.set_meta("audio_bus", "Voice")` forces a bus.
##
## NEW CODE should use the API instead of making players by hand:
##   Audio.play_music(stream, volume_db, fade)   one music track at a time, crossfades, loops
##   Audio.stop_music(fade) / pause_music(fade) / resume_music(fade)
##   Audio.duck_music(true/false)                drops the music under dialogue and brings it back
##   Audio.play_sfx(stream, volume_db, pitch)    fire and forget, from a pool (no node to free)
##   Audio.play_sfx_at(stream, position, ...)     the same, placed in the 2D world
##   Audio.play_ambience(stream, volume_db, fade) / stop_ambience(fade)   one looping bed
##   Audio.stop_all(fade)                        everything quiet (scene cuts, crashes)

const BUSES := ["Music", "SFX", "Voice", "Ambience", "UI"]
const SETTINGS_PATH := "user://settings.cfg"
## How far duck_music drops the music by default.
const DUCK_DB := -9.0
## Pooled one-shot players. More than this at once and the oldest one is cut off.
const SFX_POOL := 24
## The same sound started more than this many times inside SAME_SOUND_WINDOW is skipped, so
## five enemies hit on one frame don't stack into one ear-splitting blast.
const SAME_SOUND_MAX := 3
const SAME_SOUND_WINDOW := 0.05

## Streams in these folders/files go to these buses (checked in order, first match wins).
const ROUTES := [
	["UI", ["res://assets/audio/selecting", "/sfx/cursor", "/sfx/blip", "/sfx/text_ding", "/sfx/pin_wrong"]],
	["Voice", ["/voice/", "/sfx/coach_laugh"]],
	["Music", ["res://assets/audio/", "res://assets/gameover/", "/music/"]],
	["Ambience", ["/sfx/ambience", "/sfx/wind", "/sfx/flies", "/sfx/drone", "/sfx/gym_drip", "/sfx/lab_drone",
			"/sfx/rumble", "/sfx/elevator_ride", "/sfx/computer_work", "/sfx/tv_static"]],
]

## Unlisted files longer than this (seconds) count as music.
const MUSIC_MIN_LENGTH := 30.0

signal volume_changed(bus: String, linear: float)

## The music player that's playing now (null when there's none). Don't free it: use stop_music.
var music_player: AudioStreamPlayer = null
var ambience_player: AudioStreamPlayer = null

var _volumes := {}   # bus -> linear 0..1 (what the player picked)
var _muted := {}     # bus -> bool
var _duck_db := 0.0  # extra offset on the Music bus while ducked
var _duck_tw: Tween
var _music_tw: Tween
var _amb_tw: Tween
var _pool: Array[AudioStreamPlayer] = []
var _recent := {}    # stream -> [times]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	_load_settings()
	for i in SFX_POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	get_tree().node_added.connect(_on_node_added)


# ---------------------------------------------------------------- buses and volume

func _make_buses() -> void:
	for name in BUSES:
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, name)
			AudioServer.set_bus_send(i, "Master")


## Volume of a bus ("Master", "Music", "SFX", "Voice", "Ambience", "UI"), 0..1.
func get_volume(bus: String) -> float:
	return _volumes.get(bus, 1.0)


func set_volume(bus: String, linear: float, save := true) -> void:
	_volumes[bus] = clampf(linear, 0.0, 1.0)
	_apply(bus)
	volume_changed.emit(bus, _volumes[bus])
	if save:
		save_settings()


func is_muted(bus: String) -> bool:
	return _muted.get(bus, false)


func set_muted(bus: String, on: bool, save := true) -> void:
	_muted[bus] = on
	_apply(bus)
	if save:
		save_settings()


func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	var lin: float = _volumes.get(bus, 1.0)
	var db := linear_to_db(lin) if lin > 0.0001 else -80.0
	if bus == "Music":
		db += _duck_db
	AudioServer.set_bus_volume_db(i, db)
	AudioServer.set_bus_mute(i, _muted.get(bus, false) or lin <= 0.0001)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)   # keep whatever else is in there
	for bus in ["Master"] + BUSES:
		cfg.set_value("audio", bus.to_lower() + "_volume", get_volume(bus))
		cfg.set_value("audio", bus.to_lower() + "_muted", is_muted(bus))
	cfg.save(SETTINGS_PATH)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	for bus in ["Master"] + BUSES:
		_volumes[bus] = float(cfg.get_value("audio", bus.to_lower() + "_volume", 1.0))
		_muted[bus] = bool(cfg.get_value("audio", bus.to_lower() + "_muted", false))
		_apply(bus)


# ---------------------------------------------------------------- auto-routing

## Which bus a stream belongs on, by where it lives. Streams made in code (no file) are SFX.
func bus_for_stream(stream: AudioStream) -> String:
	if stream == null:
		return "SFX"
	var path := stream.resource_path
	for route in ROUTES:
		for key in route[1]:
			if path.contains(key):
				return route[0]
	# a new song dropped somewhere else: anything over 30 s is treated as music
	if stream.get_length() > MUSIC_MIN_LENGTH:
		return "Music"
	return "SFX"


func _on_node_added(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		# The stream is often set right after add_child, so look at it at the end of the frame
		# (a bus change takes effect mid-sound, so a sound that already started is moved too).
		_route.call_deferred(node)


func _route(p) -> void:   # untyped: a player freed before this deferred call lands must not error
	if not is_instance_valid(p) or p.get_parent() == self:
		return
	if p.has_meta("audio_bus"):
		p.bus = p.get_meta("audio_bus")
	elif p.bus == &"Master":
		p.bus = bus_for_stream(p.stream)


## Puts a player on the right bus right now (for a player whose stream changes later on).
func route(p: Node) -> void:
	_route(p)


# ---------------------------------------------------------------- music

## Plays a music track, crossfading from whatever was on. The same track already playing is left
## alone (only its volume moves to volume_db), so calling this every time a room loads is fine.
## Loops by default, whatever the file's import setting says.
func play_music(stream: AudioStream, volume_db := 0.0, fade := 1.0, from := 0.0, loop := true) -> AudioStreamPlayer:
	if stream == null:
		stop_music(fade)
		return null
	if music_player and is_instance_valid(music_player) and music_player.stream == stream and music_player.playing:
		_fade(music_player, volume_db, fade)
		return music_player
	stop_music(fade)
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.stream = stream
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	if loop:
		p.finished.connect(p.play)
	p.volume_db = -60.0 if fade > 0.0 else volume_db
	p.play(from)
	if fade > 0.0:
		_fade(p, volume_db, fade)
	music_player = p
	return p


## Fades the music out and frees it. fade 0 cuts it dead.
func stop_music(fade := 1.0) -> void:
	if music_player == null or not is_instance_valid(music_player):
		music_player = null
		return
	var p := music_player
	music_player = null
	_fade_out_and_free(p, fade)


## Fades the music down and pauses it where it is; resume_music picks it back up from there.
func pause_music(fade := 0.4) -> void:
	if music_player == null or not is_instance_valid(music_player):
		return
	var p := music_player
	p.set_meta("resume_db", p.volume_db if not p.has_meta("resume_db") else p.get_meta("resume_db"))
	if _music_tw:
		_music_tw.kill()
	if fade <= 0.0:
		p.stream_paused = true
		return
	_music_tw = create_tween()
	_music_tw.tween_property(p, "volume_db", -60.0, fade)
	_music_tw.tween_callback(func() -> void: p.stream_paused = true)


func resume_music(fade := 0.6) -> void:
	if music_player == null or not is_instance_valid(music_player):
		return
	var p := music_player
	var db: float = p.get_meta("resume_db", p.volume_db)
	p.remove_meta("resume_db")
	if _music_tw:
		_music_tw.kill()
	p.stream_paused = false
	_fade(p, db, fade)


func is_music_playing() -> bool:
	return music_player != null and is_instance_valid(music_player) and music_player.playing and not music_player.stream_paused


## Drops the whole Music bus (so old-style music players too) under dialogue, and brings it back.
func duck_music(on: bool, amount_db := DUCK_DB, time := -1.0) -> void:
	var target := amount_db if on else 0.0
	if time < 0.0:
		time = 0.25 if on else 0.8
	if _duck_tw:
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.tween_method(func(v: float) -> void:
		_duck_db = v
		_apply("Music"), _duck_db, target, time)


# ---------------------------------------------------------------- ambience

## One looping background bed (wind, flies, a hum). Crossfades like play_music.
func play_ambience(stream: AudioStream, volume_db := 0.0, fade := 1.0) -> AudioStreamPlayer:
	if ambience_player and is_instance_valid(ambience_player) and ambience_player.stream == stream and ambience_player.playing:
		_fade(ambience_player, volume_db, fade)
		return ambience_player
	stop_ambience(fade)
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.bus = "Ambience"
	p.stream = stream
	add_child(p)
	p.finished.connect(p.play)
	p.volume_db = -60.0 if fade > 0.0 else volume_db
	p.play()
	if fade > 0.0:
		_fade(p, volume_db, fade)
	ambience_player = p
	return p


func stop_ambience(fade := 1.0) -> void:
	if ambience_player and is_instance_valid(ambience_player):
		_fade_out_and_free(ambience_player, fade)
	ambience_player = null


# ---------------------------------------------------------------- one-shot sounds

## Fire-and-forget sound. bus "" means pick it from the file (see bus_for_stream).
## pitch_jitter 0.05 means a random pitch within ±5%, so repeated hits don't sound identical.
## Keeps playing through a pause (menus, freezes) when always is true.
func play_sfx(stream: AudioStream, volume_db := 0.0, pitch := 1.0, bus := "", pitch_jitter := 0.0, always := false) -> AudioStreamPlayer:
	if stream == null or _too_soon(stream):
		return null
	var p := _free_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	p.bus = bus if bus != "" else bus_for_stream(stream)
	p.process_mode = Node.PROCESS_MODE_ALWAYS if always else Node.PROCESS_MODE_PAUSABLE
	p.play()
	return p


## The same, but placed in the 2D world (quieter and panned with distance from the camera).
## Freed when it finishes, or when `parent` (the current scene by default) goes away.
func play_sfx_at(stream: AudioStream, position: Vector2, volume_db := 0.0, pitch := 1.0, parent: Node = null) -> AudioStreamPlayer2D:
	if stream == null or _too_soon(stream):
		return null
	if parent == null:
		parent = get_tree().current_scene
	if parent == null:
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.bus = bus_for_stream(stream)
	parent.add_child(p)
	p.global_position = position
	p.finished.connect(p.queue_free)
	p.play()
	return p


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	# all busy: reuse the one that's been going longest
	var oldest := _pool[0]
	for p in _pool:
		if p.get_playback_position() > oldest.get_playback_position():
			oldest = p
	oldest.stop()
	return oldest


func _too_soon(stream: AudioStream) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var times: Array = _recent.get(stream, [])
	times = times.filter(func(t: float) -> bool: return now - t < SAME_SOUND_WINDOW)
	if times.size() >= SAME_SOUND_MAX:
		_recent[stream] = times
		return true
	times.append(now)
	_recent[stream] = times
	return false


## Silences the pooled sounds, the music and the ambience (old-style players in scenes stop with their scene).
func stop_all(fade := 0.0) -> void:
	stop_music(fade)
	stop_ambience(fade)
	for p in _pool:
		p.stop()


# ---------------------------------------------------------------- helpers

func _fade(p: AudioStreamPlayer, db: float, time: float) -> void:
	if p == music_player and _music_tw:
		_music_tw.kill()
	if time <= 0.0:
		p.volume_db = db
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, time)
	if p == music_player:
		_music_tw = tw


func _fade_out_and_free(p: AudioStreamPlayer, time: float) -> void:
	if p.finished.is_connected(p.play):
		p.finished.disconnect(p.play)
	if time <= 0.0:
		p.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -60.0, time)
	tw.tween_callback(p.queue_free)
