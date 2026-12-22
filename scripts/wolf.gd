extends Node2D
## Le loup. Pour l'instant : uniquement ses animations.
## Sa machine à états (FSM) arrive à l'étape 5.

@onready var sprite: AnimalSprite = $Sprite


func _ready() -> void:
	sprite.add_directional("idle", Config.SHEETS + "wolf_idle_32x32.png", [450, 150, 450, 150])
	sprite.add_directional("run", Config.SHEETS + "wolf_run_32x32.png", AnimalSprite.same(80, 6))
	sprite.add_strip("crouch", Config.SHEETS + "wolf_crouch_strip3_32x32.png", [120, 160, 240], false)
	sprite.add_strip("lunge", Config.SHEETS + "wolf_lunge_strip5_32x32.png", [60, 60, 90, 120, 160], false)
	sprite.add_strip("hurt", Config.SHEETS + "wolf_hurt_strip2_32x32.png", [80, 160], false)
	sprite.add_strip("death", Config.SHEETS + "wolf_death_strip5_32x32.png", [90, 110, 140, 200, 500], false)
	sprite.play_facing("idle", Vector2.DOWN)
