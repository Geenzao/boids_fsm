class_name Wolf
extends CharacterBody2D
## Le loup, piloté par une machine à états finis (FSM).
## Implémentation « match / case » comme l'exemple 1 Godot du cours :
## un seul état actif (`state`), et chaque état décide lui-même de ses transitions.
##
##                 proie isolée vue              proie à portée
##     ┌───────┐ ─────────────────▶ ┌────────┐ ───────────────▶ ┌─────────┐
##     │ RÔDE  │                    │ TRAQUE │                  │ ATTAQUE │
##     └───────┘ ◀───────────────── └────────┘                  └─────────┘
##       ▲   ▲    proie perdue / parquée / plus isolée     raté │     │ mordu
##       │   └──────────────────────────────────────────────────┘     ▼
##       │                  repu                                ┌─────────┐
##       ├──────────────────────────────────────────────────────│  MANGE  │
##       │                                                      └─────────┘
##       │  hors de danger   ┌────────┐   chien trop proche (depuis RÔDE, TRAQUE,
##       └────────────────── │ FUITE  │ ◀─ ATTAQUE ou MANGE)
##                           └────────┘
##
## Le loup est aussi dans le groupe "scary" : les moutons le fuient, avec un rayon
## qui dépend de son état (discret en TRAQUE, terrifiant en ATTAQUE).

enum State { PROWL, STALK, ATTACK, EAT, FLEE }

const STATE_NAMES := {
	State.PROWL: "RÔDE",
	State.STALK: "TRAQUE",
	State.ATTACK: "ATTAQUE",
	State.EAT: "MANGE",
	State.FLEE: "FUITE",
}
const STATE_COLORS := {
	State.PROWL: Color("c5c9b6"),
	State.STALK: Color("f8cd58"),
	State.ATTACK: Color("e9594b"),
	State.EAT: Color("cc8cbc"),
	State.FLEE: Color("76babd"),
}

var state := State.PROWL
## Temps passé dans l'état courant.
var state_time := 0.0
## La proie visée (TRAQUE, ATTAQUE).
var target: Sheep = null

var _wander_point := Vector2.ZERO
var _dog: Node2D
var _pen: Pen

@onready var sprite: AnimalSprite = $Sprite


func _ready() -> void:
	add_to_group("scary")
	add_to_group("wolves")
	_dog = get_tree().get_first_node_in_group("dog")
	_pen = get_tree().get_first_node_in_group("pen")
	sprite.add_directional("idle", Config.SHEETS + "wolf_idle_32x32.png", [450, 150, 450, 150])
	sprite.add_directional("run", Config.SHEETS + "wolf_run_32x32.png", AnimalSprite.same(80, 6))
	sprite.add_strip("crouch", Config.SHEETS + "wolf_crouch_strip3_32x32.png", [120, 160, 240], false)
	sprite.add_strip("lunge", Config.SHEETS + "wolf_lunge_strip5_32x32.png", [60, 60, 90, 120, 160], false)
	_change_state(State.PROWL)


# --- La machine à états ----------------------------------------------------

func _physics_process(delta: float) -> void:
	state_time += delta
	match state:
		State.PROWL:
			_prowl()
		State.STALK:
			_stalk()
		State.ATTACK:
			_attack()
		State.EAT:
			_eat()
		State.FLEE:
			_flee()
	move_and_slide()  # rochers et murs bloquent le loup
	var margin := Vector2.ONE * Config.WOLF_RADIUS
	position = position.clamp(Config.FIELD.position + margin, Config.FIELD.end - margin)
	queue_redraw()


## Changer d'état : on y fait les actions « d'entrée » de l'état.
func _change_state(new_state: State) -> void:
	state = new_state
	state_time = 0.0
	match new_state:
		State.PROWL:
			target = null
			_wander_point = _random_point()
		State.STALK:
			# Le loup a repéré une proie : petit « ! » au-dessus de sa tête.
			Fx.spawn(self, "fx_alarm_strip3_16x16.png", 16, [80, 80, 300], Vector2(0, -82))
		State.ATTACK:
			sprite.flip_h = target.position.x < position.x
			sprite.play("lunge")
		State.EAT:
			target = null
			sprite.play("crouch")
		State.FLEE:
			target = null


## RÔDE : se promène au hasard et cherche un mouton isolé.
func _prowl() -> void:
	if _dog_is_near():
		_change_state(State.FLEE)
		return
	var prey := _find_isolated_sheep()
	if prey != null and state_time > 1.0:
		target = prey
		_change_state(State.STALK)
		return
	if position.distance_to(_wander_point) < 20.0:
		_wander_point = _random_point()
	_move_towards(_wander_point, Config.WOLF_PROWL_SPEED)
	_animate_run(0.7)


## TRAQUE : s'approche lentement de la proie, tant qu'elle reste isolée.
func _stalk() -> void:
	if _dog_is_near():
		_change_state(State.FLEE)
		return
	if not _is_valid_prey(target, Config.WOLF_ISOLATED_MAX_NEIGHBORS + 2) or state_time > 12.0:
		_change_state(State.PROWL)  # proie perdue, parquée, ou retournée dans le troupeau
		return
	if position.distance_to(target.position) < Config.WOLF_LUNGE_DISTANCE:
		_change_state(State.ATTACK)
		return
	_move_towards(target.position, Config.WOLF_STALK_SPEED)
	_animate_run(0.5)


## ATTAQUE : bond rapide vers la proie. Mordue -> MANGE, ratée -> RÔDE.
func _attack() -> void:
	if _dog_is_near():
		_change_state(State.FLEE)
		return
	if not _is_valid_prey(target, 1000) or state_time > Config.WOLF_ATTACK_DURATION:
		_change_state(State.PROWL)  # raté
		return
	if position.distance_to(target.position) < Config.WOLF_KILL_DISTANCE:
		target.die()
		_change_state(State.EAT)
		return
	_move_towards(target.position, Config.WOLF_ATTACK_SPEED)
	if not sprite.is_playing():  # le bond est fini, il court
		_animate_run(2.0)


## MANGE : reste sur place un moment (vulnérable : le chien peut le chasser).
func _eat() -> void:
	velocity = Vector2.ZERO
	if _dog_is_near():
		_change_state(State.FLEE)
	elif state_time > Config.WOLF_EAT_DURATION:
		_change_state(State.PROWL)


## FUITE : court à l'opposé du chien jusqu'à être hors de danger.
func _flee() -> void:
	var away := position - _dog.position
	if away.length() > Config.WOLF_SAFE_DISTANCE and state_time > 1.5:
		_change_state(State.PROWL)
		return
	_move_towards(position + away.normalized() * 100.0, Config.WOLF_FLEE_SPEED)
	_animate_run(1.8)


# --- Perception ------------------------------------------------------------

func _dog_is_near() -> bool:
	return position.distance_to(_dog.position) < Config.WOLF_DOG_FEAR_RADIUS


## Le mouton isolé (peu de voisins) visible le plus proche, ou null.
## On ignore les moutons déjà chassés par un autre loup.
func _find_isolated_sheep() -> Sheep:
	var hunted := []
	for wolf: Wolf in get_tree().get_nodes_in_group("wolves"):
		if wolf != self and is_instance_valid(wolf.target):
			hunted.append(wolf.target)
	var best: Sheep = null
	var best_dist := Config.WOLF_SIGHT_RADIUS
	for sheep: Sheep in get_tree().get_nodes_in_group("sheep"):
		var d := position.distance_to(sheep.position)
		if d < best_dist and not hunted.has(sheep) and _is_valid_prey(sheep, Config.WOLF_ISOLATED_MAX_NEIGHBORS):
			best = sheep
			best_dist = d
	return best


## `sheep` n'est pas typé : la proie a pu être mangée (objet libéré) entre-temps.
func _is_valid_prey(sheep: Variant, max_neighbors: int) -> bool:
	return is_instance_valid(sheep) and not sheep.is_queued_for_deletion() \
		and not sheep.penned and sheep.flockmates.size() <= max_neighbors


## Rayon dans lequel les moutons ont peur du loup (dépend de l'état).
func fear_radius() -> float:
	match state:
		State.PROWL: return Config.WOLF_FEAR_PROWL
		State.STALK: return Config.WOLF_FEAR_STALK
		State.ATTACK: return Config.WOLF_FEAR_ATTACK
		State.EAT: return Config.WOLF_FEAR_EAT
	return 0.0  # en fuite, il ne fait peur à personne


# --- Déplacement -----------------------------------------------------------

## Va vers `point` en contournant les obstacles (comme les moutons)
## et sans entrer dans l'enclos.
func _move_towards(point: Vector2, speed: float) -> void:
	var dir := (point - position).normalized()
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		var away: Vector2 = position - obstacle.closest_point(position)
		var gap: float = away.length() - obstacle.radius - Config.WOLF_RADIUS
		if gap < Config.AVOID_DISTANCE and away != Vector2.ZERO:
			var normal := away.normalized()
			var tangent := normal.orthogonal()
			if tangent.dot(dir) < 0.0:
				tangent = -tangent
			dir += (normal * 0.5 + tangent) * (1.0 - maxf(gap, 0.0) / Config.AVOID_DISTANCE)
	if _pen != null and _pen.interior.grow(16.0).has_point(position):
		dir = (_pen.gate - Vector2(100, 0) - position).normalized()  # ressortir de l'enclos
	velocity = dir.normalized() * speed


## Un point au hasard dans le pré, hors de l'enclos.
func _random_point() -> Vector2:
	var area := Config.FIELD.grow(-60.0)
	var p := area.position + Vector2(randf() * area.size.x, randf() * area.size.y)
	if _pen != null and _pen.interior.grow(80.0).has_point(p):
		p.x = _pen.interior.position.x - 150.0
	return p


func _animate_run(anim_speed: float) -> void:
	if velocity.length() < 5.0:
		sprite.play_facing("idle", Vector2.ZERO)
		sprite.speed_scale = 1.0
	else:
		sprite.play_facing("run", velocity)
		sprite.speed_scale = anim_speed


# --- Affichage -------------------------------------------------------------

func _draw() -> void:
	# Nom de l'état au-dessus du loup : on voit la FSM travailler.
	var font := ThemeDB.fallback_font
	var label: String = STATE_NAMES[state]
	var pos := Vector2(-50, -52)
	draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, 4, Color("16161f"))
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, STATE_COLORS[state])
	if Config.show_debug:
		draw_arc(Vector2.ZERO, Config.WOLF_SIGHT_RADIUS, 0, TAU, 48, Color(1, 0.85, 0.2, 0.2))
		draw_arc(Vector2.ZERO, Config.WOLF_DOG_FEAR_RADIUS, 0, TAU, 48, Color(0.46, 0.73, 0.74, 0.4))
		if is_instance_valid(target):
			draw_line(Vector2.ZERO, target.position - position, STATE_COLORS[state], 2.0)
		if state == State.PROWL:
			draw_line(Vector2.ZERO, _wander_point - position, Color(1, 1, 1, 0.2))
