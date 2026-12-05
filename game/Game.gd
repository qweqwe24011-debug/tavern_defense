class_name TDGame
extends Node2D
## Gameplay controller: waves, economy, towers, enemies, projectiles, input.

signal exit_requested
signal restart_requested(level_index: int)

const SPEED_STEPS := [1.0, 2.0, 3.0]

var level_index := 0
var level: Dictionary
var board: TDBoard
var hud: HUD
var particles: TDParticles
var enemies_root: Node2D
var towers_root: Node2D
var projectiles_root: Node2D

var gold := 0
var lives := 20
var wave_index := 0
var waves: Array = []
var wave_active := false
var spawn_queue: Array = []
var wave_time := 0.0
var game_over := false
var victory := false
var build_tower_id := ""
var selected_tower: TDTower = null
var speed_idx := 0
var paused := false
var towers: Dictionary = {}
var enemies: Array = []
var projectiles: Array = []
var total_kills := 0
var total_leaks := 0
var total_shots := 0
var test_mode := false


func setup(idx: int, test := false) -> void:
	test_mode = test
	level_index = idx
	level = GameData.LEVELS[idx]
	waves = GameData.build_waves(idx)
	gold = GameData.start_gold(idx)
	lives = int(level["lives"])

	board = TDBoard.new()
	board.level_index = idx
	add_child(board)
	board.setup()
	board.occupied = towers

	particles = TDParticles.new()
	particles.z_index = 5
	add_child(particles)

	enemies_root = Node2D.new()
	enemies_root.name = "Enemies"
	add_child(enemies_root)
	towers_root = Node2D.new()
	towers_root.name = "Towers"
	add_child(towers_root)
	projectiles_root = Node2D.new()
	projectiles_root.name = "Projectiles"
	add_child(projectiles_root)

	hud = HUD.new()
	add_child(hud)
	hud.setup(self)
	hud.set_level_name("УРОВЕНЬ %d · %s" % [idx + 1, level["name"]])
	_refresh_hud()

	if not test_mode:
		Sfx.play_music("battle")


func _process(delta: float) -> void:
	if paused or game_over:
		return
	step(delta * SPEED_STEPS[speed_idx])


## One simulation tick. Called by _process in game, directly by the self-test.
func step(dt: float) -> void:
	if game_over:
		return
	if wave_active:
		wave_time += dt
		while not spawn_queue.is_empty() and float(spawn_queue[0]["t"]) <= wave_time:
			var s: Dictionary = spawn_queue.pop_front()
			spawn_enemy(String(s["type"]), float(s["hp_mult"]))
		for e in enemies.duplicate():
			if is_instance_valid(e) and not e.dead:
				e.step(dt)
		for p in projectiles.duplicate():
			if is_instance_valid(p):
				p.step(dt)
		projectiles = projectiles.filter(func(p) -> bool: return is_instance_valid(p) and p.alive)
		_update_auras()
		for t in towers.values():
			if is_instance_valid(t):
				t.step(dt)
		particles.step(dt)
		if spawn_queue.is_empty() and enemies.is_empty() and not game_over:
			_finish_wave()
	else:
		particles.step(dt)


# ---------------------------------------------------------------- waves

func can_start_wave() -> bool:
	return not wave_active and not game_over and wave_index < waves.size()


func start_wave() -> void:
	if not can_start_wave():
		return
	wave_index += 1
	wave_active = true
	wave_time = 0.0
	spawn_queue.clear()
	var groups: Array = waves[wave_index - 1]["groups"]
	for g in groups:
		var t0 := float(g["delay"])
		for i in int(g["count"]):
			spawn_queue.append({
				"t": t0 + float(i) * float(g["interval"]),
				"type": g["type"],
				"hp_mult": g["hp_mult"],
			})
	spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	Sfx.play("wave")
	_refresh_hud()


func _finish_wave() -> void:
	wave_active = false
	add_gold(GameData.wave_bonus(level_index, wave_index))
	if wave_index >= waves.size():
		_win()
	else:
		_refresh_hud()


func _win() -> void:
	game_over = true
	victory = true
	if not test_mode:
		SaveGame.complete_level(level_index)
		Sfx.play("victory")
	if hud != null:
		hud.show_end(true)


func _defeat() -> void:
	game_over = true
	victory = false
	if not test_mode:
		Sfx.play("defeat")
	if hud != null:
		hud.show_end(false)


# ---------------------------------------------------------------- units

func spawn_enemy(type_id: String, hp_mult: float, start_distance: float = 0.0) -> TDEnemy:
	var e := TDEnemy.new()
	enemies_root.add_child(e)
	e.setup(self, type_id, hp_mult, start_distance)
	enemies.append(e)
	return e


func on_enemy_killed(e: TDEnemy) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)
	total_kills += 1
	add_gold(e.gold_reward)
	particles.burst(e.position, Color(1.0, 0.85, 0.35), 8, 170.0)
	if e.etype == "slime" and not e.is_mini:
		for i in 2:
			var m := spawn_enemy("mini", e.hp_mult * 0.5, maxf(0.0, e.distance - 8.0 - float(i) * 10.0))
			m.is_mini = true
			m.gold_reward = 2
	if e.boss:
		particles.burst(e.position, Color(1.0, 0.4, 0.2), 30, 280.0)
		Sfx.play("explosion")
	e.queue_free()


func on_enemy_leaked(e: TDEnemy) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)
	total_leaks += 1
	lives -= e.lives_cost
	Sfx.play("leak")
	particles.burst(e.position, Color(0.9, 0.2, 0.2), 10, 180.0)
	e.queue_free()
	if lives <= 0:
		lives = 0
		_refresh_hud()
		_defeat()
	else:
		_refresh_hud()


func find_target(pos: Vector2, radius: float) -> TDEnemy:
	var best: TDEnemy = null
	var best_distance := -1.0
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if pos.distance_to(e.position) <= radius + e.radius and e.distance > best_distance:
			best = e
			best_distance = e.distance
	return best


func damage_area(pos: Vector2, dmg: float, radius: float, damage_type: int) -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead and e.position.distance_to(pos) <= radius + e.radius:
			e.take_damage(dmg, damage_type)


func apply_area_dot(pos: Vector2, radius: float, dps: float, duration: float, color: Color) -> void:
	for e in enemies:
		if is_instance_valid(e) and not e.dead and e.position.distance_to(pos) <= radius + e.radius:
			e.apply_dot(dps, duration, color)


func tower_unlocked(id: String) -> bool:
	if test_mode:
		return true
	var t := GameData.get_tower(id)
	return int(t.get("unlock", 1)) <= SaveGame.unlocked_levels


func spawn_projectile(tower: TDTower, target: TDEnemy) -> void:
	total_shots += 1
	var p := TDProjectile.new()
	projectiles_root.add_child(p)
	p.setup(self, tower, target)
	p.position = tower.position + Vector2(0, -18)
	projectiles.append(p)
	match String(tower.data["projectile"]):
		"arrow":
			Sfx.play("arrow")
		"shell":
			Sfx.play("cannon")
		"frost":
			Sfx.play("frost")
		"magic":
			Sfx.play("magic")
		"poison":
			Sfx.play("frost")
		"chain":
			Sfx.play("magic")
		"flame":
			Sfx.play("cannon")
		"holy":
			Sfx.play("upgrade")


func _update_auras() -> void:
	for t in towers.values():
		if is_instance_valid(t):
			t.aura_mult = 1.0
	for t in towers.values():
		if not is_instance_valid(t) or t.data["kind"] != "aura":
			continue
		var buff := GameData.tavern_buff(t.level)
		for other in towers.values():
			if other == t or not is_instance_valid(other) or other.data["kind"] == "aura":
				continue
			if other.position.distance_to(t.position) <= t.get_range():
				other.aura_mult = maxf(other.aura_mult, 1.0 + buff)


# ---------------------------------------------------------------- economy / building

func add_gold(amount: int) -> void:
	gold += amount
	if hud != null:
		hud.update_resources(gold, lives)


func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	if hud != null:
		hud.update_resources(gold, lives)
	return true


func select_build_tower(id: String) -> void:
	if not tower_unlocked(id):
		Sfx.play("deny")
		return
	build_tower_id = "" if build_tower_id == id else id
	_deselect_tower()
	if hud != null:
		hud.set_build_selection(build_tower_id)
		hud.hide_tower_panel()
	_update_build_highlight()
	Sfx.play("click")


func _update_build_highlight() -> void:
	if board == null:
		return
	board.highlight_build = build_tower_id != ""
	board.build_range = float(GameData.get_tower(build_tower_id).get("range", 0.0)) if build_tower_id != "" else 0.0
	if build_tower_id == "":
		board.hover_cell = Vector2i(-1, -1)
	board.queue_redraw()


func try_build(cell: Vector2i) -> bool:
	if build_tower_id == "":
		return false
	if towers.has(cell) or not board.is_buildable(cell):
		Sfx.play("deny")
		return false
	var data := GameData.get_tower(build_tower_id)
	if not spend_gold(int(data["cost"])):
		Sfx.play("deny")
		return false
	var t := TDTower.new()
	towers_root.add_child(t)
	t.setup(self, build_tower_id, cell)
	towers[cell] = t
	board.remove_deco(cell)
	particles.burst(t.position, Color(1.0, 0.9, 0.5), 10, 140.0)
	Sfx.play("build")
	return true


func select_tower_at(cell: Vector2i) -> void:
	if towers.has(cell):
		_deselect_tower()
		selected_tower = towers[cell]
		selected_tower.selected = true
		selected_tower.queue_redraw()
		build_tower_id = ""
		_update_build_highlight()
		if hud != null:
			hud.set_build_selection("")
			hud.show_tower_panel(selected_tower)
	else:
		_deselect_tower()
		if hud != null:
			hud.hide_tower_panel()


func _deselect_tower() -> void:
	if selected_tower != null and is_instance_valid(selected_tower):
		selected_tower.selected = false
		selected_tower.queue_redraw()
	selected_tower = null


func upgrade_selected() -> void:
	if selected_tower == null or not is_instance_valid(selected_tower):
		return
	if selected_tower.upgrade():
		Sfx.play("upgrade")
		hud.show_tower_panel(selected_tower)
		hud.update_resources(gold, lives)
	else:
		Sfx.play("deny")


func sell_selected() -> void:
	if selected_tower == null or not is_instance_valid(selected_tower):
		return
	var t := selected_tower
	add_gold(t.sell_value())
	towers.erase(t.cell)
	particles.burst(t.position, Color(1.0, 0.8, 0.3), 10, 140.0)
	t.queue_free()
	selected_tower = null
	hud.hide_tower_panel()
	Sfx.play("sell")


# ---------------------------------------------------------------- controls

func cycle_speed() -> void:
	speed_idx = (speed_idx + 1) % SPEED_STEPS.size()
	if hud != null:
		hud.update_speed(SPEED_STEPS[speed_idx])


func toggle_pause() -> void:
	paused = not paused
	if hud != null:
		hud.set_paused(paused)


func request_exit() -> void:
	exit_requested.emit()


func request_restart() -> void:
	restart_requested.emit(level_index)


func _refresh_hud() -> void:
	if hud == null:
		return
	hud.update_resources(gold, lives)
	hud.update_wave(wave_index, waves.size())
	hud.set_start_enabled(can_start_wave())
	hud.update_speed(SPEED_STEPS[speed_idx])


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if event is InputEventMouseMotion and build_tower_id != "":
		board.hover_cell = board.cell_at(get_global_mouse_position())
		board.queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var cell := board.cell_at(get_global_mouse_position())
			if towers.has(cell):
				select_tower_at(cell)
			elif build_tower_id != "":
				try_build(cell)
			else:
				_deselect_tower()
				hud.hide_tower_panel()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			build_tower_id = ""
			hud.set_build_selection("")
			_deselect_tower()
			hud.hide_tower_panel()
			_update_build_highlight()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
				var idx := int(event.keycode) - int(KEY_1)
				if event.keycode == KEY_0:
					idx = 9
				select_build_tower(String(GameData.TOWERS[idx]["id"]))
			KEY_ESCAPE:
				build_tower_id = ""
				hud.set_build_selection("")
				_deselect_tower()
				hud.hide_tower_panel()
				_update_build_highlight()
			KEY_SPACE:
				toggle_pause()
			KEY_TAB:
				cycle_speed()
			KEY_ENTER, KEY_KP_ENTER:
				start_wave()


# ---------------------------------------------------------------- test helpers

func test_place_towers(count: int) -> int:
	gold = 100000
	var placed := 0
	var ids := ["archer", "cannon", "frost", "mage", "tavern", "ballista", "poison", "lightning", "flame", "holy"]
	for i in count:
		var d := board.total_length * (float(i) + 0.5) / float(count)
		var p := board.point_at(d)
		var best_cell := Vector2i(-1, -1)
		var best_dist := 1.0e20
		for r in GameData.GRID_H:
			for c in GameData.GRID_W:
				var cell := Vector2i(c, r)
				if towers.has(cell) or not board.is_buildable(cell):
					continue
				var dist := board.cell_center(cell).distance_to(p)
				if dist < best_dist:
					best_dist = dist
					best_cell = cell
		if best_cell.x >= 0:
			build_tower_id = ids[placed % ids.size()]
			if try_build(best_cell):
				placed += 1
	gold = GameData.start_gold(level_index)
	return placed
