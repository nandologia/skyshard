extends SceneTree
func _init() -> void:
	var t := Time.get_ticks_msec(); var g := MapData.passability(); var n := MapData.SIZE
	print("passability ms ", Time.get_ticks_msec() - t)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for z in n: for x in n:
		var h := clampf((MapData.height(x + .5, z + .5) + 4) / 14.0, 0, 1)
		img.set_pixel(x, z, Color(h, h, h) if g[z * n + x] else Color(h + .3, h * .3, h * .3))
	for r in MapData.resources():
		if not g[int(r[1].y) * n + int(r[1].x)]: print("BLOCKED resource ", r)
		img.set_pixelv(r[1], Color(0, .8, 1) if r[0] == 0 else Color(0, 1, 0))
	for s in MapData.STARTS: img.set_pixelv(s, Color(1, 1, 0))
	img.resize(n * 5, n * 5, Image.INTERPOLATE_NEAREST); img.save_png(OS.get_cmdline_user_args()[0])
	print("types ", Data.types.size()); quit()
