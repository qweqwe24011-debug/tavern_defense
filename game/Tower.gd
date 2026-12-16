class_name TDTower
extends Node2D
## A placed tower: attacks enemies or supports nearby towers (tavern aura).

var game
var type_id := ""
var data: Dictionary = {}
var level := 1
var cell := Vector2i.ZERO
var invested := 0
var cooldown := 0.0
var aura_mult := 1.0
var gold_timer := 2.0
var selected := false


func setup(game_ref, type_id_: String, cell_: Vector2i) -> void:
	game = game_ref
	type_id = type_id_
	cell = cell_
	data = GameData.get_tower(type_id)
	invested = int(data["cost"])
	position = game.board.cell_center(cell)
	z_index = 2
	# The Blender-rendered textures are high resolution; nearest filtering
	# would turn them into noise when scaled down. Pixel sprites stay crisp.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if PixelArt.get_override_texture(type_id) != null else CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func get_damage() -> float:
	return GameData.tower_damage(data, level)


func get_range() -> float:
	return GameData.tower_range(data, level)


func get_rate() -> float:
	return GameData.tower_rate(data, level)


func sell_value() -> int:
	return int(float(invested) * 0.6)


func step(dt: float) -> void:
	if data["kind"] == "aura":
		gold_timer -= dt
		if gold_timer <= 0.0:
			gold_timer = 2.0
			game.add_gold(level)
			game.particles.burst(position + Vector2(0, -20), Color(1.0, 0.8, 0.3), 3, 60.0)
		return
	cooldown -= dt
	if cooldown > 0.0:
		return
	var target = game.find_target(position, get_range())
	if target == null:
		return
	cooldown = 1.0 / maxf(0.01, get_rate() * aura_mult)
	game.spawn_projectile(self, target)


func upgrade() -> bool:
	if level >= GameData.MAX_TOWER_LEVEL:
		return false
	var cost := GameData.tower_upgrade_cost(data, level)
	if not game.spend_gold(cost):
		return false
	level += 1
	invested += cost
	game.particles.burst(position, Color(1.0, 0.85, 0.35), 14, 160.0)
	queue_redraw()
	return true


func _draw() -> void:
	var over := PixelArt.get_override_texture(type_id)
	if over != null:
		var tex_size := Vector2(over.get_size())
		var k := 78.0 / tex_size.y
		var osize := tex_size * k
		PixelArt.draw_shadow(self, Vector2(0, 37), 45.0, 8.0)
		draw_texture_rect(over, Rect2(-osize * 0.5 + Vector2(0, 8), osize), false)
		_draw_marks()
		return
	var tex := PixelArt.get_texture(type_id)
	if tex == null:
		return
	var sprite_scale := maxi(1, int(min(80.0 / float(tex.get_width()), 80.0 / float(tex.get_height()))))
	var size := Vector2(tex.get_size()) * sprite_scale
	PixelArt.draw_shadow(self, Vector2(0, 37), 45.0, 8.0)
	draw_texture_rect(tex, Rect2(-size * 0.5 + Vector2(0, 6), size), false)
	_draw_marks()


func _draw_marks() -> void:
	for i in level:
		draw_rect(Rect2(Vector2(-18.0 + i * 15.0, 41.0), Vector2(10, 10)), Color(1.0, 0.8, 0.3))
	if aura_mult > 1.0 and data["kind"] != "aura":
		draw_rect(Rect2(Vector2(18, 37), Vector2(10, 10)), Color(0.6, 1.0, 0.9))
	if selected:
		draw_circle(Vector2.ZERO, get_range(), Color(1.0, 1.0, 1.0, 0.06))
		draw_arc(Vector2.ZERO, get_range(), 0.0, TAU, 72, Color(1.0, 1.0, 1.0, 0.4), 2.0)
