extends CanvasLayer
## Martin's health card from the original game (health, dash stamina, lives) plus a control hint.

@onready var card: Node2D = $Card
@onready var health_sprite: Sprite2D = $Card/Health
@onready var stamina_sprite: Sprite2D = $Card/Stamina
@onready var hint: Label = $Hint

var _hint_time := 0.0


func _process(delta: float) -> void:
	if hint.visible:
		_hint_time += delta
		hint.modulate.a = 0.55 + 0.45 * cos(_hint_time * 4.0)


## Old game: one bar step per 4 HP, 47 steps for 188 HP.
func set_health(health: int, _max_health: int) -> void:
	var step := 0 if health <= 0 else mini(47, ceili(health / 4.0))
	health_sprite.texture = load("res://assets/hud/health_%02d.png" % step)


func set_stamina(ratio: float) -> void:
	stamina_sprite.texture = load("res://assets/hud/stamina_%d.png" % clampi(roundi(ratio * 8.0), 0, 8))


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
