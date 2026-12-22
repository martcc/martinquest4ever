extends Control
## The transition between the intro and the main game. After the ending's crash the screen stays
## black for a while, then three lines are typed out one after another in the game's font.
## They hold, fade out, the screen is all black again, and then the main menu comes up.
## Plays once, after every ending of the intro, then goes to the main menu. Nothing skips it.

## Edit the lines here. They are typed in order and stay on screen together.
const LINES := [
	"\"as physicists, we ask not to change the laws of nature.\"",
	"\"yet as a man, it's the desire that consumes me.\"",
	"\"a man cannot choose his fate, but he can choose how he faces it.\"",
]

## Black after the crash before the first letter appears.
@export var linger_time := 4.0
@export var chars_per_second := 18.0
## Pause after each line is fully typed, before the next one starts.
@export var line_pause := 1.6
## How long all three lines stay up once the last one is done.
@export var hold_time := 3.5
@export var fade_time := 2.5
## Black again after the text is gone, before the menu.
@export var end_black_time := 2.0

@onready var lines_box: VBoxContainer = $Lines


func _ready() -> void:
	for l in lines_box.get_children():
		l.queue_free()
	_run()


func _run() -> void:
	# The scene is already black (its own background); drop the global fade so the text is visible.
	Game.set_black(false)
	# The intro is done for good: whatever was saved before, the main game starts over.
	Game.start_fresh_game()
	Game.log_beat("quotes: black")
	# All three labels exist from the start (empty), so the block doesn't jump as lines appear.
	var labels: Array[Label] = []
	for line in LINES:
		var label := Label.new()
		label.text = line
		label.visible_characters = 0
		# Letters appear in their final spot, so a centred line types left to right without sliding.
		label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override(&"font_size", 14)
		label.add_theme_color_override(&"font_color", Color(0.92, 0.92, 0.92))
		lines_box.add_child(label)
		labels.append(label)
	await _wait(linger_time)
	for label in labels:
		Game.log_beat("quotes: " + label.text)
		await _type(label)
		await _wait(line_pause)
	await _wait(hold_time - line_pause)
	var tw := create_tween()
	tw.tween_property(lines_box, "modulate:a", 0.0, fade_time)
	await tw.finished
	Game.log_beat("quotes: faded")
	await _wait(end_black_time)
	Game.change_scene(Game.MAIN_MENU, 0.0, 2.0)


func _type(label: Label) -> void:
	var total := label.get_total_character_count()
	var shown := 0.0
	while label.visible_characters < total:
		await get_tree().process_frame
		shown += get_process_delta_time() * chars_per_second
		label.visible_characters = mini(int(shown), total)


func _wait(s: float) -> void:
	if s > 0.0:
		await get_tree().create_timer(s).timeout
