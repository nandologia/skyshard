extends SceneTree
## Where does sim time go? Runs one match and times each stage of the tick over the last 2 minutes.
func _init() -> void:
	var s := Sim.new(); s.setup([{"race": "brood", "team": 0, "ai": "normal"}, null, {"race": "choir", "team": 1, "ai": "normal"}, null], 1); var T := {}; var N := 0
	while s.time < 420:
		if s.time < 300: s.tick(); s.events.clear(); continue
		N += 1; var c := Time.get_ticks_usec(); var lap := func(k: String) -> void: var x := Time.get_ticks_usec(); T[k] = T.get(k, 0) + x - c
		s.time += Sim.DT; s.n += 1; s.path_budget = 14; s.cells.clear()
		for e in s.units: if not e.inside: s.cells.get_or_add((int(e.pos.y) >> 2) * 64 + (int(e.pos.x) >> 2), []).append(e)
		if s.n % 15 == 0: s._recount()
		T["hash"] = T.get("hash", 0) + Time.get_ticks_usec() - c; c = Time.get_ticks_usec()
		for b in s.buildings.duplicate(): if b.hp > 0: s._building(b)
		T["buildings"] = T.get("buildings", 0) + Time.get_ticks_usec() - c
		for e in s.units.duplicate():
			if e.hp <= 0 or e.inside: continue
			var k: String = "unit " + ("idle" if e.orders.is_empty() else Sim.O.keys()[e.orders[0].k]); c = Time.get_ticks_usec(); s._unit(e); T[k] = T.get(k, 0) + Time.get_ticks_usec() - c
		c = Time.get_ticks_usec(); s._separate(); T["separate"] = T.get("separate", 0) + Time.get_ticks_usec() - c; c = Time.get_ticks_usec(); s._projectiles(); if s.n % 8 == 0: s._auras()
		T["misc"] = T.get("misc", 0) + Time.get_ticks_usec() - c; c = Time.get_ticks_usec(); for a: SimAI in s.ais: a.think()
		T["ai"] = T.get("ai", 0) + Time.get_ticks_usec() - c; s.events.clear()
	for k in T.keys(): T[k] = snappedf(T[k] / 1000.0 / N, 0.01)
	print("units=%d ms per tick: %s" % [s.units.size(), T]); quit()
