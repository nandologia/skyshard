extends SceneTree
## Renders model sheets in an offscreen viewport. args: out.png id id id ...   ICONS=1 writes assets/icons/*.png instead
var ids: Array; var vp: SubViewport; var out: String; var f := 0; var cam: Camera3D; var holder: Node3D; var icons := OS.has_environment("ICONS"); var k := 0
func _initialize() -> void:
	var a := Array(OS.get_cmdline_user_args()); out = a.pop_front(); ids = a
	if icons: ids = Data.types.map(func(d: Dictionary) -> String: return d.id)
	vp = SubViewport.new(); vp.size = Vector2i(256, 256) if icons else Vector2i(1600, 1000); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.transparent_bg = icons; root.add_child(vp)
	var we := WorldEnvironment.new(); we.environment = Art.environment(1); vp.add_child(we); vp.add_child(Art.sun()); vp.add_child(Art.fill())
	cam = Camera3D.new(); vp.add_child(cam); cam.fov = 28; holder = Node3D.new(); vp.add_child(holder)
	if not icons:
		we.environment.background_color = Color(0.13, 0.15, 0.19)
		var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.2, 0.21, 0.22); mt.roughness = 0.9; pm.material = mt; g.mesh = pm; vp.add_child(g)
		var step := 3.0; for id: String in ids: step = maxf(step, Data.get_type(id).radius * 2.4 if Data.index.has(id) else 3.0)
		var cols := mini(ids.size(), 6 if step < 4 else 4)
		for i in ids.size():
			var race: String = Data.get_type(ids[i]).race if Data.index.has(ids[i]) else "props"
			var m := Art.instance(ids[i], race, Data.TEAM_COLORS[i % 4 if race == "props" else {"concord": 0, "brood": 2, "choir": 1}[race]]); m.position = Vector3((i % cols - (cols - 1) / 2.0) * step, 1.2 if Data.index.has(ids[i]) and Data.get_type(ids[i]).air else 0.0, (i / cols) * step * 1.15); m.rotation.y = PI * 0.82; holder.add_child(m)
		var rows := ceili(ids.size() / float(cols)); cam.look_at_from_position(Vector3(0, step * 1.5 * rows + step, step * (cols * 1.05 + rows * 1.1)), Vector3(0, step * 0.18, (rows - 1) * step * 0.52))
func _process(_d: float) -> bool:
	f += 1
	if icons:
		if f % 3 == 0:
			if k > 0: vp.get_texture().get_image().save_png("res://assets/icons/%s.png" % ids[k - 1])
			if k >= ids.size(): return true
			for c in holder.get_children(): c.free()
			var d := Data.get_type(ids[k]); var m := Art.instance(ids[k], d.race, Color(0.25, 0.5, 1.0)); m.rotation.y = PI * 0.82; holder.add_child(m)
			var b := m.mesh.get_aabb(); var r := b.size.length() * 0.5; var c := b.get_center(); c = m.basis * c
			cam.look_at_from_position(c + Vector3(0, 0.55, 1).normalized() * r * (3.5 if d.unit else 3.7), c); k += 1
		return false
	if f == 12: vp.get_texture().get_image().save_png(out); return true
	return false
