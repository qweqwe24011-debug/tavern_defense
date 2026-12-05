class_name LevelSelect
extends Control
## Campaign map: 4 pages x 10 level cards with locks and completion marks.

signal level_chosen(index: int)
signal back_pressed

const PAGE_SIZE := 10

var time := 0.0
var page := 0
var pages := 0
var grid: GridContainer
var page_label: Label
var prev_button: Button
var next_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pages = int(ceil(float(GameData.LEVELS.size()) / float(PAGE_SIZE)))
	page = clampi((SaveGame.unlocked_levels - 1) / PAGE_SIZE, 0, pages - 1)
	_build_ui()
	_rebuild_page()


func _build_ui() -> void:
	var title := UiKit.label("ВЫБЕРИ УРОВЕНЬ", 64, UiKit.C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 50)
	title.size = Vector2(1920, 90)
	add_child(title)

	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.position = Vector2(74, 330)
	grid.size = Vector2(1772, 318)
	add_child(grid)

	prev_button = UiKit.button("<", 40, Vector2(84, 84))
	prev_button.position = Vector2(760, 790)
	prev_button.pressed.connect(func() -> void: _turn_page(-1))
	add_child(prev_button)

	next_button = UiKit.button(">", 40, Vector2(84, 84))
	next_button.position = Vector2(1076, 790)
	next_button.pressed.connect(func() -> void: _turn_page(1))
	add_child(next_button)

	page_label = UiKit.label("", 28, UiKit.C_DIM)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.position = Vector2(0, 810)
	page_label.size = Vector2(1920, 40)
	add_child(page_label)

	var back := UiKit.button("НАЗАД", 30, Vector2(180, 70))
	back.position = Vector2(24, 975)
	back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(back)


func _turn_page(delta: int) -> void:
	var next := clampi(page + delta, 0, pages - 1)
	if next == page:
		return
	page = next
	Sfx.play("click")
	_rebuild_page()


func _rebuild_page() -> void:
	for child in grid.get_children():
		child.queue_free()
	for i in PAGE_SIZE:
		var index := page * PAGE_SIZE + i
		if index >= GameData.LEVELS.size():
			var filler := Control.new()
			filler.custom_minimum_size = Vector2(340, 150)
			grid.add_child(filler)
			continue
		grid.add_child(_make_card(index))
	page_label.text = "СТРАНИЦА %d / %d" % [page + 1, pages]
	prev_button.disabled = page <= 0
	next_button.disabled = page >= pages - 1


func _make_card(index: int) -> Control:
	var unlocked := SaveGame.is_unlocked(index)
	var done := SaveGame.is_completed(index)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 150)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP if unlocked else Control.MOUSE_FILTER_IGNORE
	var border := UiKit.C_BORDER
	var bg := Color("#2e2318")
	if not unlocked:
		bg = Color("#1e1710")
		border = Color("#4a3c28")
	elif done:
		border = UiKit.C_GREEN
	panel.add_theme_stylebox_override("panel", UiKit.panel_style(bg, border, 4, 12))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)

	var num_color := UiKit.C_GOLD if unlocked else UiKit.C_DIM
	var num := UiKit.label("УРОВЕНЬ %d" % (index + 1), 22, num_color)
	vb.add_child(num)

	var name_color := UiKit.C_TEXT if unlocked else UiKit.C_DIM
	var nm := UiKit.label(GameData.LEVELS[index]["name"], 26, name_color)
	vb.add_child(nm)

	var status := UiKit.label("", 20, UiKit.C_DIM)
	if not unlocked:
		status.text = "ЗАКРЫТО"
	elif done:
		status.text = "ПРОЙДЕН"
		status.add_theme_color_override("font_color", UiKit.C_GREEN)
	else:
		status.text = "ИГРАТЬ"
		status.add_theme_color_override("font_color", UiKit.C_BLUE)
	vb.add_child(status)

	if unlocked:
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				level_chosen.emit(index)
		)
		panel.mouse_entered.connect(func() -> void:
			panel.add_theme_stylebox_override("panel", UiKit.panel_style(Color("#3e2f1e"), UiKit.C_GOLD, 4, 12))
		)
		panel.mouse_exited.connect(func() -> void:
			panel.add_theme_stylebox_override("panel", UiKit.panel_style(bg, border, 4, 12))
		)
	return panel


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_turn_page(-1)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_turn_page(1)
			accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT:
			_turn_page(-1)
		elif event.keycode == KEY_RIGHT:
			_turn_page(1)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a140e"))
	for i in 120:
		var x := PixelArt.hash01(i, 1, 17) * size.x
		var y := PixelArt.hash01(i, 2, 17) * size.y
		var a := 0.04 + 0.04 * sin(time + float(i))
		draw_rect(Rect2(x, y, 4, 4), Color(0.75, 0.6, 0.4, a))
