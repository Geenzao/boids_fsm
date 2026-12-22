extends Node2D
## Scène principale : dessine le pré, crée le troupeau et les obstacles,
## et gère la partie (chrono, score, fin).
## Le tri en Y (y_sort_enabled) fait passer devant l'animal le plus bas à l'écran.
## F1 : affiche / cache le debug. R : rejouer.

const SheepScene := preload("res://scenes/sheep.tscn")
const ObstacleScene := preload("res://scenes/obstacle.tscn")

## Disposition des obstacles : [type, position (base)].
## Ils sont au milieu du pré ; la droite est occupée par l'enclos.
const OBSTACLES := [
	[Obstacle.Kind.BOULDER_LARGE, Vector2(560, 230)],
	[Obstacle.Kind.BOULDER_SMALL, Vector2(610, 265)],
	[Obstacle.Kind.TREE, Vector2(720, 150)],
	[Obstacle.Kind.BOULDER_LARGE, Vector2(780, 300)],
	[Obstacle.Kind.BOULDER_SMALL, Vector2(740, 330)],
	[Obstacle.Kind.TREE, Vector2(600, 540)],
	[Obstacle.Kind.BOULDER_SMALL, Vector2(470, 620)],
	[Obstacle.Kind.STANDING_STONE, Vector2(880, 140)],
	[Obstacle.Kind.TREE, Vector2(850, 620)],
	[Obstacle.Kind.BOULDER_LARGE, Vector2(300, 140)],
]

# Couleurs tirées de la palette Fellwatch (palette/fellwatch35.hex).
const COLOR_OUTSIDE := Color("223d30")
const COLOR_GRASS := Color("58893c")
const COLOR_FENCE := Color("85573a")

var time_left := Config.GAME_DURATION
var game_over := false

var _status: Label
var _end_screen: Control
var _end_label: Label

@onready var flock: Node2D = $Flock
@onready var obstacles: Node2D = $Obstacles


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # pour que R marche même en pause
	get_tree().paused = false
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_PAUSABLE
	_spawn_obstacles()
	_spawn_flock()
	_build_hud()


func _process(delta: float) -> void:
	if game_over:
		return
	time_left = maxf(time_left - delta, 0.0)
	var total := sheep_total()
	var penned := sheep_penned()
	_status.text = "Moutons parqués : %d / %d      Temps : %s" % [penned, total, _format_time(time_left)]

	if total > 0 and penned == total:
		_end_game("Bravo ! Tout le troupeau est rentré.\nTemps restant : %s" % _format_time(time_left))
	elif time_left <= 0.0:
		_end_game("Temps écoulé !\n%d / %d moutons parqués." % [penned, total])


func sheep_total() -> int:
	return flock.get_child_count()


func sheep_penned() -> int:
	var count := 0
	for sheep: Sheep in flock.get_children():
		if sheep.penned:
			count += 1
	return count


func _end_game(message: String) -> void:
	game_over = true
	_end_label.text = message + "\n\nR pour rejouer"
	_end_screen.show()
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F1:
		Config.show_debug = not Config.show_debug
	elif key.physical_keycode == KEY_R:
		get_tree().paused = false
		get_tree().reload_current_scene()


# --- Mise en place ----------------------------------------------------------

func _spawn_obstacles() -> void:
	for entry in OBSTACLES:
		var obstacle: Obstacle = ObstacleScene.instantiate()
		obstacle.kind = entry[0]
		obstacle.position = entry[1]
		obstacles.add_child(obstacle)


## Crée le troupeau en un groupe serré à gauche du pré.
func _spawn_flock() -> void:
	var center := Config.FIELD.position + Config.FIELD.size * Vector2(0.25, 0.5)
	for i in Config.SHEEP_COUNT:
		var sheep := SheepScene.instantiate()
		sheep.position = center + Vector2(randf_range(-120, 120), randf_range(-90, 90))
		flock.add_child(sheep)


## Affichage minimal (il sera habillé à l'étape 6).
func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)

	var text_style := LabelSettings.new()
	text_style.font_size = 22
	text_style.outline_size = 6
	text_style.outline_color = Color("16161f")

	_status = Label.new()
	_status.label_settings = text_style
	_status.position = Vector2(48, 2)
	hud.add_child(_status)

	_end_screen = ColorRect.new()
	(_end_screen as ColorRect).color = Color(0, 0, 0, 0.55)
	_end_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_screen.hide()
	hud.add_child(_end_screen)

	var end_style := text_style.duplicate() as LabelSettings
	end_style.font_size = 40
	_end_label = Label.new()
	_end_label.label_settings = end_style
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_screen.add_child(_end_label)


func _format_time(seconds: float) -> String:
	var s := int(ceil(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _draw() -> void:
	var field := Config.FIELD
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), COLOR_OUTSIDE)
	draw_rect(field, COLOR_GRASS)
	draw_rect(field, COLOR_FENCE, false, 6.0)
