class_name Terrain
## Builds the battlefield mesh, plants, rocks and the glowing rift. Same result on every machine.
extends Node3D
const R := 2                       # vertices per metre
const W := MapData.SIZE * R + 1
static var hs := PackedFloat32Array()
var mat: ShaderMaterial
var terr_img: Image
var terr_tex: ImageTexture

static func prepare() -> void:
	if not hs.is_empty(): return
	hs.resize(W * W)
	for z in W: for x in W: hs[z * W + x] = MapData.height(x / float(R), z / float(R))
static func h(x: float, z: float) -> float:
	var fx := clampf(x * R, 0, W - 1.001); var fz := clampf(z * R, 0, W - 1.001); var ix := int(fx); var iz := int(fz); fx -= ix; fz -= iz
	var i := iz * W + ix; return lerpf(lerpf(hs[i], hs[i + 1], fx), lerpf(hs[i + W], hs[i + W + 1], fx), fz)

func build(quality: int) -> void:
	prepare()
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader")
	for t: String in ["moss_a", "moss_n", "dirt_a", "dirt_n", "rock_a", "rock_n", "pave_a", "pave_n", "noise"]: mat.set_shader_parameter(t, load("res://assets/tex/%s.png" % t))
	terr_img = Image.create(40, 40, false, Image.FORMAT_RGBA8); terr_tex = ImageTexture.create_from_image(terr_img); mat.set_shader_parameter("territory", terr_tex)
	var C := 40                    # quads per chunk
	for cz in (W - 1) / C: for cx in (W - 1) / C: add_child(_chunk(cx * C, cz * C, C))
	_rift(); _props(quality)

func _chunk(ox: int, oz: int, c: int) -> MeshInstance3D:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var col := PackedColorArray(); var idx := PackedInt32Array(); var n := c + 1
	for z in range(oz, oz + n): for x in range(ox, ox + n):
		var i := z * W + x; var y := hs[i]; var px := x / float(R); var pz := z / float(R); v.append(Vector3(px, y, pz))
		var l := hs[i - 1 if x > 0 else i]; var r := hs[i + 1 if x < W - 1 else i]; var u := hs[i - W if z > 0 else i]; var d := hs[i + W if z < W - 1 else i]
		nn.append(Vector3(l - r, 2.0 / R, u - d).normalized())
		var k := 6; var a := hs[z * W + maxi(x - k, 0)]; var b := hs[z * W + mini(x + k, W - 1)]; var e := hs[maxi(z - k, 0) * W + x]; var f := hs[mini(z + k, W - 1) * W + x]
		var ao := clampf(1.0 - maxf(0.0, (a + b + e + f) * 0.25 - y) * 0.42, 0.25, 1.0)
		var qx := minf(px, 160 - px); var qz := minf(pz, 160 - pz); var q := Vector2(qx, qz)
		var dirt := 0.32 + 0.6 * smoothstep(13.0, 7.0, q.distance_to(MapData.MAIN + Vector2(-4, -4))) + 0.6 * smoothstep(12.0, 6.0, q.distance_to(MapData.NATURAL + Vector2(0, -5)))
		dirt += 0.7 * smoothstep(6.0, 1.5, absf(q.x - q.y) / 1.41) * smoothstep(34.0, 40.0, q.x) * smoothstep(72.0, 62.0, q.x) + 0.35 * smoothstep(0.5, -0.8, y)
		var pave := smoothstep(11.5, 10.0, Vector2(px, pz).distance_to(MapData.OBELISK)) + 0.85 * smoothstep(5.8, 4.6, q.distance_to(MapData.MAIN)) + 0.8 * smoothstep(5.0, 4.0, absf(q.x - q.y) / 1.41) * smoothstep(33.5, 35.0, q.x) * smoothstep(46.0, 43.0, q.x)
		col.append(Color(clampf(dirt, 0, 1), smoothstep(0.0, 3.0, 3.0 - minf(qx, qz)) * 0.7, clampf(pave, 0, 1), ao))
	for z in c: for x in c:
		var i := z * n + x
		if absf(v[i].y - v[i + n + 1].y) < absf(v[i + 1].y - v[i + n].y): idx.append_array([i, i + 1, i + n + 1, i, i + n + 1, i + n])
		else: idx.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.mesh = m; return mi

func _rift() -> void:
	var sm := ShaderMaterial.new(); var s := Shader.new()
	s.code = "shader_type spatial;\nrender_mode unshaded;\nuniform sampler2D noise : repeat_enable, filter_linear_mipmap;\nvarying vec3 w;\nvoid vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }\nvoid fragment(){ vec2 u=w.xz*0.05; float a=texture(noise,u+TIME*vec2(0.012,0.007)).b; float b=texture(noise,u*1.9-TIME*vec2(0.01,0.016)).g; float c=smoothstep(0.35,0.95,a*0.7+b*0.6); ALBEDO=mix(vec3(0.01,0.10,0.20),vec3(0.10,0.95,1.0)*1.7,c*c)+vec3(0.6,0.3,1.0)*pow(c,8.0)*2.0; }"
	sm.shader = s; sm.set_shader_parameter("noise", load("res://assets/tex/noise.png"))
	var p := PlaneMesh.new(); p.size = Vector2(70, 36); p.material = sm
	for x: float in [48.0, 112.0]:
		var mi := MeshInstance3D.new(); mi.mesh = p; mi.position = Vector3(x, -2.6, 80); add_child(mi)
		for z: float in [73.0, 87.0]:
			var l := OmniLight3D.new(); l.position = Vector3(x, 0.4, z); l.light_color = Color(0.15, 0.8, 1.0); l.light_energy = 1.5; l.omni_range = 10.0; l.shadow_enabled = false; add_child(l)

func _props(q: int) -> void:
	var g := MapData.passability(); var r := RandomNumberGenerator.new(); r.seed = 11; var put := {}
	var add := func(id: String, p: Vector2, s: float, sink := 0.0) -> void:
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s)
		if not put.has(id): put[id] = []
		put[id].append(Transform3D(b, Vector3(p.x, h(p.x, p.y) - sink, p.y)))
	for i in 5200:
		var p := Vector2(r.randf_range(1, 159), r.randf_range(1, 159)); var c := int(p.y) * 160 + int(p.x); var y := h(p.x, p.y)
		if g[c]: continue
		var edge := g[mini(c + 2, 25599)] + g[maxi(c - 2, 0)] + g[mini(c + 320, 25599)] + g[maxi(c - 320, 0)]; var slope := absf(h(p.x + .7, p.y) - h(p.x - .7, p.y)) + absf(h(p.x, p.y + .7) - h(p.x, p.y - .7)); var roll := r.randf()
		if y < -0.6: continue
		if slope > 1.4: if roll < 0.10: add.call(["rock1", "rock2", "rock3"][i % 3], p, r.randf_range(0.5, 1.3), 0.3)
		elif y > 2.5 and edge < 4:
			if roll < 0.13: add.call(["tree1", "tree2"][i % 2], p, r.randf_range(0.7, 1.15), 0.1)
			elif roll < 0.20: add.call("shroom", p, r.randf_range(0.8, 1.7))
			elif roll < 0.24: add.call(["rock1", "rock2"][i % 2], p, r.randf_range(0.4, 0.9), 0.1)
	for i in [1500, 5000, 11000, 18000][q]:                    # grass only where the moss is, never on dirt or paving
		var p := Vector2(r.randf_range(4, 156), r.randf_range(4, 156)); var y := h(p.x, p.y); var m := MapData.MAIN; var f := Vector2(minf(p.x, 160 - p.x), minf(p.y, 160 - p.y))
		if y < -0.4 or p.distance_to(MapData.OBELISK) < 12 or f.distance_to(m) < 9 or absf(h(p.x + .4, p.y) - h(p.x - .4, p.y)) > 0.4 or sin(p.x * .35) + sin(p.y * .31 + p.x * .1) < -0.1: continue
		add.call("grass", p, r.randf_range(0.7, 1.35))
	for i in 130:
		var p := Vector2(r.randf_range(5, 155), r.randf_range(5, 155))
		if h(p.x, p.y) > -0.3 and p.distance_to(MapData.OBELISK) > 12: add.call("rock1", p, r.randf_range(0.12, 0.28), 0.02)
	for id: String in put:
		var by := {}                                             # split by area so off-screen parts aren't drawn
		for t: Transform3D in put[id]: var k := int(t.origin.x / 40) * 10 + int(t.origin.z / 40); by.get_or_add(k, []).append(t)
		for k: int in by:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Art.mesh(id, "props"); mm.instance_count = by[k].size()
			for i in by[k].size(): mm.set_instance_transform(i, by[k][i])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id == "grass" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(mi)
			if id == "grass": mi.visibility_range_end = 95.0
	var o := MeshInstance3D.new(); o.mesh = Art.mesh("obelisk", "props"); o.position = Vector3(80, h(80, 80), 80); add_child(o)
	var l := OmniLight3D.new(); l.position = Vector3(80, 7, 80); l.light_color = Color(0.2, 1.0, 0.75); l.light_energy = 2.0; l.omni_range = 15; add_child(l)

## buildings: [[pos, colour, radius]...]; paints the board view's territory
func paint_territory(bs: Array) -> void:
	for z in 40: for x in 40:
		var p := Vector2(x * 4 + 2, z * 4 + 2); var best := 0.0; var c := Color(0, 0, 0, 0)
		for b: Array in bs:
			var d: float = 1.0 - p.distance_to(b[0]) / b[2]
			if d > best: best = d; c = b[1]
		if best > 0: c.a = 1.0
		terr_img.set_pixel(x, z, c)
	terr_tex.update(terr_img)
