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
## Rounds loaded in Greyson's pistol (the security office's gun safe gives 2). Not a bag item of its own:
## the pistol just reads PISTOL (n), or PISTOL (EMPTY) with none.
var pistol_rounds := 0
## What the goblin took off the party while they slept in the nurse's office (item -> count, and
## "Silver"), to get back from him later.
var stolen: Dictionary = {}
## Each party member has one item slot: member id -> the item they wear ("equip": true items, like the
## Crown of the Mother Goblin). An item's "special" (in rpg_stats.json) is the SPECIAL its wearer gets
## in fights.
var equipped: Dictionary = {}
## Sanjeev's spells: the ones learned past his starting ones (bought from Dr. Godwin: an item with a
## "spell" move in rpg_stats.json), and the ones he's prepared (at most spell_slots, picked after a
## long rest). Only prepared spells show in fights. Empty prepared = his first spell_slots spells.
var spells_learned: Array = []
## How many of each item you've bought from each shop: "<shop id>/<item>" -> count. A shop's goods can
## have a limit (a 3rd number in its "shop" entry, data/gssm_level.json); once you've bought that many
## it's SOLD OUT for good (Martin, 2026-12-28: "only 1 Hennessy ... 1 banana as well").
var shop_bought: Dictionary = {}
var spells_prepared: Array = []
## Party member id -> {"level", "xp", "points" (not spent yet), "spent": {stat: points}}.
var progress: Dictionary = {}
## Six stats, in points (0 to 20 each), in the order the stat shape draws them: red HP and DEFENSE,
## green ATTACK and STAMINA, blue INTELLECT and MANA.
const STATS := ["hp", "def", "atk", "stamina", "int", "mana"]
const STAT_NAMES := {"hp": "HP", "atk": "ATTACK", "def": "DEFENSE", "int": "INTELLECT", "mana": "MANA", "stamina": "STAMINA"}
const MAX_POINTS := 20
## Ben's starting arrows (given once, on a new game or the first load of an older save).
const START_ARROWS := 3
## Kirtinator (Joseph's cyborg, from the floor 3 lab). Once he's online, he shares Joseph's card (Martin,
## 2026-12-26), which gets a 3rd bar under STAMINA and MANA: POWER, what Kirtinator's moves spend. It never
## comes back by itself: a Power Cell used on the party puts KIRTI_CELL back, a long rest fills it. {"charge"}
var kirti_state: Dictionary = {}
const KIRTI_FLAG := "lounge3/kirtinator"
const KIRTI_POWER := 4     # POWER cells (chunks) to start
const KIRTI_CELL := 1
## "area/thing" ids that are done: looted, found, battles won, checks passed.
var flags: Dictionary = {}
## Who's in the party (Martin, 2026-12-28): once Martin joins he is the leader for good, the one
## you walk as, and the only member who always has to be in the party. Everyone else who has
## joined can be in the active party or on the bench, swapped in the TAB menu's PARTY tab.
## Before he joins (all of Chapter 1) the party is Game.PARTY and the player's pick leads, as before.
const LEADER := "martin"
## Fighting party size once Martin leads: him plus up to three (the menu's four rows).
const MAX_ACTIVE := 4
## Ids from "joining" in rpg_stats.json that the story has brought in (join()), in the order they came.
var joined: Array = []
## The active party once Martin leads: Martin first, then the others in their row order. Everyone
## else who has joined is on the bench.
var lineup: Array = []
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
	if not stats["party"].has(id) and stats.get("joining", {}).has(id):
		return stats["joining"][id]   # joins later in the story (Martin)
	return stats["party"][id]


# ------------------------------------------------------------------ who's in the party

## Everyone who has joined, benched or not: Chapter 1's three, then whoever join() brought in.
## Story level ups, XP and long rests go to all of them, so nobody falls behind on the bench.
func members() -> Array:
	var out: Array = []
	for id: String in stats["party"]:
		out.append(id)
	for id: String in joined:
		if not out.has(id):
			out.append(id)
	return out


## True once Martin has joined: from then on he leads and can't leave the party.
func martin_leads() -> bool:
	return joined.has(LEADER)


## Who fights and walks together, leader first. Before Martin joins: Game.PARTY (Chapter 1).
func active_party() -> Array:
	if not martin_leads():
		return Game.PARTY.duplicate()
	var out: Array = [LEADER]
	var all := members()
	for id: String in lineup:
		if id != LEADER and all.has(id) and not out.has(id) and out.size() < MAX_ACTIVE:
			out.append(id)
	return out


## Who has joined but isn't in the active party.
func bench() -> Array:
	var on := active_party()
	return members().filter(func(id: String) -> bool: return not on.has(id))


## Is this member in the active party right now? For dialogue and scenes that change with who
## you brought. (Chapter 1: Joseph, Sanjeev and Ben always are; Martin isn't until he joins.)
func in_party(id: String) -> bool:
	return active_party().has(id)


## A {"if": [...], "unless": [...]} block's condition (see level.gd say_lines).
func party_fits(block: Dictionary) -> bool:
	for id: String in block.get("if", []):
		if not in_party(id):
			return false
	for id: String in block.get("unless", []):
		if in_party(id):
			return false
	return true


## False for a party member who has joined but is on the bench (they aren't there to say it).
## Anyone else (NPCs, enemies, "player", Chapter 1) always can.
func can_speak(who: String) -> bool:
	if not martin_leads() or not members().has(who):
		return true
	return in_party(who)


## The story brings someone in (an id from "joining"). Martin joining makes him the leader, with
## the first three of everyone else beside him; anyone after him goes into the party if there's
## room, or onto the bench.
func join(id: String) -> void:
	if not joined.has(id):
		joined.append(id)
	if id == LEADER:
		var rest_of: Array = members().filter(func(m: String) -> bool: return m != LEADER)
		lineup = [LEADER] + rest_of.slice(0, MAX_ACTIVE - 1)
		Game.player_character = LEADER
	elif martin_leads() and active_party().size() < MAX_ACTIVE and not lineup.has(id):
		lineup = active_party() + [id]
	save()


## Puts who into the party in place of out ("" = an empty row). Martin can't be swapped out.
## Returns false if that isn't allowed.
func swap_member(out: String, who: String) -> bool:
	if not martin_leads() or out == LEADER or who == LEADER:
		return false
	var on := active_party()
	if who != "" and (on.has(who) or not members().has(who)):
		return false
	if out != "" and not on.has(out):
		return false
	if out == "":
		if who == "" or on.size() >= MAX_ACTIVE:
			return false
		on.append(who)
	elif who == "":
		on.erase(out)          # to the bench, leaving the row empty
	else:
		on[on.find(out)] = who
	lineup = on
	save()
	return true


func _prog(id: String) -> Dictionary:
	if not progress.has(id):
		# everyone starts at level 0: levels come from story moments (Coach's level up makes it 1)
		progress[id] = {"level": 0, "xp": 0, "points": 0, "spent": {}}
	return progress[id]


func level_of(id: String) -> int:
	return int(_prog(id)["level"])


func xp_of(id: String) -> int:
	return int(_prog(id)["xp"])


func points_of(id: String) -> int:
	return int(_prog(id)["points"])


func spent_of(id: String, stat: String) -> int:
	return int(_prog(id)["spent"].get(stat, 0))


## A stat's points: the sheet's starting points plus the ones put in, never over 20.
## extra = points not confirmed yet (the level-up page preview).
func stat(id: String, key: String, extra := 0) -> int:
	return mini(MAX_POINTS, int(member(id).get(key, 0)) + spent_of(id, key) + extra)


## A stat this character is locked out of (the sheet's "locked" list, like Ben's MANA): its bar
## is 0 and no points can go in.
func locked(id: String, key: String) -> bool:
	return (stats["party"].get(id, {}).get("locked", []) as Array).has(key)


## A character's HP / MANA / STAMINA bar: pool() of their points, or 0 if they're locked out.
func pool_of(id: String, key: String, extra := 0) -> int:
	return 0 if locked(id, key) else pool(stat(id, key, extra))


## HP, MANA and STAMINA bars from points: 2 + 2 per point (40 at 19), and 50 at 20.
static func pool(points: int) -> int:
	return 50 if points >= MAX_POINTS else 2 + 2 * maxi(0, points)


## ATTACK / INTELLECT damage multiplier: x1 at 0, +0.1 per point, x3 at 20.
static func power_mult(points: int) -> float:
	return 1.0 + 0.1 * clampi(points, 0, MAX_POINTS)


## DEFENSE: share of damage taken off. 2% at 0, +2% per point (40% at 19), and 50% at 20.
static func defense_cut(points: int) -> float:
	return 0.5 if points >= MAX_POINTS else 0.02 + 0.02 * maxi(0, points)


## What a stat's points come to, for menus: "8 HP", "x1.3", "8%".
static func stat_text(key: String, points: int) -> String:
	match key:
		"hp":
			return "%d HP" % pool(points)
		"mana", "stamina":
			return "%d" % pool(points)
		"atk", "int":
			return "x%.1f" % power_mult(points)
		"def":
			return "%d%%" % int(round(defense_cut(points) * 100.0))
	return str(points)


## MANA left: it carries over between fights and only a long rest or a potion brings it back
## (progress[id]["mana_used"] is what's been spent since).
func mana_now(id: String) -> int:
	var full := pool_of(id, "mana")
	return clampi(full - int(_prog(id).get("mana_used", 0)), 0, full)


func set_mana(id: String, value: int) -> void:
	_prog(id)["mana_used"] = maxi(0, pool_of(id, "mana") - value)
	save()


## STAMINA left: carries over between fights too (progress[id]["sta_used"]). After a fight you get back
## half of what's missing (rounded up, battle.gd); a long rest fills it.
func sta_now(id: String) -> int:
	var full := pool(stat(id, "stamina"))
	return clampi(full - int(_prog(id).get("sta_used", 0)), 0, full)


func set_stamina(id: String, value: int) -> void:
	var full := pool(stat(id, "stamina"))
	_prog(id)["sta_used"] = clampi(full - value, 0, full)
	save()


## HP left: carries over between fights and outside them (progress[id]["hp_lost"]), with no
## recovery after a fight; only potions and a long rest fill it. Never below 1 out of a fight.
func hp_now(id: String) -> int:
	var full := pool(stat(id, "hp"))
	return clampi(full - int(_prog(id).get("hp_lost", 0)), 1, full)


func set_hp(id: String, value: int) -> void:
	var full := pool(stat(id, "hp"))
	_prog(id)["hp_lost"] = clampi(full - value, 0, full - 1)
	save()


## Long rest: everyone's HP, MANA and STAMINA back to full (and Joseph + Kirtinator's POWER).
func rest() -> void:
	for id: String in members():
		_prog(id)["mana_used"] = 0
		_prog(id)["hp_lost"] = 0
		_prog(id)["sta_used"] = 0
	kirti_state["charge"] = KIRTI_POWER
	save()


## XP needed for the next level (total), or -1 at the cap.
func xp_next(id: String) -> int:
	var table: Array = stats["leveling"]["xp_for_level"]
	var lv := level_of(id)
	if lv < 1:
		return 0
	return int(table[lv - 1]) if lv - 1 < table.size() else -1


## XP at the start of the current level, for the bar.
func xp_floor(id: String) -> int:
	var table: Array = stats["leveling"]["xp_for_level"]
	var lv := level_of(id)
	return 0 if lv <= 1 else int(table[lv - 2])


## A story moment: everyone in the party goes up one level and gets points to spend.
func level_up_all() -> void:
	for id: String in members():
		var p := _prog(id)
		p["level"] = int(p["level"]) + 1
		p["points"] = int(p["points"]) + int(stats["leveling"]["points_per_level"])
	save()


## Gives every party member xp; returns the ids that levelled up.
func give_xp(amount: int) -> Array[String]:
	var up: Array[String] = []
	for id: String in members():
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
		if stat(id, k) + int(plan[k]) > MAX_POINTS or (locked(id, k) and int(plan[k]) > 0):
			return false
	if total > int(p["points"]) or total <= 0:
		return false
	for k in plan:
		p["spent"][k] = int(p["spent"].get(k, 0)) + int(plan[k])
	p["points"] = int(p["points"]) - total
	save()
	return true


func any_level_up() -> bool:
	for id: String in members():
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


func clear_flag(id: String) -> void:
	flags.erase(id)
	save()


func add_item(item_name: String, count := 1) -> void:
	if item_name == "Silver":
		silver += count
	elif item_name == "Pistol Ammo":
		pistol_rounds += count
	else:
		items[item_name] = int(items.get(item_name, 0)) + count
	save()


## How an item is named in the bag and battle menus: the pistol carries its rounds, PISTOL (2) or PISTOL (EMPTY).
func item_label(item_name: String) -> String:
	if item_name == "Pistol":
		return "PISTOL (%s)" % (str(pistol_rounds) if pistol_rounds > 0 else "EMPTY")
	return item_name.to_upper()


## How many spells Sanjeev can hold in his head at once.
func spell_slots() -> int:
	return int(stats.get("spell_slots", 3))


## Every spell a member knows (their own magic moves, then the learned ones), as move dictionaries.
func known_spells(id: String) -> Array:
	var out: Array = []
	for m: Dictionary in member(id)["moves"]:
		if m.get("kind", "physical") == "magic":
			out.append(m)
	if id == "sanjeev":
		for n: String in spells_learned:
			var sp: Variant = stats["items"].get(n, {}).get("spell")
			if sp is Dictionary:
				out.append(sp)
	return out


## The spells they'll have in a fight: the ones prepared at the last Long Rest. Before he has ever
## prepared, his own starting spells. A spell bought from Dr. Godwin is only known until then: it
## can't be cast until a Long Rest (spell_prep.gd) prepares it.
func prepared_spells(id: String) -> Array:
	var known := known_spells(id)
	if id != "sanjeev":
		return known
	if spells_prepared.is_empty():
		var own: Array = []
		for m: Dictionary in member(id)["moves"]:
			if m.get("kind", "physical") == "magic":
				own.append(m)
		return own.slice(0, spell_slots())
	return known.filter(func(m: Dictionary) -> bool: return spells_prepared.has(String(m["name"])))


## A member's moves as fights and the menu see them: the physical ones and the prepared spells (and for
## Joseph, once Kirtinator is online, Kirtinator's moves at the end of his MAGIC).
func moves_of(id: String) -> Array:
	var out: Array = []
	for m: Dictionary in member(id)["moves"]:
		if m.get("kind", "physical") != "magic":
			out.append(m)
	out += prepared_spells(id)
	if id == "joseph" and kirti_on():
		out += stats.get("kirtinator", {}).get("moves", [])
	return out


func kirti_on() -> bool:
	return has_flag(KIRTI_FLAG)


## POWER left (Joseph + Kirtinator's one bar).
func kirti_power() -> int:
	return clampi(int(kirti_state.get("charge", KIRTI_POWER)), 0, KIRTI_POWER)


func set_kirti_power(value: int) -> void:
	kirti_state["charge"] = clampi(value, 0, KIRTI_POWER)
	save()


## What a Kirtinator move costs in POWER (its "charge").
static func power_cost(m: Dictionary) -> int:
	return int(m.get("charge", 0))


## Joseph has the POWER bar (Kirtinator is online).
func on_power(id: String) -> bool:
	return id == "joseph" and kirti_on()


## A Power Cell into Joseph + Kirtinator: KIRTI_CELL POWER back. Returns how much went in (0 = full).
func kirti_charge() -> int:
	var before := kirti_power()
	set_kirti_power(before + KIRTI_CELL)
	return kirti_power() - before


## Sanjeev learns a spell (an item with "spell" in rpg_stats.json). False if he already knows it.
func learn_spell(item_name: String) -> bool:
	if spells_learned.has(item_name):
		return false
	spells_learned.append(item_name)
	flags.erase("sanjeev/new_spell_told")
	set_flag("sanjeev/new_spell")
	save()
	return true


## A passive spell (an item with "passive" in rpg_stats.json, like PASSIVE LIGHT): bought once, kept in
## spells_learned so the shop shows it OWNED, but it's always on: no spell slot, nothing to prepare.
func learn_passive(item_name: String) -> bool:
	if spells_learned.has(item_name):
		return false
	spells_learned.append(item_name)
	save()
	return true


## The passive spells a member knows, as menu rows ({"name", "passive": true, "desc", "id" = icon}).
## Story spells: always on, never prepared, not used in battle (Martin: kept apart from the active ones).
func passive_spells(id: String) -> Array:
	var out: Array = []
	if id != "sanjeev":
		return out
	for n: String in spells_learned:
		var info: Dictionary = stats["items"].get(n, {})
		if info.has("passive"):
			out.append({"name": n.to_upper(), "passive": true, "id": String(info.get("icon", "")),
				"desc": String(info.get("menu_desc", info.get("desc", "")))})
	return out


## PASSIVE LIGHT: Sanjeev glows in the dark himself, so he doesn't carry the torch any more.
func has_light_aura() -> bool:
	return spells_learned.has("Passive Light")


## Who wears an item in their item slot ("" for nobody).
func worn_by(item_name: String) -> String:
	for id: String in equipped:
		if equipped[id] == item_name and int(items.get(item_name, 0)) > 0:
			return id
	return ""


## The item a party member wears ("" for none, or if it's left the bag).
func worn(id: String) -> String:
	var it := String(equipped.get(id, ""))
	return it if int(items.get(it, 0)) > 0 else ""


## Puts an item in someone's slot (whatever they wore comes off), or takes it off with id "".
func equip(item_name: String, id: String) -> void:
	for k: String in equipped.keys():
		if equipped[k] == item_name:
			equipped.erase(k)
	if id != "":
		equipped[id] = item_name
	save()


## The SPECIAL a party member's worn item gives them, or {}.
func special_of(id: String) -> Dictionary:
	var it := worn(id)
	if it == "":
		return {}
	return stats["items"].get(it, {}).get("special", {})


## An item's description; the pistol's says how many rounds it has.
func item_desc(item_name: String) -> String:
	var info: Dictionary = stats["items"].get(item_name, {})
	if info.has("desc_kirti") and kirti_on():
		return String(info["desc_kirti"])
	if item_name == "Pistol" and pistol_rounds > 0:
		return String(info.get("desc_loaded", info.get("desc", ""))).replace("{n} rounds", "1 round" if pistol_rounds == 1 else "%d rounds" % pistol_rounds).replace("{n}", str(pistol_rounds))
	return String(info.get("desc", ""))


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


## Everything in the bag goes to the goblin (and into `stolen`), except the torch Sanjeev is holding.
func steal_bag() -> void:
	for item: String in items.keys():
		if item == "Torch":
			continue
		stolen[item] = int(stolen.get(item, 0)) + int(items[item])
		items.erase(item)
	if silver > 0:
		stolen["Silver"] = int(stolen.get("Silver", 0)) + silver
		silver = 0
	save()


## Getting it all back off the goblin.
func return_stolen() -> void:
	for item: String in stolen:
		add_item(item, int(stolen[item]))
	stolen = {}
	save()


func set_place(area_id: String, x: float) -> void:
	area = area_id
	area_x = x
	save()
	Game.write_checkpoint()   # entering a room is where CONTINUE puts you after a game over


## Fresh chapter: empty bag, nothing found, back at the start.
func reset() -> void:
	clear()
	save()


## Same as reset() without writing the save (the caller saves).
func clear() -> void:
	items = {"Arrow": START_ARROWS}
	silver = 0
	pistol_rounds = 0
	stolen = {}
	equipped = {}
	spells_learned = []
	spells_prepared = []
	shop_bought = {}
	progress = {}
	kirti_state = {}
	joined = []
	lineup = []
	flags = {"ben/arrows": true}
	area = ""
	area_x = 0.0


func save() -> void:
	Game.save()


func write_to(cfg: ConfigFile) -> void:
	cfg.set_value("bag", "items", items)
	cfg.set_value("bag", "silver", silver)
	cfg.set_value("bag", "pistol_rounds", pistol_rounds)
	cfg.set_value("bag", "stolen", stolen)
	cfg.set_value("party", "progress", progress)
	cfg.set_value("party", "equipped", equipped)
	cfg.set_value("party", "spells_learned", spells_learned)
	cfg.set_value("party", "spells_prepared", spells_prepared)
	cfg.set_value("bag", "shop_bought", shop_bought)
	cfg.set_value("party", "kirtinator", kirti_state)
	cfg.set_value("party", "joined", joined)
	cfg.set_value("party", "lineup", lineup)
	cfg.set_value("world", "flags", flags)
	cfg.set_value("world", "area", area)
	cfg.set_value("world", "x", area_x)


func read_from(cfg: ConfigFile) -> void:
	items = cfg.get_value("bag", "items", {})
	items.erase("Shiny Silver Whistle")   # cut from the game (Martin, 2026-12-26): it did nothing
	silver = cfg.get_value("bag", "silver", 0)
	pistol_rounds = cfg.get_value("bag", "pistol_rounds", 0)
	stolen = cfg.get_value("bag", "stolen", {})
	progress = cfg.get_value("party", "progress", {})
	equipped = cfg.get_value("party", "equipped", {})
	spells_learned = cfg.get_value("party", "spells_learned", [])
	spells_prepared = cfg.get_value("party", "spells_prepared", [])
	shop_bought = cfg.get_value("bag", "shop_bought", {})
	flags = cfg.get_value("world", "flags", {})
	area = cfg.get_value("world", "area", "")
	area_x = cfg.get_value("world", "x", 0.0)
	kirti_state = cfg.get_value("party", "kirtinator", {})
	joined = cfg.get_value("party", "joined", [])
	lineup = cfg.get_value("party", "lineup", [])
	_upgrade()


## Older saves: SPEED points move to STAMINA (which sets turn order now), and Ben gets his
## starting arrows once.
func _upgrade() -> void:
	for id in progress:
		var spent: Dictionary = progress[id].get("spent", {})
		if spent.has("spd"):
			spent["stamina"] = int(spent.get("stamina", 0)) + int(spent["spd"])
			spent.erase("spd")
		# points put into a stat the character is now locked out of come back to spend again
		for k: String in spent.keys():
			if locked(id, k) and int(spent[k]) > 0:
				progress[id]["points"] = int(progress[id].get("points", 0)) + int(spent[k])
				spent.erase(k)
	# saves from before levels started at 0: nobody has had Coach's level up yet, so they're level 0
	if not flags.has("gym/spar_xp"):
		for id in progress:
			if int(progress[id].get("level", 0)) == 1 and int(progress[id].get("points", 0)) == 0 and progress[id].get("spent", {}).is_empty():
				progress[id]["level"] = 0
	# saves from when the safe's rounds were a bag item of their own: they go into the pistol
	if items.has("Pistol Ammo"):
		pistol_rounds += int(items["Pistol Ammo"])
		items.erase("Pistol Ammo")
	if not flags.has("ben/arrows"):
		flags["ben/arrows"] = true
		items["Arrow"] = int(items.get("Arrow", 0)) + START_ARROWS


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Game.save_path()) == OK and cfg.has_section("bag"):
		read_from(cfg)
	elif not Game.autopilot and cfg.load(OLD_SAVE_PATH) == OK:
		read_from(cfg)
	else:
		clear()
