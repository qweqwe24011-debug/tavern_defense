extends Node
## Entry point. Switches between screens; also implements --selftest and --shot
## developer modes (pass after `--` on the command line).

var current_screen: Node = null
var rotate_overlay: CanvasLayer = null


func _ready() -> void:
	_build_rotate_overlay()
	_fit_aspect()
	get_window().size_changed.connect(_fit_aspect)
	var args := OS.get_cmdline_user_args()
	if "--selftest" in args:
		_run_selftest()
		return
	if "--shot" in args:
		_run_shot_mode()
		return
	show_main_menu()


func clear_screen() -> void:
	if current_screen != null and is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = null


func _build_rotate_overlay() -> void:
	rotate_overlay = CanvasLayer.new()
	rotate_overlay.layer = 100
	rotate_overlay.visible = false
	add_child(rotate_overlay)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	rotate_overlay.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color("#1a140e")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 24)
	center.add_child(vb)
	var title := UiKit.label("ПОВЕРНИ ТЕЛЕФОН", 72, UiKit.C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var hint := UiKit.label("Игра рассчитана на горизонтальный режим", 32, UiKit.C_TEXT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)


func _fit_aspect() -> void:
	## On screens far from 16:9 (phones in landscape) stretching distorts the
	## UI, so keep the aspect ratio and letterbox instead. On desktop-sized
	## deviations a small stretch is preferable to black bars.
	var ws := get_window().size
	if ws.y <= 0:
		return
	var aspect := float(ws.x) / float(ws.y)
	var target := 16.0 / 9.0
	if absf(aspect - target) / target > 0.08:
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	else:
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE


func _process(_delta: float) -> void:
	if rotate_overlay == null:
		return
	# Use the real window size: with canvas_items stretching the viewport
	# rect always reports the virtual 1920x1080 design size.
	var ws := get_window().size
	rotate_overlay.visible = ws.y > ws.x


func show_main_menu() -> void:
	clear_screen()
	Sfx.play_music("menu")
	var menu := MainMenu.new()
	add_child(menu)
	current_screen = menu
	menu.play_pressed.connect(show_level_select)
	menu.quit_pressed.connect(func() -> void: get_tree().quit())


func show_level_select() -> void:
	clear_screen()
	var sel := LevelSelect.new()
	add_child(sel)
	current_screen = sel
	sel.level_chosen.connect(show_game)
	sel.back_pressed.connect(show_main_menu)


func show_game(level_index: int) -> void:
	clear_screen()
	var game := TDGame.new()
	add_child(game)
	current_screen = game
	game.exit_requested.connect(show_level_select)
	game.restart_requested.connect(show_game)
	game.setup(level_index)


# ---------------------------------------------------------------- dev: selftest

func _run_selftest() -> void:
	SaveGame.disable_saving()
	var tester := SelfTest.new()
	add_child(tester)
	await tester.run_all()
	var code := 0 if tester.failures.is_empty() else 1
	print("SELFTEST EXIT CODE: ", code)
	PixelArt._cache.clear()
	Sfx._sfx_cache.clear()
	Sfx._music_cache.clear()
	await get_tree().process_frame
	get_tree().quit(code)


# ---------------------------------------------------------------- dev: screenshots

func _run_shot_mode() -> void:
	SaveGame.disable_saving()
	var out_dir := "/tmp/opencode/td_shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	show_main_menu()
	await _wait_frames(25)
	await _save_shot(out_dir + "/01_menu.png")
	show_level_select()
	await _wait_frames(10)
	await _save_shot(out_dir + "/02_levels.png")
	show_game(0)
	await _wait_frames(4)
	var game: TDGame = current_screen as TDGame
	if game != null:
		game.test_place_towers(6)
		game.start_wave()
		game.speed_idx = 2
		for i in 6:
			game.spawn_enemy(["goblin", "orc", "slime"][i % 3], 1.0, 250.0 + float(i) * 180.0)
		await _wait_frames(45)
		await _save_shot(out_dir + "/03_game.png")
		if not game.towers.is_empty():
			game.select_tower_at(game.towers.keys()[0])
			print("SHOT DEBUG tower panel visible=", game.hud.tower_panel.visible, " rect=", game.hud.tower_panel.get_global_rect(), " shop=", game.hud.shop_box.get_global_rect(), " start=", game.hud.start_button.get_global_rect())
			await _wait_frames(3)
			await _save_shot(out_dir + "/04_tower.png")
		game.select_build_tower("archer")
		game.board.hover_cell = _find_buildable_near(game.board, Vector2i(6, 8))
		game.board.queue_redraw()
		await _wait_frames(3)
		await _save_shot(out_dir + "/05_build.png")
		DisplayServer.window_set_size(Vector2i(1280, 720))
		await _wait_frames(8)
		await _save_shot(out_dir + "/06_aspect.png")
		game.hud.show_end(true)
		await _wait_frames(3)
		await _save_shot(out_dir + "/07_end.png")
	show_game(5)
	await _wait_frames(6)
	await _save_shot(out_dir + "/08_desert.png")
	show_game(6)
	await _wait_frames(6)
	await _save_shot(out_dir + "/09_ice.png")
	print("SHOT MODE DONE")
	get_tree().quit()


func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find_buildable_near(board: TDBoard, cell: Vector2i) -> Vector2i:
	for radius in range(0, 6):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var c := cell + Vector2i(dx, dy)
				if board.can_place(c):
					return c
	return Vector2i(-1, -1)


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())
