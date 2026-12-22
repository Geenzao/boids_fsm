class_name Sheep
extends Node2D
## Un mouton = un boid (Craig Reynolds, 1987).
##
## À chaque image, le mouton calcule une force de pilotage (« steering ») par règle,
## les pondère, les additionne, puis met à jour sa vitesse et sa position :
##   1. cohésion   : aller vers le centre de ses voisins      (moveCloser du cours)
##   2. alignement : prendre la direction moyenne des voisins (moveWith)
##   3. séparation : s'écarter des voisins trop proches      (moveAway)
##   + rester dans le pré, et un peu d'errance,
##   + fuir ce qui fait peur (groupe "scary" : le chien, plus tard les loups),
##   + contourner les obstacles (groupe "obstacles" : rochers, arbres, murs),
##   + près de l'ouverture de l'enclos, aller vers l'intérieur (la « cible »).
## La peur se propage toute seule : les moutons proches du chien accélèrent,
## et l'alignement entraîne le reste du troupeau.
## Un mouton entré dans l'enclos est « parqué » : il ne fuit plus, reste dedans et broute.
##
## Voisinage : plutôt que de tester tous les moutons (O(n²)), chaque mouton a une
## Area2D « Neighborhood » qui détecte le « Body » des autres moutons (astuce du cours).

var velocity := Vector2.ZERO
## Liste des moutons actuellement dans le rayon de perception.
var neighbors: Array[Sheep] = []
## Les voisins « du même côté » : parqués avec parqués, libres avec libres.
## Cohésion et alignement ne suivent qu'eux (la séparation, elle, vaut pour tous).
var flockmates: Array[Sheep] = []
## Vrai une fois le mouton entré dans l'enclos (définitif).
var penned := false
var _wander_angle := 0.0
var _pen: Pen

@onready var sprite: AnimalSprite = $Sprite
@onready var neighborhood: Area2D = $Neighborhood


func _ready() -> void:
	sprite.add_directional("idle", Config.SHEETS + "sheep_idle_32x32.png", [600, 200, 600, 200])
	sprite.add_directional("walk", Config.SHEETS + "sheep_walk_32x32.png", AnimalSprite.same(130, 6))
	sprite.add_strip("graze", Config.SHEETS + "sheep_graze_strip6_32x32.png", [300, 200, 200, 300, 200, 200])
	sprite.add_strip("alarm", Config.SHEETS + "sheep_alarm_strip4_32x32.png", [80, 80, 200, 200], false)

	(neighborhood.get_node("CollisionShape2D").shape as CircleShape2D).radius = Config.NEIGHBOR_RADIUS
	neighborhood.area_entered.connect(_on_neighbor_entered)
	neighborhood.area_exited.connect(_on_neighbor_exited)

	_wander_angle = randf() * TAU
	velocity = Vector2.RIGHT.rotated(_wander_angle) * Config.SHEEP_CRUISE_SPEED
	_pen = get_tree().get_first_node_in_group("pen")
	add_to_group("sheep")


## Mordu par un loup.
func die() -> void:
	Fx.spawn(get_parent(), "fx_bite_strip4_32x32.png", 32, [40, 50, 70, 90], position + Vector2(0, -14))
	queue_free()


func _physics_process(delta: float) -> void:
	# Un voisin mangé par un loup disparaît : on le retire de la liste.
	neighbors = neighbors.filter(func(other) -> bool: return is_instance_valid(other) and not other.is_queued_for_deletion())
	flockmates = neighbors.filter(func(other: Sheep) -> bool: return other.penned == penned)
	if not penned and _pen != null and _pen.interior.has_point(position):
		penned = true

	var force := Vector2.ZERO
	var cruise := Config.SHEEP_CRUISE_SPEED
	if penned:
		# Dans l'enclos : on ne garde que la séparation, on reste dedans et on se calme.
		force += _separation() * Config.W_SEPARATION
		force += _stay_in(_pen.interior.grow(-24.0)) * Config.W_BOUNDS
		cruise = 0.0
	else:
		force += _cohesion() * Config.W_COHESION
		force += _alignment() * Config.W_ALIGNMENT
		force += _separation() * Config.W_SEPARATION
		force += _stay_in(Config.FIELD.grow(-Config.BOUNDS_MARGIN)) * Config.W_BOUNDS
		force += _wander(delta) * Config.W_WANDER
		force += _flee() * Config.W_FLEE
		force += _seek_pen() * Config.W_SEEK
	force += _avoid_obstacles() * Config.W_AVOID
	force = (force * Config.SHEEP_STEER_ACCEL).limit_length(Config.SHEEP_MAX_ACCEL)
	velocity += force * delta

	# Les règles orientent le mouton ; sa vitesse, elle, revient doucement
	# à la vitesse de croisière (après une accélération, il se calme).
	var speed := move_toward(velocity.length(), cruise, Config.SHEEP_SPEED_RELAX * delta)
	velocity = velocity.normalized() * minf(speed, Config.SHEEP_MAX_SPEED)
	position += velocity * delta
	position = position.clamp(Config.FIELD.position, Config.FIELD.end)
	_push_out_of_obstacles()

	_animate()
	queue_redraw()


# --- Les règles -------------------------------------------------------------
# Chaque règle renvoie un vecteur d'environ 1 au maximum ;
# il est pondéré (W_...) puis ajouté à la vitesse.

## Vers le centre des voisins, d'autant plus fort qu'on en est loin.
func _cohesion() -> Vector2:
	if flockmates.is_empty():
		return Vector2.ZERO
	var center := Vector2.ZERO
	for other in flockmates:
		center += other.position
	center /= flockmates.size()
	return (center - position) / Config.NEIGHBOR_RADIUS


## Corrige sa vitesse vers la vitesse moyenne des voisins.
func _alignment() -> Vector2:
	if flockmates.is_empty():
		return Vector2.ZERO
	var average := Vector2.ZERO
	for other in flockmates:
		average += other.velocity
	average /= flockmates.size()
	return (average - velocity) / Config.SHEEP_CRUISE_SPEED


## S'écarte de chaque voisin trop proche : 1 au contact, 0 à SEPARATION_RADIUS.
func _separation() -> Vector2:
	var push := Vector2.ZERO
	for other in neighbors:
		var away: Vector2 = position - other.position
		var d := away.length()
		if d < Config.SEPARATION_RADIUS and d > 0.001:
			push += away / d * (1.0 - d / Config.SEPARATION_RADIUS)
	return push


## Revenir vers l'intérieur d'un rectangle (le pré, ou l'enclos une fois parqué).
func _stay_in(inner: Rect2) -> Vector2:
	var back := Vector2.ZERO
	if position.x < inner.position.x: back.x = 1
	elif position.x > inner.end.x: back.x = -1
	if position.y < inner.position.y: back.y = 1
	elif position.y > inner.end.y: back.y = -1
	return back


## Fuir tout ce qui fait peur : 1 au contact, 0 au bord du rayon de peur.
## Chaque membre du groupe "scary" donne son rayon via fear_radius()
## (celui du chien grandit quand il aboie).
func _flee() -> Vector2:
	var away_total := Vector2.ZERO
	for threat in get_tree().get_nodes_in_group("scary"):
		var radius: float = threat.fear_radius()
		var away: Vector2 = position - threat.position
		var d := away.length()
		if d < radius and d > 0.001:
			away_total += away / d * (1.0 - d / radius)
	return away_total


## La « cible » : près de l'ouverture de l'enclos, on est attiré vers l'intérieur.
## (on vise un point juste derrière l'ouverture pour passer bien au milieu)
func _seek_pen() -> Vector2:
	if _pen == null:
		return Vector2.ZERO
	# Seulement devant l'ouverture (à gauche du mur), pas au-dessus ou au-dessous.
	if position.x > _pen.gate.x or position.distance_to(_pen.gate) > Config.PEN_ATTRACT_RADIUS:
		return Vector2.ZERO
	return (_pen.gate + Vector2(60, 0) - position).normalized()


## Éviter les obstacles : on s'en écarte, mais surtout on glisse sur le côté
## (composante tangentielle) pour les contourner au lieu de rebondir dessus.
## Rochers et murs donnent leur point le plus proche via closest_point().
func _avoid_obstacles() -> Vector2:
	var push := Vector2.ZERO
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		var away: Vector2 = position - obstacle.closest_point(position)
		var gap: float = away.length() - obstacle.radius - Config.SHEEP_RADIUS
		if gap < Config.AVOID_DISTANCE and away != Vector2.ZERO:
			var normal := away.normalized()
			var tangent := normal.orthogonal()
			if tangent.dot(velocity) < 0.0:
				tangent = -tangent  # on contourne du côté où l'on allait déjà
			push += (normal + tangent) * (1.0 - maxf(gap, 0.0) / Config.AVOID_DISTANCE)
	return push


## Filet de sécurité : si un mouton est poussé dans un obstacle, on le ressort.
func _push_out_of_obstacles() -> void:
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		var closest: Vector2 = obstacle.closest_point(position)
		var away := position - closest
		var min_dist: float = obstacle.radius + Config.SHEEP_RADIUS
		if away.length() < min_dist:
			position = closest + (away.normalized() if away != Vector2.ZERO else Vector2.UP) * min_dist


## Une direction qui tourne au hasard, petit à petit.
func _wander(delta: float) -> Vector2:
	_wander_angle += randf_range(-1.0, 1.0) * Config.WANDER_JITTER * delta
	return Vector2.RIGHT.rotated(_wander_angle)


# --- Voisinage (Area2D) -----------------------------------------------------

func _on_neighbor_entered(area: Area2D) -> void:
	var other := area.get_parent() as Sheep
	if other != null and other != self and not neighbors.has(other):
		neighbors.append(other)


func _on_neighbor_exited(area: Area2D) -> void:
	neighbors.erase(area.get_parent())


# --- Affichage --------------------------------------------------------------

func _animate() -> void:
	var speed := velocity.length()
	if speed < 8.0:
		sprite.play("graze")
		sprite.speed_scale = 1.0
	else:
		sprite.play_facing("walk", velocity)
		# Les pattes vont plus vite quand le mouton court.
		sprite.speed_scale = clampf(speed / Config.SHEEP_CRUISE_SPEED, 0.6, 4.0)


func _draw() -> void:
	if not Config.show_debug:
		return
	var eye := Vector2(0, -10)
	draw_arc(eye, Config.NEIGHBOR_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.07))
	draw_arc(eye, Config.SEPARATION_RADIUS, 0, TAU, 24, Color(1, 0.3, 0.3, 0.3))
	for other in neighbors:
		draw_line(eye, other.position - position + eye, Color(1, 1, 1, 0.1))
	draw_line(eye, eye + velocity * 0.8, Color(1, 0.85, 0.2), 2.0)
