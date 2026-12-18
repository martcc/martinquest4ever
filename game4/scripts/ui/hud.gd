extends CanvasLayer
## Martin's card: face, name and health bar, plus a control hint.

@onready var card: Control = $Card
@onready var fill: ColorRect = $Card/Bar/Fill
@onready var chip: ColorRect = $Card/Bar/Chip
@onready var value_label: Label = $Card/Value
@onready var hint: Label = $Hint

var _hint_time := 0.0
var _chip_tw: Tween

const BAR_WIDTH := 200.0


func _process(delta: float) -> void:
	if hint.visible:
		_hint_time += delta
		hint.modulate.a = 0.55 + 0.45 * cos(_hint_time * 4.0)


## The red fill drops at once; the pale chip behind it catches up a moment later.
func set_health(health: int, max_health: int) -> void:
	var r := clampf(float(health) / maxf(1.0, float(max_health)), 0.0, 1.0)
	# Snap to whole 4px steps so the bar stays blocky like the rest of the art.
	var w := floorf(BAR_WIDTH * r / 4.0) * 4.0
	if health > 0 and w < 4.0:
		w = 4.0
	fill.size.x = w
	value_label.text = "%d / %d" % [maxi(health, 0), max_health]
	if _chip_tw:
		_chip_tw.kill()
	if chip.size.x < w:
		chip.size.x = w
	else:
		_chip_tw = create_tween()
		_chip_tw.tween_interval(0.35)
		_chip_tw.tween_property(chip, "size:x", w, 0.4)


## Stamina (dash) is paused for now, so the card no longer shows it.
func set_stamina(_ratio: float) -> void:
	pass


func show_hint(text: String) -> void:
	hint.text = text
	hint.visible = true
	_hint_time = 0.0


func hide_hint() -> void:
	hint.visible = false


func fade(to_visible: bool, time := 0.5) -> void:
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0 if to_visible else 0.0, time)
	if not to_visible:
		hide_hint()
