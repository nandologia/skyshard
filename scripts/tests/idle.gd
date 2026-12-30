extends SceneTree
## What are the computer player's workers doing? args: race
func _init() -> void:
	var s := Sim.new(); s.setup([{"race": OS.get_cmdline_user_args()[0], "team": 0, "ai": "normal"}, null, {"race": "brood", "team": 1, "ai": "normal"}, null], 1); var c := {}; var inc := 0.0
	while s.time < 200:
		s.tick(); s.events.clear()
		if s.n % 15 == 0 and s.time > 60:
			for u in s.units: if u.owner == 0 and u.st.worker and not u.inside: var k := "none" if u.orders.is_empty() else "%s/state%d%s" % [Sim.O.keys()[u.orders[0].k], u.state, "/carry" if u.carry else ""]; c[k] = c.get(k, 0) + 1
	print("%s mined=%d workers doing: %s" % [s.players[0].race, s.players[0].mined, c]); quit()
