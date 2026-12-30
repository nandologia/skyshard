extends SceneTree
## Films every model standing idle and reports how much its outline moves (percent of its own area). Needs a window: tools/shot.sh
var ids: Array; var vp: SubViewport; var cam: Camera3D; var holder: Node3D; var k := -1; var t := 0.0; var shots: Array = []; var res := {}
func _initialize() -> void:
	ids = Data.types.map(func(d: Dictionary) -> String: return d.id) + ["crystals", "vent", "obelisk", "rock1", "rock2", "rock3", "tree1", "tree2", "shroom", "grass"]
	vp = SubViewport.new(); vp.size = Vector2i(160, 160); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = true; vp.transparent_bg = true; root.add_child(vp)
	var we := WorldEnvironment.new(); we.environment = Art.environment(0); vp.add_child(we); vp.add_child(Art.sun()); cam = Camera3D.new(); cam.fov = 28; vp.add_child(cam); holder = Node3D.new(); vp.add_child(holder)
func _process(dt: float) -> bool:
	t += dt
	if k < 0 or shots.size() == 5:
		if k >= 0:
			var worst := 0.0
			for i in range(1, 5):
				var diff := 0; var area := 0
				for y in 160: for x in 160:
					var a: bool = shots[0].get_pixel(x, y).a > 0.5; area += int(a); diff += int(a != (shots[i].get_pixel(x, y).a > 0.5))
				worst = maxf(worst, 100.0 * diff / maxi(area, 1))
			res[ids[k]] = snappedf(worst, 0.1)
		k += 1; shots = []; t = -0.05
		for c in holder.get_children(): c.free()
		if k >= ids.size():
			var over := res.keys().filter(func(i: String) -> bool: return res[i] > 0.5); print("RESULT moving: %d of %d  %s" % [over.size(), res.size(), over.map(func(i: String) -> String: return "%s %.1f%%" % [i, res[i]])]); return true
		var d: Dictionary = Data.get_type(ids[k]) if Data.index.has(ids[k]) else {"race": "props"}
		var m := Art.instance(ids[k], d.race, Color(0.25, 0.5, 1.0)); holder.add_child(m); var b := m.mesh.get_aabb(); cam.look_at_from_position(b.get_center() + Vector3(0, 0.3, 1).normalized() * b.size.length() * 2.0, b.get_center())
	elif t > 0.0 and t >= shots.size() * 0.13: shots.append(vp.get_texture().get_image())
	return false
