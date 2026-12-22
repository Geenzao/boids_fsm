class_name Wall
extends StaticBody2D
## Un segment de mur droit (de `a` à `b`, épaisseur 2 x radius).
## - Pour le chien : un rectangle physique qui bloque.
## - Pour les moutons : dans le groupe "obstacles", comme les rochers ;
##   ils l'évitent grâce à closest_point() (le point du mur le plus proche).

var a := Vector2.ZERO
var b := Vector2.ZERO
var radius := 10.0


func setup(from: Vector2, to: Vector2, half_thickness: float) -> void:
	a = from
	b = to
	radius = half_thickness


func _ready() -> void:
	add_to_group("obstacles")
	var rect := RectangleShape2D.new()
	rect.size = Vector2(a.distance_to(b) + 2.0 * radius, 2.0 * radius)
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = (a + b) / 2.0 - position
	shape.rotation = (b - a).angle()
	add_child(shape)


func closest_point(p: Vector2) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p, a, b)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if Config.show_debug:
		draw_line(a - position, b - position, Color(1, 0.6, 0.2, 0.8), 2.0 * radius)
