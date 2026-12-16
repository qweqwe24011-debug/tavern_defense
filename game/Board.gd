class_name TDBoard
extends Node2D
## Procedural map: grass tiles, cobblestone road, decorations, cave and tavern.
## Also owns the path math used by enemies and the build-cell highlight.

var level_index := 0
var level: Dictionary
var theme: Dictionary
var path_points: PackedVector2Array = PackedVector2Array()
var seg_lengths: PackedFloat32Array = PackedFloat32Array()
var total_length := 0.0
var road_cells: Dictionary = {}
var decorations: Array = []

## Build highlight state, driven by TDGame.
var occupied: Dictionary = {}
var highlight_build := false
var hover_cell := Vector2i(-1, -1)
var build_range := 0.0

var _grass: Color
var _grass2: Color
var _road: Color
var _road2: Color
var _accent: Color


func setup() -> void:
	level = GameData.LEVELS[level_index]
	theme = level["theme"]
	_grass = PixelArt.color(theme["grass"])
	_grass2 = PixelArt.color(theme["grass2"])
	_road = PixelArt.color(theme["road"])
	_road2 = PixelArt.color(theme["road2"])
	_accent = PixelArt.color(theme["accent"])
	_build_path()
	_build_decorations()
	queue_redraw()


func _build_path() -> void:
	var pts: Array = level["path"]
	path_points.clear()
	for p in pts:
		path_points.append(Vector2(
			float(p[0]) * GameData.CELL_W + GameData.CELL_W * 0.5,
			float(p[1]) * GameData.CELL_H + GameData.CELL_H * 0.5
		) + GameData.BOARD_OFFSET)

	road_cells.clear()
	for i in range(pts.size() - 1):
		var a := Vector2i(int(pts[i][0]), int(pts[i][1]))
		var b := Vector2i(int(pts[i + 1][0]), int(pts[i + 1][1]))
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c := a
		road_cells[c] = true
		while c != b:
			c += step
			road_cells[c] = true

	seg_lengths.clear()
	total_length = 0.0
	for i in range(path_points.size() - 1):
		var l := path_points[i].distance_to(path_points[i + 1])
		seg_lengths.append(l)
		total_length += l


func _build_decorations() -> void:
	decorations.clear()
	for r in GameData.GRID_H:
		for c in GameData.GRID_W:
			var cell := Vector2i(c, r)
			if road_cells.has(cell):
				continue
			var h := PixelArt.hash01(c, r, 23)
			if h > 0.34:
				continue
			var kind := "tree"
			var scale := 2
			if h < 0.03:
				kind = "statue"
			elif h < 0.07:
				kind = "barrel"
			elif h < 0.11:
				kind = "fence"
			elif h < 0.18:
				kind = "rock"
			elif h < 0.26:
				kind = "mushroom"
			elif h < 0.30:
				kind = "flower"
			var ox := 12.0 + PixelArt.hash01(c, r, 31) * (GameData.CELL_W - 30)
			var oy := 12.0 + PixelArt.hash01(c, r, 37) * (GameData.CELL_H - 30)
			decorations.append({"cell": cell, "sprite": kind, "scale": scale, "offset": Vector2(ox, oy)})
			# occasional second small detail so the grass does not look bare
			if PixelArt.hash01(c, r, 41) < 0.18:
				var extra := "flower" if PixelArt.hash01(c, r, 43) < 0.5 else "mushroom"
				decorations.append({
					"cell": cell, "sprite": extra, "scale": 2,
					"offset": Vector2(8.0 + PixelArt.hash01(c, r, 45) * (GameData.CELL_W - 20), 20.0 + PixelArt.hash01(c, r, 47) * (GameData.CELL_H - 30)),
				})


func remove_deco(cell: Vector2i) -> void:
	var kept: Array = []
	for d in decorations:
		if d["cell"] != cell:
			kept.append(d)
	decorations = kept
	queue_redraw()


func point_at(distance: float) -> Vector2:
	var rem := distance
	for i in seg_lengths.size():
		if rem <= seg_lengths[i]:
			var t := rem / seg_lengths[i] if seg_lengths[i] > 0.0 else 0.0
			return path_points[i].lerp(path_points[i + 1], t)
		rem -= seg_lengths[i]
	return path_points[path_points.size() - 1]


func cell_at(world_pos: Vector2) -> Vector2i:
	var local := world_pos - GameData.BOARD_OFFSET
	return Vector2i(floori(local.x / GameData.CELL_W), floori(local.y / GameData.CELL_H))


func is_valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GameData.GRID_W and cell.y >= 0 and cell.y < GameData.GRID_H


func is_buildable(cell: Vector2i) -> bool:
	return is_valid_cell(cell) and not road_cells.has(cell)


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * GameData.CELL_W + GameData.CELL_W * 0.5, cell.y * GameData.CELL_H + GameData.CELL_H * 0.5) + GameData.BOARD_OFFSET


func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell.x * GameData.CELL_W, cell.y * GameData.CELL_H) + GameData.BOARD_OFFSET, Vector2(GameData.CELL_W, GameData.CELL_H))


func can_place(cell: Vector2i) -> bool:
	return is_buildable(cell) and not occupied.has(cell)


func _draw() -> void:
	var cell_size := Vector2(GameData.CELL_W, GameData.CELL_H)
	for r in GameData.GRID_H:
		for c in GameData.GRID_W:
			var cell := Vector2i(c, r)
			var pos := Vector2(c * GameData.CELL_W, r * GameData.CELL_H) + GameData.BOARD_OFFSET
			var rect := Rect2(pos, cell_size)
			if road_cells.has(cell):
				draw_rect(rect, _road)
				for sy in 2:
					for sx in 2:
						var v := PixelArt.hash01(c * 2 + sx, r * 2 + sy, 5)
						var col := _road.lerp(_road2, v * 0.9)
						var stone := Vector2(GameData.CELL_W * 0.5 - 4.0, GameData.CELL_H * 0.5 - 4.0)
						draw_rect(Rect2(pos + Vector2(sx * GameData.CELL_W * 0.5 + 2.0, sy * GameData.CELL_H * 0.5 + 2.0), stone), col)
			else:
				var v := PixelArt.hash01(c, r, 11)
				draw_rect(rect, _grass.lerp(_grass2, v))
				for i in 3:
					var hx := PixelArt.hash01(c, r, i * 7 + 1)
					var hy := PixelArt.hash01(c, r, i * 7 + 2)
					var sp := pos + Vector2(8.0 + hx * float(GameData.CELL_W - 24), 8.0 + hy * float(GameData.CELL_H - 24))
					var scol := _grass.lightened(0.10) if i % 2 == 0 else _grass.darkened(0.12)
					draw_rect(Rect2(sp, Vector2(6, 6)), scol)
				draw_rect(Rect2(pos, Vector2(GameData.CELL_W, 1)), Color(0, 0, 0, 0.05))
				draw_rect(Rect2(pos, Vector2(1, GameData.CELL_H)), Color(0, 0, 0, 0.05))

	# dark outline around the road so the path never blends into the ground
	var edge := Color(0.03, 0.02, 0.01, 0.55)
	var ew := 5.0
	for cell in road_cells:
		var c: Vector2i = cell
		var pos := Vector2(c.x * GameData.CELL_W, c.y * GameData.CELL_H) + GameData.BOARD_OFFSET
		if not road_cells.has(c + Vector2i(0, -1)):
			draw_rect(Rect2(pos, Vector2(GameData.CELL_W, ew)), edge)
		if not road_cells.has(c + Vector2i(0, 1)):
			draw_rect(Rect2(pos + Vector2(0, GameData.CELL_H - ew), Vector2(GameData.CELL_W, ew)), edge)
		if not road_cells.has(c + Vector2i(-1, 0)):
			draw_rect(Rect2(pos, Vector2(ew, GameData.CELL_H)), edge)
		if not road_cells.has(c + Vector2i(1, 0)):
			draw_rect(Rect2(pos + Vector2(GameData.CELL_W - ew, 0), Vector2(ew, GameData.CELL_H)), edge)

	for d in decorations:
		var center: Vector2 = cell_center(d["cell"]) + (d["offset"] - Vector2(GameData.CELL_W * 0.5, GameData.CELL_H * 0.5))
		PixelArt.draw_sprite(self, d["sprite"], center, int(d["scale"]))

	# cave entrance at the start of the path
	PixelArt.draw_sprite(self, "cave", path_points[0] - Vector2(0, 6), 6)
	# the tavern we are defending at the end of the path
	PixelArt.draw_sprite(self, "tavern", path_points[path_points.size() - 1] - Vector2(0, 8), 6)
	# accent torches near the tavern
	var tp := path_points[path_points.size() - 1]
	for side in [-1, 1]:
		var flame := tp + Vector2(side * GameData.CELL_W * 0.6, -10.0)
		draw_rect(Rect2(flame - Vector2(4, 9), Vector2(8, 18)), _accent)
		draw_rect(Rect2(flame - Vector2(3, 6), Vector2(6, 9)), Color(1, 0.95, 0.6))

	if highlight_build:
		_draw_build_highlight()


func _draw_build_highlight() -> void:
	var fill := Color(_accent.r, _accent.g, _accent.b, 0.10)
	var line := Color(_accent.r, _accent.g, _accent.b, 0.40)
	for r in GameData.GRID_H:
		for c in GameData.GRID_W:
			var cell := Vector2i(c, r)
			if not can_place(cell):
				continue
			var rect := cell_rect(cell)
			draw_rect(rect, fill)
			draw_rect(rect.grow(-2.0), line, false, 2.0)
	if not is_valid_cell(hover_cell):
		return
	var hover_rect := cell_rect(hover_cell)
	var center := cell_center(hover_cell)
	if can_place(hover_cell):
		draw_rect(hover_rect, Color(_accent.r, _accent.g, _accent.b, 0.26))
		draw_rect(hover_rect.grow(-2.0), Color(_accent.r, _accent.g, _accent.b, 0.9), false, 3.0)
		if build_range > 0.0:
			draw_circle(center, build_range, Color(1.0, 1.0, 1.0, 0.05))
			draw_arc(center, build_range, 0.0, TAU, 72, Color(1.0, 1.0, 1.0, 0.35), 2.0)
	else:
		draw_rect(hover_rect, Color(0.9, 0.2, 0.2, 0.22))
		draw_rect(hover_rect.grow(-2.0), Color(0.9, 0.2, 0.2, 0.8), false, 3.0)
