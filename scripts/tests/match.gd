extends SceneTree
## AI vs AI full match. args: raceA raceB seed [minutes] [difficulty]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var s := Sim.new(); var diff: String = a[4] if a.size() > 4 else "normal"
	for q in OS.get_environment("TUNE").split(",", false):
		var kv := q.split("="); var f := kv[0].split("."); var dd: Dictionary = Data.get_type(f[0])
		if f.size() > 2: dd.get_or_add(f[1], {})[f[2]] = float(kv[1])
		else: dd[f[1]] = float(kv[1])
	s.setup([{"race": a[0], "team": 0, "ai": diff}, null, {"race": a[1], "team": 1, "ai": diff}, null], int(a[2]))
	var lim := float(a[3]) * 60.0 if a.size() > 3 else 1500.0; var t0 := Time.get_ticks_usec(); var worst := 0; var verbose := OS.has_environment("V")
	var out := {}
	while s.winner < 0 and s.time < lim:
		var t := Time.get_ticks_usec(); s.tick(); worst = maxi(worst, Time.get_ticks_usec() - t)
		for e: Array in s.events:
			if verbose and e[0] == Sim.Ev.MSG: out[e[2]] = out.get(e[2], 0) + 1
		s.events.clear()
		if verbose and s.n % 900 == 0:
			var l := "t=%3d" % s.time
			for p in [s.players[0], s.players[2]]:
				var w := 0; var bl := {}
				for u in s.units: if u.owner == p.id and u.st.worker: w += 1
				for b in s.buildings: if b.owner == p.id: bl[b.st.d.role] = bl.get(b.st.d.role, 0) + 1
				l += " | %s c%d e%d k%d sup %d/%d w%d lost%d done%s %s" % [p.race, p.c, p.e, p.k, p.sup, p.cap, w, p.lost, p.done.keys(), bl]
			print(l)
	if verbose: print(out)
	print("RESULT %s %s seed=%s winner=%s time=%d lead=%.2f kills=%d/%d avg_ms=%.2f worst_ms=%.1f" % [a[0], a[1], a[2], {0: a[0], 1: a[1]}.get(s.winner, "none"), s.time, log(maxf(1, s.players[2].lost_v) / maxf(1, s.players[0].lost_v)) / log(2), s.players[0].kills, s.players[2].kills, (Time.get_ticks_usec() - t0) / 1000.0 / s.n, worst / 1000.0])
	quit()
