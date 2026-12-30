extends SceneTree
## Equal-cost army fights between two races. args: raceA raceB [reps]
## Score = (value left for A - value left for B) / starting value, so 0 is dead even.
const COMPS := {
	"era1 small": [900.0, 1, {"basic": .6, "ranged": .4}, []], "era1 large": [2600.0, 1, {"basic": .55, "ranged": .45}, ["atk1"]],
	"era2 mixed": [3000.0, 2, {"basic": .3, "ranged": .3, "heavy": .25, "air": .15}, ["atk1", "arm1", 0]],
	"era3 full": [5200.0, 3, {"basic": .25, "ranged": .25, "heavy": .3, "air": .2}, ["atk1", "arm1", "atk2", "era3", 0, 1, 2]]}
static func value(d: Dictionary) -> float: return (d.c + 1.25 * d.e) / d.get("count", 1)
func army(s: Sim, pid: int, comp: Array, at: Vector2, dir: float) -> float:
	var p := s.players[pid]; var ids := []; var total := 0.0
	for st: Variant in comp[3]: s.learn(p, Sim._study(p.race, st if st is String else Data.RACE_STUDIES[p.race][st].id))
	for role: String in comp[2]:
		var d := Data.get_type(Data.unit_of(p.race, role)); var k := roundi(comp[0] * comp[2][role] / value(d))
		for i in k: ids.append(d)
		total += k * value(d)
	ids.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.range < b.range)
	for i in ids.size(): s.spawn(ids[i].idx, pid, at + Vector2(-dir * (i / 9) * 1.5, (i % 9 - 4) * 1.6) + Vector2(s.rng.randf(), s.rng.randf()) * .4)
	return total
func fight(ra: String, rb: String, comp: Array, mode: int, sd: int) -> float:
	var s := Sim.new(); s.arena = true
	s.setup([{"race": ra, "team": 0}, {"race": rb, "team": 1}], sd)
	var pa := Vector2(66, 80); var pb := Vector2(94, 80)
	var va := army(s, 0, comp, pa, 1.0); var vb := army(s, 1, comp, pb, -1.0)
	for u in s.units: u.still = 5.0
	for u in s.units.duplicate():
		if mode == 2 or u.owner == mode: s.exec(u.owner, ["amove", [u.id], (pb if u.owner == 0 else pa).x, u.pos.y, 0, false])
	while s.time < 90.0:
		s.tick(); s.events.clear()
		if s.n % 15 == 0:
			var l := [0, 0]
			for u in s.units: l[u.owner] += 1
			if l[0] == 0 or l[1] == 0: break
	var left := [0.0, 0.0]
	for u in s.units: left[u.owner] += value(u.st.d) * (0.5 + 0.5 * u.hp / u.st.hp)
	return left[0] / va - left[1] / vb
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var reps := int(a[2]) if a.size() > 2 else 2; var all := 0.0; var k := 0
	for t in OS.get_environment("TUNE").split(",", false):           # e.g. TUNE=vanguard.dmg=6,ripper.hp=50
		var kv := t.split("="); var f := kv[0].split("."); Data.get_type(f[0])[f[1]] = float(kv[1])
	var row := "%-8s v %-8s" % [a[0], a[1]]
	for name: String in COMPS:
		var by := []
		for mode in 3:
			var sum := 0.0
			for r in reps: sum += fight(a[0], a[1], COMPS[name], mode, r + 1)
			by.append(sum / reps); all += sum; k += reps
		row += " | %s A-att %+.2f B-att %+.2f meet %+.2f" % [name, by[0], by[1], by[2]]
	print(row, " || MEAN %+.2f" % (all / k)); quit()
