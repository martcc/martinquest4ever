extends Node
## Chapter 1 RPG state, autoloaded as "RPG": the stat sheets (data/rpg_stats.json), the bag
## (items and silver), what has been looted or found, battles won, and where in the GSSM the party
## is. Saved to its own file next to the main save.

const SAVE_PATH := "user://rpg.cfg"
const AUTOPILOT_SAVE_PATH := "user://rpg_autopilot.cfg"
const STATS_PATH := "res://data/rpg_stats.json"
const LEVEL_PATH := "res://data/gssm_level.json"

var stats: Dictionary = {}
var level: Dictionary = {}

## Item name -> count. Silver is kept separately.
var items: Dictionary = {}
var silver := 0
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
	items = {}
	silver = 0
	flags = {}
	area = ""
	area_x = 0.0
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("bag", "items", items)
	cfg.set_value("bag", "silver", silver)
	cfg.set_value("world", "flags", flags)
	cfg.set_value("world", "area", area)
	cfg.set_value("world", "x", area_x)
	cfg.save(_path())


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_path()) != OK:
		return
	items = cfg.get_value("bag", "items", {})
	silver = cfg.get_value("bag", "silver", 0)
	flags = cfg.get_value("world", "flags", {})
	area = cfg.get_value("world", "area", "")
	area_x = cfg.get_value("world", "x", 0.0)


func _path() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autopilot="):
			return AUTOPILOT_SAVE_PATH
	return SAVE_PATH
