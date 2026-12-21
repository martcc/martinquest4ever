extends Node
## Chapter 1 RPG state, autoloaded as "RPG": the stat sheets (data/rpg_stats.json), the bag
## (items and silver), each party member's level, XP and the stat points they've put in, what has
## been looted or found, battles won, and where in the GSSM the party is. Saved inside the one
## save file with everything else (Game.save / Game.load_save_file).

## Older builds saved this part in its own file; it's read once if the main save has no RPG part.
const OLD_SAVE_PATH := "user://rpg.cfg"
const STATS_PATH := "res://data/rpg_stats.json"
const LEVEL_PATH := "res://data/gssm_level.json"

var stats: Dictionary = {}
var level: Dictionary = {}

## Item name -> count. Silver is kept separately.
var items: Dictionary = {}
var silver := 0
## Party member id -> {"level", "xp", "points" (not spent yet), "spent": {stat: points}}.
var progress: Dictionary = {}
const STATS := ["hp", "atk", "def", "spd", "mana", "stamina"]
const STAT_NAMES := {"hp": "HP", "atk": "ATTACK", "def": "DEFENSE", "spd": "SPEED", "mana": "MANA", "stamina": "STAMINA"}
## "area/thing" ids that are done: looted, found, battles won, checks passed.
var flags: Dictionary = {}
## Where the party is ("" = not started: the level opens at its start).
var area := ""
var area_x := 0.0


func _ready() -> void:
	stats = _read_json(STATS_PATH)
	level = _read_json(LEVEL_PATH)
	_load()


func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("can't read " + path)
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return data if data is Dictionary else {}


func member(id: String) -> Dictionary:
	return stats["party"][id]


func _prog(id: String) -> Dictionary:
	if not progress.has(id):
		progress[id] = {"level": 1, "xp": 0, "points": 0, "spent": {}}
	return progress[id]


func level_of(id: String) -> int:
	return int(_prog(id)["level"])


func xp_of(id: String) -> int:
	return int(_prog(id)["xp"])


func points_of(id: String) -> int:
	return int(_prog(id)["points"])


func spent_of(id: String, stat: String) -> int:
	return int(_prog(id)["spent"].get(stat, 0))


## A stat with the points put in. extra = points not confirmed yet (the level-up page preview).
func stat(id: String, key: String, extra := 0) -> int:
	var per: int = int(stats["leveling"]["per_point"][key])
	return int(member(id)[key]) + (spent_of(id, key) + extra) * per


## XP needed for the next level (total), or -1 at the cap.
func xp_next(id: String) -> int:
	var table: Array = stats["leveling"]["xp_for_level"]
	var lv := level_of(id)
	return int(table[lv - 1]) if lv - 1 < table.size() else -1


## XP at the start of the current level, for the bar.
func xp_floor(id: String) -> int:
	var table: Array = stats["leveling"]["xp_for_level"]
	var lv := level_of(id)
	return 0 if lv <= 1 else int(table[lv - 2])


## Gives every party member xp; returns the ids that levelled up.
func give_xp(amount: int) -> Array[String]:
	var up: Array[String] = []
	for id: String in stats["party"]:
		var p := _prog(id)
		p["xp"] = int(p["xp"]) + amount
		while xp_next(id) > 0 and int(p["xp"]) >= xp_next(id):
			p["level"] = int(p["level"]) + 1
			p["points"] = int(p["points"]) + int(stats["leveling"]["points_per_level"])
			if not up.has(id):
				up.append(id)
	save()
	return up


## Puts points into stats: plan = {stat: points}. Returns false if there aren't enough.
func spend(id: String, plan: Dictionary) -> bool:
	var p := _prog(id)
	var total := 0
	for k in plan:
		total += int(plan[k])
	if total > int(p["points"]) or total <= 0:
		return false
	for k in plan:
		p["spent"][k] = int(p["spent"].get(k, 0)) + int(plan[k])
	p["points"] = int(p["points"]) - total
	save()
	return true


func any_level_up() -> bool:
	for id: String in stats["party"]:
		if points_of(id) > 0:
			return true
	return false


## The bio line for where the story is: the last entry whose flag is set (or has none).
func bio(id: String) -> String:
	var text := ""
	for b: Dictionary in member(id).get("bio", []):
		if b["flag"] == "" or has_flag(b["flag"]):
			text = b["text"]
	return text


## Skill bonus from the sheet ("perception", "investigation").
func skill(id: String, skill_name: String) -> int:
	return int(member(id)["skills"].get(skill_name, 0))


func has_flag(id: String) -> bool:
	return flags.has(id)


func set_flag(id: String) -> void:
	flags[id] = true
	save()


func add_item(item_name: String, count := 1) -> void:
	if item_name == "Silver":
		silver += count
	else:
		items[item_name] = int(items.get(item_name, 0)) + count
	save()


func use_item(item_name: String) -> bool:
	var n := int(items.get(item_name, 0))
	if n <= 0:
		return false
	if n == 1:
		items.erase(item_name)
	else:
		items[item_name] = n - 1
	save()
	return true


func set_place(area_id: String, x: float) -> void:
	area = area_id
	area_x = x
	save()


## Fresh chapter: empty bag, nothing found, back at the start.
func reset() -> void:
	clear()
	save()


## Same as reset() without writing the save (the caller saves).
func clear() -> void:
	items = {}
	silver = 0
	progress = {}
	flags = {}
	area = ""
	area_x = 0.0


func save() -> void:
	Game.save()


func write_to(cfg: ConfigFile) -> void:
	cfg.set_value("bag", "items", items)
	cfg.set_value("bag", "silver", silver)
	cfg.set_value("party", "progress", progress)
	cfg.set_value("world", "flags", flags)
	cfg.set_value("world", "area", area)
	cfg.set_value("world", "x", area_x)


func read_from(cfg: ConfigFile) -> void:
	items = cfg.get_value("bag", "items", {})
	silver = cfg.get_value("bag", "silver", 0)
	progress = cfg.get_value("party", "progress", {})
	flags = cfg.get_value("world", "flags", {})
	area = cfg.get_value("world", "area", "")
	area_x = cfg.get_value("world", "x", 0.0)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Game.save_path()) == OK and cfg.has_section("bag"):
		read_from(cfg)
	elif not Game.autopilot and cfg.load(OLD_SAVE_PATH) == OK:
		read_from(cfg)
