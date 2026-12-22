extends Node2D
## Scène principale : dessine le pré, crée le troupeau et les obstacles,
## et gère la partie (chrono, score, fin).
## Le tri en Y (y_sort_enabled) fait passer devant l'animal le plus bas à l'écran.
## F1 : affiche / cache le debug. R : rejouer.

const SheepScene := preload("res://scenes/sheep.tscn")
const ObstacleScene := preload("res://scenes/obstacle.tscn")
const WolfScene := preload("res://scenes/wolf.tscn")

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
var _wolves_spawned := 0

var _status: Label
var _end_screen: Control
var _end_label: Label

@onready var flock: Node2D = $Flock
@onready var obstacles: Node2D = $Obstacles
@onready var wolves: Node2D = $Wolves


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
	_update_wolf_spawns()

	var total := sheep_total()
	var penned := sheep_penned()
	var lost := Config.SHEEP_COUNT - total
	_status.text = "Moutons parqués : %d / %d      Mangés : %d      Temps : %s" % [
		penned, total, lost, _format_time(time_left)]

	if total == 0:
		_end_game("Les loups ont mangé tout le troupeau...")
	elif penned == total:
		var losses := "" if lost == 0 else "\n(%d mouton%s mangé%s par les loups)" % [lost, "s" if lost > 1 else "", "s" if lost > 1 else ""]
		_end_game("Bravo ! Le troupeau est rentré.%s\nTemps restant : %s" % [losses, _format_time(time_left)])
	elif time_left <= 0.0:
		_end_game("Temps écoulé !\n%d / %d moutons parqués, %d mangé%s." % [penned, Config.SHEEP_COUNT, lost, "s" if lost > 1 else ""])


## Moutons encore en vie (ceux en train d'être supprimés ne comptent plus).
func living_sheep() -> Array:
	return get_tree().get_nodes_in_group("sheep").filter(func(s: Node) -> bool: return not s.is_queued_for_deletion())


func sheep_total() -> int:
	return living_sheep().size()


func sheep_penned() -> int:
	return living_sheep().filter(func(s: Sheep) -> bool: return s.penned).size()


## Les loups arrivent au fil de la partie (Config.WOLF_SPAWN_TIMES).
func _update_wolf_spawns() -> void:
	var elapsed := Config.GAME_DURATION - time_left
	while _wolves_spawned < Config.WOLF_SPAWN_TIMES.size() and elapsed >= Config.WOLF_SPAWN_TIMES[_wolves_spawned]:
		_spawn_wolf()
		_wolves_spawned += 1


## Un loup entre par un bord du pré (gauche, haut ou bas), loin du chien.
func _spawn_wolf() -> void:
	var f := Config.FIELD.grow(-24.0)
	var candidates := [
		Vector2(f.position.x, randf_range(f.position.y, f.end.y)),
		Vector2(randf_range(f.position.x, 900.0), f.position.y),
		Vector2(randf_range(f.position.x, 900.0), f.end.y),
	]
	var dog: Node2D = $Dog
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(dog.position) > b.distance_to(dog.position))
	var wolf := WolfScene.instantiate()
	wolf.position = candidates[0]
	wolves.add_child(wolf)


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
