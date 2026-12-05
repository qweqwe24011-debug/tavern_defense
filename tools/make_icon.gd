extends SceneTree
## Dev tool: renders the app icon and Android launcher icons from the
## tavern pixel sprite. Run with:
##   godot --headless --path . --script res://tools/make_icon.gd

const SIZE := 512
const BG := Color("#1a140e")
const FRAME := Color("#8a6a3a")
const INNER := Color("#241a10")


func _init() -> void:
	var sprite := PixelArt.get_texture("tavern").get_image()

	var icon := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	icon.fill(BG)
	for y in SIZE:
		for x in SIZE:
			var edge := x < 12 or y < 12 or x >= SIZE - 12 or y >= SIZE - 12
			if edge:
				icon.set_pixel(x, y, FRAME)
			elif x < 22 or y < 22 or x >= SIZE - 22 or y >= SIZE - 22:
				icon.set_pixel(x, y, INNER)
	_blit_scaled(icon, sprite, 140)
	icon.save_png("res://icon.png")

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://launcher_icons"))
	var main := icon.duplicate()
	main.resize(192, 192, Image.INTERPOLATE_NEAREST)
	main.save_png("res://launcher_icons/main_192x192.png")

	var fg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	fg.fill(Color(0, 0, 0, 0))
	_blit_scaled(fg, sprite, 170)
	fg.save_png("res://launcher_icons/adaptive_foreground_432x432.png")

	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(BG)
	bg.save_png("res://launcher_icons/adaptive_background_432x432.png")
	print("icons written")
	quit()


func _blit_scaled(canvas: Image, sprite: Image, margin: int) -> void:
	var scale := mini((canvas.get_width() - margin) / sprite.get_width(), (canvas.get_height() - margin) / sprite.get_height())
	scale = maxi(scale, 1)
	var scaled := sprite.duplicate()
	scaled.resize(sprite.get_width() * scale, sprite.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var pos := Vector2i((canvas.get_width() - scaled.get_width()) / 2, (canvas.get_height() - scaled.get_height()) / 2)
	canvas.blend_rect(scaled, Rect2i(Vector2i.ZERO, scaled.get_size()), pos)
