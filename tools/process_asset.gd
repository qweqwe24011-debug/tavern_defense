extends SceneTree
## Dev tool: removes the flat magenta background from the generated
## archer tower image, softens the edges, trims empty borders and saves
## it as res://art/archer.png (picked up by PixelArt.get_override_texture).
## Run with: godot --headless --path . --script res://tools/process_asset.gd


func _init() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/archer_ai.jpg"))
	img.convert(Image.FORMAT_RGBA8)
	var bg := Color(186.0 / 255.0, 83.0 / 255.0, 148.0 / 255.0)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
			if d < 0.42:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d < 0.75:
				var a := clampf((d - 0.42) / 0.33, 0.0, 1.0)
				img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	var used := img.get_used_rect()
	print("used rect: ", used)
	var out := img.get_region(used)
	out.save_png("res://art/archer.png")
	print("saved res://art/archer.png ", out.get_size())
	quit()
