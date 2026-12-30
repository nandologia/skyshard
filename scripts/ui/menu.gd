class_name Menu
## Title screen, lobby and settings, over a live view of the battlefield.
extends Node3D
var notice := ""
var root: Control
var page: Control
var cam: Camera3D
var t := 0.0
var joining := false
var err: Label

func _ready() -> void:
	var we := WorldEnvironment.new(); we.environment = Art.environment(mini(Cfg.quality, 2)); add_child(we); add_child(Art.sun()); add_child(Art.fill()); cam = Camera3D.new(); cam.fov = 38; add_child(cam)
	var tr := Terrain.new(); add_child(tr); tr.build(Cfg.quality)
	for x: Array in [["bulwark", 84.6, 90.5, 0], ["vanguard", 86.8, 91.4, 0], ["vanguard", 82.8, 92.2, 0], ["behemoth", 89.0, 85.4, 2], ["ripper", 87.6, 87.6, 2], ["ripper", 90.6, 88.4, 2], ["monolith", 80.4, 90.6, 1], ["sentinel", 78.2, 92.4, 1], ["prism", 80.6, 93.6, 1]]:
		var u := Art.instance(x[0], Data.get_type(x[0]).race, Data.TEAM_COLORS[x[3]]); u.position = Vector3(x[1], Terrain.h(x[1], x[2]), x[2]); u.rotation.y = PI + 0.5; u.scale = Vector3.ONE * 1.15; add_child(u)
	var cl := CanvasLayer.new(); add_child(cl); root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = UISkin.theme(Color(0.45, 0.8, 1.0)); cl.add_child(root)
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.01, 0.02, 0.04, 0.93)); gr.set_color(1, Color(0.01, 0.02, 0.04, 0.0)); gt.gradient = gr; g.texture = gt; g.set_anchors_preset(Control.PRESET_FULL_RECT); g.anchor_right = 0.7; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(g)
	Net.lobby_changed.connect(_on_lobby); Net.hosts_changed.connect(func() -> void: if joining: _join())
	_home()
func _process(dt: float) -> void:
	t += dt; var a := sin(t * 0.07) * 0.22 + 0.42; cam.position = Vector3(83.5, 0, 89) + Vector3(sin(a) * 15.5, 6.4, cos(a) * 15.5); cam.look_at(Vector3(80.5, 3.0, 87.5) - cam.basis.x * 3.2)

func _new(w := 620.0) -> VBoxContainer:
	if page: page.queue_free()
	var v := VBoxContainer.new(); v.position = Vector2(90, 80); v.custom_minimum_size.x = w; v.add_theme_constant_override("separation", 12); page = v; root.add_child(v); return v
func _head(v: Control, s: String) -> void: v.add_child(UISkin.label(s, 40))

func _home() -> void:
	joining = false; Net.listen(false); var v := _new()
	var l := TextureRect.new(); var at := AtlasTexture.new(); at.atlas = load("res://assets/ui/logo.png"); at.region = Rect2(86, 11, 1425, 479); l.texture = at; l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; l.custom_minimum_size = Vector2(640, 215); l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(l)
	v.add_child(UISkin.label("Three races. One shard. No turns.", 22, UISkin.DIM)); var s := Control.new(); s.custom_minimum_size.y = 24; v.add_child(s)
	if notice != "": v.add_child(UISkin.wrap(notice, 560, 18, UISkin.BAD))
	for x: Array in [["Play solo", func() -> void: Net.open_lobby(false)], ["Host co-op game", _host], ["Join co-op game", _join], ["Settings", _settings], ["Quit", func() -> void: get_tree().quit()]]: var b := UISkin.button(x[0], x[1], 360, 22); b.custom_minimum_size.y = 56; b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(b)
func _host() -> void: var e := Net.open_lobby(true); if e != "": notice = e; _home()

func _join() -> void:
	notice = ""; if not joining: joining = true; Net.listen(true)
	var keep := Cfg.last_ip; if page and page.has_meta("ip"): keep = (page.get_meta("ip") as LineEdit).text
	var v := _new(); _head(v, "Join co-op game"); v.add_child(UISkin.label("Games on your network", 18, UISkin.DIM))
	if Net.found.is_empty(): v.add_child(UISkin.label("Looking...", 18))
	for ip: String in Net.found: v.add_child(UISkin.button("%s   (%s)" % [Net.found[ip][0], ip], _connect_to.bind(ip), 460))
	v.add_child(UISkin.label("Or type the host's address", 18, UISkin.DIM)); var h := HBoxContainer.new(); var e := LineEdit.new(); e.text = keep; e.placeholder_text = "192.168.0.20"; e.custom_minimum_size = Vector2(300, 44); h.add_child(e); h.add_child(UISkin.button("Connect", func() -> void: _connect_to(e.text), 150)); v.add_child(h); v.set_meta("ip", e); e.text_submitted.connect(_connect_to)
	err = UISkin.label("", 18, UISkin.GOLD); v.add_child(err); v.add_child(UISkin.button("Back", func() -> void: Net.leave(""); _home(), 160))
func _connect_to(ip: String) -> void: Cfg.last_ip = ip; Cfg.save(); joining = false; Net.listen(false); var e := Net.join(ip); err.text = e if e != "" else "Connecting to %s..." % ip

func _on_lobby() -> void:
	if Net.slots.is_empty() or Net.in_match: return
	joining = false; Net.listen(false); var host := Net.is_host(); var v := _new(1240); _head(v, "Co-op lobby" if Net.online else "Solo game")
	if Net.online: v.add_child(UISkin.label(("Your partner joins from the menu, or by typing: " + ", ".join(Net.local_ips())) if host and Net.slots[1] == null else "Both players are here.", 18, UISkin.GOLD if Net.slots[1] == null else Color(0.5, 1, 0.6)))
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 16); v.add_child(row)
	var mine: String = Net.slots[Net.my_id].race
	for r: String in Data.RACES:
		var i: Dictionary = Data.RACE_INFO[r]; var p := PanelContainer.new(); var on := r == mine; p.add_theme_stylebox_override("panel", UISkin.box(Color(0.05, 0.08, 0.12, 0.95) if on else Color(0.03, 0.045, 0.07, 0.85), Color(i.color, 1.0 if on else 0.25), 3 if on else 1, 8, 16)); p.custom_minimum_size = Vector2(395, 0); var c := VBoxContainer.new(); p.add_child(c)
		var pics := HBoxContainer.new(); pics.add_theme_constant_override("separation", 0); c.add_child(pics)
		for ro: String in ["heavy", "basic", "ranged", "air"]: var tx := TextureRect.new(); tx.texture = UISkin.icon(Data.unit_of(r, ro)); tx.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tx.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tx.custom_minimum_size = Vector2(90, 90); pics.add_child(tx)
		c.add_child(UISkin.label(i.name, 25, i.color)); c.add_child(UISkin.label(i.tag, 15, UISkin.DIM)); c.add_child(UISkin.wrap("Strong: " + i.strong, 355, 15, Color(0.62, 0.95, 0.68))); c.add_child(UISkin.wrap("Weak: " + i.weak, 355, 15, Color(1.0, 0.66, 0.58)))
		var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(sp); c.add_child(UISkin.button("Selected" if on else "Choose", Net.set_race.bind(Net.my_id, r), 355)); row.add_child(p)
	var sl := HBoxContainer.new(); sl.add_theme_constant_override("separation", 12); v.add_child(sl)
	for i in 4:
		var s: Variant = Net.slots[i]; var col := VBoxContainer.new(); col.custom_minimum_size.x = 295; sl.add_child(col); col.add_child(UISkin.label("Ally" if i == 1 and Net.my_id == 0 else ("You" if i == Net.my_id else ("Host" if i == 0 else "Enemy %d" % (i - 1))), 14, Data.TEAM_COLORS[i].lightened(0.35)))
		if s == null:
			if i == 1 and host: col.add_child(UISkin.button("Add computer ally", _fill.bind(1, 0), 285, 16))
			elif host: col.add_child(UISkin.button("Add enemy", _fill.bind(i, 1), 285, 16))
			else: col.add_child(UISkin.label("Empty", 18, UISkin.DIM))
			continue
		var h := HBoxContainer.new(); col.add_child(h); var b := UISkin.button("%s: %s" % [s.name, Data.RACE_INFO[s.race].name.split(" ")[1]], _cycle.bind(i), 235, 16); b.disabled = not (host and s.kind == "ai"); b.tooltip_text = "Click to change race"; h.add_child(b)
		if host and s.kind == "ai" and (i == 1 or (Net.slots[2] and Net.slots[3])): h.add_child(UISkin.button("X", _drop.bind(i), 44, 16))
	var f := HBoxContainer.new(); f.add_theme_constant_override("separation", 12); v.add_child(f)
	if host:
		for d: String in Data.DIFFICULTY:
			var b := UISkin.button(Data.DIFFICULTY[d].name, func() -> void: Net.difficulty = d; Net.push_lobby(), 120, 17)
			if d == Net.difficulty: b.add_theme_stylebox_override("normal", UISkin.box(Color(0.12, 0.26, 0.36), Color(0.5, 0.85, 1), 2, 5, 9))
			f.add_child(b)
		var sp := Control.new(); sp.custom_minimum_size.x = 60; f.add_child(sp); var go := UISkin.button("Start match", Net.start, 260, 24); go.disabled = Net.online and Net.slots[1] == null; go.tooltip_text = "Waiting for a partner, or add a computer ally" if go.disabled else ""; f.add_child(go)
	else: f.add_child(UISkin.label("Difficulty: %s. Waiting for the host to start." % Data.DIFFICULTY[Net.difficulty].name, 18, UISkin.GOLD))
	f.add_child(UISkin.button("Leave", func() -> void: Net.leave(""); notice = ""; _home(), 120))
func _fill(i: int, team: int) -> void: Net.slots[i] = {"race": ["choir", "brood", "concord"][i % 3], "team": team, "kind": "ai", "name": "Ally" if team == 0 else ("Enemy" if i == 2 else "Enemy 2")}; Net.push_lobby()
func _drop(i: int) -> void: Net.slots[i] = null; Net.push_lobby()
func _cycle(i: int) -> void: Net.slots[i].race = Data.RACES[(Data.RACES.find(Net.slots[i].race) + 1) % 3]; Net.push_lobby()

func _settings() -> void:
	var v := _new(); _head(v, "Settings"); v.add_child(UISkin.label("Your name", 16, UISkin.DIM)); var e := LineEdit.new(); e.text = Cfg.player_name; e.max_length = 18; e.custom_minimum_size = Vector2(360, 44); e.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; e.text_changed.connect(func(s: String) -> void: Cfg.player_name = s if s.strip_edges() != "" else "Commander"; Cfg.save()); v.add_child(e)
	v.add_child(UISkin.label("Graphics", 16, UISkin.DIM)); var h := HBoxContainer.new(); v.add_child(h)
	for i in 4:
		var b := UISkin.button(Cfg.QUALITY[i], func() -> void: Cfg.quality = i; Cfg.apply(); Cfg.save(); _settings(), 120, 17)
		if i == Cfg.quality: b.add_theme_stylebox_override("normal", UISkin.box(Color(0.12, 0.26, 0.36), Color(0.5, 0.85, 1), 2, 5, 9))
		h.add_child(b)
	for x: Array in [["Sound", "sound"], ["Music", "music"]]: v.add_child(UISkin.label(x[0], 16, UISkin.DIM)); var s := HSlider.new(); s.max_value = 1; s.step = 0.05; s.value = Cfg.get(x[1]); s.custom_minimum_size = Vector2(360, 26); s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; s.value_changed.connect(func(n: float) -> void: Cfg.set(x[1], n); Sfx.apply(); Cfg.save()); v.add_child(s)
	v.add_child(UISkin.button("Full screen: " + ("on" if Cfg.fullscreen else "off"), func() -> void: Cfg.fullscreen = not Cfg.fullscreen; Cfg.save(); DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Cfg.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED); _settings(), 360)); v.add_child(UISkin.button("Back", _home, 160))
