extends Node2D
## Main menu. One option only: NEW GAME when no game has been started, CONTINUE when there is one.
## NEW GAME opens the floppy disk character select; CONTINUE goes straight back into the chapter as
## the character picked before.
## Dressing (polish pass): the checkerboard drifts slowly, the party stands either side of the logo
## in their idle animations, and the option sits in the game's window style (scripts/ui/night_ui.gd).

const NIGHT_UI := preload("res://scripts/ui/night_ui.gd")

@export var blink_interval := 0.6
## How fast the checkerboard drifts (px per second, down and to the left).
@export var drift := Vector2(-14.0, 9.0)
## Where each party member stands (feet), left to right.
@export var lineup := {"joseph": Vector2(150, 566), "ben": Vector2(282, 566), "sanjeev": Vector2(876, 566)}

var _time := 0.0
var _leaving := false
var _panel: Control

@onready var option: Label = $Option
@onready var checker: Sprite2D = $Checker


func _ready() -> void:
	option.text = "CONTINUE" if Game.has_game() else "NEW GAME"
	# the checker repeats, so moving the region scrolls it forever without a seam
	checker.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	checker.region_enabled = true
	checker.region_rect = Rect2(Vector2.ZERO, checker.texture.get_size())
	_build_panel()
	_build_party()


func _build_panel() -> void:
	var T: Dictionary = NIGHT_UI.PAL
	_panel = Control.new()
	_panel.position = Vector2(352, 464)
	_panel.size = Vector2(320, 52)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.draw.connect(func() -> void: NIGHT_UI.panel(_panel, T, Rect2(Vector2.ZERO, _panel.size)))
	add_child(_panel)
	move_child(_panel, option.get_index())
	option.add_theme_font_override("font", NIGHT_UI.font(String(T["font"])))
	option.add_theme_font_size_override("font_size", 34)
	option.add_theme_color_override("font_color", T["accent"])
	option.add_theme_constant_override("outline_size", 0)
	option.add_theme_color_override("font_shadow_color", T["shadow"])
	option.add_theme_constant_override("shadow_offset_x", 2)
	option.add_theme_constant_override("shadow_offset_y", 2)
	option.position = _panel.position
	option.size = _panel.size


func _build_party() -> void:
	var i := 0
	for who: String in lineup:
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = PartyMember.make_frames(who)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var s := PartyMember.pixel_scale(who)
		spr.scale = Vector2(s, s)
		spr.centered = true
		# feet 2 px above the bottom of each frame
		var fh: float = spr.sprite_frames.get_frame_texture(&"idle", 0).get_height()
		spr.position = lineup[who] - Vector2(0, (fh / 2.0 - 2.0) * s)
		spr.play(&"idle")
		spr.frame = i * 2   # out of step with each other
		spr.modulate.a = 0.0
		add_child(spr)
		# a soft shadow under the feet
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			pts.append(lineup[who] + Vector2(cos(a) * 46.0, sin(a) * 9.0))
		sh.polygon = pts
		sh.color = Color(0, 0, 0, 0.35)
		add_child(sh)
		move_child(sh, spr.get_index())
		var tw := create_tween()
		tw.tween_interval(0.15 + 0.12 * i)
		tw.tween_property(spr, "modulate:a", 1.0, 0.35)
		i += 1


func _process(delta: float) -> void:
	var sz := checker.texture.get_size()
	var r := checker.region_rect
	r.position = Vector2(fposmod(r.position.x - drift.x * delta, sz.x), fposmod(r.position.y - drift.y * delta, sz.y))
	checker.region_rect = r
	if _leaving:
		return
	_time += delta
	option.modulate.a = 1.0 if fmod(_time, blink_interval * 2.0) < blink_interval else 0.45


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or not (event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept")):
		return
	get_viewport().set_input_as_handled()
	_leaving = true
	option.modulate.a = 1.0
	Game.play_select()
	if Game.has_game():
		Game.change_scene(Game.chapter_scene(), 0.6, -1.0)
		return
	RPG.reset()  # NEW GAME: empty bag, back to waking up in the courtyard
	Game.change_scene(Game.CHARACTER_SELECT, 0.6, 0.4)
