class_name Art
## Loads models and gives each surface its game material. One cached mesh per model and variant.
extends RefCounted

const LOOK := {   # material name -> shader settings, per race
	"concord": {"detail": "d_metal", "style": 0,
		"hull": {"base": Color(0.42, 0.47, 0.54), "edge_color": Color(0.86, 0.90, 0.95), "rough": 0.42, "metal": 0.35},
		"dark": {"base": Color(0.10, 0.115, 0.14), "edge_color": Color(0.45, 0.50, 0.56), "rough": 0.5, "metal": 0.6},
		"accent": {"base": Color(0.78, 0.40, 0.07), "edge_color": Color(1.0, 0.82, 0.5), "rough": 0.5, "metal": 0.2},
		"team": {"base": Color.WHITE, "team_mix": 1.0, "edge_color": Color(0.9, 0.95, 1.0), "rough": 0.38, "metal": 0.25},
		"glow": {"base": Color(0.1, 0.15, 0.2), "glow": Color(0.35, 0.85, 1.0), "glow_power": 1.5, "rough": 0.2, "edge_wear": 0.0}},
	"brood": {"detail": "d_chitin", "style": 1,
		"hull": {"base": Color(0.21, 0.13, 0.20), "edge_color": Color(0.5, 0.32, 0.36), "rough": 0.38, "bump": 1.0, "rim": 0.5},
		"dark": {"base": Color(0.20, 0.10, 0.12), "edge_color": Color(0.4, 0.2, 0.2), "rough": 0.55, "bump": 1.1, "rim": 0.2},
		"accent": {"base": Color(0.74, 0.62, 0.44), "edge_color": Color(0.95, 0.88, 0.7), "rough": 0.42, "bump": 0.5},
		"team": {"base": Color.WHITE, "team_mix": 0.88, "edge_color": Color(0.9, 0.9, 0.8), "rough": 0.4, "bump": 0.8, "subsurface": 0.15, "rim": 0.5},
		"glow": {"base": Color(0.25, 0.4, 0.05), "glow": Color(0.55, 1.0, 0.16), "glow_power": 0.8, "rough": 0.2, "bump": 0.9, "edge_wear": 0.0}},
	"choir": {"detail": "d_crystal", "style": 2,
		"hull": {"base": Color(0.72, 0.69, 0.66), "edge_color": Color(1.0, 0.86, 0.5), "rough": 0.28, "metal": 0.15, "edge_wear": 1.0},
		"dark": {"base": Color(0.10, 0.09, 0.19), "edge_color": Color(0.85, 0.65, 0.28), "rough": 0.3, "metal": 0.5, "edge_wear": 1.0},
		"accent": {"base": Color(1.0, 0.68, 0.22), "edge_color": Color(1.0, 0.92, 0.65), "rough": 0.3, "metal": 0.45},
		"team": {"base": Color.WHITE, "team_mix": 1.0, "edge_color": Color(1.0, 0.9, 0.7), "rough": 0.25, "metal": 0.35},
		"glow": {"base": Color(0.08, 0.30, 0.55), "glow": Color(0.18, 0.62, 1.0), "glow_power": 0.85, "rough": 0.08, "bump": 1.0, "edge_wear": 0.5, "rim": 0.9}},
	"props": {"detail": "d_chitin", "style": 0,
		"rock": {"base": Color(0.24, 0.23, 0.28), "edge_color": Color(0.55, 0.53, 0.55), "rough": 0.85, "bump": 0.4, "rim": 0.05},
		"crystal": {"detail": "d_crystal", "base": Color(0.10, 0.35, 0.75), "glow": Color(0.12, 0.45, 1.0), "glow_power": 1.1, "rough": 0.08, "rim": 0.9, "edge_color": Color(0.7, 0.9, 1.0)},
		"essence": {"detail": "d_crystal", "base": Color(0.05, 0.5, 0.45), "glow": Color(0.10, 1.0, 0.72), "glow_power": 1.7, "rough": 0.1, "rim": 0.8},
		"bark": {"base": Color(0.16, 0.11, 0.13), "rough": 0.9, "rim": 0.1, "wind": 0.02},
		"leaf": {"base": Color(0.13, 0.30, 0.20), "edge_color": Color(0.4, 0.6, 0.3), "rough": 0.8, "rim": 0.15, "wind": 0.10, "subsurface": 0.4},
		"spore": {"base": Color(0.45, 0.16, 0.35), "glow": Color(1.0, 0.35, 0.75), "glow_power": 0.35, "rough": 0.5, "rim": 0.4}}}

static var _mesh := {}
static var _mat := {}
static var _sh := {}

static func shader(fx: bool) -> Shader:
	if not _sh.has(fx):
		var s := Shader.new(); var code: String = (load("res://shaders/unit.gdshader") as Shader).code
		s.code = code.replace("shader_type spatial;", "shader_type spatial;\n#define FX\n") if fx else code
		_sh[fx] = s
	return _sh[fx]

static func material(race: String, name: String, fx := false) -> ShaderMaterial:
	var key := race + name + str(fx)
	if _mat.has(key): return _mat[key]
	var m := ShaderMaterial.new(); m.shader = shader(fx); var r: Dictionary = LOOK[race]
	m.set_shader_parameter("detail", load("res://assets/tex/%s.png" % r.get(name, {}).get("detail", r.detail))); m.set_shader_parameter("style", r.style)
	for k: String in r.get(name, {}): if k != "detail": m.set_shader_parameter(k, r[name][k])
	_mat[key] = m; return m

static func mesh(id: String, race: String, fx := false) -> Mesh:
	var key := id + str(fx)
	if _mesh.has(key): return _mesh[key]
	var root: Node = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	var m: ArrayMesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.duplicate(); root.free()
	for i in m.get_surface_count(): m.surface_set_material(i, material(race, m.surface_get_material(i).resource_name, fx))
	_mesh[key] = m; return m

static func instance(id: String, race: String, color: Color, fx := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh(id, race, fx); mi.set_instance_shader_parameter("team", color)
	mi.set_instance_shader_parameter("fx", Vector4(1, 0, 0, mi.mesh.get_aabb().end.y)); return mi

static func environment(q: int) -> Environment:
	var e := Environment.new(); var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.24, 0.34); sm.sky_horizon_color = Color(0.62, 0.50, 0.56); sm.ground_bottom_color = Color(0.05, 0.06, 0.10); sm.ground_horizon_color = Color(0.45, 0.38, 0.45); sm.energy_multiplier = 1.0
	sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; e.sky = sky; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.025, 0.045)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.85; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.tonemap_white = 6.0
	e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.ssao_enabled = q >= 1; e.ssao_radius = 1.4; e.ssao_intensity = 2.4; e.ssil_enabled = q >= 3
	e.fog_enabled = true; e.fog_light_color = Color(0.32, 0.33, 0.42); e.fog_density = 0.0012; e.fog_sky_affect = 0.0
	e.volumetric_fog_enabled = q >= 2; e.volumetric_fog_density = 0.007; e.volumetric_fog_albedo = Color(0.7, 0.75, 0.9); e.volumetric_fog_length = 90.0; e.volumetric_fog_anisotropy = 0.4
	e.sdfgi_enabled = q >= 3; e.sdfgi_energy = 0.7; e.sdfgi_use_occlusion = true
	e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = 1.18
	return e

static func sun(q := 1) -> DirectionalLight3D:
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, -38, 0); l.light_color = Color(1.0, 0.88, 0.72); l.light_energy = 2.3; l.shadow_enabled = true
	l.directional_shadow_max_distance = 95.0; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; l.shadow_blur = 1.2; l.light_angular_distance = 0.6; return l
static func fill() -> DirectionalLight3D:
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 140, 0); l.light_color = Color(0.55, 0.66, 0.95); l.light_energy = 0.42; l.light_specular = 0.6; return l
