extends CharacterBody2D
## Le chien de berger, contrôlé au clavier.
## Flèches, ou ZQSD en AZERTY (= WASD en QWERTY : on lit les touches physiques).

var facing := Vector2.RIGHT


func _physics_process(_delta: float) -> void:
	var dir := _read_input()
	velocity = dir * Config.DOG_SPEED
	move_and_slide()

	# Le chien ne sort jamais du pré.
	var margin := Vector2.ONE * Config.DOG_RADIUS
	position = position.clamp(Config.FIELD.position + margin, Config.FIELD.end - margin)

	if dir != Vector2.ZERO:
		facing = dir
		rotation = facing.angle()


func _read_input() -> Vector2:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir == Vector2.ZERO:
		dir = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		).normalized()
	return dir


# Dessin du chien vu de dessus (repère local : il regarde vers +x).
func _draw() -> void:
	var r := Config.DOG_RADIUS
	draw_circle(Vector2.ZERO, r, Color(0.45, 0.28, 0.15))             # corps
	draw_circle(Vector2(r * 0.9, 0), r * 0.6, Color(0.55, 0.35, 0.2))  # tête
	draw_circle(Vector2(r * 0.7, -r * 0.55), r * 0.3, Color(0.25, 0.15, 0.08))  # oreilles
	draw_circle(Vector2(r * 0.7, r * 0.55), r * 0.3, Color(0.25, 0.15, 0.08))
	draw_circle(Vector2(r * 1.45, 0), r * 0.18, Color.BLACK)            # truffe
