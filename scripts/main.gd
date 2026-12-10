extends Node3D

## Point d'entrée d'AETHER. Démarre OpenXR si un casque est présent, sinon le mode PC.

var player: AetherPlayer
var world: WorldGarden
var _ending := false


func _ready() -> void:
	Game.reset_run()
	var use_xr := _init_xr()
	Game.xr_active = use_xr

	player = AetherPlayer.new()
	player.name = "Player"
	add_child(player)
	player.setup(use_xr)

	world = WorldGarden.new()
	world.name = "JardinsCelestes"
	add_child(world)
	world.build(player)
	world.finished.connect(_on_world_finished)

	player.respawn(WorldGarden.SPAWN)
	Game.player_died.connect(_on_player_died)

	Game.say("AETHER — Les Jardins célestes", 4.0)
	Game.say("« Tu n'es pas le dernier survivant. Tu es le premier à te réveiller. »", 6.0)
	if use_xr:
		Game.say("Vise un cristal d'Aether avec la main gauche et maintiens la gâchette pour l'attirer. Pose les 3 cristaux sur les socles.", 8.0)
		Game.say("Bouton Menu (main gauche) : afficher les commandes.", 4.0)
	else:
		Game.say("Clique pour capturer la souris. Clic droit maintenu sur un cristal : télékinésie. Pose les 3 cristaux sur les socles.", 8.0)
		Game.say("Touche H : afficher les commandes.", 4.0)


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


func _on_pose_recentered() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _on_player_died() -> void:
	Game.say("Ton corps se dissout dans l'Aether… puis se reforme.", 4.0)
	Game.heal_full()
	player.respawn(WorldGarden.SPAWN)


func _on_world_finished() -> void:
	if _ending:
		return
	_ending = true
	Game.say("Le portail t'emporte vers la Cité silencieuse…", 5.0)
	Game.say("Fin du prototype — Monde 1 : Les Jardins célestes. Merci d'avoir joué !", 7.0)
	get_tree().create_timer(13.0, true, false, true).timeout.connect(_restart)


func _restart() -> void:
	get_tree().reload_current_scene()
