extends SceneTree
## Dev only: puts every line of text found in the game's data and scripts (a list made by a helper,
## --lines=FILE: [{"src", "s"}]) into the speech box and lists the ones that don't fit its 3 lines.
##   godot --path game4 -s res://scripts/dev/talk_fit_check.gd -- --lines=FILE --out=FILE


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var src := ""
	var dst := "/tmp/talk_fit.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lines="):
			src = a.get_slice("=", 1)
		if a.begins_with("--out="):
			dst = a.get_slice("=", 1)
	var lines: Array = JSON.parse_string(FileAccess.get_file_as_string(src))
	var tb: CanvasLayer = load("res://scripts/ui/talk_box.gd").new()
	root.add_child(tb)
	await process_frame
	var rt: RichTextLabel = tb._text
	var f := FileAccess.open(dst, FileAccess.WRITE)
	var bad := 0
	for e: Dictionary in lines:
		var s := String(e["s"])
		rt.text = s.replace("[b]", "[color=#f2c15a]").replace("[/b]", "[/color]")
		rt.visible_characters = -1
		tb._box.visible = true
		await process_frame
		var h := rt.get_content_height()
		if h > rt.size.y:
			bad += 1
			f.store_line("%d lines (%d px in %d)|%s|%s" % [rt.get_line_count(), h, int(rt.size.y), e["src"], s])
	f.store_line("checked %d, too long %d" % [lines.size(), bad])
	f.close()
	quit()
