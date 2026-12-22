extends Node2D
## Scène principale : dessine le pré, crée le troupeau et contient tous les acteurs.
## Le tri en Y (y_sort_enabled) fait passer devant l'animal le plus bas à l'écran.
## F1 : affiche / cache le debug des boids.

const SheepScene := preload("res://scenes/sheep.tscn")
const ObstacleScene := preload("res://scenes/obstacle.tscn")

## Disposition des obstacles : [type, position (base)].
## Ils sont au milieu du pré ; la droite reste libre pour l'enclos.
const OBSTACLES := [
	[Obstacle.Kind.BOULDER_LARGE, Vector2(560, 230)],
	[Obstacle.Kind.BOULDER_SMALL, Vector2(610, 265)],
	[Obstacle.Kind.TREE, Vector2(720, 170)],
	[Obstacle.Kind.BOULDER_LARGE, Vector2(800, 400)],
	[Obstacle.Kind.BOULDER_SMALL, Vector2(760, 430)],
	[Obstacle.Kind.TREE, Vector2(600, 540)],
	[Obstacle.Kind.BOULDER_SMALL, Vector2(470, 620)],
	[Obstacle.Kind.STANDING_STONE, Vector2(940, 200)],
	[Obstacle.Kind.TREE, Vector2(920, 600)],
	[Obstacle.Kind.BOULDER_LARGE, Vector2(300, 140)],
]

# Couleurs tirées de la palette Fellwatch (palette/fellwatch35.hex).
const COLOR_OUTSIDE := Color("223d30")
const COLOR_GRASS := Color("58893c")
const COLOR_FENCE := Color("85573a")

@onready var flock: Node2D = $Flock
@onready var obstacles: Node2D = $Obstacles


func _ready() -> void:
	_spawn_obstacles()
	_spawn_flock()


func _spawn_obstacles() -> void:
	for entry in OBSTACLES:
		var obstacle: Obstacle = ObstacleScene.instantiate()
		obstacle.kind = entry[0]
		obstacle.position = entry[1]
		obstacles.add_child(obstacle)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F1:
		Config.show_debug = not Config.show_debug


## Crée le troupeau en un groupe serré à gauche du pré.
func _spawn_flock() -> void:
	var center := Config.FIELD.position + Config.FIELD.size * Vector2(0.25, 0.5)
	for i in Config.SHEEP_COUNT:
		var sheep := SheepScene.instantiate()
		sheep.position = center + Vector2(randf_range(-120, 120), randf_range(-90, 90))
		flock.add_child(sheep)


func _draw() -> void:
	var field := Config.FIELD
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), COLOR_OUTSIDE)
	draw_rect(field, COLOR_GRASS)
	draw_rect(field, COLOR_FENCE, false, 6.0)
