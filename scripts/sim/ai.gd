class_name SimAI
## Computer player. Uses the same commands as a human; works for every race because roles are shared.
extends RefCounted

const MIX := {"concord": {"basic": 5, "ranged": 2, "heavy": 2, "air": 1.4}, "brood": {"basic": 6, "ranged": 5, "heavy": 1.3, "air": 1.4}, "choir": {"basic": 3, "ranged": 3, "heavy": 1.2, "air": 1}}
const STUDY_ORDER := {"concord": ["gather", "era2", "atk1", "entrench", "arm1", "optics", "era3", "atk2", "servo"],
	"brood": ["gather", "era2", "adrenal", "atk1", "bile", "arm1", "era3", "atk2", "carapace"],
	"choir": ["gather", "era2", "atk1", "stride", "arm1", "lattice", "era3", "atk2", "swiftwarp"]}
var sim: Sim
var p: Sim.Player
var d: Dictionary
var next_wave: float
var wave_size: float
var army_target := Vector2(-1, -1)
var attacking := false
var warned := false
var last_place := -99.0
var squad := {}                     # unit ids in the current attack
var squad_sup := 0.0
var staging := false
var stage := Vector2.ZERO
var stage_t := 0.0
var hq_seen := 0
var expand_after := 0.0             # after losing an expansion, wait before paying for another
var last_threat := -99.0

func _init(s: Sim, pid: int, diff: String) -> void:
	sim = s; p = s.players[pid]; d = Data.DIFFICULTY[diff]; next_wave = d.wave0 * s.rng.randf_range(0.88, 1.18); wave_size = d.size * s.rng.randf_range(0.85, 1.2)

func cmd(name: String, es: Array, pos := Vector2.ZERO, arg: Variant = 0, queued := false) -> void:
	sim.exec(p.id, [name, es.map(func(e: Sim.Ent) -> int: return e.id), pos.x, pos.y, arg, queued])
func bt(role: String) -> Dictionary: return Data.building(p.race, role)
func ut(role: String) -> Dictionary: return Data.get_type(Data.unit_of(p.race, role))

func think() -> void:
	if (sim.n + p.id * 4) % 15 or not p.alive or sim.winner >= 0: return
	var workers: Array = []; var army: Array = []; var b := {}; var building_n := {}
	for r: String in Data.BUILDING_ROLES: b[r] = []; building_n[r] = 0
	for u in sim.units:
		if u.owner == p.id and not u.inside: (workers if u.st.worker else army).append(u)
	var unfinished: Array = []
	for q in sim.buildings:
		if q.owner != p.id: continue
		building_n[q.st.d.role] += 1
		if q.prog >= 1.0: b[q.st.d.role].append(q)
		else: unfinished.append(q)
	if b.hq.is_empty() and unfinished.is_empty(): return
	_workers(workers, b, unfinished)
	_production(b, workers.size())
	_build(workers, b, building_n)
	_study(workers, b)
	_army(army, b)

func _free_worker(ws: Array, at: Vector2) -> Sim.Ent:
	var best: Sim.Ent = null; var bd := 1e9
	for w: Sim.Ent in ws:
		if not w.orders.is_empty() and w.orders[0].k != Sim.O.GATHER: continue
		var s := w.pos.distance_to(at) + (6.0 if w.carry else 0.0)
		if s < bd: bd = s; best = w
	return best

func _workers(ws: Array, b: Dictionary, unfinished: Array) -> void:
	var ex := {}
	for q: Sim.Ent in b.extractor: ex[q.id] = 0
	for w: Sim.Ent in ws:
		if not w.orders.is_empty() and w.orders[0].k == Sim.O.GATHER and ex.has(w.orders[0].t): ex[w.orders[0].t] += 1
	for w: Sim.Ent in ws:
		if w.orders.is_empty():
			var hq := sim.near_hq(w); var nd := sim.near_node(hq.pos if hq else w.pos, 0)
			if nd: cmd("gather", [w], nd.pos, nd.id)
	for q: Sim.Ent in b.extractor:
		if ex[q.id] < 3 and ws.size() > 9:
			var w := _free_worker(ws.filter(func(e: Sim.Ent) -> bool: return e.orders.is_empty() or not ex.has(e.orders[0].t)), q.pos)
			if w: cmd("gather", [w], q.pos, q.id)
	for q: Sim.Ent in unfinished:
		if q.builders == 0 and (not q.started or p.race == "concord"):
			var busy := false
			for w: Sim.Ent in ws: if not w.orders.is_empty() and w.orders[0].t == q.id: busy = true
			if not busy: var w := _free_worker(ws, q.pos); if w: cmd("repair", [w], q.pos, q.id)

func _production(b: Dictionary, nw: int) -> void:
	var want := mini(17 + 13 * (b.hq.size() - 1) + b.extractor.size() * 2, 44)
	for q: Sim.Ent in b.hq:
		if q.queue.is_empty() and nw < want and p.c >= 50: cmd("train", [q], Vector2.ZERO, ut("worker").idx)
	var have := {"basic": 0.0, "ranged": 0.0, "heavy": 0.0, "air": 0.0}
	for u in sim.units: if u.owner == p.id and not u.st.worker: have[u.st.d.role] += u.st.d.sup / ut(u.st.d.role).sup
	if p.race == "brood": have.basic *= 0.5
	var saving: bool = p.mods.era >= 2 and b.foundry.is_empty() and p.c < 330 or (sim.time > 150 and b.academy.is_empty() and p.c < 220)
	if saving: return
	for q: Sim.Ent in b.barracks + b.foundry:
		if q.queue.size() >= (2 if p.c > 500 else 1): continue
		var pick := ""; var low := 1e9
		for id: String in q.st.d.makes:
			var ud := Data.get_type(id)
			if p.c < ud.c or p.e < ud.e or ud.era > p.mods.era: continue
			var r: float = have[ud.role] / MIX[p.race][ud.role]
			if p.e > 250 and ud.e > 0: r *= 0.55                       # spend essence that is piling up
			if r < low: low = r; pick = id
		if pick != "": cmd("train", [q], Vector2.ZERO, Data.get_type(pick).idx)

func _build(ws: Array, b: Dictionary, cnt: Dictionary) -> void:
	if b.hq.is_empty(): 
		if cnt.hq == 0: _place("hq", ws, p.start)
		return
	var base: Vector2 = b.hq[0].pos; var pend: int = cnt.supply - b.supply.size()
	if p.cap < Data.MAX_SUPPLY and p.sup + 4 + cnt.barracks * 2 + cnt.foundry * 3 > p.cap + pend * 10 and pend < 2: if _place("supply", ws, base): return
	var t := sim.time
	if cnt.hq < hq_seen: expand_after = t + 130.0
	hq_seen = cnt.hq
	var plan := [["barracks", 1, 0.0], ["extractor", 1, 50.0], ["academy", 1, 75.0], ["barracks", 2, 150.0], ["foundry", 1, 0.0], ["turret", 1, 200.0], ["extractor", 2, 200.0],
		["hq", 2, 300.0], ["barracks", 3, 330.0], ["turret", 3, 420.0], ["foundry", 2, 480.0], ["extractor", 3, 420.0], ["barracks", 4, 600.0], ["hq", 3, 900.0]]
	if p.c > 450 and t > 200 and cnt.barracks < 6 and cnt.barracks == b.barracks.size(): _place("barracks", ws, base); return
	for s: Array in plan:
		if t < s[2] or cnt[s[0]] >= s[1]: continue
		if s[0] == "foundry" and p.mods.era < 2: continue
		if s[0] == "hq" and (t < expand_after or t - last_threat < 20.0): continue
		if s[0] in ["extractor", "academy"] and b.barracks.is_empty() and cnt.barracks == 0: continue
		if p.c < bt(s[0]).c or p.e < bt(s[0]).e: return
		_place(s[0], ws, base); return

func _place(role: String, ws: Array, base: Vector2) -> bool:
	var bd := bt(role)
	if p.c < bd.c or p.e < bd.e or sim.time - last_place < 1.0: return false
	last_place = sim.time; var spot := Vector2(-1, -1)
	if role == "extractor":
		var best := 1e9
		for v in sim.nodes:
			if v.type != 255 or sim.can_place(p.id, bd, v.pos) != "": continue
			var q := v.pos.distance_to(base)
			if q < best: best = q; spot = v.pos
	elif role == "hq":
		var best := 1e9
		for i in 4:
			for c: Vector2 in [MapData.mirror(MapData.NATURAL, i), MapData.mirror(MapData.MAIN, i)]:
				var s := Sim.snap(c, bd.size); var q := s.distance_to(p.start)
				if q < best and sim.can_place(p.id, bd, s) == "": best = q; spot = s
	else:
		var out := (Vector2(80, 80) - base).normalized()
		var from := base + out * (13.0 if role == "turret" else 9.0)
		for i in 90:
			var c := Sim.snap(from + Vector2.from_angle(i * 2.39996) * sqrt(i) * 1.7, bd.size)
			if (c - base).normalized().dot(-out) > 0.45 and role != "supply": continue           # keep the mineral line clear
			var pad := bd.duplicate(); pad["size"] = bd.size + 2                                  # leave a walkway
			if sim.can_place(p.id, pad, c) == "" and sim.can_place(p.id, bd, c) == "": spot = c; break
	if spot.x < 0: return false
	var w := _free_worker(ws, spot)
	if w == null: return false
	cmd("build", [w], spot, bd.idx); return true

func _study(ws: Array, b: Dictionary) -> void:
	if b.academy.is_empty(): return
	var a: Sim.Ent = b.academy[0]; var going := 0
	for w: Sim.Ent in ws: if not w.orders.is_empty() and w.orders[0].k == Sim.O.STUDY: going += 1
	if a.scholars.size() + going < clampi((ws.size() - 6) / 3, 1, 5): var w := _free_worker(ws, a.pos); if w: cmd("study", [w], a.pos, a.id)
	if not a.queue.is_empty() or a.scholars.is_empty(): return
	for id: String in STUDY_ORDER[p.race]:
		if p.done.has(id): continue
		var s := Sim._study(p.race, id)
		if s.era > p.mods.era: continue
		if p.c >= s.c and p.e >= s.e and p.k >= s.k: cmd("research", [a], Vector2.ZERO, id)
		return

func _army(army: Array, b: Dictionary) -> void:
	if army.is_empty(): return
	var sup := 0.0; var c := Vector2.ZERO
	for u: Sim.Ent in army: sup += u.st.d.sup; c += u.pos
	c /= army.size()
	var base := p.start
	if not b.hq.is_empty(): base = b.hq[-1].pos
	var threat: Sim.Ent = null
	for q in sim.buildings:                                                # defend anything of the team's that was just hit
		if q.team == p.team and sim.time - q.last_hit < 3.0 and (q.owner == p.id or q.pos.distance_to(base) < 75.0):
			for e in sim.units: if e.team != p.team and e.pos.distance_to(q.pos) < 15.0: threat = e; break
			if threat: break
	var idle := army.filter(func(u: Sim.Ent) -> bool: return u.orders.is_empty() and u.tgt == 0)
	var home := army.filter(func(u: Sim.Ent) -> bool: return not squad.has(u.id))
	if threat:
		last_threat = sim.time
		var near := army if not attacking else home
		var go := near.filter(func(u: Sim.Ent) -> bool: return u.tgt == 0 and (u.orders.is_empty() or u.orders[0].p.distance_to(threat.pos) > 10.0))
		if not go.is_empty(): cmd("amove", go, threat.pos)
		if not attacking: return
	if attacking:
		var men := army.filter(func(u: Sim.Ent) -> bool: return squad.has(u.id)); var left := 0.0; var mid := Vector2.ZERO
		for u: Sim.Ent in men: left += u.st.d.sup; mid += u.pos
		if left < squad_sup * 0.3:
			attacking = false; squad.clear(); next_wave = sim.time + d.every * (0.6 if left > 0 else 1.0); wave_size = minf(wave_size + d.grow, 60.0)
			if not men.is_empty(): cmd("move", men, _camp(base))
			return
		mid /= men.size(); var t := _target(mid)
		if t == null: return
		if staging:
			var close := men.filter(func(u: Sim.Ent) -> bool: return u.pos.distance_to(stage) < 11.0).size()
			if army_target != stage: army_target = stage; stage_t = sim.time; cmd("amove", men, stage)
			if close >= men.size() * 0.8 or sim.time - stage_t > 50.0: staging = false
			return
		var free_men := men.filter(func(u: Sim.Ent) -> bool: return u.orders.is_empty() and u.tgt == 0)
		if army_target.distance_to(t.pos) > 1.0: army_target = t.pos; cmd("amove", men, t.pos)
		elif not free_men.is_empty(): cmd("amove", free_men, t.pos)
	else:
		if sim.time > next_wave - 12.0 and sup >= wave_size and not warned: warned = true; sim.events.append([Sim.Ev.WAVE, p.team])
		if (sim.time > next_wave and sup >= wave_size) or p.sup > 88:
			attacking = true; warned = false; staging = true; squad.clear(); squad_sup = sup; army_target = Vector2(-1, -1)
			for u: Sim.Ent in army: squad[u.id] = true
			var t := _target(c)
			if t: stage = sim.near_free(t.pos + (Vector2(80, 80) - t.pos).normalized() * 38.0)
			return
	idle = idle.filter(func(u: Sim.Ent) -> bool: return not squad.has(u.id))
	var camp := _camp(base)
	var far := idle.filter(func(u: Sim.Ent) -> bool: return u.pos.distance_to(camp) > 9.0)
	if not far.is_empty(): cmd("amove", far, camp)

func _camp(base: Vector2) -> Vector2: return sim.near_free(base + (Vector2(80, 80) - base).normalized() * 15.0)
func _target(from: Vector2) -> Sim.Ent:
	var best: Sim.Ent = null; var bs := 1e9
	for q in sim.buildings:
		if q.team == p.team: continue
		var s := q.pos.distance_to(from) * (0.7 if q.st.d.role == "hq" else 1.0)
		if s < bs: bs = s; best = q
	return best
