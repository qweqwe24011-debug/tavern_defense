class_name TDParticles
extends Node2D
## Tiny square-particle system used for hits, deaths and builds.

var parts: Array = []
var gravity := 260.0


func burst(pos: Vector2, color: Color, count: int, speed: float = 150.0) -> void:
	for i in count:
		var a := randf() * TAU
		var sp := randf_range(speed * 0.3, speed)
		var life := randf_range(0.25, 0.65)
		parts.append({
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * sp + Vector2(0, -50),
			"life": life,
			"max": life,
			"color": color,
			"size": randf_range(3.0, 7.0),
		})


func step(dt: float) -> void:
	var alive_parts: Array = []
	for p in parts:
		var life: float = p["life"] - dt
		if life <= 0.0:
			continue
		var v: Vector2 = p["vel"]
		v.y += gravity * dt
		p["vel"] = v
		p["pos"] = p["pos"] + v * dt
		p["life"] = life
		alive_parts.append(p)
	parts = alive_parts
	queue_redraw()


func _draw() -> void:
	for p in parts:
		var ratio: float = clampf(p["life"] / p["max"], 0.0, 1.0)
		var c: Color = p["color"]
		c.a = ratio
		var s: float = p["size"] * (0.5 + 0.5 * ratio)
		draw_rect(Rect2(p["pos"] - Vector2(s, s) * 0.5, Vector2(s, s)), c)
