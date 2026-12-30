extends Node
## Swaps between the menu and a match.
var screen: Node
func _ready() -> void:
	var headless := DisplayServer.get_name() == "headless"
	if Cfg.fullscreen and not headless and get_viewport() == get_tree().root: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	Net.match_started.connect(func() -> void: show_match.call_deferred())
	Net.closed.connect(func(why: String) -> void: show_menu.call_deferred(why))
	show_menu("")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--drive=") and OS.is_debug_build(): var d: Node = load("res://scripts/tests/driver.gd").new(); d.set("mode", a.get_slice("=", 1)); add_child(d)
func _swap(n: Node) -> void:
	if screen: screen.queue_free()
	screen = n; add_child(n)
func show_menu(why: String) -> void: var m := Menu.new(); m.notice = why; _swap(m)
func show_match() -> void: _swap(Match.new())
