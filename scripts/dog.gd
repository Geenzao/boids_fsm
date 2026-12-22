extends CharacterBody2D
## Le chien de berger, contrôlé au clavier.
## Flèches, ou ZQSD en AZERTY (= WASD en QWERTY : on lit les touches physiques).

@onready var sprite: AnimalSprite = $Sprite


func _ready() -> void:
	sprite.add_directional("idle", Config.SHEETS + "dog_idle_32x32.png", [500, 150, 500, 150])
	sprite.add_directional("run", Config.SHEETS + "dog_run_32x32.png", AnimalSprite.same(70, 6))
	sprite.add_strip("bark", Config.SHEETS + "dog_bark_strip4_32x32.png", [80, 60, 120, 140], false)
	sprite.play_facing("idle", Vector2.DOWN)


func _physics_process(_delta: float) -> void:
	var dir := _read_input()
	velocity = dir * Config.DOG_SPEED
	move_and_slide()

	# Le chien ne sort jamais du pré.
	var margin := Vector2.ONE * Config.DOG_RADIUS
	position = position.clamp(Config.FIELD.position + margin, Config.FIELD.end - margin)

	sprite.play_facing("run" if dir != Vector2.ZERO else "idle", dir)


func _read_input() -> Vector2:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir == Vector2.ZERO:
		dir = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		).normalized()
	return dir
