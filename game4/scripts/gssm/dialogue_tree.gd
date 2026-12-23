extends Node
## Branching conversations, read from data/dialogue/<id>.json (one file per tree, so they can be
## written and edited apart from the scene code).
##
## A tree is {"speaker", "nodes": {id: node}}. The conversation starts at "root".
## A node:
##   "lines":   [[speaker, text], ...]        said first ("player" is the leader). A speaker written
##                                            "ben/sanjeev" is the first of them who isn't leading,
##                                            and "{leader}" in a line is the leader's name
##   "options": [{"id", "text", "to"}, ...]  what the leader can say next; "to" is the node it leads
##                                            to (defaults to the option's own id); "if": [flags]
##                                            shows it only once any of those flags is set
##   "trim":    [id, ...]                     prune those branches: an option is gone for good once
##                                            its id or the node it leads to starts with a trimmed
##                                            id ("A" takes A, AA, AAB...)
##   "busy":    "line"                        from now on talking to them only gets this line
##   "event":   "name"                        ends the talk and hands this to the scene (a fight...)
##   "suspense": true                         the sound cuts out, the first line types out slowly
## A node without options (or whose options are all pruned) ends the conversation.
## An option whose node only leads to pruned options is pruned too.
## Pruning and "busy" are saved as flags: talk/<tree>/trim/<id>, talk/<tree>/busy. Every node
## reached sets talk/<tree>/seen/<node> (another tree's "if" can ask for it).

const CHOICE_BOX := preload("res://scripts/ui/choice_box.gd")
const RISER := preload("res://assets/sfx/tv_static.wav")   # analog TV static creeping in

var level: Node
var tree_id := ""
var tree: Dictionary = {}


static func load_tree(id: String) -> Dictionary:
	var f := FileAccess.open("res://data/dialogue/%s.json" % id, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else {}


## Plays the conversation; returns the event that ended it ("" for a plain goodbye).
func run(id: String) -> String:
	tree_id = id
	tree = load_tree(id)
	if tree.is_empty():
		push_error("no dialogue tree " + id)
		return ""
	var busy := _busy_line()
	if busy != "":
		await level.say_lines([[String(tree["speaker"]), busy]])
		return ""
	var at := "root"
	while true:
		var node: Dictionary = tree["nodes"].get(at, {})
		RPG.set_flag("talk/%s/seen/%s" % [tree_id, at])
		var lines := _for_leader(node.get("lines", []))
		if node.get("suspense", false) and not lines.is_empty():
			await _suspense(lines[0])
			await level.say_lines(lines.slice(1))
			_music(true)
		else:
			await level.say_lines(lines)
		for t in node.get("trim", []):
			RPG.set_flag("talk/%s/trim/%s" % [tree_id, t])
		if node.has("busy"):
			RPG.set_flag("talk/%s/busy" % tree_id)
		if node.has("event"):
			Game.log_beat("talk %s: %s -> event %s" % [tree_id, at, node["event"]])
			return String(node["event"])
		var opts := open_options(node)
		if opts.is_empty():
			return ""
		var texts: Array = []
		for o: Dictionary in opts:
			texts.append(o["text"])
		var box = CHOICE_BOX.new()
		level.add_child(box)
		var pick: int = await box.choose(texts)
		var o: Dictionary = opts[pick]
		Game.log_beat("talk %s: %s" % [tree_id, o["id"]])
		at = String(o.get("to", o["id"]))
		await get_tree().process_frame
	return ""


## "suspense": the background sound cuts out and the first line types out slowly (no skipping)
## while a riser builds; the sound comes back after the node's last line.
func _suspense(line: Array) -> void:
	_music(false)
	var box = level._talk_box
	var cps: float = box.chars_per_second
	box.chars_per_second = 0.9
	box.locked = true
	var riser := AudioStreamPlayer.new()
	riser.stream = RISER
	riser.volume_db = -8.0
	level.add_child(riser)
	riser.play()
	var done := {"v": false}
	var say := func() -> void:
		await level.say_lines([line])
		done["v"] = true
	say.call()
	while box.typing():
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	box.locked = false
	box.chars_per_second = cps
	while not done["v"]:
		await get_tree().process_frame
	var tw := riser.create_tween()
	tw.tween_property(riser, "volume_db", -40.0, 0.6)
	tw.tween_callback(riser.queue_free)


func _music(on: bool) -> void:
	var amb: AudioStreamPlayer = level._amb
	if amb == null:
		return
	var tw := amb.create_tween()
	tw.tween_property(amb, "volume_db", level._amb_db if on else -60.0, 0.4 if on else 0.25)


## The lines as this leader hears them: "ben/sanjeev" becomes the first of those who isn't the
## leader, and "{leader}" in the text becomes the leader's name (Ben, Sanjeev, Joseph).
func _for_leader(raw: Array) -> Array:
	var lead := String(level.player.id)
	var lead_name := String(Game.PARTY_INFO.get(lead, {"name": lead})["name"]).capitalize()
	var out: Array = []
	for l: Array in raw:
		var line := l.duplicate()
		var who := String(line[0])
		if "/" in who:
			var picks := who.split("/")
			who = picks[picks.size() - 1]
			for p: String in picks:
				if p != lead:
					who = p
					break
			line[0] = who
		line[1] = String(line[1]).replace("{leader}", lead_name)
		out.append(line)
	return out


func _busy_line() -> String:
	if not RPG.has_flag("talk/%s/busy" % tree_id):
		return ""
	for n: Dictionary in tree["nodes"].values():
		if n.has("busy"):
			return String(n["busy"])
	return ""


func trimmed(id: String) -> bool:
	for f: String in RPG.flags:
		var pre := "talk/%s/trim/" % tree_id
		if f.begins_with(pre) and id.begins_with(f.trim_prefix(pre)):
			return true
	return false


## The node's options that are still there.
func open_options(node: Dictionary, depth := 0) -> Array:
	var out: Array = []
	for o: Dictionary in node.get("options", []):
		var to := String(o.get("to", o["id"]))
		if trimmed(String(o["id"])) or trimmed(to):
			continue
		if o.has("if") and not (o["if"] as Array).any(func(f: String) -> bool: return RPG.has_flag(f)):
			continue
		var next: Dictionary = tree["nodes"].get(to, {})
		# a branch whose every option is pruned is pruned too (unless it says something itself
		# and ends there)
		if depth < 8 and not next.get("options", []).is_empty() and open_options(next, depth + 1).is_empty():
			continue
		out.append(o)
	return out
