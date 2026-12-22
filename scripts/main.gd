extends Node2D
## Scène principale : dessine le pré, crée le troupeau et les obstacles,
## et gère la partie (écran de départ, chrono, score, fin).
## Le tri en Y (y_sort_enabled) fait passer devant l'animal le plus bas à l'écran.
## Entrée : commencer. F1 : debug de l'IA. F2 : ralenti. R : rejouer.

const SheepScene := preload("res://scenes/sheep.tscn")
const ObstacleScene := preload("res://scenes/obstacle.tscn")
const WolfScene := preload("res://scenes/wolf.tscn")
## Gardée en constante : une texture chargée dans _draw() serait libérée
## à la fin de la fonction, et l'herbe s'afficherait en blanc.
const TURF := preload("res://assets/fellwatch/tiles_turf.png")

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
const COLOR_FENCE := Color("85573a")

## Après un « R », on ne remontre pas l'écran de départ.
static var _skip_intro := false

var time_left := Config.GAME_DURATION
var started := false
var game_over := false
var _wolves_spawned := 0

@onready var flock: Node2D = $Flock
@onready var obstacles: Node2D = $Obstacles
@onready var wolves: Node2D = $Wolves
@onready var dog: Node2D = $Dog
@onready var hud: Hud = $Hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # pour que les touches marchent même en pause
	for child in get_children():
		if child != hud:
			child.process_mode = Node.PROCESS_MODE_PAUSABLE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # pixel art net pour tout le jeu
	_spawn_obstacles()
	_spawn_flock()
	if _skip_intro:
		_start()
	else:
		hud.show_intro(true)
		get_tree().paused = true


func _start() -> void:
	started = true
	hud.show_intro(false)
	get_tree().paused = false


func _process(delta: float) -> void:
	var total := sheep_total()
	var penned := sheep_penned()
	var lost := Config.SHEEP_COUNT - total
	hud.update_status(penned, total, lost, time_left, dog.bark_ready())
	hud.update_wolves(wolves.get_children())
	if not started or game_over:
		return

	time_left = maxf(time_left - delta, 0.0)
	_update_wolf_spawns()

	if total == 0:
		_end_game(false, "Les loups ont mangé tout le troupeau.")
	elif penned == total:
		var losses := "" if lost == 0 else "\n%d mouton%s mangé%s par les loups." % [lost, _s(lost), _s(lost)]
		_end_game(true, "Le troupeau est rentré avec %s d'avance.%s" % [Hud.format_time(time_left), losses])
	elif time_left <= 0.0:
		_end_game(false, "Temps écoulé : %d / %d moutons parqués, %d mangé%s." % [penned, Config.SHEEP_COUNT, lost, _s(lost)])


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
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(dog.position) > b.distance_to(dog.position))
	var wolf := WolfScene.instantiate()
	wolf.position = candidates[0]
	wolves.add_child(wolf)


func _end_game(won: bool, message: String) -> void:
	game_over = true
	hud.show_end(won, message)
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if not started:
				_start()
		KEY_F1:
			Config.show_debug = not Config.show_debug
		KEY_F2:
			Engine.time_scale = Config.SLOWMO_SCALE if Engine.time_scale == 1.0 else 1.0
		_:
			if key.physical_keycode == KEY_R and started:
				_skip_intro = true
				get_tree().paused = false
				get_tree().reload_current_scene()


func _s(n: int) -> String:
	return "s" if n > 1 else ""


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


## Le pré : herbe de Fellwatch (tiles_turf), avec quelques variantes
## (pâquerettes, trèfle...) comme le conseille le pack (17 % des tuiles).
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), COLOR_OUTSIDE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # toujours le même pré
	var tile := 16.0 * Config.SPRITE_SCALE
	var field := Config.FIELD
	for y in range(int(field.size.y / tile)):
		for x in range(int(field.size.x / tile)):
			var col := 1  # tuile d'herbe pleine (ligne 5, colonne 1)
			if rng.randf() < 0.17:
				col = rng.randi_range(2, 8)  # une des 7 variantes
			var dest := Rect2(field.position + Vector2(x, y) * tile, Vector2(tile, tile))
			draw_texture_rect_region(TURF, dest, Rect2(col * 16, 5 * 16, 16, 16))
	draw_rect(field, COLOR_FENCE, false, 6.0)
