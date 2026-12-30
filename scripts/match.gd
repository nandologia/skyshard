class_name Match
## A running match on one player's screen: camera, mouse and keyboard, build placement. Orders go out through Net.
extends Node3D
var world: World
var hud: HUD
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var focus := Vector3(26, 0, 134)
var dist := 38.0
var want_dist := 38.0
var board := 0.0                       # 0 = battlefield, 1 = board view
var board_on := false
var board_dist := 318.0
var drag := Vector2(-1, -1)
var mouse := Vector2.ZERO
var mode := ""                         # waiting for a click: amove, move, repair, study, rally, gather
var placing: Dictionary = {}
var ghost: Node3D
var ghost_ok := ""
var ghost_pos := Vector2.ZERO
var groups := {}
var last_alert := Vector3.ZERO
var last_click := 0
var last_key := [0, 0]
var solid: PackedByteArray
var over := -1
var waves := 0

func _ready() -> void:
	env = Art.environment(Cfg.quality); var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = Art.sun(Cfg.quality); add_child(sun); add_child(Art.fill())
	cam = Camera3D.new(); cam.fov = 35; cam.far = 600; cam.near = 1.0; add_child(cam)
	world = World.new(); add_child(world); world.setup(Cfg.quality, Net.my_id); world.cam = cam
	solid = MapData.passability()
	var s: Vector2 = MapData.STARTS[Net.my_id]; focus = Vector3(s.x, 0, s.y); last_alert = focus
	hud = HUD.new(); hud.m = self; add_child(hud)
	Net.snapshot.connect(world.push); Net.sim_events.connect(_events); Net.pinged.connect(_pinged); Net.chat.connect(func(w: String, t: String) -> void: hud.log_line(("[color=#8fd0ff]%s:[/color] %s" % [w.replace("[", "("), t.replace("[", "(")]) if w != "" else t))
	Net.paused_changed.connect(func(on: bool, who: String) -> void: hud.log_line(("%s paused the game" if on else "%s resumed the game") % who))
	_camera(0.0); Net.loaded()

func race() -> String: return Net.slots[Net.my_id].race if Net.slots.size() > Net.my_id and Net.slots[Net.my_id] else "concord"
func me() -> Array: return world.players[Net.my_id] if world.players.size() > Net.my_id else []
func sel() -> Array:
	var out := []; for id: int in world.selected: if world.ents.has(id): out.append(world.ents[id])
	return out
func own_sel() -> Array: return sel().filter(func(v: World.VE) -> bool: return v.owner == Net.my_id)
static func ids(a: Array) -> Array: return a.map(func(v: World.VE) -> int: return v.id)
func order(name: String, who: Array, at := Vector2.ZERO, arg: Variant = 0, queued := false) -> void:
	if not who.is_empty() or name == "gift": Net.command([name, ids(who), at.x, at.y, arg, queued])

# ------------------------------------------------------------------ camera
func _camera(dt: float) -> void:
	board = move_toward(board, 1.0 if board_on else 0.0, dt * 2.6); var b := smoothstep(0.0, 1.0, board)
	dist = lerpf(dist, want_dist, minf(1, dt * 10))
	var pitch := lerpf(deg_to_rad(53), deg_to_rad(89.5), b); var d := lerpf(dist, board_dist, b); var f := focus
	if board_on or board > 0: f = focus.lerp(Vector3(80, 0, 94), b * smoothstep(110, 300, board_dist))
	f.y = lerpf(Terrain.h(f.x, f.z) * 0.7, 0.0, b)
	cam.position = f + Vector3(0, sin(pitch), cos(pitch)) * d; cam.rotation = Vector3(-pitch, 0, 0)
	env.fog_density = lerpf(0.0012, 0.0, b); env.volumetric_fog_enabled = Cfg.quality >= 2 and b < 0.02
	sun.directional_shadow_max_distance = lerpf(minf(130.0, 40 + dist * 1.5), 330.0, b)
	world.terrain.mat.set_shader_parameter("board", b); world.fog_mat.set_shader_parameter("board", b)
	Sfx.ear = f; Sfx.reach = lerpf(30 + dist * 0.7, 120, b)

func ground(p: Vector2) -> Vector3:
	var o := cam.project_ray_origin(p); var r := cam.project_ray_normal(p); var t := (o.y - 2.0) / maxf(0.01, -r.y); var q := o + r * t
	for i in 7: var y := Terrain.h(q.x, q.z); q = o + r * ((o.y - y) / maxf(0.01, -r.y))
	return q
func jump(p: Vector3) -> void: focus = Vector3(clampf(p.x, 4, 156), 0, clampf(p.z, 4, 156))

func _process(dt: float) -> void:
	mouse = get_viewport().get_mouse_position(); var size := get_viewport().get_visible_rect().size; var v := Vector2.ZERO
	if not hud.typing():
		if Input.is_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_key_pressed(KEY_RIGHT): v.x += 1
		if Input.is_key_pressed(KEY_UP): v.y -= 1
		if Input.is_key_pressed(KEY_DOWN): v.y += 1
	if Cfg.edge_scroll and get_viewport() == get_tree().root and get_window().has_focus() and DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN and drag.x < 0:
		if mouse.x < 4: v.x -= 1
		elif mouse.x > size.x - 5: v.x += 1
		if mouse.y < 4: v.y -= 1
		elif mouse.y > size.y - 5: v.y += 1
	if v != Vector2.ZERO: var s := dt * lerpf(dist * 1.05, 90, board); jump(focus + Vector3(v.x, 0, v.y) * s)
	_camera(dt)
	var h: Variant = pick(mouse) if drag.x < 0 and placing.is_empty() and not hud.over_ui() else null
	world.hover = h.id if h is World.VE else 0
	if not placing.is_empty(): _ghost()

# ------------------------------------------------------------------ picking
func _px(p: Vector3, r: float) -> float: return r * get_viewport().get_visible_rect().size.y * 0.5 / (tan(deg_to_rad(cam.fov * 0.5)) * maxf(1, cam.position.distance_to(p)))
## Unit or building under the cursor, or a resource id (int), or null.
func pick(p: Vector2) -> Variant:
	var best: Variant = null; var bs := 1.0
	for v: World.VE in world.ents.values():
		if not v.shown: continue
		var c := v.pos + Vector3.UP * v.h * 0.4
		if cam.is_position_behind(c): continue
		var s := p.distance_to(cam.unproject_position(c)) / maxf(14.0 if board < 0.5 else 10.0, _px(c, v.d.radius * (1.35 if v.unit else 1.15))) + (0.0 if v.unit else 0.25)
		if s < bs: bs = s; best = v
	if best == null:
		for id: int in world.res:
			var r: Array = world.res[id]
			if r[1] <= 0 and r[2] == 0: continue
			var c: Vector3 = r[3].position + Vector3.UP * 0.5; var s := p.distance_to(cam.unproject_position(c)) / maxf(14.0, _px(c, 1.1 if r[2] == 0 else 1.8))
			if s < bs: bs = s; best = id
	return best

func select(list: Array, add := false) -> void:
	if not add: world.selected.clear()
	for v: World.VE in list: world.selected[v.id] = true
	while world.selected.size() > 150: world.selected.erase(world.selected.keys()[-1])
	hud.refresh()

func _box(a: Vector2, b: Vector2, add: bool) -> void:
	var r := Rect2(a, Vector2.ZERO).expand(b); var us := []; var bs := []
	for v: World.VE in world.ents.values():
		if v.owner == Net.my_id and v.shown and r.has_point(cam.unproject_position(v.pos + Vector3.UP * v.h * 0.4)): (us if v.unit else bs).append(v)
	var fighters := us.filter(func(v: World.VE) -> bool: return v.d.role != "worker")
	select(fighters if not fighters.is_empty() else (us if not us.is_empty() else bs), add)

# ------------------------------------------------------------------ input
func _unhandled_input(e: InputEvent) -> void:
	if over >= 0 and not hud.watching: return
	if e is InputEventMouseButton:
		var p: Vector2 = e.position
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					if not placing.is_empty(): _place(e.shift_pressed); return
					if e.alt_pressed: var g := ground(p); Net.ping(Vector2(g.x, g.z)); return
					if mode != "": _mode_click(p, e.shift_pressed); return
					drag = p
				elif drag.x >= 0:
					if drag.distance_to(p) > 8: _box(drag, p, e.shift_pressed)
					else: _click(p, e.shift_pressed, e.ctrl_pressed)
					drag = Vector2(-1, -1)
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					if not placing.is_empty() or mode != "": cancel_mode(); return
					smart(p, e.shift_pressed)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed:
					var k := 0.88 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14
					if board_on:
						board_dist = clampf(board_dist * k, 95, 318)
						if k < 1: var g := ground(p); jump(focus.lerp(g, 0.25))
					elif want_dist * k > 66.0: toggle_board()
					else: want_dist = clampf(want_dist * k, 17, 64)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_MIDDLE: jump(focus - Vector3(e.relative.x, 0, e.relative.y) * lerpf(dist, board_dist, board) * 0.0009)
	elif e is InputEventKey and e.pressed and not e.echo: _key(e)

func _key(e: InputEventKey) -> void:
	var k := e.physical_keycode if e.physical_keycode else e.keycode
	if k >= KEY_0 and k <= KEY_9:
		if e.ctrl_pressed: groups[k] = ids(own_sel())
		elif e.shift_pressed: groups[k] = groups.get(k, []) + ids(own_sel())
		elif groups.has(k):
			var g: Array = groups[k].filter(func(i: int) -> bool: return world.ents.has(i)).map(func(i: int) -> World.VE: return world.ents[i])
			if not g.is_empty():
				select(g)
				if last_key[0] == k and Time.get_ticks_msec() - last_key[1] < 350: jump(g[0].pos)
		last_key = [k, Time.get_ticks_msec()]; return
	match k:
		KEY_TAB: toggle_board()
		KEY_SPACE: jump(last_alert)
		KEY_HOME, KEY_BACKSPACE: for v: World.VE in world.ents.values(): if v.owner == Net.my_id and v.d.role == "hq": jump(v.pos); select([v]); break
		KEY_F1: idle_worker()
		KEY_F2: select(world.ents.values().filter(func(v: World.VE) -> bool: return v.owner == Net.my_id and v.unit and v.d.role != "worker"))
		KEY_ESCAPE:
			if not placing.is_empty() or mode != "": cancel_mode()
			elif not hud.close_menus():
				if world.selected.is_empty(): hud.toggle_menu()
				else: select([])
		KEY_ENTER, KEY_KP_ENTER: hud.open_chat()
		KEY_F10, KEY_P: hud.toggle_menu()
		_: hud.hotkey(k, e.shift_pressed)

func toggle_board() -> void: board_on = not board_on; board_dist = 318; want_dist = minf(want_dist, 50); Sfx.ui("order", 0.6)
func idle_workers() -> Array: return world.ents.values().filter(func(v: World.VE) -> bool: return v.owner == Net.my_id and v.d.role == "worker" and v.state() == 0 and v.amt < 0.1)
func idle_worker() -> void:
	var a := idle_workers()
	if a.is_empty(): return
	var i := 0
	for j in a.size(): if world.selected.has(a[j].id): i = (j + 1) % a.size()
	select([a[i]]); jump(a[i].pos)
func cancel_mode() -> void:
	mode = ""; placing = {}
	if ghost: ghost.queue_free(); ghost = null

func _click(p: Vector2, add: bool, all: bool) -> void:
	var h: Variant = pick(p); var now := Time.get_ticks_msec()
	if h is World.VE:
		var v: World.VE = h
		if (all or now - last_click < 320) and v.owner == Net.my_id:         # every one of this type on screen
			var r := get_viewport().get_visible_rect(); select(world.ents.values().filter(func(o: World.VE) -> bool: return o.owner == v.owner and o.type == v.type and r.has_point(cam.unproject_position(o.pos))), add)
		elif add and world.selected.has(v.id): world.selected.erase(v.id); hud.refresh()
		else: select([v], add and v.owner == Net.my_id)
	elif not add: select([])
	last_click = now

func smart(p: Vector2, q: bool) -> void:
	var g := ground(p); order_at(pick(p), Vector2(g.x, g.z), q)
## The right-click order: works out what the player means from what was clicked.
func order_at(h: Variant, at: Vector2, q: bool) -> void:
	var s := own_sel()
	if s.is_empty(): return
	var us := s.filter(func(v: World.VE) -> bool: return v.unit); var bs := s.filter(func(v: World.VE) -> bool: return not v.unit); var g3 := Vector3(at.x, Terrain.h(at.x, at.y) + 0.15, at.y)
	if us.is_empty():
		order("rally", bs, at, h.id if h is World.VE else (h if h is int else 0)); world.fx.ring(g3, 1.2, Color(1, 0.9, 0.4)); Sfx.ui("order"); return
	var ws := us.filter(func(v: World.VE) -> bool: return v.d.role == "worker"); var rest := us.filter(func(v: World.VE) -> bool: return v.d.role != "worker"); var c := Color(0.3, 1, 0.4)
	if h is World.VE and h.team != world.team: order("attack", us, h.pb, h.id, q); c = Color(1, 0.25, 0.15)
	elif h is int: order("gather", ws, at, h, q); order("move", rest, at, 0, q)
	elif h is World.VE and not h.unit and not ws.is_empty():
		var v: World.VE = h; order("move", rest, at, 0, q)
		if v.prog < 1.0 or (v.hp < v.mhp and race() == "concord"): order("repair", ws, at, v.id, q)
		elif v.d.role == "academy" and v.owner == Net.my_id: order("study", ws, at, v.id, q)
		elif v.d.role == "extractor" and v.owner == Net.my_id: order("gather", ws, at, v.id, q)
		else: order("move", ws, at, 0, q)
	else: order("move", us, at, 0, q)
	world.fx.ring(g3, 1.3, c, 0.45, false); Sfx.ui("order")

func _mode_click(p: Vector2, q: bool) -> void:
	var h: Variant = pick(p); var g := ground(p); var at := Vector2(g.x, g.z); var us := own_sel(); var c := Color(1, 0.3, 0.2) if mode == "amove" else Color(0.3, 1, 0.4)
	if mode == "amove" and h is World.VE and h.team != world.team: order("attack", us, at, h.id, q)
	elif mode in ["repair", "study"]: if h is World.VE: order(mode, us, at, h.id, q)
	elif mode == "gather": if h is int or h is World.VE: order(mode, us, at, h if h is int else h.id, q)
	else: order(mode, us, at, 0, q)
	world.fx.ring(Vector3(g.x, g.y + 0.15, g.z), 1.3, c, 0.45, false); Sfx.ui("order")
	if not q: mode = ""

# ------------------------------------------------------------------ building placement
func start_place(d: Dictionary) -> void:
	cancel_mode(); placing = d; ghost = Node3D.new(); add_child(ghost)
	var mi := Art.instance(d.id, d.race, world.color_of(Net.my_id)); mi.transparency = 0.45; mi.rotation.y = PI; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ghost.add_child(mi)
	var pad := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2.ONE * d.size; pad.mesh = pm; pad.position.y = 0.25; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.no_depth_test = true; pad.material_override = mt; pad.name = "Pad"; ghost.add_child(pad); _ghost()
func _ghost() -> void:
	var g := ground(mouse); var p := Vector2(g.x, g.z)
	if placing.role == "extractor":
		for id: int in world.res: if world.res[id][2] == 1 and world.res[id][0].distance_to(p) < 4: p = world.res[id][0]
	else: p = Sim.snap(p, placing.size)
	ghost_pos = p; ghost_ok = place_check(placing, p); ghost.position = Vector3(p.x, Terrain.h(p.x, p.y) + 0.05, p.y)
	(ghost.get_node("Pad") as MeshInstance3D).material_override.albedo_color = Color(0.2, 1, 0.4, 0.35) if ghost_ok == "" else Color(1, 0.15, 0.1, 0.45)
func place_check(d: Dictionary, p: Vector2) -> String:
	var ok: bool = d.role == "hq"
	for v: World.VE in world.ents.values():
		if v.unit: continue
		if v.owner == Net.my_id and v.prog >= 1.0 and v.pb.distance_to(p) < v.d.territory: ok = true
		if absf(v.pb.x - p.x) < (v.d.size + d.size) * 0.5 and absf(v.pb.y - p.y) < (v.d.size + d.size) * 0.5: return "Can't build there"
	var on_vent := false; var lim: float = 7.5 if d.role == "hq" else d.size * 0.5 + 1.0
	for id: int in world.res:
		var r: Array = world.res[id]
		if d.role == "extractor": if r[2] == 1 and r[0].distance_to(p) < 1.5: on_vent = true
		elif r[1] > 0 and r[0].distance_to(p) < (lim if r[2] == 0 else d.size * 0.5 + 2.0): return "Too close to a resource"
	if d.role == "extractor": return ("" if ok else "Outside your territory") if on_vent else "Must be built on an essence vent"
	var o := Vector2i((p - Vector2.ONE * d.size * 0.5).round())
	for z in d.size: for x in d.size:
		var i: int = (o.y + z) * 160 + o.x + x
		if o.x + x < 0 or o.x + x > 159 or i < 0 or i >= 25600 or solid[i] == 0: return "Can't build there"
	if p.distance_to(MapData.OBELISK) < 6.0 + d.size * 0.5: return "The Skyshard must stay clear"
	return "" if ok else "Outside your territory"
func _place(q: bool) -> void:
	if ghost_ok != "": hud.warn(ghost_ok); return
	var ws := own_sel().filter(func(v: World.VE) -> bool: return v.d.role == "worker")
	order("build", ws, ghost_pos, placing.idx, q); Sfx.ui("place")
	if not q: cancel_mode()

# ------------------------------------------------------------------ events
func _events(list: Array) -> void:
	for e: Array in list:
		match e[0]:
			Sim.Ev.SHOT: world.shot(world.ents.get(e[1]), world.ents.get(e[2]), Vector2(e[3], e[4]))
			Sim.Ev.BOOM: if world.visible_at(Vector2(e[1], e[2])): var p := Vector3(e[1], Terrain.h(e[1], e[2]) + 0.4, e[2]); world.fx.boom(p, e[3]); Sfx.at("boom", p)
			Sim.Ev.DEATH: world.died(e)
			Sim.Ev.DONE: if e[2] == Net.my_id and world.ents.has(e[1]): hud.log_line(world.ents[e[1]].d.name + " finished"); Sfx.ui("done", 0.7); hud.refresh()
			Sim.Ev.TRAINED: if e[2] == Net.my_id: Sfx.ui("trained", 0.35)
			Sim.Ev.STUDIED:
				var s := Sim._study(world.players[e[1]][11], e[2])
				if e[1] == Net.my_id: hud.banner(s.name + " complete", s.desc); Sfx.ui("study"); hud.refresh()
				elif world.players[e[1]][10] == world.team: hud.log_line("%s finished studying %s" % [world.players[e[1]][12], s.name])
			Sim.Ev.ALERT:
				if world.players[e[1]][10] == world.team:
					last_alert = Vector3(e[2], 0, e[3]); hud.map_ping(Vector2(e[2], e[3]), Color(1, 0.2, 0.1))
					if hud.alert_ok(): hud.warn("Your base is under attack" if e[1] == Net.my_id else world.players[e[1]][12] + " is under attack"); Sfx.ui("alert")
			Sim.Ev.BLINK: if world.visible_at(Vector2(e[4], e[5])): var a := Vector3(e[2], Terrain.h(e[2], e[3]) + 0.8, e[3]); var b := Vector3(e[4], Terrain.h(e[4], e[5]) + 0.8, e[5]); world.fx.burst("shard", a); world.fx.burst("shard", b); world.fx.beam(a, b, Color(0.4, 0.8, 1), 0.3, 0.25)
			Sim.Ev.MSG: if e[1] == Net.my_id: hud.warn(e[2])
			Sim.Ev.OBELISK: hud.banner("Your team holds the Skyshard" if e[1] == world.team else "The enemy holds the Skyshard", "It gives +0.5 Knowledge a second to every player on the team that holds it."); world.fx.ring(Vector3(80, 1.5, 80), 14, Color(0.2, 1, 0.75), 1.4); Sfx.ui("study" if e[1] == world.team else "alert")
			Sim.Ev.WAVE: if e[1] != world.team: waves += 1; hud.banner("Enemy attack coming", "Scouts report an army gathering. Get your forces home."); Sfx.ui("wave")
			Sim.Ev.OUT: hud.log_line("[color=#ff9070]%s has been defeated[/color]" % world.players[e[1]][12]); if e[1] == Net.my_id and over < 0: hud.warn("Your last headquarters is gone")
			Sim.Ev.OVER: over = e[1]; hud.finish(over == world.team); Sfx.ui("win" if over == world.team else "lose")
func _pinged(pid: int, p: Vector2) -> void: world.fx.ring(Vector3(p.x, Terrain.h(p.x, p.y) + 0.3, p.y), 5, Data.TEAM_COLORS[pid] * 2.0, 1.2); hud.map_ping(p, Data.TEAM_COLORS[pid]); last_alert = Vector3(p.x, 0, p.y); Sfx.ui("ping")
