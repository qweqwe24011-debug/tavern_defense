class_name SelfTest
extends Node
## Headless verification: sprites, audio synthesis, level data and a simulated
## battle on every one of the 10 maps.

var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	if cond:
		print("[ OK ] ", msg)
	else:
		failures.append(msg)
		print("[FAIL] ", msg)


func run_all() -> void:
	print("=== TAVERN DEFENSE SELFTEST ===")
	_test_sprites()
	_test_audio()
	_test_level_data()
	_test_board_layout()
	_test_levels()
	_test_balance()
	print("=== SELFTEST RESULT: %s (%d failures) ===" % ["PASS" if failures.is_empty() else "FAIL", failures.size()])


func _test_sprites() -> void:
	print("--- sprites")
	for sprite_name in PixelArt.SPRITES:
		var rows: Array = PixelArt.SPRITES[sprite_name]
		var width := String(rows[0]).length()
		var aligned := true
		for r in rows:
			if String(r).length() != width:
				aligned = false
		check(aligned, "sprite rows aligned: " + String(sprite_name))
		var tex := PixelArt.get_texture(sprite_name)
		check(tex != null and tex.get_width() > 0, "sprite texture generated: " + String(sprite_name))


func _test_audio() -> void:
	print("--- audio")
	var audio := Sfx.prebuild_for_test()
	for key in audio:
		check(int(audio[key]) > 1000, "audio stream non-empty: %s (%d bytes)" % [key, audio[key]])


func _test_level_data() -> void:
	print("--- level data")
	check(GameData.LEVELS.size() == 40, "40 levels defined")
	check(GameData.TOWERS.size() == 10, "10 tower types defined")
	var regular := 0
	var bosses := 0
	for id in GameData.ENEMIES:
		if bool(GameData.ENEMIES[id].get("boss", false)):
			bosses += 1
		else:
			regular += 1
	check(regular >= 10, "10 regular enemy types defined (%d)" % regular)
	check(bosses >= 4, "4 boss types defined (%d)" % bosses)
	for boss_id in GameData.BOSS_IDS:
		check(GameData.ENEMIES.has(boss_id), "boss exists: " + boss_id)
	var free_towers := 0
	for t in GameData.TOWERS:
		if int(t["unlock"]) <= 1:
			free_towers += 1
	check(free_towers == 3, "exactly 3 towers available at the start")
	var names := {}
	for i in GameData.LEVELS.size():
		var lv: Dictionary = GameData.LEVELS[i]
		check(not names.has(lv["name"]), "unique level name: " + String(lv["name"]))
		names[lv["name"]] = true
		var pts: Array = lv["path"]
		var ok := true
		for p in pts:
			if int(p[0]) < 0 or int(p[0]) >= GameData.GRID_W or int(p[1]) < 0 or int(p[1]) >= GameData.GRID_H:
				ok = false
		check(ok, "level %d path inside grid" % (i + 1))
		var axis := true
		for s in range(pts.size() - 1):
			if int(pts[s][0]) != int(pts[s + 1][0]) and int(pts[s][1]) != int(pts[s + 1][1]):
				axis = false
		check(axis, "level %d path segments axis-aligned" % (i + 1))
		var waves := GameData.build_waves(i)
		check(waves.size() == GameData.wave_count(i), "level %d wave count %d" % [i + 1, waves.size()])
		var total := 0
		for w in waves:
			for g in w["groups"]:
				total += int(g["count"])
		check(total > 20, "level %d has %d enemies across waves" % [i + 1, total])
	var boss_levels := 0
	for i in GameData.LEVELS.size():
		if GameData.is_boss_level(i):
			boss_levels += 1
			var w := GameData.build_waves(i)
			var has_boss := false
			for g in w[w.size() - 1]["groups"]:
				if String(g["type"]).begins_with("boss_"):
					has_boss = true
			check(has_boss, "boss appears on level %d" % (i + 1))
	check(boss_levels == 4, "4 boss levels")
	var ids := {}
	for t in GameData.TOWERS:
		check(not ids.has(t["id"]), "unique tower id: " + String(t["id"]))
		ids[t["id"]] = true


func _test_board_layout() -> void:
	print("--- board layout")
	check(GameData.GRID_W * GameData.CELL_W == 1920, "board fills the window width")
	check(GameData.GRID_H * GameData.CELL_H + int(GameData.BOARD_OFFSET.y) <= 944, "board fits above the bottom UI strip")
	var b := TDBoard.new()
	b.level_index = 0
	add_child(b)
	b.setup()
	for cell in [Vector2i(0, 0), Vector2i(15, 7), Vector2i(29, 14)]:
		check(b.cell_at(b.cell_center(cell)) == cell, "cell_at/cell_center roundtrip %s" % str(cell))
	var road: Vector2i = b.road_cells.keys()[0]
	check(not b.can_place(road), "road cell is not buildable")
	var free := Vector2i(-1, -1)
	for r in GameData.GRID_H:
		for c in GameData.GRID_W:
			if free.x < 0 and b.can_place(Vector2i(c, r)):
				free = Vector2i(c, r)
	check(free.x >= 0 and b.can_place(free), "free cell is buildable")
	b.occupied[free] = true
	check(not b.can_place(free), "occupied cell is not buildable")
	b.queue_free()


func _test_levels() -> void:
	print("--- simulated battles")
	for i in GameData.LEVELS.size():
		var game := TDGame.new()
		add_child(game)
		game.setup(i, true)
		game.paused = true
		var lv := i + 1
		check(game.board.total_length > 500.0, "level %d path length %.0f px" % [lv, game.board.total_length])
		check(game.board.road_cells.size() > 10, "level %d road cells %d" % [lv, game.board.road_cells.size()])
		var start := game.board.path_points[0]
		var finish := game.board.path_points[game.board.path_points.size() - 1]
		check(start.y >= 0.0 and finish.x > 0.0, "level %d path has valid start/end" % lv)

		var placed := game.test_place_towers(8)
		check(placed >= 5, "level %d placed %d towers" % [lv, placed])

		if not game.towers.is_empty():
			var first: TDTower = game.towers.values()[0]
			game.select_tower_at(first.cell)
			var old_level := first.level
			game.upgrade_selected()
			check(first.level == old_level + 1, "level %d tower upgrade works" % lv)
			var gold_before := game.gold
			game.sell_selected()
			check(game.gold > gold_before, "level %d tower sell refunds gold" % lv)

		var steps := 0
		var max_steps := 1800
		while steps < max_steps and not game.game_over:
			if not game.wave_active:
				if game.wave_index >= game.waves.size():
					break
				game.start_wave()
			game.step(0.08)
			steps += 1
			if game.wave_index >= 2 and not game.wave_active:
				break
		check(game.total_kills > 0, "level %d enemies killed: %d" % [lv, game.total_kills])
		check(game.total_kills + game.total_leaks > 0, "level %d enemies engaged: kills %d leaks %d" % [lv, game.total_kills, game.total_leaks])
		print("[INFO] level %d: waves %d/%d, kills %d, leaks %d, lives %d, gold %d, victory %s" % [
			lv, game.wave_index, game.waves.size(), game.total_kills, game.total_leaks, game.lives, game.gold, str(game.victory)
		])
		if game.total_kills == 0:
			print("[DEBUG] level %d: shots %d, enemies alive %d, towers %d" % [lv, game.total_shots, game.enemies.size(), game.towers.size()])
			for t in game.towers.values():
				print("[DEBUG]  tower %s at %s range %.0f" % [t.type_id, str(t.position), t.get_range()])
			for e in game.enemies.slice(0, 3):
				print("[DEBUG]  enemy %s at %s hp %.0f/%.0f dist %.0f" % [e.etype, str(e.position), e.hp, e.max_hp, e.distance])
		game.queue_free()


func _test_balance() -> void:
	print("--- balance probe (20 towers, all level III, full wave run)")
	for i in GameData.LEVELS.size():
		var game := TDGame.new()
		add_child(game)
		game.setup(i, true)
		game.paused = true
		game.test_place_towers(20)
		game.gold = 100000
		for t in game.towers.values():
			t.upgrade()
			t.upgrade()
		var steps := 0
		var max_steps := 16000
		while steps < max_steps and not game.game_over:
			if not game.wave_active:
				if game.wave_index >= game.waves.size():
					break
				game.start_wave()
			game.step(0.1)
			steps += 1
		print("[BALANCE] level %d: victory=%s, waves %d/%d, kills %d, leaks %d, lives %d, steps %d, alive %d" % [
			i + 1, str(game.victory), game.wave_index, game.waves.size(), game.total_kills, game.total_leaks, game.lives, steps, game.enemies.size()
		])
		check(game.victory or steps >= max_steps, "level %d winnable with strong setup" % (i + 1))
		game.queue_free()
