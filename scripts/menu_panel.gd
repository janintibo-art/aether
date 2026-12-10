class_name MenuPanel
extends Node3D

## Panneau de menu flottant (menu titre et pause), utilisable au casque (rayon de la main droite
## + gâchette) comme sur PC (souris). Il gère lui-même ses pages et les options ;
## les actions de jeu sont envoyées par le signal « request ».

signal request(action: String)

const LAYER_UI := 16
const WIDTH := 1.1
const ROW := 0.15
const GAP := 0.02
const ACCENT := Color(0.25, 0.9, 1.0)

var in_game := false
var _page := ""
var _rows: Node3D
var _title: Label3D
var _buttons: Dictionary = {}
var _hovered: StaticBody3D = null
var _bg: MeshInstance3D
var _logo: Sprite3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_panel")
	_bg = MeshInstance3D.new()
	add_child(_bg)
	_title = Label3D.new()
	_title.font_size = 64
	_title.pixel_size = 0.0016
	_title.outline_size = 12
	_title.render_priority = 3
	_title.outline_render_priority = 2
	_title.modulate = Color(0.9, 0.98, 1.0)
	_title.outline_modulate = Color(0.02, 0.05, 0.12, 0.9)
	add_child(_title)
	_rows = Node3D.new()
	add_child(_rows)
	_logo = Sprite3D.new()
	_logo.texture = load("res://assets/logo.png")
	_logo.pixel_size = 0.0013
	_logo.shaded = false
	_logo.render_priority = 3
	_logo.position = Vector3(0, 0.5, 0)
	add_child(_logo)
	Game.settings_changed.connect(func() -> void:
		if _page == "options":
			show_page("options"))
	show_page("pause" if in_game else "title")


func show_page(page: String) -> void:
	_page = page
	for c in _rows.get_children():
		c.queue_free()
	_buttons.clear()
	_hovered = null
	var items: Array = []
	match page:
		"title":
			_title.text = "AETHER\nLes Mondes suspendus"
			if Game.max_world > 1:
				items.append(["continue", "Continuer — Monde %d" % Game.max_world, true])
			items.append(["new", "Nouvelle partie", true])
			items.append(["worlds", "Choisir un monde", true])
			items.append(["options", "Options et confort", true])
			items.append(["help", "Commandes", true])
			if not Game.xr_active:
				items.append(["quit", "Quitter", true])
		"worlds":
			_title.text = "Choisir un monde"
			var names := ["Les Jardins célestes", "La Cité silencieuse", "Les Profondeurs de cristal", "Le Désert inversé", "Le Cœur de l'Aether"]
			for i in range(5):
				var open := i + 1 <= Game.max_world
				items.append(["world_%d" % (i + 1), ("%d. " % (i + 1)) + (names[i] if open else "???  (verrouillé)"), open])
			items.append(["back", "Retour", true])
		"options":
			_title.text = "Options et confort"
			items.append(["opt_move", "Déplacement : " + ("continu + téléportation" if Game.continuous_move else "téléportation seule"), true])
			items.append(["opt_turn", "Rotation : " + ("fluide" if Game.smooth_turn else "par crans"), true])
			items.append(["opt_vignette", "Vignettage en mouvement : " + ("oui" if Game.vignette else "non"), true])
			items.append(["opt_seated", "Position : " + ("assis" if Game.seated else "debout"), true])
			items.append(["opt_quality", "Qualité graphique : " + Quality.NAMES[clampi(Game.quality, 0, Quality.max_level())], true])
			items.append(["opt_fps", "Compteur d'images/s : " + ("affiché" if Game.show_fps else "masqué"), true])
			items.append(["step_music", "Musique : %d / 10" % Game.music_volume, true])
			items.append(["step_sfx", "Bruitages : %d / 10" % Game.sfx_volume, true])
			items.append(["back", "Retour", true])
		"pause":
			_title.text = "Pause"
			items.append(["resume", "Reprendre", true])
			items.append(["help", "Commandes", true])
			items.append(["options", "Options et confort", true])
			items.append(["restart", "Recommencer ce monde", true])
			items.append(["title", "Menu titre", true])
	_logo.visible = page == "title"
	if page == "title":
		_title.text = ""
	var height := items.size() * (ROW + GAP) + 0.42
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(WIDTH + 0.16, height, 0.02)
	_bg.mesh = bg_mesh
	_bg.material_override = Palette.ghost(Color(0.03, 0.06, 0.14), 0.82)
	_bg.position = Vector3(0, -height * 0.5 + 0.2, -0.02)
	_title.position = Vector3(0, 0.08, 0)
	var y := -0.16
	for it in items:
		if String(it[0]).begins_with("step_"):
			_add_stepper(it[0], it[1], y)
		else:
			_add_button(it[0], it[1], Vector3(0, y, 0), WIDTH, it[2])
		y -= ROW + GAP


func _add_button(id: String, text: String, pos: Vector3, width: float, enabled: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_UI
	body.collision_mask = 0
	body.position = pos
	body.set_meta("id", id)
	body.set_meta("enabled", enabled)
	_rows.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, ROW, 0.04)
	cs.shape = shape
	body.add_child(cs)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.1, 0.2, 0.35) if enabled else Color(0.08, 0.09, 0.12)
	var m := Build.mesh(body, Build.box_mesh(Vector3(width, ROW, 0.02)), mat, Vector3.ZERO)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.set_meta("mat", mat)
	var edge := Build.mesh(body, Build.box_mesh(Vector3(width, 0.006, 0.024)), Palette.glow(ACCENT if enabled else Color(0.3, 0.32, 0.38), 1.4), Vector3(0, -ROW * 0.5, 0))
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0012
	label.outline_size = 6
	label.render_priority = 3
	label.outline_render_priority = 2
	label.modulate = Color(0.95, 0.98, 1.0) if enabled else Color(0.45, 0.48, 0.55)
	label.position = Vector3(0, 0, 0.015)
	body.add_child(label)
	_buttons[id] = body


func _add_stepper(id: String, text: String, y: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0012
	label.outline_size = 6
	label.render_priority = 3
	label.outline_render_priority = 2
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.position = Vector3(-WIDTH * 0.5 + 0.04, y, 0.015)
	_rows.add_child(label)
	_add_button(id + "_minus", "−", Vector3(WIDTH * 0.5 - 0.27, y, 0), 0.2, true)
	_add_button(id + "_plus", "+", Vector3(WIDTH * 0.5 - 0.06, y, 0), 0.2, true)


## Survol par le pointeur (null = rien).
func hover(body: Object) -> void:
	if body == _hovered:
		return
	if _hovered != null and is_instance_valid(_hovered):
		_set_highlight(_hovered, false)
	_hovered = body as StaticBody3D
	if _hovered != null and bool(_hovered.get_meta("enabled", false)):
		_set_highlight(_hovered, true)
		Sfx.play("blip", -16.0, 1.4)


func _set_highlight(body: StaticBody3D, on: bool) -> void:
	var mat := body.get_meta("mat") as StandardMaterial3D
	if mat != null and bool(body.get_meta("enabled", false)):
		mat.albedo_color = Color(0.18, 0.55, 0.8) if on else Color(0.1, 0.2, 0.35)


func click(body: Object) -> void:
	var b := body as StaticBody3D
	if b == null or not is_instance_valid(b) or not bool(b.get_meta("enabled", false)):
		return
	Sfx.play("blip", -6.0, 0.8)
	var id: String = b.get_meta("id")
	match id:
		"worlds", "options":
			show_page(id)
		"back":
			show_page("pause" if in_game else "title")
		"opt_move":
			Game.toggle_setting("move")
		"opt_turn":
			Game.toggle_setting("turn")
		"opt_vignette":
			Game.toggle_setting("vignette")
		"opt_seated":
			Game.toggle_setting("seated")
		"opt_quality":
			Game.toggle_setting("quality")
		"opt_fps":
			Game.toggle_setting("fps")
		"step_music_minus":
			Game.change_volume("music", -1)
		"step_music_plus":
			Game.change_volume("music", 1)
		"step_sfx_minus":
			Game.change_volume("sfx", -1)
			Sfx.play("chime", -8.0)
		"step_sfx_plus":
			Game.change_volume("sfx", 1)
			Sfx.play("chime", -8.0)
		_:
			request.emit(id)
