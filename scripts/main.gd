extends Node2D
## Scène principale : dessine le pré et contient tous les acteurs du jeu.
## Le tri en Y (y_sort_enabled) fait passer devant l'animal le plus bas à l'écran.

# Couleurs tirées de la palette Fellwatch (palette/fellwatch35.hex).
const COLOR_OUTSIDE := Color("223d30")
const COLOR_GRASS := Color("58893c")
const COLOR_FENCE := Color("85573a")


func _draw() -> void:
	var field := Config.FIELD
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), COLOR_OUTSIDE)
	draw_rect(field, COLOR_GRASS)
	draw_rect(field, COLOR_FENCE, false, 6.0)
