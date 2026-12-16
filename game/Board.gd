class_name TDBoard
extends Node2D
## Procedural map: layered terrain, cobblestone road, decorations, cave and tavern.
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
			if h > 0.42:
				continue
			var kind := "tree"
			var scale := 2
			if h < 0.03:
				kind = "statue"
			elif h < 0.08:
				kind = "barrel"
			elif h < 0.13:
				kind = "fence"
			elif h < 0.20:
				kind = "bush"
			elif h < 0.27:
				kind = "rock"
			elif h < 0.34:
				kind = "mushroom"
			elif h < 0.38:
				kind = "flower"
			var ox := 12.0 + PixelArt.hash01(c, r, 31) * (GameData.CELL_W - 30)
			var oy := 12.0 + PixelArt.hash01(c, r, 37) * (GameData.CELL_H - 30)
			decorations.append({"cell": cell, "sprite": kind, "scale": scale, "offset": Vector2(ox, oy)})
			# occasional second small detail so the grass does not look bare
			if PixelArt.hash01(c, r, 41) < 0.22:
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
	# 1. layered ground
	for r in GameData.GRID_H:
		for c in GameData.GRID_W:
			var cell := Vector2i(c, r)
			if road_cells.has(cell):
				continue
			_draw_ground(cell, cell_rect(cell))

	# 2. packed dirt shoulder around the road
	var shoulder := _road2.lerp(_grass, 0.35).darkened(0.30)
	for cell in road_cells:
		draw_rect(cell_rect(cell).grow(7.0), shoulder)

	# 3. cobblestone road
	for cell in road_cells:
		_draw_road(cell, cell_rect(cell))

	# 4. dark outline around the road so the path never blends into the ground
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

	# 5. decorations
	for d in decorations:
		var center: Vector2 = cell_center(d["cell"]) + (d["offset"] - Vector2(GameData.CELL_W * 0.5, GameData.CELL_H * 0.5))
		PixelArt.draw_sprite(self, d["sprite"], center, int(d["scale"]))

	# 6. cave entrance at the start of the path and the tavern at its end
	PixelArt.draw_sprite(self, "cave", path_points[0] - Vector2(0, 6), 6)
	PixelArt.draw_sprite(self, "tavern", path_points[path_points.size() - 1] - Vector2(0, 8), 6)
	var tp := path_points[path_points.size() - 1]
	for side in [-1, 1]:
		var flame := tp + Vector2(side * GameData.CELL_W * 0.6, -10.0)
		var flick := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 180.0 + float(side))
		draw_rect(Rect2(flame - Vector2(4, 9), Vector2(8, 18)), _accent)
		draw_rect(Rect2(flame - Vector2(3, 6), Vector2(6, 9)), Color(1, 0.95, 0.6, 0.7 + 0.3 * flick))

	if highlight_build:
		_draw_build_highlight()


func _draw_ground(cell: Vector2i, rect: Rect2) -> void:
	var v := PixelArt.hash01(cell.x, cell.y, 11)
	var base := _grass.lerp(_grass2, v)
	draw_rect(rect, base)

	# mottled patches
	for i in 4:
		var hx := PixelArt.hash01(cell.x, cell.y, i * 13 + 1)
		var hy := PixelArt.hash01(cell.x, cell.y, i * 13 + 2)
		var hs := PixelArt.hash01(cell.x, cell.y, i * 13 + 3)
		var sz := Vector2(18.0 + hs * 40.0, 12.0 + hs * 26.0)
		var p := rect.position + Vector2(6.0 + hx * (GameData.CELL_W - 12.0 - sz.x), 6.0 + hy * (GameData.CELL_H - 12.0 - sz.y))
		var col := base.lightened(0.05 + hx * 0.04) if i % 2 == 0 else base.darkened(0.06 + hy * 0.04)
		draw_rect(Rect2(p, sz), col)

	# dirt patch
	if PixelArt.hash01(cell.x, cell.y, 91) < 0.22:
		var dh := PixelArt.hash01(cell.x, cell.y, 92)
		var dp := rect.position + Vector2(8.0 + dh * 40.0, 10.0 + dh * 30.0)
		var dsz := Vector2(22.0 + dh * 26.0, 14.0 + dh * 18.0)
		var dirt := _road2.lerp(_grass, 0.25).darkened(0.05)
		draw_rect(Rect2(dp, dsz), dirt)
		draw_rect(Rect2(dp + Vector2(4, 4), dsz - Vector2(8, 8)), dirt.lightened(0.06))

	# grass tufts
	var tufts := 2 + int(PixelArt.hash01(cell.x, cell.y, 51) * 4.0)
	for i in tufts:
		var tx := rect.position.x + 8.0 + PixelArt.hash01(cell.x, cell.y, 60 + i) * (GameData.CELL_W - 16.0)
		var ty := rect.position.y + 10.0 + PixelArt.hash01(cell.x, cell.y, 70 + i) * (GameData.CELL_H - 22.0)
		var tc := _grass.lightened(0.16 + 0.10 * PixelArt.hash01(cell.x, cell.y, 80 + i))
		var th := 5.0 + PixelArt.hash01(cell.x, cell.y, 90 + i) * 5.0
		draw_rect(Rect2(Vector2(tx, ty), Vector2(2, th)), tc)
		draw_rect(Rect2(Vector2(tx - 3.0, ty + 3.0), Vector2(2, th - 2.0)), tc.darkened(0.06))
		draw_rect(Rect2(Vector2(tx + 3.0, ty + 2.0), Vector2(2, th - 1.0)), tc.darkened(0.03))

	# pebbles
	var pebbles := int(PixelArt.hash01(cell.x, cell.y, 101) * 3.0)
	for i in pebbles:
		var px := rect.position.x + 8.0 + PixelArt.hash01(cell.x, cell.y, 110 + i) * (GameData.CELL_W - 16.0)
		var py := rect.position.y + 8.0 + PixelArt.hash01(cell.x, cell.y, 120 + i) * (GameData.CELL_H - 16.0)
		var pc := _road2.lerp(_grass, 0.2).lightened(0.2)
		draw_rect(Rect2(Vector2(px, py), Vector2(4, 3)), pc)
		draw_rect(Rect2(Vector2(px + 1, py + 2), Vector2(3, 2)), pc.darkened(0.15))


func _draw_road(cell: Vector2i, rect: Rect2) -> void:
	draw_rect(rect, _road.darkened(0.22))
	var sw := GameData.CELL_W / 3.0
	var sh := GameData.CELL_H / 3.0
	for sy in 3:
		for sx in 3:
			var h := PixelArt.hash01(cell.x * 3 + sx, cell.y * 3 + sy, 5)
			var w := sw - 4.0 + h * 2.0
			var hh := sh - 4.0 + h * 2.0
			var p := rect.position + Vector2(sx * sw + 2.0, sy * sh + 2.0)
			var col := _road.lerp(_road2, h * 0.9)
			draw_rect(Rect2(p, Vector2(w, hh)), col)
			draw_rect(Rect2(p, Vector2(w, 2.0)), col.lightened(0.14))
			draw_rect(Rect2(p + Vector2(0, hh - 2.0), Vector2(w, 2.0)), col.darkened(0.18))
			if h > 0.78:
				draw_rect(Rect2(p + Vector2(w * 0.3, 3.0), Vector2(1.5, hh * 0.6)), col.darkened(0.35))
	# scattered pebbles and the odd skull
	for i in 2:
		var px := rect.position.x + 6.0 + PixelArt.hash01(cell.x, cell.y, 141 + i) * (GameData.CELL_W - 12.0)
		var py := rect.position.y + 6.0 + PixelArt.hash01(cell.x, cell.y, 151 + i) * (GameData.CELL_H - 12.0)
		var pc := _road.lightened(0.12) if i == 0 else _road2.darkened(0.1)
		draw_rect(Rect2(Vector2(px, py), Vector2(3, 2)), pc)
	if PixelArt.hash01(cell.x, cell.y, 131) < 0.06:
		PixelArt.draw_sprite(self, "bones", cell_center(cell) + Vector2(0, 10), 2)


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
