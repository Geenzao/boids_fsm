class_name Fx
extends AnimatedSprite2D
## Effet visuel joué une seule fois puis supprimé (morsure, « ! » d'alerte...).


## Crée l'effet `sheet` (une bande d'images carrées de `cell` px) à `pos` dans `parent`.
static func spawn(parent: Node, sheet: String, cell: int, durations_ms: Array, pos: Vector2) -> Fx:
	var fx := Fx.new()
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", false)
	frames.set_animation_speed("default", 1000.0)  # durées en ms
	var texture: Texture2D = load(Config.SHEETS + sheet)
	for i in durations_ms.size():
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(i * cell, 0, cell, cell)
		frames.add_frame("default", frame, float(durations_ms[i]))
	fx.sprite_frames = frames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.scale = Vector2.ONE * Config.SPRITE_SCALE
	fx.position = pos
	fx.animation_finished.connect(fx.queue_free)
	parent.add_child(fx)
	fx.play("default")
	return fx
