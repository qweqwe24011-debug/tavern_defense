class_name HUD
extends CanvasLayer
## In-game interface: resources bar, tower shop, wave controls, tower panel.

var game
var root: Control
var gold_label: Label
var lives_label: Label
var wave_label: Label
var level_label: Label
var start_button: Button
var speed_button: Button
var pause_button: Button
var shop_box: GridContainer
var shop_buttons: Dictionary = {}
var tower_panel: PanelContainer
var tp_name: Label
var tp_stats: Label
var tp_level: Label
var upgrade_button: Button
var sell_button: Button
var end_overlay: Control
var end_title: Label
var end_sub: Label

var _shop_normal: StyleBoxFlat
var _shop_selected: StyleBoxFlat


func setup(g) -> void:
	game = g
	layer = 20
	root = Control.new()
	root.name = "HUDRoot"
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shop_normal = UiKit.panel_style(Color("#3e2f1e"), UiKit.C_BORDER, 3, 10)
	_shop_selected = UiKit.panel_style(Color("#55402a"), UiKit.C_GOLD, 5, 10)
	_build_topbar()
	_build_shop()
	_build_start_button()
	_build_tower_panel()
	_build_end_overlay()


# ---------------------------------------------------------------- construction

func _build_topbar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.C_PANEL, UiKit.C_BORDER, 4, 12))
	root.add_child(bar)
	bar.position = Vector2.ZERO
	bar.size = Vector2(1920, 96)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 28)
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(hb)

	level_label = UiKit.label("УРОВЕНЬ", 30, UiKit.C_GOLD)
	hb.add_child(level_label)
	gold_label = UiKit.label("ЗОЛОТО 0", 30, UiKit.C_GOLD)
	hb.add_child(gold_label)
	lives_label = UiKit.label("ЖИЗНИ 20", 30, UiKit.C_RED)
	hb.add_child(lives_label)
	wave_label = UiKit.label("ВОЛНА 0/0", 30, UiKit.C_TEXT)
	hb.add_child(wave_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(spacer)

	speed_button = UiKit.button("x1", 30, Vector2(90, 56))
	speed_button.pressed.connect(func() -> void: game.cycle_speed())
	hb.add_child(speed_button)

	pause_button = UiKit.button("II", 30, Vector2(80, 56))
	pause_button.pressed.connect(func() -> void: game.toggle_pause())
	hb.add_child(pause_button)

	var menu_button := UiKit.button("МЕНЮ", 28, Vector2(130, 56))
	menu_button.pressed.connect(func() -> void: game.request_exit())
	hb.add_child(menu_button)


func _build_shop() -> void:
	var shop := PanelContainer.new()
	shop.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.12, 0.08, 0.04, 0.92), UiKit.C_BORDER, 4, 10))
	root.add_child(shop)
	shop.position = Vector2(14, 914)
	shop.size = Vector2(1420, 156)
	shop.mouse_filter = Control.MOUSE_FILTER_STOP

	shop_box = GridContainer.new()
	shop_box.columns = 5
	shop_box.add_theme_constant_override("h_separation", 8)
	shop_box.add_theme_constant_override("v_separation", 4)
	shop.add_child(shop_box)

	for i in GameData.TOWERS.size():
		var t: Dictionary = GameData.TOWERS[i]
		var b := UiKit.button("", 19, Vector2(272, 66))
		var icon_tex := PixelArt.get_override_texture(t["id"])
		b.icon = icon_tex if icon_tex != null else PixelArt.get_texture(t["id"])
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if icon_tex != null else CanvasItem.TEXTURE_FILTER_NEAREST
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
		b.tooltip_text = String(t["desc"])
		var tid: String = t["id"]
		b.pressed.connect(func() -> void: game.select_build_tower(tid))
		shop_box.add_child(b)
		shop_buttons[tid] = b


func _build_start_button() -> void:
	start_button = UiKit.button("НАЧАТЬ ВОЛНУ", 30, Vector2(340, 76))
	start_button.pressed.connect(func() -> void: game.start_wave())
	root.add_child(start_button)
	start_button.position = Vector2(1440, 952)
	start_button.size = Vector2(464, 76)


func _build_tower_panel() -> void:
	tower_panel = PanelContainer.new()
	tower_panel.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.12, 0.08, 0.04, 0.95), UiKit.C_GOLD, 4, 18))
	root.add_child(tower_panel)
	tower_panel.position = Vector2(1488, 320)
	tower_panel.size = Vector2(416, 470)
	tower_panel.visible = false

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	tower_panel.add_child(vb)

	tp_name = UiKit.label("Лучник", 32, UiKit.C_GOLD)
	vb.add_child(tp_name)
	tp_level = UiKit.label("Уровень I", 24, UiKit.C_BLUE)
	vb.add_child(tp_level)
	tp_stats = UiKit.label("", 20)
	vb.add_child(tp_stats)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)

	upgrade_button = UiKit.button("УЛУЧШИТЬ", 22, Vector2(340, 58))
	upgrade_button.pressed.connect(func() -> void: game.upgrade_selected())
	vb.add_child(upgrade_button)

	sell_button = UiKit.button("ПРОДАТЬ", 22, Vector2(340, 58))
	sell_button.pressed.connect(func() -> void: game.sell_selected())
	vb.add_child(sell_button)


func _build_end_overlay() -> void:
	end_overlay = Control.new()
	root.add_child(end_overlay)
	end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_overlay.visible = false
	end_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.68)
	end_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP

	var center := CenterContainer.new()
	end_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.C_PANEL, UiKit.C_GOLD, 6, 40))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	end_title = UiKit.label("ПОБЕДА!", 72, UiKit.C_GOLD)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(end_title)
	end_sub = UiKit.label("", 28)
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(end_sub)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)

	var retry := UiKit.button("ЗАНОВО", 28, Vector2(220, 70))
	retry.pressed.connect(func() -> void: game.request_restart())
	hb.add_child(retry)

	var menu := UiKit.button("В МЕНЮ", 28, Vector2(220, 70))
	menu.pressed.connect(func() -> void: game.request_exit())
	hb.add_child(menu)


# ---------------------------------------------------------------- updates

func update_resources(gold: int, lives: int) -> void:
	gold_label.text = "ЗОЛОТО %d" % gold
	lives_label.text = "ЖИЗНИ %d" % maxi(lives, 0)
	for i in GameData.TOWERS.size():
		var t: Dictionary = GameData.TOWERS[i]
		var b: Button = shop_buttons.get(t["id"])
		if b == null:
			continue
		var key := str((i + 1) % 10)
		var unlocked: bool = game == null or game.tower_unlocked(t["id"])
		b.disabled = not unlocked
		if unlocked:
			b.text = "%s %s\n%d" % [key, t["name"], t["cost"]]
			var affordable := gold >= int(t["cost"])
			b.modulate = Color(1, 1, 1, 1) if affordable else Color(0.55, 0.55, 0.6, 0.75)
		else:
			b.text = "%s %s\nУР %d" % [key, t["name"], int(t["unlock"])]
			b.modulate = Color(0.5, 0.5, 0.55, 0.8)


func update_wave(current: int, total: int) -> void:
	wave_label.text = "ВОЛНА %d/%d" % [current, total]


func set_level_name(text: String) -> void:
	level_label.text = text


func set_start_enabled(enabled: bool) -> void:
	start_button.disabled = not enabled
	start_button.text = "НАЧАТЬ ВОЛНУ" if enabled else "ВОЛНА ИДЁТ..."


func update_speed(mult: float) -> void:
	speed_button.text = "x%d" % int(mult)


func set_paused(paused: bool) -> void:
	pause_button.text = ">" if paused else "II"


func set_build_selection(id: String) -> void:
	for tid in shop_buttons:
		var b: Button = shop_buttons[tid]
		b.add_theme_stylebox_override("normal", _shop_selected if tid == id else _shop_normal)


func show_tower_panel(tower) -> void:
	tower_panel.visible = true
	var data: Dictionary = tower.data
	tp_name.text = data["name"]
	tp_level.text = "Уровень %s" % GameData.ROMAN[tower.level - 1]
	if data["kind"] == "aura":
		tp_stats.text = "Аура +%d%% · +%d зол/2с\nРадиус %d" % [int(GameData.tavern_buff(tower.level) * 100), tower.level, int(tower.get_range())]
	else:
		tp_stats.text = "Урон %d · Радиус %d\nСкорость %.2f/сек" % [int(tower.get_damage()), int(tower.get_range()), tower.get_rate()]
	if tower.level >= GameData.MAX_TOWER_LEVEL:
		upgrade_button.text = "МАКС. УРОВЕНЬ"
		upgrade_button.disabled = true
	else:
		upgrade_button.text = "УЛУЧШИТЬ (%d)" % GameData.tower_upgrade_cost(data, tower.level)
		upgrade_button.disabled = false
	sell_button.text = "ПРОДАТЬ (+%d)" % tower.sell_value()
	sell_button.disabled = false



func hide_tower_panel() -> void:
	tower_panel.visible = false


func show_end(victory: bool) -> void:
	end_overlay.visible = true
	if victory:
		end_title.text = "ПОБЕДА!"
		end_title.add_theme_color_override("font_color", UiKit.C_GOLD)
		end_sub.text = "Таверна спасена! Уровень пройден."
	else:
		end_title.text = "ПОРАЖЕНИЕ"
		end_title.add_theme_color_override("font_color", UiKit.C_RED)
		end_sub.text = "Таверна разрушена... Попробуй ещё раз."
