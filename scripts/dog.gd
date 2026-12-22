extends CharacterBody2D
## Le chien de berger, contrôlé au clavier.
## Flèches, ou ZQSD en AZERTY (= WASD en QWERTY : on lit les touches physiques).
## Espace : aboyer (fait peur de plus loin pendant un court instant).
## Il est dans le groupe "scary" : les moutons le fuient (voir Sheep._flee).

var _bark_time := 0.0      # temps restant de l'aboiement en cours
var _bark_cooldown := 0.0  # on ne peut pas aboyer en continu

@onready var sprite: AnimalSprite = $Sprite


func _ready() -> void:
	add_to_group("scary")
	add_to_group("dog")
	sprite.add_directional("idle", Config.SHEETS + "dog_idle_32x32.png", [500, 150, 500, 150])
	sprite.add_directional("run", Config.SHEETS + "dog_run_32x32.png", AnimalSprite.same(70, 6))
	sprite.add_strip("bark", Config.SHEETS + "dog_bark_strip4_32x32.png", [80, 60, 120, 140], false)
	sprite.play_facing("idle", Vector2.DOWN)


## Rayon dans lequel les moutons ont peur du chien.
func fear_radius() -> float:
	return Config.BARK_FEAR_RADIUS if _bark_time > 0.0 else Config.DOG_FEAR_RADIUS


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_SPACE:
		_bark()


func _bark() -> void:
	if _bark_cooldown > 0.0:
		return
	_bark_time = Config.BARK_DURATION
	_bark_cooldown = Config.BARK_COOLDOWN
	sprite.play("bark")


## Vrai si le chien peut aboyer (affiché dans le HUD).
func bark_ready() -> bool:
	return _bark_cooldown <= 0.0


func _physics_process(delta: float) -> void:
	_bark_time = maxf(_bark_time - delta, 0.0)
	_bark_cooldown = maxf(_bark_cooldown - delta, 0.0)

	var dir := _read_input()
	velocity = dir * Config.DOG_SPEED
	move_and_slide()  # les obstacles (StaticBody2D) bloquent le chien

	# Le chien ne sort jamais du pré.
	var margin := Vector2.ONE * Config.DOG_RADIUS
	position = position.clamp(Config.FIELD.position + margin, Config.FIELD.end - margin)

	if _bark_time > 0.0:
		if dir.x != 0.0:
			sprite.flip_h = dir.x < 0.0
	else:
		sprite.play_facing("run" if dir != Vector2.ZERO else "idle", dir)
	queue_redraw()


func _read_input() -> Vector2:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir == Vector2.ZERO:
		dir = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		).normalized()
	return dir


func _draw() -> void:
	# Onde de l'aboiement : un cercle qui s'agrandit et s'efface.
	if _bark_time > 0.0:
		var t := 1.0 - _bark_time / Config.BARK_DURATION
		draw_arc(Vector2(0, -12), Config.BARK_FEAR_RADIUS * t, 0, TAU, 48, Color(1, 1, 1, 0.6 * (1.0 - t)), 3.0)
	if Config.show_debug:
		draw_arc(Vector2.ZERO, fear_radius(), 0, TAU, 48, Color(1, 0.3, 0.3, 0.5), 1.5)
