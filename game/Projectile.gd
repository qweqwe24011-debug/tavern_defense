class_name TDProjectile
extends Node2D
## Homing projectile with optional splash / slow. Simulated by TDGame.step().

var game
var target: TDEnemy
var speed := 640.0
var damage := 10.0
var damage_type := 0
var splash := 0.0
var slow := 0.0
var slow_time := 0.0
var dot_dps := 0.0
var dot_time := 0.0
var chain := 0
var kind := "arrow"
var color := Color.WHITE
var alive := true
var last_pos := Vector2.ZERO
var dir := Vector2.RIGHT


func setup(game_ref, tower: TDTower, target_: TDEnemy) -> void:
	game = game_ref
	target = target_
	var data: Dictionary = tower.data
	damage = tower.get_damage()
	damage_type = int(data["damage_type"])
	splash = float(data["splash"]) * (1.0 + 0.15 * float(tower.level - 1))
	slow = float(data["slow"])
	slow_time = float(data["slow_time"])
	dot_dps = float(data.get("dot_dps", 0.0)) * (1.0 + 0.15 * float(tower.level - 1))
	dot_time = float(data.get("dot_time", 0.0))
	chain = int(data.get("chain", 0))
	kind = String(data["projectile"])
	match kind:
		"arrow":
			color = Color("#ffd86a")
		"shell":
			color = Color("#ff9a4a")
		"frost":
			color = Color("#8ae8ff")
		"magic":
			color = Color("#8ad8ff")
		"poison":
			color = Color("#8ae84a")
		"chain":
			color = Color("#ffe04a")
		"flame":
			color = Color("#ff8a3a")
		"holy":
			color = Color("#fff2c0")
	last_pos = target_.position
	z_index = 4


func step(dt: float) -> void:
	if not alive:
		return
	if target == null or not is_instance_valid(target) or target.dead:
		var d := position.distance_to(last_pos)
		var move := speed * dt
		if d <= move:
			position = last_pos
			alive = false
			queue_free()
		else:
			dir = (last_pos - position).normalized()
			position += dir * move
		queue_redraw()
		return
	last_pos = target.position
	var to := target.position - position
	var dist := to.length()
	var move := speed * dt
	dir = to / maxf(dist, 0.001)
	if dist <= move + target.radius * 0.5:
		position = target.position
		_hit()
	else:
		position += dir * move
	queue_redraw()


func _hit() -> void:
	if splash > 0.0:
		game.damage_area(position, damage, splash, damage_type)
		if dot_dps > 0.0:
			game.apply_area_dot(position, splash, dot_dps, dot_time, _dot_color())
		game.particles.burst(position, color, 12, 220.0)
		Sfx.play("explosion")
	else:
		if target != null and is_instance_valid(target) and not target.dead:
			target.take_damage(damage, damage_type)
			if slow > 0.0:
				target.apply_slow(slow, slow_time)
			if dot_dps > 0.0:
				target.apply_dot(dot_dps, dot_time, _dot_color())
			if chain > 1:
				_chain_from(target)
		game.particles.burst(position, color, 4, 140.0)
	alive = false
	queue_free()


func _dot_color() -> Color:
	match kind:
		"flame":
			return Color(1.0, 0.75, 0.45)
		"holy":
			return Color(1.0, 0.95, 0.7)
	return Color(0.6, 1.0, 0.5)


func _chain_from(first: TDEnemy) -> void:
	var jumps := chain - 1
	var last := first
	var hit: Array = [first]
	for i in jumps:
		var next: TDEnemy = null
		var best := 1.0e20
		for e in game.enemies:
			if not is_instance_valid(e) or e.dead or hit.has(e):
				continue
			var d := last.position.distance_to(e.position)
			if d < best and d <= 160.0:
				best = d
				next = e
		if next == null:
			break
		next.take_damage(damage * 0.6, damage_type)
		if slow > 0.0:
			next.apply_slow(slow, slow_time)
		if dot_dps > 0.0:
			next.apply_dot(dot_dps, dot_time, _dot_color())
		game.particles.burst(next.position, color, 5, 150.0)
		hit.append(next)
		last = next


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	match kind:
		"arrow":
			draw_rect(Rect2(Vector2(-10, -3), Vector2(20, 6)), color)
			draw_rect(Rect2(Vector2(7, -4), Vector2(6, 8)), Color(1, 1, 1, 0.8))
		"shell":
			draw_circle(Vector2.ZERO, 10.0, color)
			draw_circle(Vector2.ZERO, 6.0, Color(1, 0.9, 0.6))
		"frost":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(9, 0), Vector2(0, 12), Vector2(-9, 0)]), color)
		"magic":
			draw_circle(Vector2.ZERO, 10.0, Color(color.r, color.g, color.b, 0.35))
			draw_circle(Vector2.ZERO, 6.0, color)
		"poison":
			draw_circle(Vector2.ZERO, 8.0, Color(color.r, color.g, color.b, 0.4))
			draw_circle(Vector2.ZERO, 7.0, color)
		"chain":
			draw_rect(Rect2(Vector2(-11, -3), Vector2(22, 6)), color)
			draw_rect(Rect2(Vector2(-3, -9), Vector2(6, 18)), color)
		"flame":
			draw_circle(Vector2.ZERO, 12.0, Color(color.r, color.g, color.b, 0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(9, 3), Vector2(0, 12), Vector2(-9, 3)]), color)
		"holy":
			draw_circle(Vector2.ZERO, 12.0, Color(color.r, color.g, color.b, 0.3))
			draw_rect(Rect2(Vector2(-3, -12), Vector2(6, 24)), color)
			draw_rect(Rect2(Vector2(-12, -3), Vector2(24, 6)), color)
		_:
			draw_circle(Vector2.ZERO, 7.0, color)
