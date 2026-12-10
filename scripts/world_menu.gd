class_name WorldMenu
extends WorldGarden

## Menu titre : le sanctuaire des Jardins célestes, le logo dans le ciel, le panneau du menu.

var panel: MenuPanel


func build(p: Node3D) -> void:
	player = p
	_build_environment()
	_build_main_island()
	_build_temple()
	_build_far_world()
	_build_citadel(Vector3(0, -4.0, -78.0))
	_build_clouds()
	Build.motes(self, Vector3(0, 5.0, 0), Vector3(12.0, 3.0, 12.0), Color(0.9, 0.18, 0.25, 0.95), 140, 0.07, Vector3(0.15, -0.22, 0.05), 14.0, false)
	Build.motes(self, Vector3(0, 4.0, -2.0), Vector3(6.0, 4.0, 6.0), Color(0.6, 0.95, 1.0, 0.9), 90, 0.04)

	panel = MenuPanel.new()
	panel.position = Vector3(0, 1.85, 5.1)
	add_child(panel)
	if p.has_method("show_help"):
		p.set("menu_mode", true)
	if Game.xr_active:
		Game.say("Vise le menu avec la main droite, gâchette pour choisir.", 6.0)
	else:
		Game.say("Clique sur le menu pour choisir.", 5.0)


func get_spawn() -> Vector3:
	return Vector3(0, 0.1, 7.0)


func get_title() -> String:
	return "AETHER — Les Mondes suspendus"
