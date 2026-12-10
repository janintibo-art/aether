class_name Palette
extends RefCounted

## Couleurs et matériaux partagés d'AETHER.
## Les matériaux sont mis en cache pour limiter les changements d'état sur Quest 3.

const WHITE := Color(0.93, 0.94, 0.97)
const STONE := Color(0.78, 0.74, 0.76)
const ROCK := Color(0.42, 0.36, 0.42)
const CYAN := Color(0.25, 0.9, 1.0)
const ROSE := Color(1.0, 0.42, 0.62)
const CORAL := Color(0.96, 0.33, 0.33)
const LEAF := Color(0.86, 0.16, 0.22)
const TRUNK := Color(0.32, 0.2, 0.18)
const DARK := Color(0.08, 0.09, 0.13)
const GOLD := Color(1.0, 0.78, 0.35)

static var _cache: Dictionary = {}


static func solid(color: Color, roughness: float = 0.6, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "solid_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	_cache[key] = m
	return m


static func glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var key := "glow_%s_%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color * energy
	m.albedo_color.a = 1.0
	m.disable_fog = true
	_cache[key] = m
	return m


static func ghost(color: Color, alpha: float = 0.45) -> StandardMaterial3D:
	var key := "ghost_%s_%.2f" % [color.to_html(), alpha]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	_cache[key] = m
	return m


## Matériau unique (non partagé), pour les objets dont la couleur change en jeu.
static func unique_glow(color: Color, energy: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color * energy
	m.albedo_color.a = 1.0
	return m


static func cloud() -> StandardMaterial3D:
	var key := "cloud"
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.93, 0.95)
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.55, 0.45, 0.6)
	m.emission_energy_multiplier = 0.6
	_cache[key] = m
	return m
