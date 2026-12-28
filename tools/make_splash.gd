extends SceneTree
## Draws game/splash.png: the picture the engine shows before any script runs (project.godot, boot_splash), the
## browser page shows while it downloads, and the loading screen keeps in the same place (Loading.Emblem).
## Run it again after changing the emblem; it needs a real renderer:
##   xvfb-run -a godot --path game --rendering-driver opengl3 --script ../tools/make_splash.gd

class Picture extends Control:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2048, 2048), Loading.BG)
		Loading.Emblem.paint(self, Vector2.ZERO, 2.0)

func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 2048)   # twice the size, then halved: smooth edges
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet := Picture.new()
	sheet.size = Vector2(2048, 2048)
	vp.add_child(sheet)
	for k in 4:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	var err := img.save_png("res://splash.png")
	print("splash.png written: %s, corner %s" % [error_string(err), img.get_pixel(2, 2).to_html(false)])
	quit(0 if err == OK else 1)
