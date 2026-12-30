extends Node
## Lobby, connection and message passing. The host runs the simulation; the partner sends commands and gets snapshots.
## Works the same on Windows and Linux: nothing here depends on both machines computing identical results.
signal lobby_changed
signal match_started
signal snapshot(d: Dictionary)
signal sim_events(e: Array)
signal chat(from: String, text: String)
signal pinged(pid: int, pos: Vector2)
signal closed(why: String)
signal hosts_changed
signal paused_changed(on: bool, who: String)

const PORT := 24555
const BEACON := 24556
const VERSION := 1
var slots: Array = []             # 4 entries: null or {race, team, kind(human/ai), name, peer}
var difficulty := "normal"
var my_id := 0
var my_name := "Commander"
var online := false
var in_match := false
var sim: Sim
var acc := 0.0
var speed := 1.0
var paused := false
var waiting := false
var found := {}                   # LAN hosts: ip -> [name, last seen]
var _out: PacketPeerUDP
var _in: PacketPeerUDP
var _t := 0.0
var sent_bytes := 0
var tick_ms := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(func(_id: int) -> void: if not multiplayer.is_server(): hello.rpc_id(1, VERSION, my_name))
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connection_failed.connect(func() -> void: leave("Couldn't reach that host. Check the address, and that the host's firewall allows UDP port %d." % PORT))
	multiplayer.server_disconnected.connect(func() -> void: leave("The host closed the game."))

func is_host() -> bool: return not online or multiplayer.is_server()

# ---------------------------------------------------------------- lobby
func open_lobby(coop: bool) -> String:
	leave("")
	if coop:
		var p := ENetMultiplayerPeer.new(); var err := p.create_server(PORT, 1)
		if err != OK: return "Couldn't open UDP port %d. Is another copy already hosting?" % PORT
		multiplayer.multiplayer_peer = p; online = true
		_out = PacketPeerUDP.new(); _out.set_broadcast_enabled(true); _out.set_dest_address("255.255.255.255", BEACON)
	my_id = 0
	slots = [{"race": "concord", "team": 0, "kind": "human", "name": my_name, "peer": 1}, null, {"race": "brood", "team": 1, "kind": "ai", "name": "Enemy"}, null]
	if coop: slots[3] = {"race": "choir", "team": 1, "kind": "ai", "name": "Enemy 2"}
	lobby_changed.emit(); return ""

func join(ip: String) -> String:
	leave("")
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip.strip_edges(), PORT) != OK: return "That address doesn't look right."
	multiplayer.multiplayer_peer = p; online = true; slots = []; return ""

func leave(why: String) -> void:
	var was := online or in_match
	if online and multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false; in_match = false; sim = null; paused = false; waiting = false; slots = []; speed = 1.0
	if _out: _out.close(); _out = null
	if was and why != "": closed.emit(why)

@rpc("any_peer", "reliable") func hello(ver: int, who: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if ver != VERSION: refuse.rpc_id(id, "The two copies of Skyshard are different versions."); return
	if in_match: refuse.rpc_id(id, "That match has already started."); return
	if slots[1] != null and slots[1].kind == "human" and slots[1].get("peer", 0) != id: refuse.rpc_id(id, "That game already has two players."); return
	slots[1] = {"race": "brood", "team": 0, "kind": "human", "name": who.left(18), "peer": id}
	push_lobby()
@rpc("authority", "reliable") func refuse(why: String) -> void: leave(why)
@rpc("authority", "reliable") func lobby(s: Array, diff: String, me: int) -> void: slots = s; difficulty = diff; my_id = me; lobby_changed.emit()
func push_lobby() -> void:
	if online and multiplayer.is_server():
		for i in slots.size(): if slots[i] and slots[i].kind == "human" and slots[i].peer != 1: lobby.rpc_id(slots[i].peer, slots, difficulty, i)
	lobby_changed.emit()
@rpc("any_peer", "reliable") func want_race(race: String) -> void:
	if multiplayer.is_server() and Data.RACES.has(race) and not in_match: slots[_pid(multiplayer.get_remote_sender_id())].race = race; push_lobby()
func set_race(i: int, race: String) -> void:
	if is_host(): slots[i].race = race; push_lobby()
	elif i == my_id: want_race.rpc_id(1, race)
func _pid(peer: int) -> int:
	for i in slots.size(): if slots[i] and slots[i].kind == "human" and slots[i].get("peer", 0) == peer: return i
	return 0
func _left(id: int) -> void:
	if not multiplayer.is_server(): return
	var i := _pid(id)
	if i == 0: return
	var who: String = slots[i].name
	if in_match and sim: slots[i].kind = "ai"; sim.players[i].human = false; sim.set_ai(i, difficulty); sim.players[i].income = 1.0; waiting = false; chat.emit("", who + " left. The computer has taken over their base.")
	else: slots[i] = null; push_lobby()

# ---------------------------------------------------------------- match
func start() -> void:
	if online: go.rpc()
	go()
@rpc("authority", "reliable") func go() -> void:
	in_match = true; paused = false; acc = 0.0; waiting = false
	if is_host():
		sim = Sim.new(); var s := []
		for x: Variant in slots:
			if x == null: s.append(null); continue
			var d := {"race": x.race, "team": x.team, "human": x.kind == "human", "name": x.name}
			if x.kind == "ai": d["ai"] = difficulty if x.team == 1 else "normal"; 
			s.append(d)
		sim.setup(s, randi()); waiting = online and slots[1] != null and slots[1].kind == "human"
	match_started.emit()
func loaded() -> void: if not is_host(): im_ready.rpc_id(1)
@rpc("any_peer", "reliable") func im_ready() -> void: waiting = false

func _process(dt: float) -> void:
	_beacon(dt)
	if sim == null or paused or waiting or not in_match: return
	acc += minf(dt, 0.25) * speed
	var k := 0
	while acc >= Sim.DT and k < 5:
		acc -= Sim.DT; k += 1; var t := Time.get_ticks_usec()
		sim.tick(); var raw := Snap.encode(sim); tick_ms = lerpf(tick_ms, (Time.get_ticks_usec() - t) / 1000.0, 0.05)
		if online and multiplayer.get_peers().size() > 0:
			var z := Snap.pack(raw); snap.rpc(z); sent_bytes += z.size()
			if not sim.events.is_empty(): evs.rpc(sim.events)
		snapshot.emit(Snap.decode(raw))
		if not sim.events.is_empty(): sim_events.emit(sim.events); sim.events = []
@rpc("authority", "unreliable_ordered", "call_remote", 1) func snap(raw: PackedByteArray) -> void:
	var d := Snap.decode(Snap.unpack(raw))
	if not d.is_empty(): snapshot.emit(d)
@rpc("authority", "reliable", "call_remote", 2) func evs(e: Array) -> void: sim_events.emit(e)

func command(m: Array) -> void:
	if sim: sim.cmds.append([my_id, m])
	elif online: cmd.rpc_id(1, m)
@rpc("any_peer", "reliable", "call_remote", 3) func cmd(m: Array) -> void:
	if not multiplayer.is_server() or sim == null or m.size() != 6 or not (m[0] is String) or not (m[1] is Array) or m[1].size() > 300 or not (m[2] is float or m[2] is int) or not (m[3] is float or m[3] is int) or not (m[5] is bool): return
	sim.cmds.append([_pid(multiplayer.get_remote_sender_id()), m])
func say(text: String) -> void: _chat(my_name, text); if online: _chat.rpc(my_name, text)
@rpc("any_peer", "reliable") func _chat(who: String, text: String) -> void: chat.emit(who.left(18), text.left(200))
func ping(p: Vector2) -> void: _ping(my_id, p); if online: _ping.rpc(my_id, p)
@rpc("any_peer", "reliable") func _ping(pid: int, p: Vector2) -> void: pinged.emit(pid, p)
func toggle_pause() -> void: _pause(not paused, my_name); if online: _pause.rpc(paused, my_name)
@rpc("any_peer", "reliable") func _pause(on: bool, who: String) -> void: paused = on; paused_changed.emit(on, who)

# ---------------------------------------------------------------- finding games on the local network
func _beacon(dt: float) -> void:
	_t += dt
	if _out and _t > 1.0 and not in_match: _out.put_packet(("SKYSHARD|%d|%s" % [VERSION, my_name]).to_utf8_buffer())
	if _in:
		while _in.get_available_packet_count() > 0:
			var s := _in.get_packet().get_string_from_utf8().split("|"); var ip := _in.get_packet_ip()
			if s.size() == 3 and s[0] == "SKYSHARD": var fresh := not found.has(ip); found[ip] = [s[2].left(18), Time.get_ticks_msec()]; if fresh: hosts_changed.emit()
		for ip: String in found.keys(): if Time.get_ticks_msec() - found[ip][1] > 4000: found.erase(ip); hosts_changed.emit()
	if _t > 1.0: _t = 0.0
func listen(on: bool) -> void:
	if _in: _in.close(); _in = null
	found.clear()
	if on: _in = PacketPeerUDP.new(); if _in.bind(BEACON) != OK: _in = null
func local_ips() -> Array:
	return Array(IP.get_local_addresses()).filter(func(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and not a.begins_with("172.17.")))
