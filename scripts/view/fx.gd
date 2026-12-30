class_name FX
## Short-lived effects: tracers, beams, projectiles, explosions, pings. Everything is pooled.
extends Node3D
var live: Array = []                    # [node, age, life, update callable]
var pool := {}
var parts := {}
var lights: Array[OmniLight3D] = []
var li := 0
var quality := 1
var dot: GradientTexture2D
var beam_mesh: BoxMesh
var mats := {}

func setup(q: int) -> void:
	quality = q
	dot = GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.35, Color(1, 1, 1, 0.45)); dot.gradient = g; dot.fill = GradientTexture2D.FILL_RADIAL; dot.fill_from = Vector2(0.5, 0.5); dot.fill_to = Vector2(0.5, 0.0); dot.width = 64; dot.height = 64
	beam_mesh = BoxMesh.new(); beam_mesh.size = Vector3(1, 1, 1)
	for i in 10: var l := OmniLight3D.new(); l.omni_range = 7; l.light_energy = 0; l.shadow_enabled = false; add_child(l); lights.append(l)
	_kind("spark", 10, 14, 0.35, Color(1.0, 0.75, 0.35) * 3.0, 0.12, 7.0, -9.0, 60.0)
	_kind("boom", 8, 34, 0.75, Color(1.0, 0.45, 0.12) * 3.0, 0.75, 6.0, 1.0, 85.0)
	_kind("smoke", 8, 16, 1.6, Color(0.10, 0.10, 0.12, 0.7), 1.5, 2.2, 1.2, 80.0, false)
	_kind("goo", 12, 18, 0.55, Color(0.45, 1.0, 0.15) * 1.5, 0.28, 5.0, -10.0, 75.0)
	_kind("shard", 10, 22, 0.7, Color(0.45, 0.85, 1.0) * 2.5, 0.22, 6.0, -5.0, 80.0)
	_kind("dust", 10, 14, 0.9, Color(0.36, 0.30, 0.27, 0.5), 0.9, 2.4, 0.3, 88.0, false)
	_kind("heal", 6, 8, 1.0, Color(0.4, 1.0, 0.4) * 1.5, 0.16, 1.0, 1.5, 40.0)

func _kind(n: String, count: int, amount: int, life: float, c: Color, size: float, vel: float, grav: float, spread: float, add := true) -> void:
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = spread; pm.initial_velocity_min = vel * 0.35; pm.initial_velocity_max = vel; pm.gravity = Vector3(0, grav, 0); pm.damping_min = 1.0; pm.damping_max = 3.0; pm.scale_min = 0.5; pm.scale_max = 1.3
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = size * 0.6
	var ct := GradientTexture1D.new(); var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); ct.gradient = g; pm.color_ramp = ct
	var sc := CurveTexture.new(); var cu := Curve.new(); cu.add_point(Vector2(0, 0.4)); cu.add_point(Vector2(0.25, 1)); cu.add_point(Vector2(1, 0.3 if add else 1.0)); sc.curve = cu; pm.scale_curve = sc
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX; m.albedo_texture = dot; m.albedo_color = c; m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var q := QuadMesh.new(); q.size = Vector2.ONE * size; q.material = m; var arr := []
	for i in count:
		var p := GPUParticles3D.new(); p.amount = amount if quality > 0 else maxi(4, amount / 2); p.lifetime = life; p.one_shot = true; p.explosiveness = 0.92; p.emitting = false; p.process_material = pm; p.draw_pass_1 = q; p.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 10, 12)); add_child(p); arr.append(p)
	parts[n] = [arr, 0]

func burst(n: String, at: Vector3, s := 1.0) -> void:
	var k: Array = parts[n]; var p: GPUParticles3D = k[0][k[1]]; k[1] = (k[1] + 1) % k[0].size(); p.position = at; p.scale = Vector3.ONE * s; p.restart()
func flash(at: Vector3, c: Color, e := 3.0, r := 7.0) -> void:
	var l := lights[li]; li = (li + 1) % lights.size(); l.position = at; l.light_color = c; l.light_energy = e; l.omni_range = r

func _glow(c: Color) -> StandardMaterial3D:
	if not mats.has(c):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; mats[c] = m
	return mats[c]
func _take(kind: String, mesh: Mesh, m: Material) -> MeshInstance3D:
	var a: Array = pool.get_or_add(kind, []); var n: MeshInstance3D
	if a.is_empty(): n = MeshInstance3D.new(); n.mesh = mesh; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.set_meta("kind", kind); add_child(n)
	else: n = a.pop_back(); n.visible = true
	n.material_override = m; return n
func _line(n: Node3D, a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a; var l := d.length()
	if l < 0.01: return
	n.transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < l * 0.99 else Vector3.RIGHT).scaled_local(Vector3(w, w, l)), (a + b) * 0.5)

func tracer(a: Vector3, b: Vector3, c: Color) -> void:
	var n := _take("beam", beam_mesh, _glow(c)); var life := clampf(a.distance_to(b) / 75.0, 0.05, 0.3)
	live.append([n, 0.0, life, func(t: float) -> void: _line(n, a.lerp(b, maxf(0, t - 0.3)), a.lerp(b, t), 0.055)])
func beam(a: Vector3, b: Vector3, c: Color, w: float, life: float) -> void:
	var n := _take("beam", beam_mesh, _glow(c)); live.append([n, 0.0, life, func(t: float) -> void: _line(n, a, b, w * (1.0 - t * t))])
	var m := _take("beam", beam_mesh, _glow(Color(1.6, 1.6, 1.6))); live.append([m, 0.0, life, func(t: float) -> void: _line(m, a, b, w * 0.35 * (1.0 - t))])
func lob(a: Vector3, b: Vector3, c: Color, size: float, life: float, arc: float, done: Callable) -> void:
	var s: SphereMesh = pool.get_or_add("sphere_mesh", [SphereMesh.new()])[0]; s.radial_segments = 10; s.rings = 6; var n := _take("ball", s, _glow(c)); n.scale = Vector3.ONE * size
	live.append([n, 0.0, life, func(t: float) -> void: n.position = a.lerp(b, t) + Vector3.UP * arc * 4.0 * t * (1.0 - t), done])
func ring(at: Vector3, r: float, c: Color, life := 0.6, grow := true) -> void:
	var tm: TorusMesh = pool.get_or_add("torus_mesh", [TorusMesh.new()])[0]; tm.inner_radius = 0.92; tm.outer_radius = 1.0; tm.ring_segments = 6; tm.rings = 40; var n := _take("ring", tm, _glow(c)); n.position = at
	live.append([n, 0.0, life, func(t: float) -> void: var k := r * (t if grow else 1.0 - t * 0.8) + 0.01; n.scale = Vector3(k, 0.3, k); n.transparency = t])
func boom(at: Vector3, r: float) -> void:
	burst("boom", at, clampf(r * 0.6, 0.5, 3.0)); burst("smoke", at + Vector3.UP * 0.4, clampf(r * 0.6, 0.5, 3.0)); burst("spark", at, 1.3); flash(at + Vector3.UP, Color(1, 0.55, 0.2), 5.0, 4.0 + r * 3.0); ring(at + Vector3.UP * 0.15, r * 1.5, Color(1.0, 0.6, 0.25), 0.4)

func _process(dt: float) -> void:
	for l in lights: if l.light_energy > 0: l.light_energy = maxf(0, l.light_energy - dt * 16.0 * maxf(0.4, l.light_energy * 0.3))
	var i := 0
	while i < live.size():
		var e: Array = live[i]; e[1] += dt; var t: float = e[1] / e[2]
		if t >= 1.0:
			var n: MeshInstance3D = e[0]; n.visible = false; n.transparency = 0; pool[n.get_meta("kind")].append(n); live[i] = live[-1]; live.pop_back()
			if e.size() > 4: e[4].call()
		else: e[3].call(t); i += 1
