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

const NOISE_LIB := """
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i + vec3(0.0, 0.0, 0.0)), hash3(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
"""

## Roche procédurale : marbrure, strates et veines lumineuses (pas de texture à charger).
const ROCK_SHADER := """
shader_type spatial;
uniform vec3 color_a : source_color = vec3(0.3, 0.27, 0.4);
uniform vec3 color_b : source_color = vec3(0.55, 0.5, 0.68);
uniform vec3 crack_color : source_color = vec3(0.3, 1.0, 0.9);
uniform float crack_strength = 0.0;
uniform float scale = 0.45;
varying vec3 wpos;
%s
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 p = wpos * scale;
	float n = vnoise(p) * 0.55 + vnoise(p * 2.1) * 0.3 + vnoise(p * 4.3) * 0.15;
	float strata = sin(wpos.y * 1.3 + n * 7.0) * 0.5 + 0.5;
	vec3 col = mix(color_a, color_b, smoothstep(0.32, 0.68, n));
	col *= 0.8 + 0.2 * strata;
	ALBEDO = col;
	ROUGHNESS = 0.85 - n * 0.35;
	float c = vnoise(p * 1.3 + vec3(7.1, 3.3, 1.7));
	float crack = 1.0 - smoothstep(0.0, 0.012, abs(c - 0.5));
	crack *= smoothstep(0.55, 0.75, vnoise(p * 0.5 + vec3(2.3, 9.1, 4.4)));
	EMISSION = crack_color * crack * crack_strength;
}
"""

## Cristal à facettes : coeur coloré, bords clairs (effet de gemme sans transparence).
const CRYSTAL_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 core : source_color = vec3(0.5, 0.2, 1.0);
uniform vec3 edge : source_color = vec3(0.85, 0.95, 1.0);
uniform float energy = 1.2;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float facet = abs(dot(NORMAL, normalize(vec3(0.35, 0.8, 0.45))));
	ALBEDO = mix(core * (0.45 + 0.75 * facet), edge, f * 0.85) * energy;
}
"""

## Façades d'immeubles : grille de fenêtres, une partie allumée au hasard.
const WINDOWS_SHADER := """
shader_type spatial;
uniform vec3 wall : source_color = vec3(0.2, 0.23, 0.32);
uniform vec3 lit_a : source_color = vec3(1.0, 0.6, 0.35);
uniform vec3 lit_b : source_color = vec3(0.45, 0.7, 1.0);
uniform float lit_ratio = 0.3;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 uv = abs(wnrm.x) > 0.5 ? wpos.zy : wpos.xy;
	vec2 cell = uv / vec2(1.7, 2.4);
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.78);
	float side = 1.0 - step(0.5, abs(wnrm.y));
	win *= side;
	float r = fract(sin(dot(id + floor(wpos.xz * 0.05), vec2(12.9898, 78.233))) * 43758.5453);
	float lit = step(1.0 - lit_ratio, r) * win;
	vec3 lc = mix(lit_a, lit_b, step(0.8, fract(r * 7.13)));
	ALBEDO = wall * (1.0 - win * 0.45);
	ROUGHNESS = mix(0.75, 0.12, win);
	METALLIC = win * 0.6;
	EMISSION = lc * lit * 1.8;
}
"""


static func rock(key: String, a: Color, b: Color, crack: Color = Color.BLACK, crack_strength: float = 0.0, scale: float = 0.45) -> ShaderMaterial:
	var k := "rock_" + key
	if _cache.has(k):
		return _cache[k]
	var m := shader_material(k, ROCK_SHADER % NOISE_LIB)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("crack_color", crack)
	m.set_shader_parameter("crack_strength", crack_strength)
	m.set_shader_parameter("scale", scale)
	return m


static func crystal(key: String, core: Color, edge: Color = Color(0.85, 0.95, 1.0), energy: float = 1.2) -> ShaderMaterial:
	var k := "crystal_" + key
	if _cache.has(k):
		return _cache[k]
	var m := shader_material(k, CRYSTAL_SHADER)
	m.set_shader_parameter("core", core)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("energy", energy)
	return m


static func windows(key: String, wall: Color, lit_ratio: float = 0.3) -> ShaderMaterial:
	var k := "windows_" + key
	if _cache.has(k):
		return _cache[k]
	var m := shader_material(k, WINDOWS_SHADER)
	m.set_shader_parameter("wall", wall)
	m.set_shader_parameter("lit_ratio", lit_ratio)
	return m


## Sable : ondulations des dunes, grains scintillants ; dune_height > 0 soulève le maillage (décor seulement).
const SAND_SHADER := """
shader_type spatial;
uniform vec3 color_a : source_color = vec3(0.55, 0.33, 0.14);
uniform vec3 color_b : source_color = vec3(0.98, 0.74, 0.4);
uniform float scale = 0.25;
uniform float dune_height = 0.0;
uniform float dune_scale = 0.02;
varying vec3 wpos;
%s
float dune(vec2 p) {
	return vnoise(vec3(p * dune_scale, 0.5)) * 0.7 + vnoise(vec3(p * dune_scale * 2.7, 3.5)) * 0.3;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (dune_height > 0.0) {
		float h = dune(wpos.xz);
		float hx = dune(wpos.xz + vec2(1.0, 0.0));
		float hz = dune(wpos.xz + vec2(0.0, 1.0));
		VERTEX.y += h * dune_height;
		NORMAL = normalize(vec3((h - hx) * dune_height, 1.0, (h - hz) * dune_height));
		wpos.y += h * dune_height;
	}
}
void fragment() {
	vec3 p = wpos * scale;
	float n = vnoise(p * 0.6) * 0.6 + vnoise(p * 1.7) * 0.4;
	float rip = sin((wpos.x * 0.8 + wpos.z * 1.9) * 2.6 + n * 9.0) * 0.5 + 0.5;
	vec3 col = mix(color_a, color_b, smoothstep(0.2, 0.8, n));
	col *= 0.82 + 0.18 * rip;
	ALBEDO = col;
	ROUGHNESS = 0.92;
	float fade = 1.0 - smoothstep(5.0, 22.0, length(CAMERA_POSITION_WORLD - wpos));
	float g = hash3(floor(wpos * 45.0));
	float sparkle = step(0.996, g) * fade;
	EMISSION = vec3(1.0, 0.9, 0.7) * sparkle * 1.1;
}
"""


static func sand(key: String, a: Color, b: Color, scale: float = 0.25, dune_height: float = 0.0) -> ShaderMaterial:
	var k := "sand_" + key
	if _cache.has(k):
		return _cache[k]
	var m := shader_material(k, SAND_SHADER % NOISE_LIB)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("dune_height", dune_height)
	return m


## Planète teintée (même shader que la planète des Jardins, couleurs libres).
static func planet_tinted(key: String, ocean: Color, cloud: Color, rim: Color) -> ShaderMaterial:
	var k := "planet_" + key
	if _cache.has(k):
		return _cache[k]
	var m := shader_material(k, PLANET_SHADER)
	m.set_shader_parameter("ocean", ocean)
	m.set_shader_parameter("cloud", cloud)
	m.set_shader_parameter("rim_color", rim)
	return m


## Sol de station : noir brillant, grille d'énergie et impulsions qui circulent.
const TECH_FLOOR_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.02, 0.025, 0.04);
uniform vec3 line : source_color = vec3(0.25, 0.6, 1.0);
uniform float cell = 2.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 g = abs(fract(wpos.xz / cell + 0.5) - 0.5) * cell;
	float l = 1.0 - smoothstep(0.015, 0.04, min(g.x, g.y));
	float pulse = smoothstep(0.92, 1.0, fract(wpos.z * 0.05 + TIME * 0.25));
	ALBEDO = base;
	ROUGHNESS = 0.12;
	METALLIC = 0.6;
	EMISSION = line * l * (0.7 + pulse * 2.5);
}
"""

## Cœur de l'Aether : sphère d'énergie animée (bandes, bord lumineux).
const HEART_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 core : source_color = vec3(0.15, 0.45, 1.0);
uniform vec3 edge : source_color = vec3(0.85, 0.95, 1.0);
uniform float energy = 1.6;
varying vec3 lpos;
%s
void vertex() {
	lpos = VERTEX;
}
void fragment() {
	vec3 n = normalize(lpos);
	float flow = vnoise(n * 3.0 + vec3(0.0, TIME * 0.4, 0.0)) * 0.6 + vnoise(n * 7.0 - vec3(TIME * 0.3)) * 0.4;
	float bands = smoothstep(0.45, 0.5, abs(fract(flow * 4.0) - 0.5));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = mix(core * 0.6, edge, bands * 0.5 + rim);
	ALBEDO = col * energy;
}
"""


static func tech_floor(key: String, base: Color, line: Color, cell: float = 2.0) -> ShaderMaterial:
	var k := "tech_" + key
	if _cache.has(k):
		return _cache[k]
	var m := shader_material(k, TECH_FLOOR_SHADER)
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("line", line)
	m.set_shader_parameter("cell", cell)
	return m


static func heart() -> ShaderMaterial:
	return shader_material("heart", HEART_SHADER % NOISE_LIB)


## Cascade : rideau d'eau animé (stries qui tombent), translucide.
const WATERFALL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(0.7, 0.92, 1.0);
uniform float speed = 1.2;
void fragment() {
	float col = floor(UV.x * 24.0);
	float jitter = fract(sin(col * 12.9898) * 43758.5453);
	float flow = fract(UV.y * (2.0 + jitter) - TIME * speed * (0.8 + jitter * 0.6));
	float streak = smoothstep(0.0, 0.5, flow) * smoothstep(1.0, 0.6, flow);
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float fade = smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.03, UV.y);
	ALBEDO = mix(color, vec3(1.0), streak * 0.7);
	ALPHA = (0.28 + streak * 0.5) * edge * fade;
}
"""


static func waterfall() -> ShaderMaterial:
	return shader_material("waterfall", WATERFALL_SHADER)
