class_name Hud
extends Node3D

## Interface flottante attachée à la caméra (lisible en VR comme sur PC).

var _label: Label3D
var _status: Label3D
var _fps: Label3D
var _fps_timer := 0.0
var _worst_ms := 0.0
var _queue: Array = []
var _time_left := 0.0
var _shown_for := 0.0
var _min_show := 2.5
var _vignette_mat: ShaderMaterial
var _vignette: MeshInstance3D
var _flash := 0.0
var _comfort := 0.0

const VIGNETTE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, blend_mix, fog_disabled;
uniform float comfort = 0.0;
uniform float flash = 0.0;
uniform float blackout = 0.0;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float c = smoothstep(0.55 - comfort * 0.25, 1.0 - comfort * 0.3, d) * comfort;
	float f = smoothstep(0.2, 1.0, d) * flash;
	ALBEDO = mix(vec3(0.0), vec3(1.0, 0.1, 0.25), f / max(c + f, 0.001)) * (1.0 - blackout);
	ALPHA = clamp(c + f + blackout, 0.0, 1.0);
}
"""


func _ready() -> void:
	_label = Label3D.new()
	_label.position = Vector3(0, -0.12, -1.3)
	_label.pixel_size = 0.0011
	_label.font_size = 40
	_label.outline_size = 10
	_label.modulate = Color(0.85, 0.98, 1.0)
	_label.outline_modulate = Color(0.02, 0.04, 0.1, 0.85)
	_label.no_depth_test = true
	_label.render_priority = 10
	_label.outline_render_priority = 9
	_label.width = 900.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.fixed_size = false
	_label.shaded = false
	add_child(_label)

	_status = Label3D.new()
	_status.position = Vector3(0, -0.42, -1.3)
	_status.pixel_size = 0.0011
	_status.font_size = 32
	_status.outline_size = 12
	_status.modulate = Color(1.0, 0.6, 0.75)
	_status.no_depth_test = true
	_status.render_priority = 10
	_status.outline_render_priority = 9
	add_child(_status)

	# Compteur d'images/s (Options, ou F3 sur PC)
	_fps = Label3D.new()
	_fps.position = Vector3(-0.5, 0.3, -1.3)
	_fps.pixel_size = 0.0011
	_fps.font_size = 30
	_fps.outline_size = 10
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fps.no_depth_test = true
	_fps.render_priority = 10
	_fps.outline_render_priority = 9
	_fps.visible = false
	add_child(_fps)

	var shader := Shader.new()
	shader.code = VIGNETTE_SHADER
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = shader
	_vignette_mat.render_priority = 8
	_vignette_mat.set_shader_parameter("comfort", 0.0)
	_vignette_mat.set_shader_parameter("flash", 0.0)
	_vignette_mat.set_shader_parameter("blackout", 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	_vignette = MeshInstance3D.new()
	_vignette.mesh = quad
	_vignette.material_override = _vignette_mat
	_vignette.position = Vector3(0, 0, -0.12)
	_vignette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vignette)

	Game.message.connect(_on_message)
	Game.health_changed.connect(_on_health)
	Game.player_hit.connect(_on_hit)
	_on_health(Game.health, Game.MAX_HEALTH)


var _blackout := 0.0


## Fondu au noir rapide (bascule de gravité) : noir en fade_in s, retour en fade_out s.
## Quand un menu est ouvert, les messages passent au-dessus du panneau.
func set_menu(on: bool, high: bool = false) -> void:
	_label.position.y = (0.85 if high else 0.5) if on else -0.12
	_status.visible = not on


func blackout(fade_in: float, fade_out: float) -> void:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_method(_set_blackout, 0.0, 1.0, fade_in)
	tw.tween_method(_set_blackout, 1.0, 0.0, fade_out)


func _set_blackout(v: float) -> void:
	_blackout = v
	_vignette_mat.set_shader_parameter("blackout", v)


func set_comfort(target: float) -> void:
	_comfort = target


func _process(delta: float) -> void:
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	if _time_left > 0.0:
		_time_left -= real_delta
		_shown_for += real_delta
		# Un message en attente écourte celui affiché, une fois le temps de lecture passé.
		if not _queue.is_empty() and _shown_for > _min_show and _time_left > 0.6:
			_time_left = 0.6
		var fade := clampf(_time_left / 0.6, 0.0, 1.0)
		_label.modulate.a = fade
		_label.outline_modulate.a = 0.85 * fade
		if _time_left <= 0.0:
			_label.text = ""
	if _time_left <= 0.0 and not _queue.is_empty():
		var item: Array = _queue.pop_front()
		_label.text = item[0]
		Sfx.play("blip", -12.0)
		_time_left = item[1]
		_shown_for = 0.0
		_min_show = clampf(_label.text.length() / 16.0, 2.0, item[1])

	_update_fps(real_delta)
	_flash = maxf(_flash - real_delta * 1.5, 0.0)
	var current: float = _vignette_mat.get_shader_parameter("comfort")
	var target := _comfort if Game.vignette else 0.0
	_vignette_mat.set_shader_parameter("comfort", move_toward(current, target, real_delta * 3.0))
	_vignette_mat.set_shader_parameter("flash", _flash)
	_vignette.visible = _flash > 0.0 or current > 0.01 or target > 0.0 or _blackout > 0.0


func _on_message(text: String, duration: float) -> void:
	if _queue.size() > 3:
		_queue.pop_front()
	_queue.append([text, duration])



func _on_hit() -> void:
	_flash = 0.8


func _on_health(value: int, max_value: int) -> void:
	_status.text = "Intégrité %d / %d" % [value, max_value]


func _update_fps(real_delta: float) -> void:
	_fps.visible = Game.show_fps
	if not Game.show_fps:
		return
	_worst_ms = maxf(_worst_ms, real_delta * 1000.0)
	_fps_timer -= real_delta
	if _fps_timer > 0.0:
		return
	_fps_timer = 0.5
	var target := 60.0
	var xr := XRServer.find_interface("OpenXR") as OpenXRInterface
	if Game.xr_active and xr != null and xr.display_refresh_rate > 1.0:
		target = xr.display_refresh_rate
	var fps := Engine.get_frames_per_second()
	_fps.text = "%d i/s  (cible %d)\npire image : %.1f ms\nqualité : %s" % [fps, int(target), _worst_ms, Quality.NAMES[clampi(Game.quality, 0, Quality.max_level())]]
	if fps >= target * 0.95:
		_fps.modulate = Color(0.5, 1.0, 0.6)
	elif fps >= target * 0.8:
		_fps.modulate = Color(1.0, 0.85, 0.4)
	else:
		_fps.modulate = Color(1.0, 0.45, 0.4)
	_worst_ms = 0.0
