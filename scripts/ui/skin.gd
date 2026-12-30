class_name UISkin
## Shared look for every panel and button.
extends RefCounted
const INK := Color(0.86, 0.91, 0.97)
const DIM := Color(0.56, 0.64, 0.74)
const GOLD := Color(1.0, 0.82, 0.42)
const BAD := Color(1.0, 0.42, 0.34)
static func box(bg := Color(0.035, 0.055, 0.085, 0.92), line := Color(0.30, 0.48, 0.66, 0.75), w := 1, r := 6, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = line; s.set_border_width_all(w); s.set_corner_radius_all(r); s.corner_detail = 1; s.set_content_margin_all(pad); s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 6; s.anti_aliasing = true; return s
static func theme(accent: Color) -> Theme:
	var t := Theme.new(); t.default_font_size = 17; var line := accent.lerp(Color(0.25, 0.35, 0.48), 0.45)
	t.set_stylebox("panel", "PanelContainer", box(Color(0.035, 0.055, 0.085, 0.92), Color(line, 0.7)))
	t.set_stylebox("normal", "Button", box(Color(0.07, 0.11, 0.17, 0.95), Color(line, 0.6), 1, 5, 9)); t.set_stylebox("hover", "Button", box(Color(0.12, 0.20, 0.30, 0.98), accent, 2, 5, 9)); t.set_stylebox("pressed", "Button", box(Color(0.18, 0.30, 0.42, 1), Color.WHITE, 2, 5, 9))
	t.set_stylebox("disabled", "Button", box(Color(0.05, 0.065, 0.09, 0.9), Color(0.2, 0.25, 0.3, 0.6), 1, 5, 9)); t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k: String in ["font_color", "font_hover_color", "font_pressed_color"]: t.set_color(k, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.42, 0.48, 0.55)); t.set_color("font_color", "Label", INK); t.set_color("default_color", "RichTextLabel", INK)
	t.set_stylebox("normal", "LineEdit", box(Color(0.02, 0.03, 0.05, 0.95), Color(line, 0.6), 1, 4, 9)); t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0), accent, 2, 4, 9))
	t.set_stylebox("background", "ProgressBar", box(Color(0.02, 0.03, 0.05, 1), Color(line, 0.6), 1, 3, 0)); t.set_stylebox("fill", "ProgressBar", box(accent, accent, 0, 3, 0))
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.02, 0.03, 0.05, 0.97), accent, 1, 4, 10))
	return t
static func label(text: String, size := 17, c := INK) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); return l
static func wrap(text: String, w: float, size := 15, c := DIM) -> Label:
	var l := label(text, size, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; return l
static func button(text: String, act: Callable, w := 0.0, size := 18) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(w, 44); b.add_theme_font_size_override("font_size", size); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(func() -> void: Sfx.ui("click"); act.call()); return b
static var _icons := {}
static func icon(id: String) -> Texture2D:                 # kept in memory: a drawn texture must outlive the draw call
	if not _icons.has(id): var p := "res://assets/icons/%s.png" % id; _icons[id] = load(p) if ResourceLoader.exists(p) else null
	return _icons[id]
static func study_icon(race: String, sd: Dictionary) -> Texture2D:
	var own := icon("study_" + sd.id)                      # ArtCraft icon if one has been added
	if own: return own
	var scope: String = sd.fx[0][0]
	if Data.UNITS.has(scope): return icon(scope)
	return icon({"era2": race + "_foundry", "era3": race + "_hq", "atk1": Data.unit_of(race, "basic"), "atk2": Data.unit_of(race, "heavy"), "arm1": Data.unit_of(race, "ranged"), "gather": Data.unit_of(race, "worker"), "entrench": "vanguard", "bile": "spitter", "stride": "sentinel", "swiftwarp": "choir_barracks"}.get(sd.id, Data.unit_of(race, "heavy")))
