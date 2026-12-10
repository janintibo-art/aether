class_name Palette
extends RefCounted

## Couleurs et matériaux partagés d'AETHER.
## Les matériaux sont mis en cache pour limiter les changements d'état sur Quest 3.

const WHITE := Color(0.97, 0.97, 0.98)
const STONE := Color(0.78, 0.74, 0.76)
const ROCK := Color(0.6, 0.57, 0.58)
const CYAN := Color(0.25, 0.9, 1.0)
const ROSE := Color(1.0, 0.42, 0.62)
const CORAL := Color(0.95, 0.3, 0.3)
const LEAF := Color(0.8, 0.09, 0.16)
const TRUNK := Color(0.32, 0.2, 0.18)
const DARK := Color(0.08, 0.09, 0.13)
const GOLD := Color(1.0, 0.78, 0.35)
const PEACH := Color(1.0, 0.58, 0.42)
const GROOVE := Color(0.72, 0.75, 0.84)

const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 top_color : source_color = vec3(1.0, 0.95, 0.97);
uniform vec3 bottom_color : source_color = vec3(0.68, 0.6, 0.86);
uniform vec3 rim_color : source_color = vec3(1.0, 0.78, 0.88);
varying float world_up;
void vertex() {
	world_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}
void fragment() {
	float t = smoothstep(-0.35, 0.85, world_up);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(bottom_color, top_color, t) + rim_color * rim * 0.25;
}
"""

const PLANET_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 ocean : source_color = vec3(0.36, 0.55, 0.88);
uniform vec3 cloud : source_color = vec3(0.93, 0.96, 1.0);
uniform vec3 rim_color : source_color = vec3(0.75, 0.88, 1.0);
varying vec3 local_pos;
float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
}
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}
void vertex() {
	local_pos = VERTEX;
}
void fragment() {
	vec3 n = normalize(local_pos);
	float clouds = noise(n * 3.0) * 0.55 + noise(n * 7.0) * 0.3 + noise(n * 16.0) * 0.15;
	vec3 col = mix(ocean, cloud, smoothstep(0.42, 0.7, clouds));
	float lit = clamp(dot(n, normalize(vec3(0.7, 0.45, 0.55))) * 0.55 + 0.6, 0.3, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = col * lit + rim_color * rim * 0.9;
}
"""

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


## Matériau blanc poli : reflète le ciel comme le sol de l'illustration.
static func polished(color: Color, roughness: float = 0.1, metallic: float = 0.35) -> StandardMaterial3D:
	var key := "polished_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.8
	_cache[key] = m
	return m


## Feuillage : légèrement lumineux pour garder des rouges éclatants à l'ombre.
static func leaf(color: Color) -> StandardMaterial3D:
	var key := "leaf_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.18
	_cache[key] = m
	return m


static func shader_material(key: String, code: String) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key]
	var shader := Shader.new()
	shader.code = code
	var m := ShaderMaterial.new()
	m.shader = shader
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


static func cloud() -> ShaderMaterial:
	return shader_material("cloud", CLOUD_SHADER)


static func planet() -> ShaderMaterial:
	return shader_material("planet", PLANET_SHADER)
