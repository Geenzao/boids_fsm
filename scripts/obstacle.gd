class_name Obstacle
extends StaticBody2D
## Un obstacle du pré (rocher, arbre, pierre levée).
## - Pour le chien (et plus tard le loup) : un corps physique qui bloque.
## - Pour les moutons : un cercle (position, radius) qu'ils contournent par pilotage.
## L'origine est à la base de l'obstacle, comme pour les animaux (tri en Y).

enum Kind { BOULDER_LARGE, BOULDER_SMALL, TREE, STANDING_STONE }

## [fichier, taille de la cellule, pivot (pieds) dans la cellule, rayon au sol en px écran]
const KINDS := {
	Kind.BOULDER_LARGE: ["prop_boulder_large_32x32.png", Vector2(32, 32), Vector2(16, 29), 24.0],
	Kind.BOULDER_SMALL: ["prop_boulder_small_16x16.png", Vector2(16, 16), Vector2(8, 14), 11.0],
	Kind.TREE: ["prop_rowan_48x64.png", Vector2(48, 64), Vector2(24, 61), 14.0],
	Kind.STANDING_STONE: ["prop_standing_stone_32x48.png", Vector2(32, 48), Vector2(16, 45), 18.0],
}

@export var kind := Kind.BOULDER_LARGE
## Rayon de l'emprise au sol (lu par les moutons).
var radius := 0.0


func _ready() -> void:
	add_to_group("obstacles")
	var data: Array = KINDS[kind]
	radius = data[3]

	var sprite := Sprite2D.new()
	sprite.texture = load(Config.SHEETS + data[0])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = data[1] / 2.0 - data[2]  # le pivot (base) tombe sur l'origine
	sprite.scale = Vector2.ONE * Config.SPRITE_SCALE
	add_child(sprite)

	var circle := CircleShape2D.new()
	circle.radius = radius
	var shape := CollisionShape2D.new()
	shape.shape = circle
	add_child(shape)


## Point de l'obstacle le plus proche de p (pour un cercle : son centre).
func closest_point(_p: Vector2) -> Vector2:
	return position


func _draw() -> void:
	if Config.show_debug:
		draw_arc(Vector2.ZERO, radius, 0, TAU, 24, Color(1, 0.6, 0.2, 0.8), 2.0)
		draw_arc(Vector2.ZERO, radius + Config.AVOID_DISTANCE, 0, TAU, 32, Color(1, 0.6, 0.2, 0.25))


func _process(_delta: float) -> void:
	queue_redraw()
