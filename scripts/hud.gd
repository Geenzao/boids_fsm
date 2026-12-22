class_name Hud
extends CanvasLayer
## Tout l'affichage par-dessus le jeu, avec l'interface Fellwatch :
## - le bandeau du haut (moutons parqués, mangés, temps, aboiement prêt),
## - l'écran de départ (commandes), l'écran de fin,
## - la légende du debug (F1) avec l'état de chaque loup, l'indicateur de ralenti (F2).
## Les textures de l'interface sont agrandies x2 au chargement (pixels nets).

const COLOR_TEXT := Color("faf6e8")
const COLOR_DIM := Color("979f9a")
const COLOR_GOOD := Color("8eb04a")
const COLOR_BAD := Color("e9594b")
const COLOR_WARN := Color("f8cd58")
const COLOR_OUTLINE := Color("16161f")

var _penned_label: Label
var _lost_label: Label
var _time_label: Label
var _bark_icon: TextureRect
var _slowmo_label: Label
var _debug_panel: Control
var _wolves_label: RichTextLabel
var _intro: Control
var _end: Control
var _end_title: Label
var _end_text: Label

var _panel_style: StyleBoxTexture
var _key_style: StyleBoxTexture


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel_style = _make_style("ui_panel.png", Rect2(0, 0, 48, 48), 12, 4)
	_key_style = _make_style("ui_prompt.png", Rect2(0, 0, 16, 16), 4, 4)
	_build_top_bar()
	_build_debug_panel()
	_build_intro()
	_build_end()
	_build_credits()


# --- Mise à jour (appelée par main.gd à chaque image) -----------------------

func update_status(penned: int, total: int, lost: int, time_left: float, bark_ready: bool) -> void:
	_penned_label.text = "%d / %d" % [penned, total]
	_lost_label.text = str(lost)
	_lost_label.label_settings.font_color = COLOR_BAD if lost > 0 else COLOR_TEXT
	_time_label.text = format_time(time_left)
	_time_label.label_settings.font_color = COLOR_BAD if time_left < 20.0 else COLOR_TEXT
	_bark_icon.modulate.a = 1.0 if bark_ready else 0.3
	_slowmo_label.visible = Engine.time_scale < 1.0
	_debug_panel.visible = Config.show_debug


## Une ligne par loup dans la légende du debug : son état et depuis combien de temps.
func update_wolves(wolves: Array) -> void:
	if not _debug_panel.visible:
		return
	var text := ""
	for i in wolves.size():
		var wolf: Wolf = wolves[i]
		text += "Loup %d : [color=#%s]%s[/color]  (%.1f s)\n" % [
			i + 1, wolf.STATE_COLORS[wolf.state].to_html(false), wolf.STATE_NAMES[wolf.state], wolf.state_time]
	_wolves_label.text = text if text != "" else "Aucun loup pour l'instant\n"


func show_intro(visible_: bool) -> void:
	_intro.visible = visible_


func show_end(won: bool, message: String) -> void:
	_end_title.text = "Bravo !" if won else "Perdu..."
	_end_title.label_settings.font_color = COLOR_GOOD if won else COLOR_BAD
	_end_text.text = message
	_end.show()


static func format_time(seconds: float) -> String:
	var s := int(ceil(seconds))
	return "%d:%02d" % [s / 60, s % 60]


# --- Construction -----------------------------------------------------------

## Bandeau du haut, centré sur la clôture.
func _build_top_bar() -> void:
	var anchor := CenterContainer.new()
	anchor.size = Vector2(1280, 64)
	add_child(anchor)
	var panel := _panel()
	anchor.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	row.add_child(_icon("ui_flock.png", Rect2(0, 0, 16, 16), 28))
	_penned_label = _label("0 / 0", 22)
	row.add_child(_penned_label)
	row.add_child(_spacer(18))
	row.add_child(_icon("wolf_idle_32x32.png", Rect2(0, 64, 32, 32), 40))
	_lost_label = _label("0", 22)
	row.add_child(_lost_label)
	row.add_child(_spacer(18))
	_time_label = _label("0:00", 22)
	row.add_child(_time_label)
	row.add_child(_spacer(18))
	_bark_icon = _icon("dog_bark_strip4_32x32.png", Rect2(64, 0, 32, 32), 40)
	_bark_icon.tooltip_text = "Aboiement prêt"
	row.add_child(_bark_icon)

	_slowmo_label = _label("RALENTI x%.1f  (F2)" % Config.SLOWMO_SCALE, 20, COLOR_WARN)
	_slowmo_label.position = Vector2(1040, 8)
	_slowmo_label.hide()
	add_child(_slowmo_label)


## Légende du debug (F1), en bas à gauche.
func _build_debug_panel() -> void:
	_debug_panel = _panel()
	_debug_panel.hide()
	add_child(_debug_panel)
	# Ancré en bas à gauche, et grandit vers le haut.
	_debug_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_debug_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_debug_panel.offset_left = 40
	_debug_panel.offset_bottom = -56
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_debug_panel.add_child(column)

	column.add_child(_label("Moutons (boids)", 16, COLOR_WARN))
	column.add_child(_legend(Color(1, 1, 1, 0.7), "perception des voisins (Area2D)"))
	column.add_child(_legend(Color(1, 0.3, 0.3), "séparation / peur du chien"))
	column.add_child(_legend(Color(1, 0.85, 0.2), "vitesse"))
	column.add_child(_legend(Color(1, 0.6, 0.2), "obstacles et zone d'évitement"))
	column.add_child(_legend(Color(0.3, 0.6, 1.0), "enclos et zone d'attraction (cible)"))
	column.add_child(_label("Loups (FSM)", 16, COLOR_WARN))
	column.add_child(_legend(Color(1, 0.85, 0.2, 0.6), "champ de vision"))
	column.add_child(_legend(Color(0.46, 0.73, 0.74), "distance de fuite face au chien"))
	_wolves_label = RichTextLabel.new()
	_wolves_label.bbcode_enabled = true
	_wolves_label.fit_content = true
	_wolves_label.scroll_active = false
	_wolves_label.custom_minimum_size = Vector2(300, 0)
	_wolves_label.add_theme_font_size_override("normal_font_size", 15)
	_wolves_label.add_theme_color_override("default_color", COLOR_TEXT)
	column.add_child(_wolves_label)


## Écran de départ : le but et les commandes.
func _build_intro() -> void:
	_intro = _overlay()
	var center: CenterContainer = _intro.get_child(0)
	var panel := _panel()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var title := _label("Chien de berger", 44, COLOR_WARN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var goal := _label("Ramène le troupeau dans l'enclos avant la fin du temps.\n"
		+ "Les loups chassent les moutons isolés : garde le troupeau groupé !", 18)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(goal)
	column.add_child(_spacer(6))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	_control_row(grid, ["Flèches", "Z Q S D"], "déplacer le chien")
	_control_row(grid, ["Espace"], "aboyer (fait peur de plus loin)")
	_control_row(grid, ["F1"], "voir l'IA (boids et états des loups)")
	_control_row(grid, ["F2"], "ralenti")
	_control_row(grid, ["R"], "rejouer")

	column.add_child(_spacer(6))
	var start := _label("Entrée pour commencer", 22, COLOR_GOOD)
	start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(start)


## Écran de fin.
func _build_end() -> void:
	_end = _overlay()
	_end.hide()
	var center: CenterContainer = _end.get_child(0)
	var panel := _panel()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	_end_title = _label("", 44)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_end_title)
	_end_text = _label("", 22)
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_end_text)
	var again := HBoxContainer.new()
	again.alignment = BoxContainer.ALIGNMENT_CENTER
	again.add_theme_constant_override("separation", 10)
	again.add_child(_key("R"))
	again.add_child(_label("rejouer", 20))
	column.add_child(again)


func _build_credits() -> void:
	var credits := _label("Graphismes : Whitecoat Pixels, Fellwatch", 13, COLOR_DIM)
	credits.position = Vector2(36, 690)
	add_child(credits)


# --- Petites briques --------------------------------------------------------

## Style 9-slice à partir d'une image de l'interface, agrandie x2 (pixels nets).
func _make_style(sheet: String, region: Rect2, margin: int, padding: int) -> StyleBoxTexture:
	var image := (load(Config.SHEETS + sheet) as Texture2D).get_image().get_region(Rect2i(region))
	image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	style.set_texture_margin_all(margin * 2)
	style.set_content_margin_all(margin + padding)  # le contenu peut mordre sur le bord
	return style


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style)
	return panel


## Une touche du clavier dessinée avec ui_prompt.
func _key(text: String) -> PanelContainer:
	var key := PanelContainer.new()
	var style := _key_style.duplicate() as StyleBoxTexture
	style.content_margin_left = 12
	style.content_margin_right = 12
	key.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", COLOR_OUTLINE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.add_child(label)
	return key


func _control_row(grid: GridContainer, keys: Array, description: String) -> void:
	var keys_row := HBoxContainer.new()
	keys_row.add_theme_constant_override("separation", 6)
	for i in keys.size():
		if i > 0:
			keys_row.add_child(_label("/", 18, COLOR_DIM))
		keys_row.add_child(_key(keys[i]))
	grid.add_child(keys_row)
	grid.add_child(_label(description, 18))


func _label(text: String, size: int, color := COLOR_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	var settings := LabelSettings.new()
	settings.font_size = size
	settings.font_color = color
	settings.outline_size = 5
	settings.outline_color = COLOR_OUTLINE
	label.label_settings = settings
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _legend(color: Color, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var swatch := ColorRect.new()
	swatch.color = color
	swatch.custom_minimum_size = Vector2(14, 14)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	row.add_child(_label(text, 15))
	return row


func _icon(sheet: String, region: Rect2, size: int) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(Config.SHEETS + sheet)
	atlas.region = region
	var icon := TextureRect.new()
	icon.texture = atlas
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size, size)
	return icon


func _spacer(width: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(width, 0)
	return spacer


## Fond assombri plein écran avec un CenterContainer dedans.
func _overlay() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	return dim
