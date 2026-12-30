class_name World
## Everything you see on the battlefield, driven only by snapshots and events.
extends Node3D

class VE:
	var id := 0; var type := 0; var owner := 0; var d: Dictionary; var race := ""; var unit := true; var team := 0
	var pa := Vector2.ZERO; var pb := Vector2.ZERO; var ya := 0.0; var yb := 0.0; var ta := 0.0; var tb := 0.0
	var hp := 0.0; var sh := 0.0; var mhp := 1.0; var msh := 0.0; var prog := 1.0; var tgt := 0; var fl := 0
	var pos := Vector3.ZERO; var yaw := 0.0; var node: MeshInstance3D; var bar: MeshInstance3D; var ring: MeshInstance3D; var cargo: MeshInstance3D
	var walk := 0.0; var amt := 0.0; var kick := 0.0; var flash := 0.0; var lunge := 0.0; var h := 2.0; var shown := false; var seen := false; var fxm := false; var miss := 0.0; var dirty := true; var s := 1.0; var pop := 0.0
	func state() -> int: return fl & 7 if unit else 0

const FG := 80
var ents := {}
var res := {}                 # resource id -> [pos, amount, kind, node]
var players: Array = []
var queues := {}
var stats: Array = [[], [], [], []]
var done_n := [-1, -1, -1, -1]
var ob_team := -1
var ob_prog := 0.0
var last_n := 0
var clock := 0.0
var me := 0
var team := 0
var fx: FX
var terrain: Terrain
var gone := {}
var selected := {}
var hover := 0
var fog_t := 0.0
var fog_on := true
var f_want := PackedByteArray(); var f_data := PackedByteArray(); var fog_img: Image; var fog_tex: ImageTexture; var fog_mat: ShaderMaterial
var terr_t := 0.0
var disc := {}
var ring_mesh: PlaneMesh; var bar_mesh: QuadMesh
var cam: Camera3D

func setup(quality: int, my_id: int) -> void:
	me = my_id
	terrain = Terrain.new(); add_child(terrain); terrain.build(quality)
	fx = FX.new(); add_child(fx); fx.setup(quality)
	f_want.resize(FG * FG); f_data.resize(FG * FG * 2); fog_img = Image.create_from_data(FG, FG, false, Image.FORMAT_RG8, f_data); fog_tex = ImageTexture.create_from_image(fog_img)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); q.mesh = qm; fog_mat = ShaderMaterial.new(); fog_mat.shader = load("res://shaders/fog.gdshader"); fog_mat.set_shader_parameter("fog", fog_tex); fog_mat.render_priority = 100; q.material_override = fog_mat; q.extra_cull_margin = 16384; q.name = "FogQuad"; add_child(q)
	ring_mesh = PlaneMesh.new(); ring_mesh.size = Vector2(2, 2); var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/ring.gdshader"); ring_mesh.material = rm
	bar_mesh = QuadMesh.new(); bar_mesh.size = Vector2(1, 1); var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/bar.gdshader"); bm.render_priority = 110; bar_mesh.material = bm
	var i := 1
	for r: Array in MapData.resources():
		var n := MeshInstance3D.new(); n.mesh = Art.mesh("crystals" if r[0] == 0 else "vent", "props"); n.position = Vector3(r[1].x, Terrain.h(r[1].x, r[1].y), r[1].y); n.rotation.y = i * 1.7; n.scale = Vector3.ONE * (1.0 if r[0] else 0.95 + 0.25 * fposmod(i * 0.37, 1.0)); add_child(n)
		res[i] = [r[1], r[2], r[0], n]; i += 1

func color_of(o: int) -> Color: return Data.TEAM_COLORS[o]

# ------------------------------------------------------------ snapshots
func push(d: Dictionary) -> void:
	if d.n <= last_n and last_n > 0: return
	if last_n == 0: clock = d.n - 1.5
	last_n = d.n; players = d.players; queues = d.queues; ob_team = d.ob_team; ob_prog = d.ob_prog
	if players[me].is_empty(): return
	team = players[me][10]
	for i in 4:
		if not players[i].is_empty() and players[i][7].size() != done_n[i]:
			done_n[i] = players[i][7].size(); var dn := {}; for s: String in players[i][7]: dn[s] = true
			stats[i] = Sim.make_stats(players[i][11], dn)
	for i in range(0, d.res.size(), 2):
		var r: Array = res[d.res[i]]; r[1] = d.res[i + 1]
		if r[2] == 0: r[3].visible = r[1] > 0; if r[1] > 0: r[3].scale = Vector3.ONE * lerpf(0.55, 1.15, clampf(r[1] / 1500.0, 0, 1))
	for e: Array in d.ents:
		if gone.has(e[0]): continue
		var v: VE = ents.get(e[0])
		if v == null: v = _make(e, d.n)
		else:
			v.pa = Vector2(v.pos.x, v.pos.z) if v.unit and absf(v.tb - clock) < 3 else v.pb; v.ya = v.yaw if v.unit else v.yb; v.ta = clock if v.unit else v.tb
			if v.pb.distance_to(Vector2(e[3], e[4])) > 4.0: v.pa = Vector2(e[3], e[4])
		v.pb = Vector2(e[3], e[4]); v.yb = e[5]; v.tb = d.n
		if e[6] < v.hp or e[7] < v.sh: v.flash = maxf(v.flash, 0.35)
		if v.hp != e[6] or v.sh != e[7] or v.prog != e[8]: v.dirty = true
		v.hp = e[6]; v.sh = e[7]; v.prog = e[8]; v.tgt = e[9]; v.fl = e[10]; v.miss = 0.0
		var st: Sim.St = stats[v.owner][v.type]; v.mhp = st.hp; v.msh = maxf(st.sh, v.sh)
	for id: int in ents.keys():
		var v: VE = ents[id]
		if v.tb < d.n: v.miss += 1; if v.miss > 8: _drop(v)

func _make(e: Array, n: int) -> VE:
	var v := VE.new(); v.id = e[0]; v.type = e[1]; v.owner = e[2]; v.d = Data.types[e[1]]; v.race = v.d.race; v.unit = v.d.unit; v.team = players[v.owner][10]
	v.pa = Vector2(e[3], e[4]); v.ya = e[5]; v.yaw = e[5]; v.ta = n - 1; v.fxm = e[8] < 1.0
	v.node = Art.instance(v.d.id, v.race, color_of(v.owner), v.fxm); v.h = v.node.mesh.get_aabb().end.y; v.s = 1.22 if v.unit and v.d.radius < 0.7 else (1.08 if v.unit else 1.0); v.node.visible = false; add_child(v.node)
	v.bar = MeshInstance3D.new(); v.bar.mesh = bar_mesh; v.bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.bar.visible = false; add_child(v.bar)
	v.bar.scale = Vector3(clampf(v.d.radius * 1.9, 1.2, 5.0), (0.34 if v.d.get("shield", 0) > 0 else 0.22) * (1.0 if v.unit else 1.5), 1)
	v.ring = MeshInstance3D.new(); v.ring.mesh = ring_mesh; v.ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.ring.visible = false; v.ring.scale = Vector3.ONE * (v.d.radius * 1.35 + 0.15); add_child(v.ring)
	v.ring.set_instance_shader_parameter("col", Color(0.3, 1, 0.4) if v.owner == me else (Color(0.3, 0.8, 1.0) if v.team == team else Color(1, 0.25, 0.15)))
	v.pos = Vector3(v.pa.x, Terrain.h(v.pa.x, v.pa.y) + (4.5 if v.d.air else 0.0), v.pa.y)
	if v.unit and v.race == "choir" and last_n > 30: v.pop = 1.0
	ents[v.id] = v; return v

func _drop(v: VE) -> void:
	for n: Node in [v.node, v.bar, v.ring]: n.queue_free()
	ents.erase(v.id); selected.erase(v.id)

# ------------------------------------------------------------ fog of war
func visible_at(p: Vector2) -> bool:
	if not fog_on: return true
	return f_want[clampi(int(p.y / 2), 0, FG - 1) * FG + clampi(int(p.x / 2), 0, FG - 1)] > 0
func _stamp(p: Vector2, r: float) -> void:
	var k := int(r / 2 + 0.5)
	if not disc.has(k):
		var a := []; for z in range(-k, k + 1): a.append(int(sqrt(k * k - z * z + 0.6 * k)))
		disc[k] = a
	var cx := int(p.x / 2); var cz := int(p.y / 2)
	for z in range(-k, k + 1):
		var y := cz + z
		if y < 0 or y >= FG: continue
		var w: int = disc[k][z + k]
		for x in range(maxi(0, cx - w), mini(FG - 1, cx + w) + 1): f_want[y * FG + x] = 255
func _fog() -> void:
	f_want.fill(0)
	for v: VE in ents.values(): if v.team == team and v.miss < 2: _stamp(v.pb, v.d.sight if v.prog >= 1.0 else 5.0)
	if ob_team == team: _stamp(MapData.OBELISK, 16.0)
	for i in FG * FG:
		var c := f_data[i * 2]; var w := f_want[i]
		if c != w: f_data[i * 2] = mini(255, c + 85) if w > c else maxi(0, c - 45)
		if w and f_data[i * 2 + 1] < 255: f_data[i * 2 + 1] = mini(255, f_data[i * 2 + 1] + 85)
	fog_img.set_data(FG, FG, false, Image.FORMAT_RG8, f_data); fog_tex.update(fog_img)
func reveal() -> void: fog_on = false; f_want.fill(255); f_data.fill(255); fog_img.set_data(FG, FG, false, Image.FORMAT_RG8, f_data); fog_tex.update(fog_img)

# ------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	if last_n == 0: return
	if not Net.paused: clock += dt * Sim.TPS * Net.speed
	var want := last_n - 0.3
	if absf(want - clock) > 8: clock = want
	else: clock += (want - clock) * minf(1.0, dt * 4.0)
	fog_t -= dt; terr_t -= dt
	if fog_t <= 0 and fog_on: fog_t = 0.12; _fog()
	if terr_t <= 0:
		terr_t = 1.0; var bs := []
		for v: VE in ents.values(): if not v.unit and v.prog >= 1.0 and v.seen: bs.append([v.pb, color_of(v.owner), v.d.territory])
		terrain.paint_territory(bs)
	for v: VE in ents.values(): _show(v, dt)

func _show(v: VE, dt: float) -> void:
	var mine := v.team == team; var vis := mine or visible_at(v.pb)
	if vis: v.seen = true
	var on := vis or (not v.unit and v.seen)
	if on != v.shown: v.shown = on; v.node.visible = on
	if v.unit:
		var t := clampf((clock - v.ta) / maxf(0.001, v.tb - v.ta), 0.0, 1.0); var p := v.pa.lerp(v.pb, t); var old := v.pos
		v.pos.x = p.x; v.pos.z = p.y; var gy := Terrain.h(p.x, p.y) + (4.5 if v.d.air else 0.0); v.pos.y = lerpf(v.pos.y, gy, minf(1, dt * (3.0 if v.d.air else 18.0)))
		v.yaw = lerp_angle(v.ya, v.yb, t)
		if not on: v.bar.visible = false; v.ring.visible = false; return
		var mv := Vector2(v.pos.x - old.x, v.pos.z - old.z).length()
		v.amt = lerpf(v.amt, 1.0 if mv > dt * 0.8 else 0.0, minf(1, dt * 10)); v.walk = fmod(v.walk + mv / (1.3 + v.d.radius * 1.2), 1.0)
		v.kick = maxf(0, v.kick - dt * 6.0); v.lunge = maxf(0, v.lunge - dt * 4.0)
		var th := -v.yaw - PI * 0.5; var b := Basis(Vector3.UP, th); var tilt := v.amt * (0.16 if v.d.air else 0.05)
		var work := sin(clock * 0.5 + v.id) * 0.07 if v.state() == 3 else 0.0
		b = b * Basis(Vector3.RIGHT, -tilt - work - v.lunge * 0.35)
		var fwd := Vector3(cos(v.yaw), 0, sin(v.yaw)); var hov := 0.0
		if v.race == "choir" and v.d.id != "monolith" and not v.d.air: hov = 0.15
		v.pop = maxf(0, v.pop - dt * 1.6)
		v.node.transform = Transform3D(b.scaled(Vector3.ONE * v.s * (1.0 - v.pop * 0.6)), v.pos + fwd * (sin(v.lunge * PI) * 0.45 - v.kick * 0.10) + Vector3.UP * hov)
		if v.amt > 0.01 or v.kick > 0 or v.d.id == "longbow": v.node.set_instance_shader_parameter("anim", Vector4(v.walk, v.amt, v.kick, 0))
		var c := (v.fl >> 3) & 3
		if c and v.cargo == null: v.cargo = MeshInstance3D.new(); v.cargo.scale = Vector3.ONE * 0.3; v.cargo.position = Vector3(0, v.h * 0.85, 0.1); v.node.add_child(v.cargo)
		if v.cargo: v.cargo.visible = c > 0; if c: v.cargo.mesh = Art.mesh("crystals" if c == 1 else "shroom", "props")
	else:
		if v.fxm and v.prog >= 1.0: v.fxm = false; v.node.mesh = Art.mesh(v.d.id, v.race, false)
		v.pos = Vector3(v.pb.x, Terrain.h(v.pb.x, v.pb.y), v.pb.y); v.node.transform = Transform3D(Basis(Vector3.UP, PI - 0.0), v.pos); v.kick = maxf(0, v.kick - dt * 6)
		if v.d.role == "turret": v.yaw = lerp_angle(v.yaw, v.yb, minf(1, dt * 9)); v.node.set_instance_shader_parameter("anim", Vector4(0, 0, v.kick, -v.yaw - PI * 1.5))
	v.flash = maxf(0, v.flash - dt * 5)
	if v.flash > 0 or v.dirty or v.fxm: v.node.set_instance_shader_parameter("fx", Vector4(v.prog, v.flash * (0.7 if v.unit else 0.22), 0, v.h))
	var sel := selected.has(v.id); v.ring.visible = sel or hover == v.id
	if v.ring.visible: v.ring.position = Vector3(v.pos.x, Terrain.h(v.pos.x, v.pos.z) + 0.14, v.pos.z)
	var hurt := v.hp < v.mhp or (v.msh > 0 and v.sh < v.msh); v.bar.visible = vis and (sel or hover == v.id or hurt or v.prog < 1.0) and v.hp > 0
	if v.bar.visible:
		v.bar.position = v.pos + Vector3(0, v.h * v.s + 0.55, 0)
		if v.dirty: v.bar.set_instance_shader_parameter("v", Vector4(v.hp / v.mhp, v.sh / v.msh if v.msh > 0 else 0.0, clampf(v.mhp / 25.0, 2, 14), v.prog if v.prog < 1.0 else 0.0))
	v.dirty = false

# ------------------------------------------------------------ events
func muzzle(v: VE) -> Vector3: return v.pos + Vector3(cos(v.yaw), 0, sin(v.yaw)) * v.d.radius * 1.5 + Vector3.UP * v.h * v.s * (0.62 if not v.d.air else 0.1)
func shot(a: VE, t: VE, at: Vector2) -> void:
	if a == null or not a.shown: return
	var to := (t.pos + Vector3.UP * t.h * 0.5) if t else Vector3(at.x, Terrain.h(at.x, at.y) + 0.5, at.y); var from := muzzle(a); a.kick = 1.0; if t: t.flash = 1.0
	var c := color_of(a.owner).lightened(0.35)
	match a.d.fx:
		"bullet": fx.tracer(from, to, Color(1.0, 0.8, 0.4) * 3.0); fx.flash(from, Color(1, 0.75, 0.35), 1.6, 4.0); if randf() < 0.5: fx.burst("spark", to, 0.5)
		"beam": fx.beam(from, to, Color(0.35, 0.8, 1.0) * 2.0, 0.14, 0.32); fx.flash(to, Color(0.4, 0.8, 1), 1.5, 4)
		"lance": fx.beam(from, to, Color(0.4, 0.8, 1.0) * 2.5, 0.45, 0.5); fx.burst("shard", to, 1.4); fx.flash(to, Color(0.4, 0.8, 1), 4, 8); fx.ring(Vector3(to.x, Terrain.h(to.x, to.z) + 0.2, to.z), 2.0, Color(0.4, 0.8, 1.0))
		"acid": fx.lob(from, to, Color(0.5, 1.0, 0.15) * 1.6, 0.26, from.distance_to(to) / 20.0 + 0.02, 0.5, func() -> void: fx.burst("goo", to, 0.8))
		"shell": fx.lob(from + Vector3.UP * 0.8, to, Color(1, 0.6, 0.2) * 3.0, 0.3, 0.35 + a.pb.distance_to(at) / 17.0, 3.2, func() -> void: pass); fx.burst("smoke", from + Vector3.UP * 0.5, 0.6); fx.flash(from, Color(1, 0.7, 0.3), 4, 7)
		"slam": a.lunge = 1.0; fx.burst("dust", to, 1.1); fx.ring(Vector3(to.x, Terrain.h(to.x, to.z) + 0.15, to.z), a.d.get("splash", 1.0) + 0.6, Color(0.9, 0.7, 0.45) * 0.8, 0.35)
		"slash": a.lunge = 1.0; fx.burst("shard", to, 0.55); fx.flash(to, Color(0.4, 0.8, 1), 1.4, 4)
		_: a.lunge = 1.0; if randf() < 0.4: fx.burst("goo" if t and t.race == "brood" else "spark", to, 0.4)
	Sfx.at(a.d.fx, a.pos)

func died(e: Array) -> void:
	gone[e[1]] = true; var v: VE = ents.get(e[1])
	if v == null: return
	var shown := v.shown and (v.team == team or visible_at(v.pb))
	if shown:
		var n := v.node; n.mesh = Art.mesh(v.d.id, v.race, true); var big: bool = not v.unit or v.d.radius > 1.0; var life := 1.3 if big else 0.7; var par := Vector4(v.prog, 0.6, 0, v.h); var y0 := n.position.y
		remove_child(n); add_child(n); var tw := n.create_tween(); tw.tween_method(func(t: float) -> void: par.z = t; par.y = 0.6 * (1.0 - t); n.set_instance_shader_parameter("fx", par); n.position.y = y0 - t * (0.5 if not v.d.air else 4.0), 0.0, 1.05, life); tw.tween_callback(n.queue_free)
		var c := v.pos + Vector3.UP * v.h * 0.4
		match v.race:
			"concord": fx.boom(c, 3.2 if not v.unit else v.d.radius * 1.6)
			"brood": fx.burst("goo", c, 1.1 + v.d.radius * 0.7); if big: fx.burst("goo", c + Vector3.UP, 2.4); fx.ring(v.pos + Vector3.UP * 0.2, 4, Color(0.5, 1, 0.2)); fx.burst("dust", v.pos, 2.0)
			_: fx.burst("shard", c, 0.8 + v.d.radius * 0.6); fx.flash(c, Color(0.5, 0.85, 1), 3 + v.d.radius * 2, 8); fx.ring(v.pos + Vector3.UP * 0.2, v.d.radius * 2.2, Color(0.5, 0.85, 1.0))
		Sfx.at("die_big" if big else "die_" + v.race, v.pos); v.bar.queue_free(); v.ring.queue_free(); ents.erase(v.id); selected.erase(v.id)
	else: _drop(v)
