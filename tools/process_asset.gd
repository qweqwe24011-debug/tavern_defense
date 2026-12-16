extends SceneTree
## Dev tool: removes the flat background from every generated art/raw_<name>.jpg,
## softens the edges, trims empty borders and saves art/<name>.png, which
## PixelArt.get_override_texture() picks up automatically.
## The background colour is sampled from the image corner.
## Run with: godot --headless --path . --script res://tools/process_asset.gd


func _init() -> void:
	var dir := DirAccess.open(ProjectSettings.globalize_path("res://art"))
	var names: Array = []
	for f in dir.get_files():
		if f.begins_with("raw_") and (f.ends_with(".jpg") or f.ends_with(".png")):
			names.append(f.substr(4, f.length() - 8))
	names.sort()
	for asset_name in names:
		_process_asset(String(asset_name))
	print("processed %d assets" % names.size())
	quit()


func _process_asset(asset_name: String) -> void:
	var src := "res://art/raw_%s.jpg" % asset_name
	if not FileAccess.file_exists(src):
		src = "res://art/raw_%s.png" % asset_name
	if not FileAccess.file_exists(src):
		return
	var img := Image.load_from_file(ProjectSettings.globalize_path(src))
	if img == null:
		print("skip ", asset_name)
		return
	img.convert(Image.FORMAT_RGBA8)
	var bg := img.get_pixel(2, 2)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
			if d < 0.42:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d < 0.75:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf((d - 0.42) / 0.33, 0.0, 1.0)))
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		print("empty ", asset_name)
		return
	var out := img.get_region(used)
	out.save_png("res://art/%s.png" % asset_name)
	print("%s: bg=%s used=%s" % [asset_name, bg.to_html(false), str(used)])
