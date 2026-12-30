class_name Sim
## The whole match, with no nodes or graphics. Runs only on the host; everyone else gets snapshots.
extends RefCounted

const TPS := 15
const DT := 1.0 / TPS
const N := MapData.SIZE
enum O { MOVE, AMOVE, ATTACK, GATHER, BUILD, REPAIR, STUDY, HOLD }
enum Ev { SHOT, DEATH, DONE, STUDIED, ALERT, BLINK, BOOM, MSG, OBELISK, OVER, WAVE, TRAINED, OUT }

## Per-player stats of one type; studies edit these in place.
class St:
	var hp := 0.0; var sh := 0.0; var armor := 0.0; var speed := 0.0; var range := 0.0; var minr := 0.0
	var dmg := 0.0; var cd := 1.0; var splash := 0.0; var ramp := 0.0; var bonus := {}
	var g := false; var a := false; var air := false; var unit := false; var worker := false
	var fx := ""; var aura := ""; var sight := 9.0; var radius := 0.5; var tags := []; var d := {}

class Order:
	var k := 0; var p := Vector2.ZERO; var t := 0
	func _init(kind: int, pos := Vector2.ZERO, target := 0) -> void: k = kind; p = pos; t = target

class Ent:
	var id := 0; var type := 0; var owner := -1; var team := -1; var st: St; var pos := Vector2.ZERO; var yaw := 0.0
	var hp := 1.0; var sh := 0.0; var orders: Array[Order] = []; var tgt := 0; var cd := 0.0; var last_hit := -99.0
	var path := PackedVector2Array(); var pi := 0; var goal := Vector2(-1, -1); var repath := 0.0
	var still := 0.0; var moved := false; var anchor := Vector2(-1, -1); var stuck := 0.0; var best := 1e9
	var carry := 0; var carry_k := 0; var work := 0.0; var node := 0; var ramp_n := 0; var ramp_t := 0
	var inside := 0; var aura_r := 0.0; var aura_s := 0.0; var bile := 0; var bile_t := 0.0; var blink := 0.0; var state := 0
	# buildings
	var prog := 1.0; var started := true; var queue: Array = []; var qp := 0.0; var rally := Vector2(-1, -1); var rally_t := 0
	var scholars: Array[int] = []; var vent := 0; var builders := 0; var alert := -99.0; var stuck_help := 0.0

class Player:
	var id := 0; var race := "concord"; var team := 0; var name := ""; var c := 200.0; var e := 0.0; var k := 0.0
	var sup := 0.0; var cap := 0.0; var alive := true; var human := false; var income := 1.0
	var done := {}; var mods := {"era": 1, "gather": 1.0, "train": 1.0, "entrench": 1}; var st: Array[St] = []; var start := Vector2.ZERO
	var made := 0; var lost := 0; var kills := 0; var lost_v := 0.0; var mined := 0.0

var ents := {}
var players: Array[Player] = []
var time := 0.0
var n := 0
var next_id := 1
var cmds: Array = []
var events: Array = []
var shots: Array = []            # projectiles in flight: [arrive, attacker, owner, target, point, dmg]
var pass_g: PackedByteArray      # terrain only
var astar := AStarGrid2D.new()
var cells := {}
var units: Array[Ent] = []
var buildings: Array[Ent] = []
var nodes: Array[Ent] = []       # crystals and vents
var gatherers := {}              # node id -> worker count, rebuilt each second
var path_budget := 0
var winner := -1
var ob_team := -1
var ob_prog := 0.0
var ais: Array = []
var arena := false               # balance tests: no bases, no defeat check
var rng := RandomNumberGenerator.new()

# ------------------------------------------------------------------ setup
## slots: array of null or {race, team, human, name, ai(difficulty)}, index = player id = start corner
func setup(slots: Array, seed_v := 1) -> void:
	rng.seed = seed_v
	pass_g = MapData.passability()
	astar.region = Rect2i(0, 0, N, N); astar.cell_size = Vector2.ONE; astar.offset = Vector2(0.5, 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.jumping_enabled = true; astar.update()
	for z in N: for x in N:
		if not pass_g[z * N + x]: astar.set_point_solid(Vector2i(x, z))
	var nst := St.new(); nst.radius = 0.7; nst.tags = ["node"]
	if not arena:
		for r: Array in MapData.resources():
			var e := Ent.new(); e.id = next_id; next_id += 1; e.type = 254 + r[0]; e.pos = r[1]; e.hp = r[2]; e.st = nst
			ents[e.id] = e; nodes.append(e)
			if r[0] == 0: _solid(e.pos, 1, true)
	for i in slots.size():
		var p := Player.new(); p.id = i; players.append(p)
		if slots[i] == null: p.alive = false; p.team = -1; continue
		var s: Dictionary = slots[i]
		p.race = s.race; p.team = s.team; p.human = s.get("human", false); p.name = s.get("name", "Player"); p.start = MapData.STARTS[i]
		p.st = make_stats(p.race, {})
		if arena: continue
		var hq := spawn(Data.building(p.race, "hq").idx, i, p.start); _face_center(hq)
		var main := MapData.STARTS[i] as Vector2
		for w in 6:
			var u := spawn(Data.get_type(Data.unit_of(p.race, "worker")).idx, i, main + Vector2(cos(w), sin(w)) * 5.0)
			var nd := near_node(u.pos, 0, w % 3)
			if nd: u.orders = [Order.new(O.GATHER, nd.pos, nd.id)]
		if s.has("ai"): set_ai(i, s.ai)
	_recount()

func set_ai(i: int, diff: String) -> void:
	players[i].income = Data.DIFFICULTY[diff].income
	ais.append(SimAI.new(self, i, diff))

func _face_center(e: Ent) -> void: e.yaw = 0.0

## Stats of every type for a race after the given studies. The UI uses this too.
static func make_stats(race: String, done: Dictionary) -> Array[St]:
	var out: Array[St] = []
	for d: Dictionary in Data.types:
		var s := St.new(); s.d = d
		s.hp = d.hp; s.sh = d.get("shield", 0.0); s.armor = d.armor; s.speed = d.speed; s.range = d.get("range", 0.0); s.minr = d.get("minr", 0.0)
		s.dmg = d.get("dmg", 0.0); s.cd = d.get("cd", 1.0); s.splash = d.get("splash", 0.0); s.ramp = d.get("ramp", 0.0); s.bonus = d.get("bonus", {})
		s.g = d.get("g", false); s.a = d.get("a", false); s.air = d.air; s.unit = d.unit; s.worker = d.role == "worker"
		s.fx = d.get("fx", ""); s.aura = d.get("aura", ""); s.sight = d.sight; s.radius = d.radius; s.tags = d.tags
		out.append(s)
	for sd: Dictionary in Data.studies(race):
		if done.has(sd.id): _apply(out, sd, {})
	return out

static func _apply(st: Array[St], sd: Dictionary, mods: Dictionary) -> void:
	for f: Array in sd.fx:
		if f[0] == "player":
			mods[f[1]] = f[3] if f[2] == "set" else mods.get(f[1], 1.0) * f[3]
			continue
		for s: St in st:
			if not s.unit: continue
			if (f[0] == "army" and not s.worker) or s.d.id == f[0]:
				var v: float = s.get(f[1]); s.set(f[1], v * f[3] if f[2] == "mul" else v + f[3])

func spawn(type: int, owner: int, pos: Vector2, finished := true) -> Ent:
	var e := Ent.new(); e.id = next_id; next_id += 1; e.type = type; e.owner = owner; e.team = players[owner].team
	e.st = players[owner].st[type]; e.pos = pos; e.hp = e.st.hp; e.sh = e.st.sh; e.yaw = randf() * TAU if e.st.unit else 0.0
	ents[e.id] = e
	if e.st.unit: units.append(e)
	else:
		buildings.append(e); _solid(pos, e.st.d.size, true)
		if not finished: e.prog = 0.0; e.started = false; e.hp = e.st.hp * 0.1; e.sh = 0.0
	return e

func _solid(pos: Vector2, size: int, on: bool) -> void:
	var o := Vector2i((pos - Vector2.ONE * size * 0.5).round())
	for z in size: for x in size:
		var c := o + Vector2i(x, z)
		if astar.is_in_boundsv(c): astar.set_point_solid(c, on or not pass_g[c.y * N + c.x])

# ------------------------------------------------------------------ helpers
func is_type(e: Ent, role: String) -> bool: return e.type < 254 and e.st.d.role == role
## Distance between edges. Buildings are measured to their square outline, not a circle.
func gap(a: Ent, b: Ent) -> float:
	if b.type < 254 and not b.st.unit: return _to_box(a.pos, b) - a.st.radius
	if a.type < 254 and not a.st.unit: return _to_box(b.pos, a) - b.st.radius
	return a.pos.distance_to(b.pos) - a.st.radius - b.st.radius
static func _to_box(p: Vector2, b: Ent) -> float:
	var d := (p - b.pos).abs() - Vector2.ONE * b.st.radius
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()
func is_free(p: Vector2) -> bool:
	var c := Vector2i(p); return astar.is_in_boundsv(c) and not astar.is_point_solid(c)
func say(p: int, text: String) -> void: events.append([Ev.MSG, p, text])

func near_node(pos: Vector2, kind: int, skip := 0) -> Ent:
	var best: Array = []
	for e in nodes:
		if e.type == 254 + kind and e.hp > 0 and gatherers.get(e.id, 0) < 3 and e.pos.distance_squared_to(pos) < 900: best.append(e)
	if best.is_empty(): return null
	best.sort_custom(func(a: Ent, b: Ent) -> bool: return a.pos.distance_squared_to(pos) + gatherers.get(a.id, 0) * 40.0 < b.pos.distance_squared_to(pos) + gatherers.get(b.id, 0) * 40.0)
	return best[mini(skip, best.size() - 1)]

func near_hq(e: Ent) -> Ent:
	var b: Ent = null; var bd := 1e9
	for q in buildings:
		if q.owner == e.owner and q.prog >= 1.0 and q.st.d.role == "hq":
			var d := q.pos.distance_squared_to(e.pos)
			if d < bd: bd = d; b = q
	return b

func near_free(p: Vector2, from := Vector2(-1, -1)) -> Vector2:
	if is_free(p): return p
	var c := Vector2i(p)
	for r in range(1, 14):
		var b := Vector2(-1, -1); var bd := 1e9
		for i in range(-r, r + 1):
			for q: Vector2i in [Vector2i(i, -r), Vector2i(i, r), Vector2i(-r, i), Vector2i(r, i)]:
				var w := Vector2(c + q) + Vector2(0.5, 0.5)
				if is_free(w):
					var d := w.distance_squared_to(from if from.x >= 0 else p)
					if d < bd: bd = d; b = w
		if b.x >= 0: return b
	return p

func can_place(pid: int, d: Dictionary, pos: Vector2) -> String:
	var s: int = d.size
	if d.role == "extractor":
		for v in nodes:
			if v.type == 255 and v.pos.distance_to(pos) < 1.5:
				for b in buildings:
					if b.vent == v.id: return "That vent is already in use"
				return "" if in_territory(pid, pos, d) else "Outside your territory"
		return "Must be built on an essence vent"
	var o := Vector2i((pos - Vector2.ONE * s * 0.5).round())
	for z in s: for x in s:
		var c := o + Vector2i(x, z)
		if not astar.is_in_boundsv(c) or astar.is_point_solid(c): return "Can't build there"
	var lim := 7.5 if d.role == "hq" else s * 0.5 + 1.0
	for v in nodes:
		if v.pos.distance_to(pos) < (lim if v.type == 254 else s * 0.5 + 2.0): return "Too close to a resource"
	if pos.distance_to(MapData.OBELISK) < 6.0 + s * 0.5: return "The Skyshard must stay clear"
	return "" if in_territory(pid, pos, d) else "Outside your territory"

func in_territory(pid: int, pos: Vector2, d: Dictionary) -> bool:
	if d.role == "hq": return true
	for b in buildings:
		if b.owner == pid and b.prog >= 1.0 and b.pos.distance_to(pos) < b.st.d.territory: return true
	return false

func has(pid: int, role: String) -> bool:
	for b in buildings:
		if b.owner == pid and b.prog >= 1.0 and b.st.d.role == role: return true
	return false

func pay(p: Player, c: float, e: float, k := 0.0) -> bool:
	if p.c < c: say(p.id, "Not enough crystal"); return false
	if p.e < e: say(p.id, "Not enough essence"); return false
	if p.k < k: say(p.id, "Not enough Knowledge: send workers to study"); return false
	p.c -= c; p.e -= e; p.k -= k; return true

# ------------------------------------------------------------------ commands
## [name, ids, x, z, arg, queued]. Everything from a player goes through here, so ownership is checked once.
func exec(pid: int, m: Array) -> void:
	if m.size() < 6 or not players[pid].alive or not (m[1] is Array): return
	var p := players[pid]; var pos := Vector2(clampf(m[2], 3, N - 3), clampf(m[3], 3, N - 3)); var q: bool = m[5]
	if m[0] == "gift":                                          # share resources with an ally
		if m[4] is int and m[4] >= 0 and m[4] < players.size() and m[4] != pid and players[m[4]].alive and players[m[4]].team == p.team and pay(p, 100, 0):
			players[m[4]].c += 100; say(m[4], p.name + " sent you 100 crystal")
		return
	var sel: Array[Ent] = []
	for id: Variant in m[1]:
		var e: Ent = ents.get(id)
		if e and e.owner == pid and e.inside == 0 and not sel.has(e): sel.append(e)
	if sel.is_empty(): return
	var t: Ent = ents.get(m[4]) if m[4] is int else null
	match m[0]:
		"move", "amove":
			var us := sel.filter(func(e: Ent) -> bool: return e.st.unit)
			var spots := _formation(us, pos)
			for i in us.size(): _give(us[i], Order.new(O.MOVE if m[0] == "move" else O.AMOVE, spots[i]), q)
		"attack":
			if t: for e in sel:
				if e.st.unit and t.team != e.team and (e.st.a if t.st.air else e.st.g): _give(e, Order.new(O.ATTACK, t.pos, t.id), q)
				elif not e.st.unit and t.team != e.team: e.tgt = t.id
		"gather":
			if t: for e in sel: if e.st.worker: _give(e, Order.new(O.GATHER, t.pos, t.id), q)
		"repair":
			if t: for e in sel: if e.st.worker: _give(e, Order.new(O.BUILD if t.prog < 1.0 else O.REPAIR, t.pos, t.id), q)
		"study":
			if t and is_type(t, "academy") and t.owner == pid:
				for e in sel: if e.st.worker: _give(e, Order.new(O.STUDY, t.pos, t.id), q)
		"stop", "hold":
			for e in sel:
				if e.st.unit: e.orders.clear(); _halt(e); e.anchor = Vector2(-1, -1)
				if m[0] == "hold" and e.st.unit: e.orders = [Order.new(O.HOLD)]
		"build":
			if not (m[4] is int) or m[4] < 0 or m[4] >= Data.types.size(): return
			var d: Dictionary = Data.types[m[4]]
			if d.unit or d.race != p.race: return
			if d.era > p.mods.era: return say(pid, "Needs Era " + "I".repeat(d.era))
			if d.role == "extractor":
				for v in nodes: if v.type == 255 and v.pos.distance_to(pos) < 2.5: pos = v.pos
			else: pos = snap(pos, d.size)
			var err := can_place(pid, d, pos)
			if err != "": return say(pid, err)
			var ws := sel.filter(func(e: Ent) -> bool: return e.st.worker)
			if ws.is_empty() or not pay(p, d.c, d.e): return
			var b := spawn(d.idx, pid, pos, false)
			if d.role == "extractor":
				for v in nodes: if v.type == 255 and v.pos.distance_to(pos) < 0.1: b.vent = v.id
			for u in units:                                     # nudge units off the site
				if not u.st.air and Rect2(pos - Vector2.ONE * d.size * 0.5, Vector2.ONE * d.size).has_point(u.pos): u.pos = near_free(u.pos)
			ws.sort_custom(func(a: Ent, c: Ent) -> bool: return a.pos.distance_squared_to(pos) < c.pos.distance_squared_to(pos))
			for i in (ws.size() if q else 1): _give(ws[i], Order.new(O.BUILD, pos, b.id), q)
		"train":
			for b in sel:
				if b.st.unit or b.prog < 1.0 or not (m[4] is int) or m[4] < 0 or m[4] >= Data.types.size(): continue
				var d: Dictionary = Data.types[m[4]]
				if not b.st.d.get("makes", []).has(d.id): continue
				if d.era > p.mods.era: say(pid, "Needs Era II"); continue
				if b.queue.size() >= 5: say(pid, "Queue is full"); continue
				if pay(p, d.c, d.e): b.queue.append(d.idx)
				break
		"research":
			var b := sel[0]
			if b.st.unit or b.prog < 1.0 or b.st.d.role != "academy": return
			var sd := _study(p.race, str(m[4]))
			if sd.is_empty() or p.done.has(sd.id) or studying(pid, sd.id): return
			if sd.era > p.mods.era: return say(pid, "Needs Era " + "I".repeat(sd.era))
			if sd.has("needs") and not p.done.has(sd.needs): return say(pid, "Study Weapons I first")
			if b.queue.size() >= 5: return
			if b.scholars.is_empty(): say(pid, "Send workers to the academy to study")
			if pay(p, sd.c, sd.e, sd.k): b.queue.append(sd.id)
		"cancel":
			var b := sel[0]
			if b.st.unit: return
			if b.prog < 1.0: p.c += b.st.d.c * 0.75; p.e += b.st.d.e * 0.75; _kill(b, null); return
			if b.queue.is_empty(): return
			var it: Variant = b.queue.pop_back()
			if b.queue.is_empty(): b.qp = 0.0
			var d: Dictionary = _study(p.race, it) if it is String else Data.types[it]
			p.c += d.c; p.e += d.e; p.k += d.get("k", 0)
		"unload":
			for b in sel: if not b.st.unit: _unload(b)
		"rally":
			for b in sel: if not b.st.unit: b.rally = pos; b.rally_t = t.id if t else 0

static func _study(race: String, id: String) -> Dictionary:
	for s: Dictionary in Data.studies(race): if s.id == id: return s
	return {}
func studying(pid: int, id: String) -> bool:
	for b in buildings: if b.owner == pid and b.queue.has(id): return true
	return false
static func snap(p: Vector2, size: int) -> Vector2:
	return (p - Vector2.ONE * size * 0.5).round() + Vector2.ONE * size * 0.5

func _give(e: Ent, o: Order, queued: bool) -> void:
	if not queued: e.orders.clear(); _halt(e)
	if e.orders.size() < 12: e.orders.append(o)
func _halt(e: Ent) -> void:
	e.path.clear(); e.goal = Vector2(-1, -1); e.tgt = 0; e.stuck = 0.0; e.best = 1e9; e.work = 0.0
func _next(e: Ent) -> void:
	if not e.orders.is_empty(): e.orders.pop_front()
	_halt(e); e.anchor = Vector2(-1, -1)
func _unload(b: Ent) -> void:
	for id in b.scholars:
		var u: Ent = ents.get(id)
		if u: u.inside = 0; u.pos = near_free(b.pos + Vector2(0, b.st.radius + 1)); u.orders.clear()
	b.scholars.clear()

func _formation(us: Array, pos: Vector2) -> Array:
	if us.size() <= 1: return [pos]
	var c := Vector2.ZERO; var rmax := 0.0
	for e: Ent in us: c += e.pos; rmax += e.st.radius
	c /= us.size(); var gapw := rmax / us.size() * 2.0 + 0.45
	var dir := (pos - c).normalized() if pos.distance_to(c) > 1.0 else Vector2(0, -1); var side := dir.orthogonal()
	var cols := ceili(sqrt(us.size() * 1.8)); var rows := ceili(us.size() / float(cols)); var out := []; out.resize(us.size())
	var idx := range(us.size())                                   # short range in front, long range behind
	idx.sort_custom(func(a: int, b: int) -> bool: return us[a].st.range - us[a].st.radius < us[b].st.range - us[b].st.radius)
	for r in rows:
		var row := idx.slice(r * cols, (r + 1) * cols)
		row.sort_custom(func(a: int, b: int) -> bool: return us[a].pos.dot(side) < us[b].pos.dot(side))
		for i in row.size():
			var w := pos + side * (i - (row.size() - 1) * 0.5) * gapw - dir * (r - (rows - 1) * 0.5) * gapw
			w = w.clamp(Vector2(3, 3), Vector2(N - 3, N - 3))
			out[row[i]] = w if us[row[i]].st.air else near_free(w, pos)
	return out

# ------------------------------------------------------------------ tick
func tick() -> void:
	time += DT; n += 1; path_budget = 14
	for c: Array in cmds: exec(c[0], c[1])
	cmds.clear()
	cells.clear()
	for e in units:
		if e.inside: continue
		var k := (int(e.pos.y) >> 2) * 64 + (int(e.pos.x) >> 2)
		if cells.has(k): cells[k].append(e)
		else: cells[k] = [e]
	if n % 15 == 0: _recount()
	for b in buildings.duplicate(): if b.hp > 0: _building(b)
	for e in units.duplicate(): if e.hp > 0 and not e.inside: _unit(e)
	_separate(); _projectiles()
	if n % 8 == 0: _auras()
	if not arena:
		_obelisk()
		for a: SimAI in ais: a.think()
		if n % 15 == 0 and winner < 0: _check_over()

func _recount() -> void:
	gatherers.clear()
	for p in players: p.sup = 0.0; p.cap = 0.0
	for e in units:
		players[e.owner].sup += e.st.d.sup
		if e.node and not e.orders.is_empty() and e.orders[0].k == O.GATHER: gatherers[e.node] = gatherers.get(e.node, 0) + 1
	for b in buildings:
		if b.prog >= 1.0: players[b.owner].cap = minf(Data.MAX_SUPPLY, players[b.owner].cap + b.st.d.get("supply", 0))
		b.builders = 0

func _check_over() -> void:
	var teams := {}
	for p in players:
		if not p.alive: continue
		var ok := false
		for b in buildings: if b.owner == p.id and b.st.d.role == "hq": ok = true; break
		if ok: teams[p.team] = true
		else:
			p.alive = false; events.append([Ev.OUT, p.id])
			for e: Ent in ents.values(): if e.owner == p.id: _kill(e, null)
	if teams.size() == 1: winner = teams.keys()[0]; events.append([Ev.OVER, winner])
	elif teams.is_empty(): winner = 99; events.append([Ev.OVER, winner])

func _regen(e: Ent) -> void:
	var p := players[e.owner]; var quiet := time - e.last_hit
	if e.sh < e.st.sh and quiet > 7.0 and e.prog >= 1.0: e.sh = minf(e.st.sh, e.sh + maxf(7.0, e.st.sh * 0.06) * DT)
	elif e.sh > e.st.sh and time > e.aura_s: e.sh = maxf(e.st.sh, e.sh - 8.0 * DT)
	if p.race == "brood" and e.hp < e.st.hp and e.prog >= 1.0:
		if quiet > 4.0: e.hp = minf(e.st.hp, e.hp + maxf(1.5, e.st.hp * 0.017) * DT)
		elif p.mods.has("carapace"): e.hp = minf(e.st.hp, e.hp + e.st.hp * 0.01 * DT)
	if e.bile and time > e.bile_t: e.bile = 0

func _building(b: Ent) -> void:
	var p := players[b.owner]; var d := b.st.d
	if b.prog < 1.0:
		if b.started and (p.race != "concord" or b.builders > 0):
			var r: float = (1.0 if p.race != "concord" else 1.0 + 0.5 * (mini(b.builders, 4) - 1)) * DT / d.time
			b.prog += r; b.hp = minf(b.st.hp, b.hp + b.st.hp * 0.9 * r); b.sh = minf(b.st.sh, b.sh + b.st.sh * r)
			if b.prog >= 1.0: b.prog = 1.0; events.append([Ev.DONE, b.id, b.owner]); _recount()
		b.builders = 0
		return
	_regen(b)
	if b.st.dmg > 0.0:
		b.cd -= DT
		var t: Ent = ents.get(b.tgt)
		if t == null or t.hp <= 0 or gap(b, t) > b.st.range or t.inside:
			b.tgt = 0
			if (n + b.id) % 5 == 0: t = find_target(b, b.st.range); b.tgt = t.id if t else 0
			else: t = null
		if t: b.yaw = (t.pos - b.pos).angle(); if b.cd <= 0.0: _fire(b, t)
	if d.role == "academy":
		b.scholars = b.scholars.filter(func(id: int) -> bool: return ents.has(id))
		p.k += b.scholars.size() * 0.22 * DT
	if b.queue.is_empty(): return
	var it: Variant = b.queue[0]
	if it is String:
		if b.scholars.is_empty(): return
		var sd := _study(p.race, it)
		b.qp += (0.6 + 0.1 * b.scholars.size()) * DT / sd.time
		if b.qp >= 1.0: b.qp = 0.0; b.queue.pop_front(); learn(p, sd); events.append([Ev.STUDIED, b.owner, sd.id])
		return
	var ud: Dictionary = Data.types[it]
	if b.qp == 0.0 and p.sup + ud.sup * ud.get("count", 1) > p.cap:
		if n % 90 == 0: say(b.owner, "Supply limit reached: build another " + Data.building(p.race, "supply").name)
		return
	if b.qp == 0.0: p.sup += ud.sup * ud.get("count", 1)
	b.qp += p.mods.train * DT / ud.time
	if b.qp >= 1.0:
		b.qp = 0.0; b.queue.pop_front()
		for i in ud.get("count", 1):
			var to := b.rally if b.rally.x >= 0 else b.pos + Vector2(0, 1) * (b.st.radius + 3)
			var u := spawn(it, b.owner, near_free(b.pos + (to - b.pos).normalized() * (b.st.radius + 1.0) + Vector2(i, 0), to)); p.made += 1
			var rt: Ent = ents.get(b.rally_t)
			if rt and u.st.worker and (rt.type >= 254 or rt.st.d.role == "extractor"): u.orders = [Order.new(O.GATHER, rt.pos, rt.id)]
			elif rt and u.st.worker and is_type(rt, "academy"): u.orders = [Order.new(O.STUDY, rt.pos, rt.id)]
			elif b.rally.x >= 0: u.orders = [Order.new(O.MOVE if u.st.worker else O.AMOVE, near_free(b.rally + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))))]
			events.append([Ev.TRAINED, u.id, b.owner])

func learn(p: Player, sd: Dictionary) -> void:
	p.done[sd.id] = true; var old := {}
	for s in p.st: old[s] = s.hp
	_apply(p.st, sd, p.mods)
	for e in units: if e.owner == p.id: e.hp += e.st.hp - old[e.st]

func find_target(e: Ent, r: float) -> Ent:
	var best: Ent = null; var bs := 1e9; var reach := r + e.st.radius + 1.5
	var x0 := int(e.pos.x - reach) >> 2; var x1 := int(e.pos.x + reach) >> 2; var z0 := int(e.pos.y - reach) >> 2; var z1 := int(e.pos.y + reach) >> 2
	for z in range(z0, z1 + 1): for x in range(x0, x1 + 1):
		var c: Variant = cells.get(z * 64 + x)
		if c == null: continue
		for t: Ent in c:
			if t.team == e.team or t.hp <= 0 or not (e.st.a if t.st.air else e.st.g): continue
			var g := e.pos.distance_to(t.pos) - e.st.radius - t.st.radius
			if g > r or g < e.st.minr: continue
			var s := g + (4.0 if t.st.worker else 0.0) - (1.5 if t.id == e.tgt else 0.0)
			for b: String in e.st.bonus: if t.st.tags.has(b): s -= 1.5
			if s < bs: bs = s; best = t
	if best == null and e.st.g:
		for t in buildings:
			if t.team == e.team or t.hp <= 0: continue
			var g := gap(e, t)
			if g > r or g < e.st.minr: continue
			var s := g - (6.0 if t.st.dmg > 0 else 0.0)
			if s < bs: bs = s; best = t
	return best

# ------------------------------------------------------------------ combat
func dug_in(e: Ent) -> bool:
	if e.st.air or e.st.worker or not e.st.unit: return false
	var m: Dictionary = players[e.owner].mods
	return players[e.owner].race == "concord" and e.still > (1.0 if m.entrench == 2 else 2.0)
func reach_of(e: Ent) -> float:
	return e.st.range + (1.0 if e.st.range > 2.0 and dug_in(e) else 0.0) + (1.5 if e.st.range > 2.0 and time < e.aura_r else 0.0)

func _fire(e: Ent, t: Ent) -> void:
	e.cd = e.st.cd; e.state = 2
	var dmg := e.st.dmg
	if players[e.owner].mods.entrench == 2 and dug_in(e): dmg *= 1.15
	if e.st.ramp > 0.0:
		e.ramp_n = mini(e.ramp_n + 1, 8) if e.ramp_t == t.id else 0
		e.ramp_t = t.id; dmg *= 1.0 + e.st.ramp * e.ramp_n
	events.append([Ev.SHOT, e.id, t.id, t.pos.x, t.pos.y])
	match e.st.fx:
		"acid": shots.append([time + e.pos.distance_to(t.pos) / 20.0, e, e.owner, t, t.pos, dmg])
		"shell": shots.append([time + 0.35 + e.pos.distance_to(t.pos) / 17.0, e, e.owner, null, t.pos, dmg])
		_: _impact(e, t, t.pos, dmg)

func _impact(e: Ent, t: Ent, at: Vector2, dmg: float) -> void:
	if t and t.hp > 0: _hurt(e, t, dmg)
	if e.st.splash <= 0.0: return
	var r := e.st.splash
	for z in range(int(at.y - r - 1.5) >> 2, (int(at.y + r + 1.5) >> 2) + 1): for x in range(int(at.x - r - 1.5) >> 2, (int(at.x + r + 1.5) >> 2) + 1):
		for o: Ent in cells.get(z * 64 + x, []):
			if o == t or o.team == e.team or o.hp <= 0 or o.st.air: continue
			var g := o.pos.distance_to(at) - o.st.radius
			if g < r: _hurt(e, o, dmg * (1.0 if t == null and g < r * 0.4 else 0.6))
	if t == null:
		for o in buildings: if o.team != e.team and _to_box(at, o) < 0.5: _hurt(e, o, dmg)

func _hurt(e: Ent, t: Ent, dmg: float) -> void:
	for b: String in e.st.bonus: if t.st.tags.has(b): dmg += e.st.bonus[b]
	var p := players[e.owner]
	if e.st.fx == "acid" and p.mods.has("bile"): t.bile = mini(t.bile + 1, 3); t.bile_t = time + 6.0
	t.last_hit = time
	if t.sh > 0.0:
		var s := minf(t.sh, dmg); t.sh -= s; dmg -= s
	if dmg > 0.0:
		t.hp -= maxf(dmg * 0.25, dmg - maxf(0.0, t.st.armor + (2.0 if dug_in(t) else 0.0) - t.bile))
	if t.hp <= 0.0: p.kills += 1; _kill(t, e); return
	if not t.st.unit or t.st.worker:
		if time - t.alert > 8.0: t.alert = time; events.append([Ev.ALERT, t.owner, t.pos.x, t.pos.y])
		if not t.st.unit: _call_help(t, e)
	else:
		if t.tgt == 0 and e.hp > 0 and t.orders.is_empty() and (t.st.a if e.st.air else t.st.g): t.tgt = e.id
		_call_help(t, e, 10.0)

func _call_help(b: Ent, by: Ent, r := 16.0) -> void:
	if by.hp <= 0 or time < b.stuck_help: return
	b.stuck_help = time + 0.6
	for u in units:
		if u.team == b.team and not u.st.worker and u.orders.is_empty() and u.tgt == 0 and u.pos.distance_to(b.pos) < r and (u.st.a if by.st.air else u.st.g): u.tgt = by.id

func _kill(e: Ent, _by: Ent) -> void:
	if not ents.has(e.id): return
	e.hp = 0.0; ents.erase(e.id); events.append([Ev.DEATH, e.id, e.type, e.owner, e.pos.x, e.pos.y, e.yaw])
	players[e.owner].lost_v += (e.st.d.c + 1.25 * e.st.d.e) / e.st.d.get("count", 1)
	if e.st.unit: units.erase(e); players[e.owner].lost += 1
	else:
		buildings.erase(e); _solid(e.pos, e.st.d.size, false)
		for id in e.scholars: var u: Ent = ents.get(id); if u: u.inside = 0; u.pos = near_free(e.pos)
		for v in nodes: if v.type == 254 and v.hp > 0: _solid(v.pos, 1, true)
		_recount()

func _projectiles() -> void:
	var keep := []
	for s: Array in shots:
		if time < s[0]: keep.append(s); continue
		var t: Ent = s[3]
		if t: _impact(s[1], t, t.pos, s[5])
		else: _impact(s[1], null, s[4], s[5]); events.append([Ev.BOOM, s[4].x, s[4].y, s[1].st.splash])
	shots = keep

func _auras() -> void:
	for e in units:
		if e.st.aura == "" or e.inside: continue
		for o in units:
			if o.team != e.team or o.inside or o.pos.distance_squared_to(e.pos) > 49.0: continue
			match e.st.aura:
				"range": o.aura_r = time + 0.8
				"heal": if time > o.aura_s or o.hp < o.st.hp: o.hp = minf(o.st.hp, o.hp + 4.0 * 8 * DT)
				"shield":
					o.aura_s = time + 0.8
					var m := o.st.sh + 25.0 if o.st.sh == 0.0 else o.st.sh
					if o.sh < m: o.sh = minf(m, o.sh + 5.0 * 8 * DT)

func _obelisk() -> void:
	if n % 5: return
	var here := {}
	for z in range(17, 23): for x in range(17, 23):
		for e: Ent in cells.get(z * 64 + x, []):
			if not e.st.worker and e.pos.distance_to(MapData.OBELISK) < 9.0: here[e.team] = true
	if here.size() == 1:
		var t: int = here.keys()[0]
		if t != ob_team:
			ob_prog += 5 * DT / 8.0
			if ob_prog >= 1.0: ob_team = t; ob_prog = 0.0; events.append([Ev.OBELISK, t])
		else: ob_prog = 0.0
	elif here.is_empty(): ob_prog = maxf(0.0, ob_prog - 5 * DT / 8.0)
	for p in players: if p.alive and p.team == ob_team: p.k += 0.5 * 5 * DT

# ------------------------------------------------------------------ units
func _unit(e: Ent) -> void:
	e.cd -= DT; e.repath -= DT; e.moved = false; e.state = 0
	_regen(e)
	if e.orders.is_empty(): _idle(e)
	else:
		var o := e.orders[0]
		match o.k:
			O.MOVE: if _go(e, o.p, 0.35): _next(e)
			O.AMOVE:
				if not _engage(e, e.st.sight * 0.85, true):
					if _go(e, o.p, 0.35): _next(e)
			O.ATTACK:
				var t: Ent = ents.get(o.t)
				if t == null or t.inside: _next(e)
				else: e.tgt = t.id; _fight(e, t, true)
			O.HOLD: _engage(e, reach_of(e), false)
			O.GATHER: _gather(e, o)
			O.BUILD, O.REPAIR: _build(e, o)
			O.STUDY:
				var t: Ent = ents.get(o.t)
				if t == null: _next(e)
				elif gap(e, t) < 1.2 and t.prog >= 1.0:
					if t.scholars.size() < t.st.d.scholars: t.scholars.append(e.id); e.inside = t.id; _next(e); return
					say(e.owner, "The academy is full (5 scholars)"); _next(e)
				else: _go_to(e, t)
	if e.moved: e.still = 0.0; e.state = 1 if e.state == 0 else e.state
	else: e.still += DT

func _idle(e: Ent) -> void:
	if e.st.worker:
		if players[e.owner].race == "concord" and (n + e.id) % 15 == 0:
			for b in buildings: if b.team == e.team and b.prog >= 1.0 and b.hp < b.st.hp and gap(e, b) < 9.0: e.orders = [Order.new(O.REPAIR, b.pos, b.id)]; return
		return
	if e.anchor.x < 0: e.anchor = e.pos
	if not _engage(e, maxf(reach_of(e), e.st.sight * 0.8), true) and e.pos.distance_to(e.anchor) > 3.0:
		var back := e.anchor; e.orders = [Order.new(O.AMOVE, back)]
	elif e.pos.distance_to(e.anchor) > 16.0: e.tgt = 0; e.orders = [Order.new(O.MOVE, e.anchor)]

## Look for something to fight and fight it. False when nothing is around.
func _engage(e: Ent, r: float, chase: bool) -> bool:
	if e.st.dmg <= 0.0 or e.st.worker: return false
	var t: Ent = ents.get(e.tgt)
	if t and (t.hp <= 0 or t.inside or gap(e, t) > r + 12.0): t = null
	if t == null or (n + e.id) % 9 == 0:
		if t or (n + e.id) % 4 == 0:
			var f := find_target(e, reach_of(e))
			if f == null and (t == null or not t.st.unit): f = find_target(e, r)
			if f: t = f
	var id := t.id if t else 0
	if id != e.tgt: e.tgt = id; e.goal = Vector2(-1, -1)
	if t == null: return false
	_fight(e, t, chase); return true

func _fight(e: Ent, t: Ent, chase: bool) -> void:
	var g := gap(e, t)
	if g <= reach_of(e) and g >= e.st.minr:
		e.path.clear(); e.goal = Vector2(-1, -1); e.state = 2
		_turn(e, t.pos - e.pos)
		if e.cd <= 0.0: _fire(e, t)
	elif chase and g > e.st.minr:
		if e.type < 254 and e.st.d.id == "sentinel" and players[e.owner].mods.has("stride") and time > e.blink and g > 2.0 and g < 9.0 and time - e.last_hit < 4.0:
			var to := near_free(e.pos + (t.pos - e.pos).normalized() * minf(6.0, g)); e.blink = time + 8.0
			events.append([Ev.BLINK, e.id, e.pos.x, e.pos.y, to.x, to.y]); e.pos = to
		_go_to(e, t)

func _turn(e: Ent, v: Vector2) -> void:
	if v.length_squared() > 0.0001: e.yaw = rotate_toward(e.yaw, v.angle(), (9.0 if e.st.radius < 1.0 else 5.0) * DT)

func _gather(e: Ent, o: Order) -> void:
	var nd: Ent = ents.get(o.t)
	if e.carry > 0 and (e.work < 0 or nd == null or nd.type < 254 and nd.prog < 1.0 or e.carry >= Data.WORKER_CARRY - e.carry_k):
		var hq := near_hq(e)
		if hq == null: return
		if gap(e, hq) < 0.9:
			var p := players[e.owner]; var amt := e.carry * p.income
			if e.carry_k: p.e += amt
			else: p.c += amt
			p.mined += amt; e.carry = 0; e.work = 0.0; e.goal = Vector2(-1, -1)
		else: _go_to(e, hq)
		return
	if nd == null or (nd.type == 254 and nd.hp <= 0) or (nd.type < 254 and nd.st.d.role != "extractor"):
		var alt := near_node(o.p, 0)
		if alt: o.t = alt.id; o.p = alt.pos; e.goal = Vector2(-1, -1)
		else: _next(e)
		return
	if nd.type == 255:                                                     # raw vent: use the pump on it if there is one
		for b in buildings: if b.vent == nd.id and b.owner == e.owner: o.t = b.id; return
		say(e.owner, "Build an extractor on the vent first"); _next(e); return
	e.node = nd.id
	if nd.type < 254 and nd.prog < 1.0:
		if gap(e, nd) > 1.2: _go_to(e, nd)
		return
	if gap(e, nd) > 1.0:
		if nd.type == 254 and (n + e.id) % 30 == 0 and gatherers.get(nd.id, 0) > 2:
			var alt := near_node(nd.pos, 0)
			if alt and gatherers.get(alt.id, 0) < 2: gatherers[nd.id] -= 1; gatherers[alt.id] = gatherers.get(alt.id, 0) + 1; o.t = alt.id; e.goal = Vector2(-1, -1); return
		_go_to(e, nd); return
	e.state = 3; _turn(e, nd.pos - e.pos)
	e.work += DT * players[e.owner].mods.gather
	if e.work >= 2.4:
		e.work = 0.0; e.goal = Vector2(-1, -1)
		var src: Ent = nd if nd.type >= 254 else ents.get(nd.vent)
		e.carry_k = src.type - 254; e.carry = int(minf(src.hp, Data.WORKER_CARRY - e.carry_k))
		src.hp -= e.carry
		if src.hp <= 0.0 and src.type == 254: src.hp = 0.0; _solid(src.pos, 1, false)
		if e.carry == 0: _next(e)

func _build(e: Ent, o: Order) -> void:
	var t: Ent = ents.get(o.t)
	if t == null or t.type >= 254: _next(e); return
	if gap(e, t) > 1.1: _go_to(e, t); return
	var race := players[e.owner].race
	if t.prog < 1.0:
		if t.started and race != "concord": _next(e); return
		t.started = true; t.builders += 1; e.state = 3; _turn(e, t.pos - e.pos)
		if race != "concord": _after_build(e, t)
		return
	if o.k == O.BUILD: _after_build(e, t); return
	if race != "concord" or t.hp >= t.st.hp or not (t.st.tags.has("mech") or not t.st.unit): _next(e); return
	var p := players[e.owner]
	if p.c < 1.0: return
	e.state = 3; _turn(e, t.pos - e.pos); t.hp = minf(t.st.hp, t.hp + 14.0 * DT); p.c -= 0.6 * DT

func _after_build(e: Ent, t: Ent) -> void:
	_next(e)
	if not e.orders.is_empty(): return
	if is_type(t, "extractor"): e.orders = [Order.new(O.GATHER, t.pos, t.id)]; return
	var nd := near_node(e.pos, 0)
	if nd: e.orders = [Order.new(O.GATHER, nd.pos, nd.id)]

# ------------------------------------------------------------------ movement
func _go_to(e: Ent, t: Ent) -> void:
	if e.st.air or (t.st.unit and e.pos.distance_to(t.pos) < 7.0 and clear(e.pos, t.pos)):
		e.path.clear(); e.goal = Vector2(-1, -1); _walk(e, t.pos); return
	if e.goal.x < 0 or (t.st.unit and e.repath <= 0.0 and e.goal.distance_to(t.pos) > 2.0):
		if path_budget > 0:
			var g := t.pos if t.st.unit else _approach(t, e.pos)
			_path(e, g); e.goal = t.pos if t.st.unit else g; e.repath = 0.7 + rng.randf() * 0.4
	_follow(e)
	if e.pi >= e.path.size() and e.goal.x >= 0:
		if gap(e, t) < 1.6 or t.st.unit: _walk(e, t.pos)
		elif e.repath <= 0.0: e.goal = Vector2(-1, -1); e.repath = 0.5

func _approach(t: Ent, from: Vector2) -> Vector2:
	var h := maxf(t.st.radius, 0.5) + 0.5 if t.type < 254 else 1.0
	var c := t.pos if t.type < 254 else Vector2(Vector2i(t.pos - Vector2(0.5, 0.5))) + Vector2(0.5, 0.5)
	var best := near_free(t.pos, from); var bd := 1e9; var k := ceili(h * 2)
	for i in range(0, k + 1):
		var s := -h + i * (2.0 * h / k)
		for q: Vector2 in [Vector2(s, -h), Vector2(s, h), Vector2(-h, s), Vector2(h, s)]:
			var w := c + q; var d := w.distance_squared_to(from)
			if d < bd and is_free(w): bd = d; best = w
	return best

func _go(e: Ent, p: Vector2, tol: float) -> bool:
	var d := e.pos.distance_to(p)
	if d < tol: return true
	if e.st.air: _walk(e, p); return false
	if e.goal != p:
		if path_budget <= 0: _walk(e, p) if clear(e.pos, p) else null; return false
		_path(e, p); e.goal = p; e.best = 1e9; e.stuck = 0.0
	_follow(e)
	if e.pi >= e.path.size():
		if d < 1.5: _walk(e, p)
		else: return true
	if d < e.best - 0.25: e.best = d; e.stuck = 0.0
	else:
		e.stuck += DT
		if e.stuck > (0.8 if d < 5.0 else 5.0): return true
		if e.stuck > 1.5 and e.repath <= 0.0 and path_budget > 0: _path(e, p); e.repath = 1.5
	return false

func _path(e: Ent, to: Vector2) -> void:
	path_budget -= 1; e.pi = 0
	var a := near_free(e.pos); var b := near_free(to, e.pos)
	if clear(a, b): e.path = PackedVector2Array([b]); return
	e.path = astar.get_point_path(Vector2i(a), Vector2i(b), true)
	if e.path.size() > 1: e.pi = 1

func clear(a: Vector2, b: Vector2) -> bool:
	var d := b - a; var l := d.length()
	if l < 0.01: return true
	var steps := ceili(l * 1.6); var s := d / steps; var side := d.orthogonal() / l * 0.4; var p := a
	for i in steps:
		p += s
		if astar.is_point_solid(Vector2i(p + side)) or astar.is_point_solid(Vector2i(p - side)): return false
	return true

func _follow(e: Ent) -> void:
	if e.pi >= e.path.size(): return
	if (n + e.id) % 3 == 0:
		for j in range(mini(e.pi + 3, e.path.size() - 1), e.pi, -1):
			if clear(e.pos, e.path[j]): e.pi = j; break
	var w := e.path[e.pi]
	if e.pos.distance_squared_to(w) < (0.09 if e.pi == e.path.size() - 1 else 0.5):
		e.pi += 1
		if e.pi >= e.path.size(): return
		w = e.path[e.pi]
	_walk(e, w)

func _walk(e: Ent, to: Vector2) -> void:
	var v := to - e.pos; var l := v.length()
	if l < 0.02: return
	_turn(e, v); _shift(e, v / l * minf(l, e.st.speed * DT)); e.moved = true

func _shift(e: Ent, v: Vector2) -> void:
	var p := (e.pos + v).clamp(Vector2(2, 2), Vector2(N - 2, N - 2))
	if e.st.air or is_free(p) or not is_free(e.pos): e.pos = p; return
	if is_free(Vector2(p.x, e.pos.y)): e.pos.x = p.x
	elif is_free(Vector2(e.pos.x, p.y)): e.pos.y = p.y

func _separate() -> void:
	for e in units:
		if e.inside or e.hp <= 0 or (e.st.worker and not e.orders.is_empty() and e.orders[0].k == O.GATHER): continue
		var push := Vector2.ZERO; var cx := int(e.pos.x) >> 2; var cz := int(e.pos.y) >> 2
		var fx := (int(e.pos.x) >> 1) & 1; var fz := (int(e.pos.y) >> 1) & 1
		for z in range(cz - 1 + fz, cz + 1 + fz): for x in range(cx - 1 + fx, cx + 1 + fx):
			var c: Variant = cells.get(z * 64 + x)
			if c == null: continue
			for o: Ent in c:
				if o == e or o.st.air != e.st.air or o.hp <= 0: continue
				var d := e.pos - o.pos; var r := e.st.radius + o.st.radius; var l2 := d.length_squared()
				if l2 >= r * r: continue
				if l2 < 0.0001: d = Vector2.from_angle(e.id * 2.4) * 0.05; l2 = 0.0025
				var l := sqrt(l2); push += d / l * (r - l) * clampf(o.st.radius / e.st.radius, 0.3, 2.0)
		if push != Vector2.ZERO:
			_shift(e, push.limit_length(0.5) * (0.2 if e.state == 2 else 0.5))
