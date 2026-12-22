class_name Pen
extends Node2D
## L'enclos, à droite du pré : un muret de pierre sèche (tiles_wall de Fellwatch)
## avec une ouverture à gauche. Les moutons proches de l'ouverture sont attirés
## vers l'intérieur : c'est la « cible » des boids (Sheep._seek_pen).
##
## Il est construit sur une grille de 32 px (tuiles 16x16 affichées en x2).

const TILE := 32
## Colonnes / lignes de la grille occupées par le mur.
const LEFT_COL := 31       # mur de gauche (x = 992..1024)
const RIGHT_COL := 38      # dernière colonne, contre la clôture du pré (x = 1216..1248)
const TOP_ROW := 6         # mur du haut (y = 192..224)
const BOTTOM_ROW := 17     # mur du bas (y = 544..576)
const GATE_FIRST_ROW := 10 # ouverture dans le mur de gauche : lignes 10 à 13 (128 px)
const GATE_LAST_ROW := 13

# Tuiles de tiles_wall.png (8 colonnes x 2 lignes de 16x16).
const H_TILES := [0, 1, 2, 5]  # mur horizontal (quelques variantes)
const V_TILES := [3, 4]        # mur vertical
const V_TOP_END := 12          # bout haut d'un mur vertical
const V_BOTTOM_END := 13       # bout bas d'un mur vertical
const WALL_HALF_THICKNESS := 10.0

## Intérieur de l'enclos : un mouton qui y entre est compté.
var interior := Rect2()
## Milieu de l'ouverture.
var gate := Vector2.ZERO

var _sheet: Texture2D


func _ready() -> void:
	add_to_group("pen")
	_sheet = load(Config.SHEETS + "tiles_wall.png")
	interior = Rect2(
		Vector2((LEFT_COL + 1) * TILE, (TOP_ROW + 1) * TILE),
		Vector2((RIGHT_COL - LEFT_COL) * TILE, (BOTTOM_ROW - TOP_ROW - 1) * TILE))
	gate = Vector2(_center_x(LEFT_COL), (GATE_FIRST_ROW + GATE_LAST_ROW + 1) * TILE / 2.0)
	_build()


func _build() -> void:
	# Murs du haut et du bas (horizontaux).
	for col in range(LEFT_COL, RIGHT_COL + 1):
		_add_tile(H_TILES[col % H_TILES.size()], col, TOP_ROW)
		_add_tile(H_TILES[(col + 2) % H_TILES.size()], col, BOTTOM_ROW)
	# Mur de gauche (vertical), coupé par l'ouverture.
	for row in range(TOP_ROW + 1, BOTTOM_ROW):
		if row >= GATE_FIRST_ROW and row <= GATE_LAST_ROW:
			continue
		var id: int = V_TILES[row % V_TILES.size()]
		if row == GATE_FIRST_ROW - 1:
			id = V_BOTTOM_END
		elif row == GATE_LAST_ROW + 1:
			id = V_TOP_END
		_add_tile(id, LEFT_COL, row)

	# Collisions (segments le long du milieu des tuiles).
	var left := _center_x(LEFT_COL)
	var right := float((RIGHT_COL + 1) * TILE)
	var top := _center_y(TOP_ROW)
	var bottom := _center_y(BOTTOM_ROW)
	_add_wall(Vector2(left, top), Vector2(right, top))
	_add_wall(Vector2(left, bottom), Vector2(right, bottom))
	_add_wall(Vector2(left, top), Vector2(left, GATE_FIRST_ROW * TILE))
	_add_wall(Vector2(left, (GATE_LAST_ROW + 1) * TILE), Vector2(left, bottom))


## Une tuile = un Sprite2D dont l'origine est en bas (pour le tri en Y).
func _add_tile(id: int, col: int, row: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = _sheet
	atlas.region = Rect2((id % 8) * 16, (id / 8) * 16, 16, 16)
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * Config.SPRITE_SCALE
	sprite.offset = Vector2(0, -8)
	sprite.position = Vector2(_center_x(col), (row + 1) * TILE)
	add_child(sprite)


func _add_wall(from: Vector2, to: Vector2) -> void:
	var wall := Wall.new()
	wall.setup(from, to, WALL_HALF_THICKNESS)
	add_child(wall)


func _center_x(col: int) -> float:
	return col * TILE + TILE / 2.0


func _center_y(row: int) -> float:
	return row * TILE + TILE / 2.0


func _draw() -> void:
	if Config.show_debug:
		draw_rect(interior, Color(0.3, 0.6, 1.0, 0.15))
		draw_arc(gate, Config.PEN_ATTRACT_RADIUS, 0, TAU, 48, Color(0.3, 0.6, 1.0, 0.5), 1.5)


func _process(_delta: float) -> void:
	queue_redraw()
