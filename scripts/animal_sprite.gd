class_name AnimalSprite
extends AnimatedSprite2D
## Sprite animé construit à partir des spritesheets Fellwatch (cellules 32x32).
##
## Deux formats de feuille :
## - « à orientations » : 3 lignes (bas, haut, côté), le côté est dessiné vers la droite
##   et on le retourne pour la gauche. Animation nommée "<nom>_<orientation>".
## - « strip » : une seule ligne, vue de côté. Animation nommée "<nom>".
##
## L'origine du nœud est aux PIEDS de l'animal (pivot 16,31 dans la cellule) :
## c'est ce qu'il faut pour le tri en Y d'une vue de dessus.

const CELL := 32
const FACINGS: Array[String] = ["down", "up", "side"]
## Les durées sont données en millisecondes : 1 « image » Godot = 1 ms.
const MS_PER_SECOND := 1000.0

## Orientation courante : "down", "up" ou "side".
var facing := "down"


func _init() -> void:
	sprite_frames = SpriteFrames.new()
	sprite_frames.remove_animation("default")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	offset = Vector2(0, -(CELL / 2.0 - 1))  # le pied (y = 31) tombe sur l'origine
	scale = Vector2.ONE * Config.SPRITE_SCALE


## Ajoute une animation à 3 orientations. `durations_ms` : une durée par image.
func add_directional(anim: String, sheet: String, durations_ms: Array, loop := true) -> void:
	var texture: Texture2D = load(sheet)
	for row in FACINGS.size():
		_add_row("%s_%s" % [anim, FACINGS[row]], texture, row, durations_ms, loop)


## Ajoute une animation « strip » (une seule ligne, vue de côté).
func add_strip(anim: String, sheet: String, durations_ms: Array, loop := true) -> void:
	_add_row(anim, load(sheet), 0, durations_ms, loop)


## Joue "<anim>_<orientation>" en choisissant l'orientation d'après la direction.
## Si la direction est nulle, on garde l'orientation précédente.
## Hystérésis : près d'une diagonale on garde la vue actuelle (pas de clignotement).
func play_facing(anim: String, direction: Vector2) -> void:
	if direction.length_squared() > 0.0001:
		var bias := 1.25 if facing == "side" else 0.8
		if absf(direction.x) * bias >= absf(direction.y):
			facing = "side"
			flip_h = direction.x < 0.0
		else:
			facing = "down" if direction.y > 0.0 else "up"
			flip_h = false
	play("%s_%s" % [anim, facing])


## Petite aide : [ms, ms, ms...] répété `count` fois.
static func same(ms: int, count: int) -> Array:
	var a := []
	a.resize(count)
	a.fill(ms)
	return a


func _add_row(anim: String, texture: Texture2D, row: int, durations_ms: Array, loop: bool) -> void:
	sprite_frames.add_animation(anim)
	sprite_frames.set_animation_speed(anim, MS_PER_SECOND)
	sprite_frames.set_animation_loop(anim, loop)
	for col in durations_ms.size():
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(col * CELL, row * CELL, CELL, CELL)
		sprite_frames.add_frame(anim, frame, float(durations_ms[col]))
