extends SceneTree
## Dev only: the blue room after the goblin ambush, filmed: untying the leader (the third one walks
## along), the sack coming back in the YOU GOT box, and the mother goblin's lines inside the fight.
##   godot --path game4 -s res://scripts/dev/blue_room_after_shot.gd -- --shots=DIR [--who=sanjeev] [--not-robbed]
## (--not-robbed: nothing was stolen at the nurse's cot, so the sack is empty)
var out := "/tmp"
var who := "sanjeev"


func _initialize() -> void:
	_go.call_deferred()


func _tap() -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventAction.new()
	r.action = &"interact"
	Input.parse_input_event(r)


func _go() -> void:
	var robbed := true
	for a in OS.get_cmdline_user_args():
		if a == "--not-robbed":
			robbed = false
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--who="):
			who = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	var rpg := root.get_node("RPG")
	rpg.set_flag("goblins/away_" + who)
	rpg.set_flag("dirt_tunnel/thief")
	rpg.set_flag("blue_room/ambush")
	rpg.add_item("Arrow", 6)
	rpg.add_item("Small Health Potion", 2)
	if robbed:
		rpg.set_flag("nurse/robbed")
		rpg.steal_bag()
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("blue_room", 1500.0)
	await create_timer(1.0).timeout
	if lvl._story == null:
		lvl._story = lvl.SAC_STORY.new()
		lvl._story.level = lvl
		lvl.add_child(lvl._story)
	lvl._begin()
	lvl._story._after_ambush(who)
	# film: a frame every 0.2 s; tap through talk every 1.2 s
	var i := 0
	var t := 0.0
	while i < 260:
		await create_timer(0.2).timeout
		t += 0.2
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, i], 0.8)
		i += 1
		if fmod(t, 1.2) < 0.21:
			_tap()
	quit()
