extends SceneTree
## Lists how much of each model has a wing/wind value (UV2.y). Only wings and plants should: anything else would bounce.
func _init() -> void:
	var walk: Array = ["res://assets"]; var bad := 0
	while not walk.is_empty():
		var p: String = walk.pop_back()
		for q in DirAccess.get_directories_at(p): walk.append(p + "/" + q)
		for f in DirAccess.get_files_at(p):
			if not f.ends_with(".glb"): continue
			var root: Node = (load(p + "/" + f) as PackedScene).instantiate(); var n := 0; var hi := 0; var mx := 0.0
			for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
				for s in m.mesh.get_surface_count():
					var uv: Variant = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2]
					if uv: for u: Vector2 in uv: n += 1; hi += int(u.y > 0.01); mx = maxf(mx, u.y)
			print("RESULT %s moving=%d%% max=%.2f" % [f, roundi(100.0 * hi / maxi(n, 1)), mx]); root.free()
	quit()
