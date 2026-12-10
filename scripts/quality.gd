class_name Quality
extends RefCounted

## Réglages de fluidité : qualité graphique Basse (0), Moyenne (1), Haute (2).
## Appliqués après la construction du monde, puis à chaque changement d'option.
## Sur Quest, « Moyenne » correspond au rendu d'origine (sans glow ni ombres, MSAA 2x).

const NAMES := ["basse", "moyenne", "haute"]
const MOTES := [0.4, 0.75, 1.0]


static func default_level() -> int:
	return 1 if OS.has_feature("android") else 2


static func apply(root: Node, viewport: Viewport) -> void:
	var q := clampi(Game.quality, 0, 2)
	var mobile := OS.has_feature("android")
	# Résolution 3D et anticrénelage
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if q == 0:
		viewport.scaling_3d_scale = 0.8 if mobile else 0.75
	else:
		viewport.scaling_3d_scale = 1.0
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	# Lueur et ombres : coûteuses, jamais sur Quest
	for we in root.find_children("*", "WorldEnvironment", true, false):
		var env := (we as WorldEnvironment).environment
		if env != null:
			env.glow_enabled = not mobile and q >= 1
	for l in root.find_children("*", "DirectionalLight3D", true, false):
		var light := l as DirectionalLight3D
		if not light.has_meta("shadow_base"):
			light.set_meta("shadow_base", light.directional_shadow_max_distance)
		light.shadow_enabled = not mobile and q >= 1
		var base: float = light.get_meta("shadow_base")
		light.directional_shadow_max_distance = base if q == 2 else minf(base, 30.0)
	# Particules d'ambiance
	var ratio: float = MOTES[q] if not mobile else [0.4, 1.0, 1.0][q]
	for p in root.find_children("*", "CPUParticles3D", true, false):
		var part := p as CPUParticles3D
		if not part.has_meta("amount_base"):
			part.set_meta("amount_base", part.amount)
		var n := maxi(1, int(round(int(part.get_meta("amount_base")) * ratio)))
		if part.amount != n:
			part.amount = n
