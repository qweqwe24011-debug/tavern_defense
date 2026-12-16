class_name TDEnemy
extends Node2D
## Follows the board path, takes damage, splits (slimes), leaks into the tavern.

var game
var etype := "goblin"
var data: Dictionary = {}
var max_hp := 10.0
var hp := 10.0
var base_speed := 80.0
var armor := 0.0
var gold_reward := 5
var lives_cost := 1
var radius := 18.0
var distance := 0.0
var slow_factor := 1.0
var slow_timer := 0.0
var dot_dps := 0.0
var dot_timer := 0.0
var dot_color := Color(0.6, 1.0, 0.5)
var dead := false
var is_mini := false
var hp_mult := 1.0
var boss := false
var sprite_scale := 3
var bob := 0.0


func setup(game_ref, type_id: String, mult: float, start_distance: float = 0.0) -> void:
	game = game_ref
	etype = type_id
	hp_mult = mult
	data = GameData.ENEMIES[etype]
	max_hp = float(data["hp"]) * hp_mult
	hp = max_hp
	base_speed = float(data["speed"])
	armor = float(data["armor"])
	gold_reward = int(round(float(data["gold"]) * (1.0 + 0.05 * float(game.level_index))))
	lives_cost = int(data["lives"])
	radius = float(data["radius"])
	sprite_scale = int(data["scale"])
	boss = bool(data.get("boss", false))
	distance = start_distance
	position = game.board.point_at(distance)
	z_index = 3
	# High-res rendered art is filtered smoothly; pixel sprites stay crisp.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if PixelArt.get_override_texture(String(data["sprite"])) != null else CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func step(dt: float) -> void:
	if dead:
		return
	if dot_timer > 0.0:
		dot_timer -= dt
		hp -= dot_dps * dt
		if hp <= 0.0:
			dead = true
			game.on_enemy_killed(self)
			return
	if slow_timer > 0.0:
		slow_timer -= dt
		if slow_timer <= 0.0:
			slow_timer = 0.0
			slow_factor = 1.0
	if slow_timer > 0.0:
		modulate = Color(0.65, 0.82, 1.0)
	elif dot_timer > 0.0:
		modulate = dot_color
	else:
		modulate = Color.WHITE
	distance += base_speed * slow_factor * dt
	bob += dt
	if distance >= game.board.total_length:
		dead = true
		game.on_enemy_leaked(self)
		return
	position = game.board.point_at(distance)
	queue_redraw()


func apply_slow(amount: float, duration: float) -> void:
	slow_factor = minf(slow_factor, clampf(1.0 - amount, 0.15, 1.0))
	slow_timer = maxf(slow_timer, duration)


func apply_dot(dps: float, duration: float, color: Color) -> void:
	if dps <= 0.0:
		return
	dot_dps = maxf(dot_dps, dps)
	dot_timer = maxf(dot_timer, duration)
	dot_color = color


func take_damage(amount: float, damage_type: int) -> void:
	if dead:
		return
	var dmg := amount
	if damage_type == 0:
		dmg = maxf(1.0, amount - armor)
	hp -= dmg
	if hp <= 0.0:
		dead = true
		game.on_enemy_killed(self)
	else:
		if game != null and game.particles != null:
			game.particles.burst(position, Color(1.0, 0.55, 0.4), 2, 90.0)
		queue_redraw()


func _draw() -> void:
	if data.is_empty():
		return
	var old_tex := PixelArt.get_texture(String(data["sprite"]))
	var over := PixelArt.get_override_texture(String(data["sprite"]))
	if old_tex == null and over == null:
		return
	var bob_off := Vector2(0, sin(bob * 9.0) * 2.0)
	var size: Vector2
	if over != null:
		var tex_size := Vector2(over.get_size())
		size = tex_size * ((radius * 3.4) / tex_size.y)
	else:
		size = Vector2(old_tex.get_size()) * sprite_scale
	var top_left := -size * 0.5 + bob_off
	PixelArt.draw_shadow(self, Vector2(0, size.y * 0.38), maxf(size.x * 0.38, radius), 6.0)
	if over != null:
		draw_texture_rect(over, Rect2(top_left, size), false)
	else:
		draw_texture_rect(old_tex, Rect2(top_left, size), false)
	var w := maxf(48.0, size.x * 0.8)
	var y := top_left.y - 16.0
	draw_rect(Rect2(Vector2(-w * 0.5 - 2.0, y - 2.0), Vector2(w + 4.0, 13.0)), Color(0.06, 0.04, 0.08, 0.9))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	var col := Color(0.35, 0.85, 0.3)
	if ratio <= 0.5:
		col = Color(0.95, 0.75, 0.2)
	if ratio <= 0.25:
		col = Color(0.9, 0.25, 0.2)
	draw_rect(Rect2(Vector2(-w * 0.5, y), Vector2(w * ratio, 9.0)), col)
	if boss:
		draw_rect(Rect2(Vector2(-w * 0.5 - 2.0, y - 2.0), Vector2(w + 4.0, 10.0)), Color(1.0, 0.8, 0.3, 0.35))
