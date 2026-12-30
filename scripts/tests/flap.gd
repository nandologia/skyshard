extends SceneTree
## For each flyer: how strongly each part flaps by distance from the body's centre line.
func _init() -> void:
	for id: String in ["sporewing", "seraph", "kestrel"]:
		var m := Art.mesh(id, Data.get_type(id).race); var b := {}
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); for i in a[Mesh.ARRAY_VERTEX].size(): var q := int(absf(a[Mesh.ARRAY_VERTEX][i].x) / 0.3); b[q] = maxf(b.get(q, 0.0), 1.0 - a[Mesh.ARRAY_TEX_UV2][i].y)
		var l := []; for q in 7: if b.has(q): l.append("%.1fm:%.2f" % [q * 0.3, b[q]])
		print("RESULT %s %s" % [id, l])
	quit()
