extends Node2D
## Scène principale : dessine le pré et contient tous les acteurs du jeu.


func _draw() -> void:
	var field := Config.FIELD
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.18, 0.32, 0.15))  # hors pré
	draw_rect(field, Color(0.42, 0.66, 0.3))                                           # herbe
	draw_rect(field, Color(0.45, 0.3, 0.15), false, 6.0)                               # clôture
