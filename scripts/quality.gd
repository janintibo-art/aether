class_name Quality
extends RefCounted

## Réglages de fluidité : qualité Basse (0), Moyenne (1), Haute (2), Ultra (3, PC seulement).
## Appliqués après la construction du monde, puis à chaque changement d'option.
## PC : rendu Forward+ (occlusion ambiante, lumière indirecte, reflets et ombres douces en ultra).
## Quest : rendu Compatibilité léger ; « Moyenne » = rendu d'origine (sans lueur ni ombres, MSAA 2x).

const NAMES := ["basse", "moyenne", "haute", "ultra"]
const MOTES := [0.4, 0.75, 1.0, 1.0]


static func max_level() -> int:
	return 2 if OS.has_feature("android") else 3


static func default_level() -> int:
	return 1 if OS.has_feature("android") else 3


## Ultra sur écran : autant de pixels calculés qu'un 1080p en 2x2 (8,3 millions), au plus 2x2.
## 1080p -> 2.0, 1440p -> 1.5, 4K -> 1.0 : l'ultra reste fluide sur les grands écrans.
static func supersample_scale(viewport: Viewport) -> float:
	var size := viewport.get_visible_rect().size
	var pixels := maxf(size.x * size.y, 1.0)
	return clampf(snappedf(sqrt(1920.0 * 1080.0 * 4.0 / pixels), 0.05), 1.0, 2.0)


static func is_advanced() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


static func apply(root: Node, viewport: Viewport) -> void:
	var q := clampi(Game.quality, 0, max_level())
	var mobile := OS.has_feature("android")
	var adv := is_advanced()
	# Résolution 3D et anticrénelage
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	# Ultra sur écran : rendu en 2x2 puis réduit (suréchantillonnage), image nette sans flou d'anticrénelage
	var supersample := adv and q == 3 and not Game.xr_active
	if q == 0:
		viewport.scaling_3d_scale = 0.8 if mobile else 0.75
	else:
		viewport.scaling_3d_scale = supersample_scale(viewport) if supersample else 1.0
	viewport.msaa_3d = Viewport.MSAA_2X if supersample else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.mesh_lod_threshold = 0.5 if q == 3 else 1.0
	if adv:
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if q == 3 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	# Environnement : lueur partout sauf Quest ; effets d'écran seulement en Forward+
	for we in root.find_children("*", "WorldEnvironment", true, false):
		var env := (we as WorldEnvironment).environment
		if env == null:
			continue
		env.glow_enabled = not mobile and q >= 1
		if not env.has_meta("glow_base"):
			env.set_meta("glow_base", env.glow_intensity)
		env.glow_intensity = float(env.get_meta("glow_base"))
		# Lueur serrée autour des néons en Forward+ (les grands niveaux voilaient l'image)
		if not env.has_meta("glow_threshold_base"):
			env.set_meta("glow_threshold_base", env.glow_hdr_threshold)
		env.glow_hdr_threshold = float(env.get_meta("glow_threshold_base")) + (0.35 if adv else 0.0)
		if adv:
			env.set_glow_level(0, 0.0)
			env.set_glow_level(1, 0.6)
			env.set_glow_level(2, 1.0)
			env.set_glow_level(3, 0.7)
			env.set_glow_level(4, 0.25)
			env.set_glow_level(5, 0.0)
			env.set_glow_level(6, 0.0)
		env.ssao_enabled = adv and q >= 2
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.6 if q == 3 else 1.2
		env.ssao_power = 1.3
		env.ssao_detail = 0.6
		env.ssao_light_affect = 0.15
		env.ssil_enabled = adv and q == 3
		env.ssil_radius = 4.0
		env.ssil_intensity = 0.7
		env.ssr_enabled = adv and q == 3
		env.ssr_max_steps = 64
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.3
		# Profondeur : perspective aérienne et brume basse (PC, haute et ultra)
		if env.has_meta("depth_fog"):
			var df: Array = env.get_meta("depth_fog")
			env.fog_aerial_perspective = float(df[0]) if (adv and q >= 2) else 0.0
			env.fog_height = float(df[1])
			env.fog_height_density = float(df[2]) if (adv and q >= 2) else 0.0
	# Pas de flou de profondeur : il rendait des zones floues en ultra
	var cam := viewport.get_camera_3d()
	if cam != null:
		cam.attributes = null
	for l in root.find_children("*", "DirectionalLight3D", true, false):
		var light := l as DirectionalLight3D
		if not light.has_meta("shadow_base"):
			light.set_meta("shadow_base", light.directional_shadow_max_distance)
		light.shadow_enabled = not mobile and q >= 1
		var base: float = light.get_meta("shadow_base")
		light.directional_shadow_max_distance = maxf(base, 90.0) if q == 3 else (base if q == 2 else minf(base, 30.0))
		light.shadow_blur = 1.5 if q == 3 else 1.0
		# Reflet du soleil moins éblouissant sur les sols polis (faisait une tache claire)
		light.light_specular = 0.45
	# Les lampes ponctuelles projettent des ombres en ultra
	for l in root.find_children("*", "OmniLight3D", true, false):
		(l as OmniLight3D).shadow_enabled = adv and q == 3 and (l as OmniLight3D).omni_range >= 12.0
	# Particules d'ambiance
	var ratio: float = MOTES[q] if not mobile else [0.4, 1.0, 1.0][q]
	for p in root.find_children("*", "CPUParticles3D", true, false):
		var part := p as CPUParticles3D
		if not part.has_meta("amount_base"):
			part.set_meta("amount_base", part.amount)
		var n := maxi(1, int(round(int(part.get_meta("amount_base")) * ratio)))
		if part.amount != n:
			part.amount = n
