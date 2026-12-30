extends Node
## Test driver (debug builds only): plays through the real UI code. --drive=solo|host|join|menu  --out=DIR  --secs=N  --race=x
var mode := ""; var out := ""; var secs := 20.0; var t := 0.0; var k := 0; var shots := {}; var race := "concord"; var fast := 1.0; var frames := 0; var ft := 0.0; var m: Match; var log := []; var at: Array = []; var ai := false
func opt(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d
func _ready() -> void:
	out = opt("out", ""); secs = float(opt("secs", "20")); race = opt("race", "concord"); fast = float(opt("fast", "1")); ai = opt("ai", "") != ""; at = Array(opt("at", "").split(",", false)).map(func(s: String) -> float: return float(s))
	Net.sim_events.connect(func(e: Array) -> void: for x: Array in e: if x[0] in [Sim.Ev.OVER, Sim.Ev.OUT, Sim.Ev.OBELISK, Sim.Ev.WAVE]: print("[%s] event %s at tick %d" % [mode, x, m.world.last_n if m else 0]))
	Net.chat.connect(func(w: String, x: String) -> void: print("[%s] chat %s: %s" % [mode, w, x]))
	Net.closed.connect(func(w: String) -> void: print("[%s] closed: %s" % [mode, w]))
	await get_tree().create_timer(0.3).timeout
	if mode == "solo": Net.open_lobby(false); Net.set_race(0, race); if opt("ally", "") != "": Net.slots[1] = {"race": opt("ally", ""), "team": 0, "kind": "ai", "name": "Ally"}; Net.slots[3] = {"race": "choir", "team": 1, "kind": "ai", "name": "Enemy 2"}
	if mode == "host": print("[host] open: '%s'" % Net.open_lobby(true))
	if mode == "join": Net.my_name = "Partner"; print("[join] '%s'" % Net.join("127.0.0.1"))
	if mode == "lobby": Net.open_lobby(true); Net.slots[1] = {"race": "brood", "team": 0, "kind": "human", "name": "Partner", "peer": 2}; Net.push_lobby()
	if mode == "solo": Net.start()
func shot(n: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, mode, n])
func _process(dt: float) -> void:
	t += dt; frames += 1; ft += dt
	if mode == "host" and not Net.in_match and Net.slots.size() > 1 and Net.slots[1]: Net.start()
	if mode == "join" and k == 0 and Net.slots.size() > 0 and not Net.in_match: k = 1; Net.set_race(1, "choir")
	var s := get_parent().get("screen") as Node
	if s is Match and m == null: m = s; t = 0; Net.speed = fast; if ai and Net.sim: _skip()
	for i in at.size():
		if not shots.has(i) and t > at[i]: shots[i] = true; shot("t%d" % int(at[i]))
		elif m and not shots.has(i) and t > at[i] - 1.6: _view(opt("views", "base").split(",")[mini(i, opt("views", "base").count(","))])
	if m and not m.world.players.is_empty(): _play()
	if opt("quit", "") != "" and m and t > float(opt("quit", "")): print("[%s] leaving at tick %d" % [mode, m.world.last_n]); get_tree().quit()
	if t > 2 and not measured: measured = true; frames = 0; ft = 0.0; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if t > secs:
		var vr := get_viewport().get_viewport_rid()
		if m: print("[%s] gpu=%.1fms cpu_render=%.1fms process=%.1fms draws=%d tris=%dk" % [mode, RenderingServer.viewport_get_measured_render_time_gpu(vr), RenderingServer.viewport_get_measured_render_time_cpu(vr), Performance.get_monitor(Performance.TIME_PROCESS) * 1000, RenderingServer.viewport_get_render_info(vr, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(vr, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
		if m: print("[%s] tick=%d ents=%d me=%s sim_ms=%.2f sent=%dKB FPS=%.1f" % [mode, m.world.last_n, m.world.ents.size(), m.me().slice(0, 6), Net.tick_ms, Net.sent_bytes / 1024, frames / ft])
		get_tree().quit()
func _skip() -> void:
	Net.sim.set_ai(0, "normal")
	for i in int(float(opt("skip", "0")) * Sim.TPS): Net.sim.tick(); Net.sim.events.clear()
func _view(v: String) -> void:
	Net.speed = 1.0; m.board_on = v == "board"; var es: Array = m.world.ents.values()
	if v == "base": for e: World.VE in es: if e.owner == Net.my_id and e.d.role == "hq": m.jump(e.pos + Vector3(4, 0, -4)); if m.world.selected.is_empty(): m.select([e])
	if v in ["academy", "foundry", "barracks"]: for e: World.VE in es: if e.owner == Net.my_id and e.d.role == v: m.jump(e.pos); m.select([e])
	if v in ["win", "lose"] and Net.sim and m.over < 0: for b in Net.sim.buildings.duplicate(): if b.st.d.role == "hq" and (b.team == 0) == (v == "lose"): Net.sim._kill(b, null)
	if v == "enemy": m.world.reveal(); for e: World.VE in es: if e.team != m.world.team and e.d.role == "hq": m.jump(e.pos)
	if v == "army":
		m.world.reveal(); var best := -1.0; var at2 := Vector3.ZERO
		for e: World.VE in es: 
			if not e.unit or e.state() != 2: continue
			var n := 0.0; for o: World.VE in es: if o.unit and o.pos.distance_to(e.pos) < 11: n += 1.0 if o.team == e.team else 2.0
			if n > best: best = n; at2 = e.pos
		if best > 0: m.jump(at2); m.select(es.filter(func(e: World.VE) -> bool: return e.owner == Net.my_id and e.unit and e.d.role != "worker" and e.pos.distance_to(at2) < 14)); m.want_dist = 30
var measured := false
var step := 0
func _play() -> void:
	if ai: return
	var w := m.world; var mine := func(role: String) -> Array: return w.ents.values().filter(func(v: World.VE) -> bool: return v.owner == Net.my_id and v.d.role == role)
	if step == 0 and w.last_n > 10: step = 1; m.select(mine.call("hq")); m.hud.hotkey(KEY_Q, false)
	if step == 1 and w.last_n > 30:
		step = 2; var ws: Array = mine.call("worker"); m.select([ws[0]]); var d := Data.building(m.race(), "supply"); var hq: Vector2 = mine.call("hq")[0].pb
		for i in 60: var p := Sim.snap(hq + (Vector2(80, 80) - hq).normalized() * 9 + Vector2.from_angle(i * 2.4) * sqrt(i), 3); if m.place_check(d, p) == "": m.start_place(d); m.ghost_pos = p; m.ghost_ok = ""; m._place(false); break
	if step == 2 and mine.call("supply").size() > 0: step = 3; print("[%s] built via UI: supply placed, crystal=%d" % [mode, m.me()[0]]); if Net.online: Net.say("hello from " + mode)
