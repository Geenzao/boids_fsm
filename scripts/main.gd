extends Node2D
## Scène principale : dessine le pré, crée le troupeau et contient tous les acteurs.
## Le tri en Y (y_sort_enabled) fait passer devant l'animal le plus bas à l'écran.
## F1 : affiche / cache le debug des boids.

const SheepScene := preload("res://scenes/sheep.tscn")

# Couleurs tirées de la palette Fellwatch (palette/fellwatch35.hex).
const COLOR_OUTSIDE := Color("223d30")
const COLOR_GRASS := Color("58893c")
const COLOR_FENCE := Color("85573a")

@onready var flock: Node2D = $Flock


func _ready() -> void:
	_spawn_flock()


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
