extends SceneTree
## Dev only: puts every one of Mary's prologue lines (data/prologue_dialogue.json) into the
## prologue's dialogue box and lists the ones that don't fit inside it.
##   godot --path game4 -s res://scripts/dev/prologue_fit_check.gd


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/prologue_dialogue.json"))
	var box: CanvasLayer = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	root.add_child(box)
	await process_frame
	var text: Label = box.get_node("Box/Panel/Text")
	var panel: Control = box.get_node("Box/Panel")
	var bad := 0
	var n := 0
	for k: String in d:
		if not (d[k] is Array):
			continue
		for line in d[k]:
			var s := String(line.get("text", "")) if line is Dictionary else String(line)
			if s == "":
				continue
			n += 1
			text.text = s
			text.size = Vector2(680, 122)
			await process_frame
			var h := text.get_minimum_size().y
			var bottom := text.position.y + maxf(h, text.size.y)
			if h > 122 or bottom > panel.size.y:
				bad += 1
				print("TOO LONG (%d px of 122): %s | %s" % [h, k, s])
	print("prologue lines checked %d, too long %d" % [n, bad])
	quit()
