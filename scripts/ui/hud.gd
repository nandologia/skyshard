class_name HUD
## Everything drawn over the battlefield.
extends CanvasLayer
var m: Match
var root: Control
var top := {}
var info: VBoxContainer
var card: GridContainer
var minimap: Control
var overlay: Control
var msgs: RichTextLabel
var warn_l: Label
var warn_t := 0.0
var ban: VBoxContainer
var ban_t := 0.0
var goals: VBoxContainer
var chat_box: LineEdit
var menu: PanelContainer
var over_p: PanelContainer
var idle_b: Button
var tip: PanelContainer
var tip_l: RichTextLabel
var acts: Array = []
var pings: Array = []
var last_sig := ""
var t := 0.0
var last_warn := -99.0
var map_tex: ImageTexture
var watching := false
var lines: Array = []
const KEYS := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B]
const KN := "QWERTASDFGZXCVB"

func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = UISkin.theme(Data.RACE_INFO[m.race()].color); add_child(root)
	overlay = Control.new(); overlay.set_anchors_preset(Control.PRESET_FULL_RECT); overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE; overlay.draw.connect(_draw_overlay); root.add_child(overlay)
	_topbar(); _bottom()
	var gp := PanelContainer.new(); gp.position = Vector2(16, 66); gp.mouse_filter = Control.MOUSE_FILTER_IGNORE; gp.add_theme_stylebox_override("panel", UISkin.box(Color(0.03, 0.045, 0.07, 0.72), Color(1, 1, 1, 0.10), 1, 5, 12)); goals = VBoxContainer.new(); goals.add_theme_constant_override("separation", 3); gp.add_child(goals); root.add_child(gp)
	msgs = RichTextLabel.new(); msgs.bbcode_enabled = true; msgs.scroll_active = false; msgs.fit_content = true; msgs.mouse_filter = Control.MOUSE_FILTER_IGNORE; _anchor(msgs, 0, 1, Vector2(16, -500), Vector2(520, 170)); root.add_child(msgs)
	warn_l = UISkin.label("", 24, UISkin.GOLD); warn_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; warn_l.add_theme_constant_override("outline_size", 8); warn_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); _anchor(warn_l, 0.5, 1, Vector2(-450, -330), Vector2(900, 40)); root.add_child(warn_l)
	ban = VBoxContainer.new(); ban.mouse_filter = Control.MOUSE_FILTER_IGNORE; _anchor(ban, 0.5, 0, Vector2(-450, 110), Vector2(900, 90)); root.add_child(ban)
	for s: int in [38, 18]: var l := UISkin.label("", s, Color.WHITE if s == 38 else UISkin.INK); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("outline_size", 10); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75)); ban.add_child(l)
	ban.modulate.a = 0
	chat_box = LineEdit.new(); chat_box.placeholder_text = "Message to your team. Enter sends, Esc closes."; chat_box.max_length = 180; _anchor(chat_box, 0, 1, Vector2(16, -322), Vector2(460, 38)); chat_box.visible = false; root.add_child(chat_box)
	chat_box.text_submitted.connect(func(s: String) -> void: if s.strip_edges() != "": Net.say(s); _close_chat())
	chat_box.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: _close_chat())
	tip = PanelContainer.new(); tip.visible = false; tip.mouse_filter = Control.MOUSE_FILTER_IGNORE; tip_l = RichTextLabel.new(); tip_l.bbcode_enabled = true; tip_l.fit_content = true; tip_l.custom_minimum_size.x = 330; tip_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; tip.add_child(tip_l); root.add_child(tip)
	if m.race() != "": banner(Data.RACE_INFO[m.race()].name, "Gather crystal, raise an army, and destroy every enemy headquarters.")

func _anchor(c: Control, ax: float, ay: float, pos: Vector2, size: Vector2) -> void:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = pos.x; c.offset_top = pos.y; c.offset_right = pos.x + size.x; c.offset_bottom = pos.y + size.y
func over_ui() -> bool: var h := get_viewport().gui_get_hovered_control(); return h != null and h != root and h != overlay
func typing() -> bool: return chat_box.visible

func _topbar() -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UISkin.box(Color(0.03, 0.045, 0.07, 0.90), Color(1, 1, 1, 0.10), 1, 0, 8)); p.anchor_right = 1; p.offset_bottom = 48; root.add_child(p)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 30); p.add_child(h)
	for k: Array in [["c", "Crystal", Color(0.35, 0.65, 1.0), "Mined by workers. Pays for almost everything."], ["e", "Essence", Color(0.2, 1.0, 0.75), "Build an extractor on a glowing vent and send 3 workers."], ["k", "Knowledge", Color(0.85, 0.65, 1.0), "Made by scholars: right-click your academy with workers selected."], ["s", "Supply", Color(1.0, 0.85, 0.5), "Army and workers / limit. Raise the limit with supply buildings."]]:
		var b := HBoxContainer.new(); b.tooltip_text = k[3]; b.mouse_filter = Control.MOUSE_FILTER_STOP; b.add_theme_constant_override("separation", 8); var g := ColorRect.new(); g.color = k[2]; g.custom_minimum_size = Vector2(13, 13); g.rotation = PI / 4; g.pivot_offset = Vector2(6.5, 6.5); g.size_flags_vertical = Control.SIZE_SHRINK_CENTER; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(g)
		b.add_child(UISkin.label(k[1], 14, UISkin.DIM)); var v := UISkin.label("0", 21); v.custom_minimum_size.x = 62; b.add_child(v); top[k[0]] = v; h.add_child(b)
	top["era"] = UISkin.label("Era I", 20, UISkin.GOLD); h.add_child(top.era)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(sp)
	top["ally"] = UISkin.label("", 16, UISkin.DIM); h.add_child(top.ally)
	if Net.slots.size() > 1 and Net.slots[1] and Net.slots[0]: var g := UISkin.button("Send ally 100 crystal", func() -> void: Net.command(["gift", [], 80.0, 80.0, 1 - Net.my_id, false]), 0, 14); g.custom_minimum_size.y = 30; h.add_child(g)
	top["time"] = UISkin.label("0:00", 20); h.add_child(top.time)
	for x: Array in [["Board view (Tab)", m.toggle_board], ["Menu", toggle_menu]]: var b := UISkin.button(x[0], x[1], 0, 14); b.custom_minimum_size.y = 30; h.add_child(b)

func _bottom() -> void:
	var mp := PanelContainer.new(); mp.add_theme_stylebox_override("panel", UISkin.box(Color(0.02, 0.03, 0.05, 0.95), Color(Data.RACE_INFO[m.race()].color, 0.6), 2, 6, 6)); _anchor(mp, 0, 1, Vector2(12, -276), Vector2(264, 264)); root.add_child(mp)
	minimap = Control.new(); minimap.draw.connect(_draw_map); minimap.gui_input.connect(_map_input); mp.add_child(minimap)
	idle_b = UISkin.button("", m.idle_worker, 0, 15); _anchor(idle_b, 0, 1, Vector2(284, -52), Vector2(170, 40)); root.add_child(idle_b)
	var ip := PanelContainer.new(); _anchor(ip, 0.5, 1, Vector2(-430, -196), Vector2(800, 184)); root.add_child(ip); info = VBoxContainer.new(); ip.add_child(info)
	var cp := PanelContainer.new(); _anchor(cp, 1, 1, Vector2(-458, -276), Vector2(446, 264)); root.add_child(cp); card = GridContainer.new(); card.columns = 5; card.add_theme_constant_override("h_separation", 6); card.add_theme_constant_override("v_separation", 6); cp.add_child(card)
	var img := Image.create(160, 160, false, Image.FORMAT_RGB8); var g := m.solid if not m.solid.is_empty() else MapData.passability()
	for z in 160: for x in 160:
		var h := Terrain.h(x + .5, z + .5); var c := Color(0.17, 0.23, 0.20).lerp(Color(0.34, 0.38, 0.33), clampf(h / 4.0, 0, 1))
		if h < -1: c = Color(0.08, 0.55, 0.70)
		elif not g[z * 160 + x]: c = Color(0.10, 0.10, 0.14) if h < 6 else Color(0.055, 0.055, 0.08)
		img.set_pixel(x, z, c)
	map_tex = ImageTexture.create_from_image(img)

# ------------------------------------------------------------------ updates
func _process(dt: float) -> void:
	t += dt; warn_t -= dt; ban_t -= dt; warn_l.modulate.a = clampf(warn_t, 0, 1); ban.modulate.a = clampf(ban_t, 0, 1)
	for p: Array in pings: p[2] -= dt
	pings = pings.filter(func(p: Array) -> bool: return p[2] > 0)
	overlay.queue_redraw()
	if Engine.get_process_frames() % 4: return
	minimap.queue_redraw(); var p := m.me()
	if p.is_empty(): return
	top.c.text = str(p[0]); top.e.text = str(p[1]); top.k.text = str(p[2]); top.s.text = "%s / %d" % [str(snappedf(p[3], 0.5)).trim_suffix(".0"), p[4]]; top.s.add_theme_color_override("font_color", UISkin.BAD if p[3] + 1 > p[4] else UISkin.INK)
	top.era.text = "Era " + "I".repeat(p[5]); var sec := int(m.world.last_n / Sim.TPS); top.time.text = "%d:%02d" % [sec / 60, sec % 60]
	var ally := 1 - Net.my_id if Net.my_id < 2 else -1
	if ally >= 0 and m.world.players.size() > ally and not m.world.players[ally].is_empty(): var a: Array = m.world.players[ally]; top.ally.text = "%s: %d crystal, supply %d/%d" % [a[12], a[0], a[3], a[4]] if a[6] else a[12] + " is out"
	var idle := m.idle_workers().size(); idle_b.visible = idle > 0; idle_b.text = "%d idle worker%s (F1)" % [idle, "" if idle == 1 else "s"]
	_goals(p); refresh()
	if Net.waiting: warn("Waiting for your partner to load...")

func _goals(p: Array) -> void:
	var have := {}; var workers := 0
	for v: World.VE in m.world.ents.values(): if v.owner == Net.my_id: have[v.d.role] = have.get(v.d.role, 0) + 1; if v.d.role == "worker": workers += 1
	var sch := 0; for q: Array in m.world.queues.values(): sch = maxi(sch, q[2])
	var r := m.race(); var L := [["Destroy every enemy headquarters", m.over == m.world.team, true], ["Hold the Skyshard in the centre for extra Knowledge", m.world.ob_team == m.world.team, true]]
	var steps := [["Train workers: select your %s, press Q" % Data.BUILDING_NAMES[r].hq, workers >= 9 or p[5] > 1], ["Build a %s for supply (worker, W)" % Data.BUILDING_NAMES[r].supply, have.has("supply")], ["Build a %s (worker, E) and train an army" % Data.BUILDING_NAMES[r].barracks, have.has("barracks")], ["Build an %s on a vent (worker, R)" % Data.BUILDING_NAMES[r].extractor, have.has("extractor")], ["Build a %s (worker, T), then right-click it with 3 workers to study" % Data.BUILDING_NAMES[r].academy, sch > 0 or p[7].size() > 0], ["Study Era II at the %s" % Data.BUILDING_NAMES[r].academy, p[5] > 1], ["Build a %s for heavy and flying units (worker, X)" % Data.BUILDING_NAMES[r].foundry, have.has("foundry")]]
	if m.over < 0: for s: Array in steps: if not s[1]: L.append(["Next: " + s[0], false, false]); break
	while goals.get_child_count() < L.size(): goals.add_child(UISkin.label("", 15))
	for i in goals.get_child_count():
		var l: Label = goals.get_child(i); l.visible = i < L.size()
		if l.visible: l.text = ("[done]  " if L[i][1] and i > 0 else "") + L[i][0]; l.add_theme_color_override("font_color", Color(0.5, 1, 0.6) if L[i][1] else (UISkin.INK if L[i][2] else UISkin.GOLD))

func refresh() -> void:
	var s := m.sel(); var sig := "%s|%s|%s" % [m.world.selected.keys(), m.mode, m.placing.get("id", "")]; var p := m.me()
	if p.is_empty(): return
	if not s.is_empty(): var v: World.VE = s[0]; sig += "|%d|%d|%d|%s|%s" % [v.hp, v.sh, int(v.prog * 50), m.world.queues.get(v.id, []).slice(0, 1) + [int(m.world.queues[v.id][1] * 40), m.world.queues[v.id][2]] if m.world.queues.has(v.id) else "", v.fl & 224]
	sig += "|%d|%d|%d|%s|%d" % [p[0] / 5, p[1] / 5, p[2], p[7], p[5]]
	if sig == last_sig: return
	last_sig = sig; _info(s); _card(s)

func _pic(id: String, size: float) -> TextureRect:
	var i := TextureRect.new(); i.texture = UISkin.icon(id); i.custom_minimum_size = Vector2(size, size); i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; i.mouse_filter = Control.MOUSE_FILTER_IGNORE; return i
func _info(s: Array) -> void:
	for c in info.get_children(): c.free()
	if s.is_empty(): info.add_child(UISkin.label("Nothing selected", 17, UISkin.DIM)); info.add_child(UISkin.wrap("Drag to select units. Right-click to move, attack, gather or build. Hold Shift to queue orders. Alt+click pings your ally. Tab opens the board view.", 760)); return
	if s.size() > 1:
		var by := {}; for v: World.VE in s: by.get_or_add(v.type, []).append(v)
		info.add_child(UISkin.label("%d selected" % s.size(), 17, UISkin.DIM)); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); info.add_child(f)
		for ty: int in by:
			var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(86, 104); b.icon = UISkin.icon(Data.types[ty].id); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.text = "%d" % by[ty].size(); b.tooltip_text = "Select only the " + Data.types[ty].name + "s"; b.pressed.connect(m.select.bind(by[ty])); f.add_child(b)
		return
	var v: World.VE = s[0]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); info.add_child(h); h.add_child(_pic(v.d.id, 146)); var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 2); h.add_child(col)
	var hd := HBoxContainer.new(); hd.add_theme_constant_override("separation", 14); hd.add_child(UISkin.label(v.d.name, 23)); hd.add_child(UISkin.label(m.world.players[v.owner][12] if v.owner != Net.my_id else Data.RACE_INFO[v.race].name, 14, m.world.color_of(v.owner).lightened(0.3))); col.add_child(hd)
	var st: Sim.St = m.world.stats[v.owner][v.type]; var l := "Health %d / %d" % [v.hp, st.hp]
	if v.msh > 0: l += "     Shield %d / %d" % [v.sh, maxf(st.sh, v.sh)]
	l += "     Armour %s" % str(snappedf(st.armor + (2 if v.unit and v.fl & 32 else 0), 0.1)).trim_suffix(".0"); col.add_child(UISkin.label(l, 16, Color(0.6, 1, 0.65)))
	if st.dmg > 0:
		var a := "Damage %d" % roundi(st.dmg); for b: String in st.bonus: a += " (+%d vs %s)" % [st.bonus[b], b]
		col.add_child(UISkin.label(a + "     Range %s     Every %.1fs     %s" % [str(snappedf(st.range + (1.0 if v.unit and v.fl & 32 and st.range > 2 else 0.0), 0.1)).trim_suffix(".0"), st.cd, "Ground and air" if st.a else "Ground only"], 15))
	if v.prog < 1.0: col.add_child(UISkin.label("Building: %d%%" % (v.prog * 100) if v.fl & 1 else "Waiting for a worker", 16, UISkin.GOLD))
	elif m.world.queues.has(v.id) and v.owner == Net.my_id and (m.world.queues[v.id][0].size() > 0 or v.d.role == "academy"):
		var q: Array = m.world.queues[v.id]; var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 6)
		if v.d.role == "academy": col.add_child(UISkin.label("Scholars %d / 5     +%.1f Knowledge a second" % [q[2], q[2] * 0.22], 16, Color(0.85, 0.65, 1.0)))
		for i in q[0].size():
			var it: Variant = q[0][i]; var pic := TextureRect.new(); pic.texture = UISkin.icon(Data.types[it].id) if it is int else UISkin.study_icon(v.race, Sim._study(v.race, it)); pic.custom_minimum_size = Vector2(50, 50) if i == 0 else Vector2(38, 38); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; row.add_child(pic)
			if i == 0: var pb := ProgressBar.new(); pb.value = q[1] * 100; pb.custom_minimum_size = Vector2(190, 18); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; pb.show_percentage = false; row.add_child(pb)
		col.add_child(row)
	else:
		var tags := ""
		if v.unit:
			if v.fl & 32: tags = "Dug in: +1 range, +2 armour"
			elif v.fl & 64: tags = "Targeting uplink: +1.5 range"
			if v.fl & 128: tags += "   Armour melting"
		col.add_child(UISkin.wrap(v.d.desc, 590)); if tags != "": col.add_child(UISkin.label(tags, 15, UISkin.GOLD))

# ------------------------------------------------------------------ command card
func _act(slot: int, name: String, desc: String, icon: Texture2D, act: Callable, cost: Dictionary = {}, why := "", on := false) -> void:
	acts[slot] = {"name": name, "desc": desc, "icon": icon, "act": act, "cost": cost, "why": why, "on": on}
func _card(s: Array) -> void:
	acts = []; acts.resize(15); var p := m.me(); var mine := s.filter(func(v: World.VE) -> bool: return v.owner == Net.my_id); var r := m.race()
	if not mine.is_empty() and p[6]:
		var us := mine.filter(func(v: World.VE) -> bool: return v.unit)
		if not us.is_empty():
			var all_w := us.all(func(v: World.VE) -> bool: return v.d.role == "worker"); var some := us.any(func(v: World.VE) -> bool: return v.d.role == "worker")
			if all_w:
				for i in 7:
					var role: String = ["hq", "supply", "barracks", "extractor", "academy", "turret", "foundry"][i]; var d := Data.building(r, role)
					_act([0, 1, 2, 3, 4, 10, 11][i], d.name, d.desc, UISkin.icon(d.id), m.start_place.bind(d), d, "Needs Era II" if d.era > p[5] else "", m.placing.get("id", "") == d.id)
				_act(8, "Study", "Click your academy. Workers become scholars and make Knowledge.", null, _mode.bind("study"), {}, "", m.mode == "study"); _act(7, "Gather", "Click crystal or an extractor.", null, _mode.bind("gather"), {}, "", m.mode == "gather")
				_act(12, "Repair" if r == "concord" else "Resume", "Click a damaged or unfinished building.", null, _mode.bind("repair"), {}, "", m.mode == "repair")
			else: _act(7, "Hold", "Stay put and only shoot what comes in range.", null, func() -> void: m.order("hold", us))
			_act(5, "Attack", "Move and fight everything on the way.", null, _mode.bind("amove"), {}, "", m.mode == "amove"); _act(6, "Stop", "Drop all orders.", null, func() -> void: m.order("stop", us))
			if not some: _act(0, "Move", "Move without stopping to fight.", null, _mode.bind("move"), {}, "", m.mode == "move")
		else:
			var b: World.VE = mine[0]; var same := mine.filter(func(v: World.VE) -> bool: return v.type == b.type)
			if b.prog < 1.0: _act(14, "Cancel", "Stop building and get 75% back.", null, func() -> void: m.order("cancel", [b]))
			else:
				var i := 0
				for id: String in b.d.get("makes", []):
					var d := Data.get_type(id); _act(i, d.name + (" x2" if d.get("count", 1) == 2 else ""), d.desc, UISkin.icon(id), func() -> void: m.order("train", [_least_busy(same)], Vector2.ZERO, d.idx), d, "Needs Era II" if d.era > p[5] else ""); i += 1
				if b.d.role == "academy":
					var busy := []; for q: Array in m.world.queues.values(): busy += q[0]
					for sd: Dictionary in Data.studies(r):
						if p[7].has(sd.id) or busy.has(sd.id): continue
						var why := "Needs Era " + "I".repeat(sd.era) if sd.era > p[5] else ("Study Weapons I first" if sd.has("needs") and not p[7].has(sd.needs) else ("No scholars yet: right-click this building with workers" if not m.world.queues.has(b.id) or m.world.queues[b.id][2] == 0 else ""))
						_act(i, sd.name, sd.desc, UISkin.study_icon(r, sd), func() -> void: m.order("research", [b], Vector2.ZERO, sd.id), sd, why); acts[i]["cap"] = true; i += 1
					_act(13, "Dismiss", "Send all scholars back outside.", null, func() -> void: m.order("unload", [b]))
				if b.d.has("makes"): _act(10, "Rally", "New units go here. Right-click does the same.", null, _mode.bind("rally"), {}, "", m.mode == "rally")
				if b.d.has("makes") or b.d.role == "academy": _act(14, "Cancel", "Remove the last item in the queue for a full refund.", null, func() -> void: m.order("cancel", [b]))
	var hov := -1; for i in card.get_child_count(): if (card.get_child(i) as Control).get_global_rect().has_point(root.get_global_mouse_position()): hov = i
	for c in card.get_children(): c.free()
	for i in 15:
		var a: Variant = acts[i]; var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(79, 75); b.clip_contents = true
		if a == null: b.disabled = true; b.modulate.a = 0.35; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.add_child(b); continue
		var poor := _poor(a.cost); b.pressed.connect(func() -> void: Sfx.ui("click"); _do(i))
		if a.icon: b.icon = a.icon; b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else: b.text = a.name; b.add_theme_font_size_override("font_size", 14)
		if a.why != "": b.modulate = Color(0.45, 0.45, 0.5)
		elif poor != "": b.modulate = Color(1.0, 0.62, 0.58)
		if a.on: b.add_theme_stylebox_override("normal", UISkin.box(Color(0.2, 0.3, 0.2), Color(0.5, 1, 0.5), 2, 5, 6))
		var k := UISkin.label(KN[i], 13, UISkin.GOLD); k.position = Vector2(6, 2); k.add_theme_constant_override("outline_size", 5); k.add_theme_color_override("font_outline_color", Color.BLACK); k.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(k)
		if a.has("cap"):                                       # studies share pictures with units, so name them
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.add_theme_constant_override("icon_max_width", 34)
			var n := UISkin.label(a.name, 12); n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); n.offset_left = 2; n.offset_right = -2; n.offset_top = 40; n.offset_bottom = -3; n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; n.add_theme_constant_override("line_spacing", -4); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(n)
		b.mouse_entered.connect(_tip.bind(i)); b.mouse_exited.connect(func() -> void: tip.visible = false); card.add_child(b)
	if tip.visible:
		if hov >= 0 and acts[hov]: _tip(hov)
		else: tip.visible = false
func _least_busy(bs: Array) -> World.VE:
	var best: World.VE = bs[0]; var n := 99
	for b: World.VE in bs: var q: int = m.world.queues[b.id][0].size() if m.world.queues.has(b.id) else 0; if b.prog >= 1.0 and q < n: n = q; best = b
	return best
func _poor(c: Dictionary) -> String:
	if c.is_empty(): return ""
	var p := m.me()
	return "Not enough crystal" if p[0] < c.c else ("Not enough essence" if p[1] < c.e else ("Not enough Knowledge" if p[2] < c.get("k", 0) else ""))
func _mode(n: String) -> void: m.cancel_mode(); m.mode = n; last_sig = ""
func _do(i: int) -> void:
	var a: Variant = acts[i] if i < acts.size() else null
	if a == null: return
	if a.why != "": warn(a.why); Sfx.ui("error"); return
	var poor := _poor(a.cost)
	if poor != "": warn(poor); Sfx.ui("error"); return
	a.act.call(); last_sig = ""
func hotkey(k: int, _shift: bool) -> void: var i := KEYS.find(k); if i >= 0: _do(i)
func _tip(i: int) -> void:
	var a: Dictionary = acts[i]; var c: Dictionary = a.cost; var s := "[font_size=19][b]%s[/b][/font_size]  [color=#ffd06b](%s)[/color]\n" % [a.name, KN[i]]
	if not c.is_empty():
		var parts := []
		if c.get("k", 0) > 0: parts.append("[color=#d9a6ff]%d Knowledge[/color]" % c.k)
		if c.c > 0: parts.append("[color=#6db2ff]%d crystal[/color]" % c.c)
		if c.e > 0: parts.append("[color=#4dffc3]%d essence[/color]" % c.e)
		if c.get("sup", 0.0) > 0: parts.append("[color=#ffd98a]%s supply[/color]" % str(c.sup * c.get("count", 1)).trim_suffix(".0"))
		parts.append("%ds" % c.time); s += "   ".join(parts) + "\n"
	s += "[color=#a9b8c8]%s[/color]" % a.desc
	if a.why != "": s += "\n[color=#ff8a6e]%s[/color]" % a.why
	tip_l.text = s; tip.visible = true; tip.reset_size(); await get_tree().process_frame
	if is_instance_valid(tip): var v := root.size; tip.position = Vector2(v.x - tip.size.x - 14, v.y - 288 - tip.size.y)

# ------------------------------------------------------------------ messages
func warn(s: String) -> void: warn_l.text = s; warn_t = 2.6
func alert_ok() -> bool:
	if t - last_warn > 9.0: last_warn = t; return true
	return false
func banner(a: String, b: String) -> void: (ban.get_child(0) as Label).text = a; (ban.get_child(1) as Label).text = b; ban_t = 5.0
func log_line(s: String) -> void: lines.append(s); lines = lines.slice(-6); msgs.text = "\n".join(lines); get_tree().create_timer(14).timeout.connect(func() -> void: if not lines.is_empty(): lines.pop_front(); msgs.text = "\n".join(lines))
func map_ping(p: Vector2, c: Color) -> void: pings.append([p, c, 2.5])
func open_chat() -> void: chat_box.visible = true; chat_box.grab_focus()
func _close_chat() -> void: chat_box.text = ""; chat_box.release_focus(); chat_box.visible = false

func close_menus() -> bool:
	if menu: toggle_menu(); return true
	return false
func toggle_menu() -> void:
	if menu: menu.queue_free(); menu = null; return
	menu = PanelContainer.new(); _anchor(menu, 0.5, 0.5, Vector2(-190, -200), Vector2(380, 300)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); menu.add_child(v); v.add_child(UISkin.label("Menu", 26))
	v.add_child(UISkin.button("Resume" if Net.paused else "Pause", func() -> void: Net.toggle_pause(); toggle_menu(), 350))
	v.add_child(UISkin.button("Graphics: " + Cfg.QUALITY[Cfg.quality], func() -> void: Cfg.quality = (Cfg.quality + 1) % 4; Cfg.apply(); Cfg.save(); _env(); toggle_menu(); toggle_menu(), 350))
	v.add_child(UISkin.button("Edge scrolling: " + ("on" if Cfg.edge_scroll else "off"), func() -> void: Cfg.edge_scroll = not Cfg.edge_scroll; Cfg.save(); toggle_menu(); toggle_menu(), 350))
	v.add_child(UISkin.button("Music: " + ("on" if Cfg.music > 0 else "off"), func() -> void: Cfg.music = 0.0 if Cfg.music > 0 else 0.5; Sfx.apply(); Cfg.save(); toggle_menu(); toggle_menu(), 350))
	v.add_child(UISkin.button("Back to the game", toggle_menu, 350)); v.add_child(UISkin.button("Leave match", _leave, 350)); root.add_child(menu)
func _env() -> void: var e := Art.environment(Cfg.quality); for k: String in ["ssao_enabled", "ssil_enabled", "sdfgi_enabled", "volumetric_fog_enabled"]: m.env.set(k, e.get(k))
func _leave() -> void: Net.leave(""); get_tree().root.get_node("Main").call("show_menu", "")

func finish(won: bool) -> void:
	m.cancel_mode(); over_p = PanelContainer.new(); _anchor(over_p, 0.5, 0.5, Vector2(-380, -230), Vector2(760, 400)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); over_p.add_child(v)
	var h := UISkin.label("Victory" if won else "Defeat", 64, UISkin.GOLD if won else UISkin.BAD); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 38); v.add_child(g)
	for x: String in ["Player", "Race", "Destroyed", "Lost", "Studies"]: g.add_child(UISkin.label(x, 15, UISkin.DIM))
	for i in 4:
		var p: Array = m.world.players[i]
		if p.is_empty(): continue
		g.add_child(UISkin.label(p[12], 19, Data.TEAM_COLORS[i].lightened(0.3))); for x: String in [Data.RACE_INFO[p[11]].name, str(p[8]), str(p[9]), str(p[7].size())]: g.add_child(UISkin.label(x, 19))
	var b := HBoxContainer.new(); b.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_theme_constant_override("separation", 16); v.add_child(b); b.add_child(UISkin.button("Look around", func() -> void: over_p.visible = false; watching = true; m.world.reveal(), 200)); b.add_child(UISkin.button("Main menu", _leave, 200)); root.add_child(over_p)

# ------------------------------------------------------------------ minimap and overlay
func _map_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var p: Vector2 = e.position / minimap.size * 160.0
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if e is InputEventMouseButton and e.pressed and e.alt_pressed: Net.ping(p); return
			if e is InputEventMouseButton and e.pressed and m.mode in ["amove", "move", "rally"]: m.order(m.mode, m.own_sel(), p); m.mode = ""; return
			m.jump(Vector3(p.x, 0, p.y))
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: m.order_at(null, p, e.shift_pressed)
func _draw_map() -> void:
	var c := minimap; var z := c.size; var k := z / 160.0; c.draw_texture_rect(map_tex, Rect2(Vector2.ZERO, z), false)
	for id: int in m.world.res: var r: Array = m.world.res[id]; if r[1] > 0: c.draw_rect(Rect2(r[0] * k - Vector2.ONE, Vector2(2.4, 2.4)), Color(0.35, 0.7, 1) if r[2] == 0 else Color(0.2, 1, 0.7))
	c.draw_circle(MapData.OBELISK * k, 5, Color(0.2, 1, 0.75) if m.world.ob_team < 0 else (Color(0.3, 0.7, 1) if m.world.ob_team == m.world.team else Color(1, 0.3, 0.2)), false, 2)
	c.draw_texture_rect_region(_fog_mask(), Rect2(Vector2.ZERO, z), Rect2(0, 0, 80, 80))
	for v: World.VE in m.world.ents.values():
		if not v.shown: continue
		var col := m.world.color_of(v.owner).lightened(0.15); if v.unit: c.draw_rect(Rect2(v.pb * k - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), col)
		else: var s: float = v.d.size * k.x * 1.15; c.draw_rect(Rect2(v.pb * k - Vector2(s, s) * 0.5, Vector2(s, s)), col)
	for p: Array in pings: c.draw_circle(p[0] * k, 4 + fmod(p[2] * 24, 16), p[1], false, 2)
	var vs := m.get_viewport().get_visible_rect().size; var pts := PackedVector2Array()
	for q: Vector2 in [Vector2.ZERO, Vector2(vs.x, 0), vs, Vector2(0, vs.y), Vector2.ZERO]: var g := m.ground(q); pts.append(Vector2(clampf(g.x, 0, 160), clampf(g.z, 0, 160)) * k)
	c.draw_polyline(pts, Color(1, 1, 1, 0.8), 1.4)
var _mask: Image; var _mask_t: ImageTexture; var _mask_at := -1.0
func _fog_mask() -> ImageTexture:
	if _mask == null: _mask = Image.create(80, 80, false, Image.FORMAT_LA8); _mask_t = ImageTexture.create_from_image(_mask)
	if t - _mask_at > 0.35:
		_mask_at = t; var d := PackedByteArray(); d.resize(12800); var f := m.world.f_data
		for i in 6400: d[i * 2 + 1] = 0 if f[i * 2] > 100 else (120 if f[i * 2 + 1] > 100 else 205)
		_mask.set_data(80, 80, false, Image.FORMAT_LA8, d); _mask_t.update(_mask)
	return _mask_t

func _draw_overlay() -> void:
	var o := overlay
	if m.drag.x >= 0 and m.drag.distance_to(m.mouse) > 8: var r := Rect2(m.drag, Vector2.ZERO).expand(m.mouse); o.draw_rect(r, Color(0.3, 1, 0.45, 0.10)); o.draw_rect(r, Color(0.45, 1, 0.55, 0.9), false, 1.5)
	if m.mode != "": o.draw_circle(m.mouse, 15, Color(1, 0.35, 0.25) if m.mode == "amove" else Color(0.4, 1, 0.5), false, 2.0); o.draw_string(ThemeDB.fallback_font, m.mouse + Vector2(22, 6), {"amove": "Attack", "move": "Move", "repair": "Repair", "study": "Study", "rally": "Rally", "gather": "Gather"}[m.mode], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	for b: World.VE in m.own_sel():
		if not b.unit and m.world.queues.has(b.id) and m.world.queues[b.id][3].x >= 0: var r: Vector2 = m.world.queues[b.id][3]; var a := m.cam.unproject_position(b.pos + Vector3.UP); var e := m.cam.unproject_position(Vector3(r.x, Terrain.h(r.x, r.y) + 0.2, r.y)); o.draw_dashed_line(a, e, Color(1, 0.9, 0.4, 0.8), 2, 9); o.draw_circle(e, 5, Color(1, 0.9, 0.4))
	if m.board > 0.35: _tokens(clampf((m.board - 0.35) * 2.5, 0, 1))
## Board view pieces: units in the same 4 m hex stack into one token with a count.
func _tokens(a: float) -> void:
	var st := {}; var f := ThemeDB.fallback_font
	for v: World.VE in m.world.ents.values():
		if not v.shown: continue
		if not v.unit: _token(m.cam.unproject_position(v.pos), 20 if v.d.role == "hq" else (15 if v.d.size > 2 else 11), m.world.color_of(v.owner), v.d.id, a, true); continue
		if v.d.role == "worker": o_dot(m.cam.unproject_position(v.pos), m.world.color_of(v.owner), a); continue
		var k := Vector3i(roundi(v.pos.x / 5.0), roundi(v.pos.z / 5.0), v.owner); var e: Array = st.get_or_add(k, [Vector2.ZERO, 0, v, false]); e[0] += m.cam.unproject_position(v.pos); e[1] += 1; e[3] = e[3] or m.world.selected.has(v.id); if v.d.sup > e[2].d.sup: e[2] = v
	for e: Array in st.values():
		var p: Vector2 = e[0] / e[1]; _token(p, 17, m.world.color_of(e[2].owner), e[2].d.id, a, false)
		if e[3]: overlay.draw_arc(p, 21, 0, TAU, 24, Color(0.4, 1, 0.5, a), 2.5)
		if e[1] > 1: overlay.draw_circle(p + Vector2(14, 13), 10, Color(0, 0, 0, 0.85 * a)); overlay.draw_string(f, p + Vector2(4, 18), str(e[1]), HORIZONTAL_ALIGNMENT_CENTER, 20, 13, Color(1, 1, 1, a))
func o_dot(p: Vector2, c: Color, a: float) -> void: overlay.draw_circle(p, 4.5, Color(0, 0, 0, 0.7 * a)); overlay.draw_circle(p, 3.2, Color(c.lightened(0.25), a))
func _token(p: Vector2, r: float, c: Color, id: String, a: float, hexed: bool) -> void:
	var pts := PackedVector2Array(); var n := 6 if hexed else 20
	for i in n + 1: pts.append(p + Vector2.from_angle(i * TAU / n + PI / 6) * r)
	overlay.draw_colored_polygon(pts.slice(0, n), Color(c.darkened(0.62), 0.93 * a)); overlay.draw_polyline(pts, Color(c.lightened(0.25), a), 2.2, true)
	var tx := UISkin.icon(id); if tx: overlay.draw_texture_rect(tx, Rect2(p - Vector2.ONE * r * 0.86, Vector2.ONE * r * 1.72), false, Color(1, 1, 1, a))
