extends Node2D
## Un mouton. Pour l'instant : uniquement ses animations.
## Le comportement de boid arrive à l'étape 2.

@onready var sprite: AnimalSprite = $Sprite


func _ready() -> void:
	sprite.add_directional("idle", Config.SHEETS + "sheep_idle_32x32.png", [600, 200, 600, 200])
	sprite.add_directional("walk", Config.SHEETS + "sheep_walk_32x32.png", AnimalSprite.same(130, 6))
	sprite.add_strip("graze", Config.SHEETS + "sheep_graze_strip6_32x32.png", [300, 200, 200, 300, 200, 200])
	sprite.add_strip("alarm", Config.SHEETS + "sheep_alarm_strip4_32x32.png", [80, 80, 200, 200], false)
	sprite.play_facing("idle", Vector2.DOWN)
