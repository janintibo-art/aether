extends Node3D

## Point d'entrée d'AETHER. Démarre OpenXR si un casque est présent, sinon le mode PC.
## Charge le monde courant (Game.world_index).

const LAST_WORLD := 5

var player: AetherPlayer
var world: AetherWorld
var _ending := false
var _pause_panel: MenuPanel


func _ready() -> void:
	Game.reset_run()
	var use_xr := _init_xr()
	Game.xr_active = use_xr

	player = AetherPlayer.new()
	player.name = "Player"
	add_child(player)
	player.setup(use_xr)

	match Game.world_index:
		0:
			world = WorldMenu.new()
			world.name = "MenuTitre"
		2:
			world = WorldCity.new()
			world.name = "CiteSilencieuse"
		3:
			world = WorldDepths.new()
			world.name = "ProfondeursCristal"
		4:
			world = WorldDesert.new()
			world.name = "DesertInverse"
		5:
			world = WorldHeart.new()
			world.name = "CoeurAether"
		1:
			world = WorldGarden.new()
			world.name = "JardinsCelestes"
	add_child(world)
	world.build(player)
	Depth.decorate(world)
	Quality.apply(self, get_viewport())
	Game.settings_changed.connect(func() -> void: Quality.apply(self, get_viewport()))
	get_viewport().size_changed.connect(func() -> void: Quality.apply(self, get_viewport()))
	Sfx.music(Game.world_index)
	if world is WorldMenu:
		(world as WorldMenu).panel.request.connect(_on_menu_request)
	else:
		Game.unlock(Game.world_index)
	player.menu_pressed.connect(_toggle_pause)
	world.finished.connect(_on_world_finished)

	player.respawn(world.get_spawn())
	Game.player_died.connect(_on_player_died)

	if Game.world_index == 1:
		Game.say("AETHER — Les Jardins célestes", 4.0)
		Game.say("« Tu n'es pas le dernier survivant. Tu es le premier à te réveiller. »", 6.0)
		if use_xr:
			Game.say("Vise un cristal d'Aether avec la main gauche et maintiens la gâchette pour l'attirer. Pose les 3 cristaux sur les socles.", 8.0)
			Game.say("Bouton Menu (main gauche) : afficher les commandes.", 4.0)
		else:
			Game.say("Clique pour capturer la souris. Clic droit maintenu sur un cristal : télékinésie. Pose les 3 cristaux sur les socles.", 8.0)
			Game.say("Touche H : afficher les commandes. F3 : compteur d'images/s. F5 : monde suivant (test).", 5.0)


func _init_xr() -> bool:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null or not xr.is_initialized():
		print("AETHER : pas de casque OpenXR, mode PC.")
		return false
	get_viewport().use_xr = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var oxr := xr as OpenXRInterface
	if oxr != null:
		oxr.pose_recentered.connect(_on_pose_recentered)
	print("AETHER : OpenXR actif.")
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_F5:
			_go_to_world(Game.world_index % LAST_WORLD + 1)
		elif key == KEY_F3:
			Game.toggle_setting("fps")
		elif key == KEY_ESCAPE or key == KEY_TAB:
			_toggle_pause()


func _on_pose_recentered() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _on_player_died() -> void:
	Game.say("Ton corps se dissout dans l'Aether… puis se reforme.", 4.0)
	Game.heal_full()
	player.respawn(player.spawn_point, player.spawn_up)


func _on_world_finished() -> void:
	if _ending:
		return
	_ending = true
	if Game.world_index < LAST_WORLD:
		Game.say("Le portail t'emporte vers le monde suivant…", 4.0)
		get_tree().create_timer(4.0, true, false, true).timeout.connect(_go_to_world.bind(Game.world_index + 1))
	else:
		Game.say("AETHER — Les Mondes suspendus. Merci d'avoir joué !", 7.0)
		get_tree().create_timer(10.0, true, false, true).timeout.connect(_go_to_world.bind(0))


func _go_to_world(index: int) -> void:
	get_tree().paused = false
	Game.world_index = index
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- Pause et menus

func _toggle_pause() -> void:
	if Game.world_index == 0 or _ending:
		return
	if _pause_panel != null:
		_close_pause()
		return
	get_tree().paused = true
	_pause_panel = MenuPanel.new()
	_pause_panel.in_game = true
	add_child(_pause_panel)
	var head := player.get_head()
	var fwd := -head.global_transform.basis.z
	var up := player.up_dir
	fwd = (fwd - up * fwd.dot(up)).normalized()
	if fwd.length() < 0.1:
		fwd = -player.global_transform.basis.z
	var pos := head.global_position + fwd * 1.5 + up * 0.25
	_pause_panel.global_transform = Transform3D(Basis.looking_at(fwd, up), pos)
	_pause_panel.request.connect(_on_menu_request)
	Sfx.play("blip", -4.0, 0.7)


func _close_pause() -> void:
	if _pause_panel != null:
		_pause_panel.queue_free()
		_pause_panel = null
	get_tree().paused = false
	if not Game.xr_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_menu_request(action: String) -> void:
	match action:
		"resume":
			_close_pause()
		"help":
			player.show_help()
		"restart":
			_go_to_world(Game.world_index)
		"title":
			_go_to_world(0)
		"continue":
			_go_to_world(Game.max_world)
		"new":
			_go_to_world(1)
		"quit":
			get_tree().quit()
		_:
			if action.begins_with("world_"):
				_go_to_world(int(action.substr(6)))
