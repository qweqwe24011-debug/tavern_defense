class_name MainMenu
extends Control
## Title screen with an animated procedural pixel-art tavern scene.

signal play_pressed
signal quit_pressed

var time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var title := UiKit.label("TAVERN", 150, UiKit.C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 40)
	title.size = Vector2(1920, 170)
	add_child(title)

	var title2 := UiKit.label("DEFENSE", 150, UiKit.C_TEXT)
	title2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title2.position = Vector2(0, 195)
	title2.size = Vector2(1920, 170)
	add_child(title2)

	var sub := UiKit.label("ЗАЩИТИ ТАВЕРНУ ОТ НЕЧИСТИ", 36, UiKit.C_BLUE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 410)
	sub.size = Vector2(1920, 50)
	add_child(sub)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	vb.position = Vector2(810, 800)
	vb.size = Vector2(300, 200)
	add_child(vb)

	var play := UiKit.button("ИГРАТЬ", 34, Vector2(300, 84))
	play.pressed.connect(func() -> void: play_pressed.emit())
	vb.add_child(play)

	var quit := UiKit.button("ВЫХОД", 34, Vector2(300, 84))
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	vb.add_child(quit)

	var footer := UiKit.label("100% ПРОЦЕДУРНО: ГРАФИКА, МУЗЫКА, ЗВУКИ · GODOT 4", 22, UiKit.C_DIM)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.position = Vector2(0, 1030)
	footer.size = Vector2(1920, 30)
	add_child(footer)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.C_BG)
	# sky gradient
	var bands := 24
	for i in bands:
		var t := float(i) / float(bands)
		var col := Color("#0a0e14").lerp(Color("#1e2a33"), t)
		draw_rect(Rect2(0, t * h * 0.72, w, h * 0.72 / float(bands) + 1.0), col)
	# stars
	for i in 46:
		var x := PixelArt.hash01(i, 1, 3) * w
		var y := PixelArt.hash01(i, 2, 3) * h * 0.55
		var tw := 0.5 + 0.5 * sin(time * 2.2 + float(i))
		draw_rect(Rect2(x, y, 3, 3), Color(1, 1, 0.85, 0.25 + 0.55 * tw))
	# moon
	PixelArt.draw_sprite(self, "moon", Vector2(w * 0.84, h * 0.16), 6)
	# ground
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Color("#241a14"))
	draw_rect(Rect2(0, h * 0.72, w, 6), Color("#3a2a1c"))
	# trees
	for i in 10:
		var x := PixelArt.hash01(i, 5, 9) * w
		var y := h * 0.76 + PixelArt.hash01(i, 6, 9) * h * 0.16
		var s := 2 + int(PixelArt.hash01(i, 7, 9) * 2.0)
		PixelArt.draw_sprite(self, "tree", Vector2(x, y), s)
	# tavern
	var center := Vector2(w * 0.5, h * 0.66)
	PixelArt.draw_sprite(self, "tavern", center, 9)
	# torches
	for side in [-1, 1]:
		var flick := 0.5 + 0.5 * sin(time * 11.0 + float(side) * 2.0)
		var base := center + Vector2(float(side) * 72.0, -6.0)
		draw_rect(Rect2(base + Vector2(-3, -4), Vector2(6, 16)), Color("#6e4626"))
		draw_rect(Rect2(base + Vector2(-4, -18 - flick * 3.0), Vector2(8, 16 + flick * 4.0)), Color(1, 0.55, 0.2))
		draw_rect(Rect2(base + Vector2(-2, -14 - flick * 2.0), Vector2(4, 9)), Color(1, 0.9, 0.45))
