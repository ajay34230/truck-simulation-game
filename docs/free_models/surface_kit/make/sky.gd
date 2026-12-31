extends SceneTree
func _init():
	var a := OS.get_cmdline_user_args(); var im := Image.load_from_file(a[0]); im.convert(Image.FORMAT_RGBF); var o := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGB8)
	var k := float(a[2])
	for y in im.get_height(): for x in im.get_width():
		var c := im.get_pixel(x, y); o.set_pixel(x, y, Color(pow(minf(c.r * k, 1), 0.4545), pow(minf(c.g * k, 1), 0.4545), pow(minf(c.b * k, 1), 0.4545)))
	o.save_png(a[1]); quit()
