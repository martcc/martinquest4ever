extends SceneTree
## Headless check of the audio manager: godot --headless --path game4 -s res://scripts/dev/audio_check.gd
## Lists which bus every sound file lands on, then tests routing, music crossfades, ducking and volumes.

var fails := 0

func _ok(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _files(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["wav", "ogg", "mp3"]:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if d != "_source":
			_files(dir.path_join(d), out)


func _run() -> void:
	await process_frame
	var A = root.get_node("Audio")
	print("buses:")
	for i in AudioServer.bus_count:
		print("  ", AudioServer.get_bus_name(i), " -> ", AudioServer.get_bus_send(i))
	for b in ["Music", "SFX", "Voice", "Ambience", "UI"]:
		_ok(AudioServer.get_bus_index(b) != -1, "bus " + b)
	var files: Array = []
	_files("res://assets", files)
	var by := {}
	for f in files:
		var bus: String = A.bus_for_stream(load(f))
		by[bus] = by.get(bus, []) + [f.get_file()]
	for bus in by:
		print(bus, " (", by[bus].size(), "): ", ", ".join(by[bus]))
	# old-style player gets routed
	var p := AudioStreamPlayer.new()
	root.add_child(p)
	p.stream = load("res://assets/audio/stage1.mp3")
	await process_frame
	await process_frame
	_ok(p.bus == &"Music", "old-style music player routed to Music (got %s)" % p.bus)
	var q := AudioStreamPlayer.new()
	q.bus = "Voice"
	q.stream = load("res://assets/sfx/hit.wav")
	root.add_child(q)
	await process_frame
	await process_frame
	_ok(q.bus == &"Voice", "explicit bus left alone")
	# music API
	var m1 = A.play_music(load("res://assets/audio/stage1.mp3"), -3.0, 0.2)
	_ok(A.music_player == m1 and m1.playing, "play_music starts")
	var same = A.play_music(load("res://assets/audio/stage1.mp3"), -3.0, 0.2)
	_ok(same == m1, "same track isn't restarted")
	var m2 = A.play_music(load("res://assets/audio/what_is_left.ogg"), 0.0, 0.2)
	_ok(m2 != m1 and A.music_player == m2, "crossfade to new track")
	await create_timer(0.4).timeout
	_ok(not is_instance_valid(m1), "old track freed after fade")
	_ok(absf(m2.volume_db) < 0.5, "new track faded up (%.1f dB)" % m2.volume_db)
	A.pause_music(0.1)
	await create_timer(0.3).timeout
	_ok(m2.stream_paused, "pause_music")
	A.resume_music(0.1)
	await create_timer(0.3).timeout
	_ok(not m2.stream_paused and absf(m2.volume_db) < 0.5, "resume_music back to volume")
	A.duck_music(true, -9.0, 0.05)
	await create_timer(0.2).timeout
	var mi := AudioServer.get_bus_index("Music")
	_ok(absf(AudioServer.get_bus_volume_db(mi) + 9.0) < 0.5, "duck drops Music bus 9 dB")
	A.duck_music(false, 0.0, 0.05)
	await create_timer(0.2).timeout
	_ok(absf(AudioServer.get_bus_volume_db(mi)) < 0.5, "unduck")
	A.stop_music(0.0)
	await process_frame
	_ok(A.music_player == null, "stop_music")
	# sfx pool + same-sound limit
	var hit = load("res://assets/sfx/hit.wav")
	var n := 0
	for i in 6:
		if A.play_sfx(hit) != null:
			n += 1
	_ok(n == 3, "same sound capped at 3 per frame (got %d)" % n)
	# volume save
	A.set_volume("Music", 0.5)
	_ok(absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.5)) < 0.1, "set_volume applies")
	var cfg := ConfigFile.new()
	cfg.load(A.SETTINGS_PATH)
	_ok(is_equal_approx(float(cfg.get_value("audio", "music_volume", 0)), 0.5), "volume saved")
	A.set_volume("Music", 1.0)
	print("FAILS: ", fails)
	quit(1 if fails else 0)
