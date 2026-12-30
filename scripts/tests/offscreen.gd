extends Node
## Runs the real game inside a 1080p offscreen view, so screenshots need no visible window.
func _ready() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1920, 1080); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.own_world_3d = true; v.handle_input_locally = true; add_child(v)
	var r := get_viewport(); Cfg.apply(v); v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; r.disable_3d = true
	var m: Node = load("res://main.tscn").instantiate(); v.add_child(m)
