extends Node
## GameData - all balance numbers, tower/enemy rosters, level generation and wave formulas.

const CELL_W := 96
const CELL_H := 81
const GRID_W := 20
const GRID_H := 10
## Board is 30x15 cells = 1920x810 px (fills the window width), placed just
## below the top bar, leaving a clear strip at the bottom for the UI.
const BOARD_OFFSET := Vector2(0, 96)
const MAX_TOWER_LEVEL := 3
const LEVEL_COUNT := 40

const ENEMIES := {
	"goblin": {"name": "Гоблин", "hp": 44.0, "speed": 96.0, "armor": 0.0, "gold": 6, "lives": 1, "radius": 18.0, "sprite": "goblin", "scale": 5},
	"orc": {"name": "Орк", "hp": 150.0, "speed": 56.0, "armor": 6.0, "gold": 13, "lives": 2, "radius": 22.0, "sprite": "orc", "scale": 5},
	"slime": {"name": "Слизень", "hp": 92.0, "speed": 70.0, "armor": 0.0, "gold": 9, "lives": 1, "radius": 20.0, "sprite": "slime", "scale": 5},
	"mini": {"name": "Малый слизень", "hp": 38.0, "speed": 88.0, "armor": 0.0, "gold": 2, "lives": 1, "radius": 14.0, "sprite": "slime", "scale": 3},
	"wolf": {"name": "Волк", "hp": 64.0, "speed": 128.0, "armor": 0.0, "gold": 8, "lives": 1, "radius": 18.0, "sprite": "wolf", "scale": 5},
	"skeleton": {"name": "Скелет", "hp": 120.0, "speed": 66.0, "armor": 3.0, "gold": 11, "lives": 1, "radius": 19.0, "sprite": "skeleton", "scale": 5},
	"bat": {"name": "Летучая мышь", "hp": 76.0, "speed": 118.0, "armor": 0.0, "gold": 9, "lives": 1, "radius": 16.0, "sprite": "bat", "scale": 4},
	"troll": {"name": "Тролль", "hp": 340.0, "speed": 44.0, "armor": 8.0, "gold": 22, "lives": 2, "radius": 24.0, "sprite": "troll", "scale": 5},
	"shaman": {"name": "Шаман", "hp": 190.0, "speed": 60.0, "armor": 4.0, "gold": 18, "lives": 1, "radius": 20.0, "sprite": "shaman", "scale": 5},
	"knight": {"name": "Тёмный рыцарь", "hp": 430.0, "speed": 40.0, "armor": 16.0, "gold": 30, "lives": 3, "radius": 22.0, "sprite": "knight", "scale": 5},
	"ogre": {"name": "Огр", "hp": 1300.0, "speed": 42.0, "armor": 12.0, "gold": 90, "lives": 5, "radius": 30.0, "sprite": "ogre", "scale": 6},
	"boss_ogre": {"name": "Огр-вождь", "hp": 950.0, "speed": 36.0, "armor": 14.0, "gold": 220, "lives": 6, "radius": 32.0, "sprite": "ogre", "scale": 7, "boss": true},
	"boss_dragon": {"name": "Дракон", "hp": 1700.0, "speed": 34.0, "armor": 18.0, "gold": 360, "lives": 7, "radius": 32.0, "sprite": "dragon", "scale": 6, "boss": true},
	"boss_lich": {"name": "Лич", "hp": 2600.0, "speed": 30.0, "armor": 24.0, "gold": 520, "lives": 8, "radius": 32.0, "sprite": "lich", "scale": 6, "boss": true},
	"boss_demon": {"name": "Демон", "hp": 3800.0, "speed": 28.0, "armor": 30.0, "gold": 800, "lives": 10, "radius": 34.0, "sprite": "demon", "scale": 6, "boss": true},
}

const BOSS_IDS := ["boss_ogre", "boss_dragon", "boss_lich", "boss_demon"]

## TOWERS - damage_type: 0 = physical (armor applies), 1 = magic (armor ignored).
## "unlock" is the campaign level that unlocks the tower (first three are free).
const TOWERS := [
	{"id": "archer", "name": "Лучник", "cost": 70, "kind": "attack", "damage": 13.0, "range": 345.0, "rate": 1.15, "damage_type": 0, "projectile": "arrow", "splash": 0.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 1, "desc": "Быстрые стрелы по одной цели."},
	{"id": "cannon", "name": "Пушка", "cost": 115, "kind": "attack", "damage": 32.0, "range": 308.0, "rate": 0.55, "damage_type": 0, "projectile": "shell", "splash": 108.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 1, "desc": "Урон по площади, медленный залп."},
	{"id": "frost", "name": "Ледяная", "cost": 90, "kind": "attack", "damage": 7.0, "range": 285.0, "rate": 0.95, "damage_type": 1, "projectile": "frost", "splash": 0.0, "slow": 0.45, "slow_time": 1.8, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 1, "desc": "Замедляет врагов на 45%."},
	{"id": "mage", "name": "Маг", "cost": 135, "kind": "attack", "damage": 28.0, "range": 375.0, "rate": 0.7, "damage_type": 1, "projectile": "magic", "splash": 0.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 4, "desc": "Магия игнорирует броню."},
	{"id": "tavern", "name": "Таверна", "cost": 105, "kind": "aura", "damage": 0.0, "range": 405.0, "rate": 0.0, "damage_type": 0, "projectile": "", "splash": 0.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 6, "desc": "Ускоряет башни рядом и даёт золото."},
	{"id": "ballista", "name": "Баллиста", "cost": 160, "kind": "attack", "damage": 60.0, "range": 450.0, "rate": 0.45, "damage_type": 0, "projectile": "arrow", "splash": 0.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 9, "desc": "Дальний мощный выстрел."},
	{"id": "poison", "name": "Алхимик", "cost": 150, "kind": "attack", "damage": 10.0, "range": 330.0, "rate": 0.8, "damage_type": 1, "projectile": "poison", "splash": 0.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 12.0, "dot_time": 3.0, "chain": 0, "unlock": 13, "desc": "Яд наносит урон со временем."},
	{"id": "lightning", "name": "Гром", "cost": 175, "kind": "attack", "damage": 22.0, "range": 360.0, "rate": 0.65, "damage_type": 1, "projectile": "chain", "splash": 0.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 0.0, "dot_time": 0.0, "chain": 3, "unlock": 18, "desc": "Молния бьёт по цепочке врагов."},
	{"id": "flame", "name": "Огонь", "cost": 190, "kind": "attack", "damage": 25.0, "range": 315.0, "rate": 0.7, "damage_type": 1, "projectile": "flame", "splash": 90.0, "slow": 0.0, "slow_time": 0.0, "dot_dps": 9.0, "dot_time": 2.5, "chain": 0, "unlock": 24, "desc": "Пламя: площадь и поджог."},
	{"id": "holy", "name": "Часовня", "cost": 220, "kind": "attack", "damage": 45.0, "range": 390.0, "rate": 0.6, "damage_type": 1, "projectile": "holy", "splash": 0.0, "slow": 0.3, "slow_time": 1.5, "dot_dps": 0.0, "dot_time": 0.0, "chain": 0, "unlock": 30, "desc": "Святой урон и замедление."},
]

var LEVELS: Array = []

const THEMES := [
	{"grass": "#3f7a3a", "grass2": "#356b31", "road": "#b08a5a", "road2": "#997348", "accent": "#7ad86a", "sky": "#101828"},
	{"grass": "#4a8a44", "grass2": "#3d7738", "road": "#a98252", "road2": "#8f6b40", "accent": "#ffd86a", "sky": "#14201c"},
	{"grass": "#3a5f42", "grass2": "#2f5237", "road": "#6b5a3a", "road2": "#574a2f", "accent": "#8ae88a", "sky": "#0c1a14"},
	{"grass": "#7a5a2a", "grass2": "#6a4c22", "road": "#7a6a58", "road2": "#635446", "accent": "#ffb04a", "sky": "#1c140c"},
	{"grass": "#4a4a5a", "grass2": "#3e3e4c", "road": "#7a7a8a", "road2": "#636370", "accent": "#ff6a5a", "sky": "#14141c"},
	{"grass": "#c8a85a", "grass2": "#b89850", "road": "#6e6558", "road2": "#585144", "accent": "#ffe08a", "sky": "#20180c"},
	{"grass": "#b6ccdd", "grass2": "#a2b9cc", "road": "#5c6d86", "road2": "#48586e", "accent": "#8ae8ff", "sky": "#101a24"},
	{"grass": "#2a3444", "grass2": "#232c3a", "road": "#4a5468", "road2": "#3b4454", "accent": "#8ac8ff", "sky": "#0a0e14"},
	{"grass": "#4a3a3a", "grass2": "#3f3232", "road": "#6a5a4a", "road2": "#574a3c", "accent": "#ffaa66", "sky": "#120c0c"},
	{"grass": "#5a2a2a", "grass2": "#4c2424", "road": "#8a5a44", "road2": "#734836", "accent": "#ff7a3a", "sky": "#1c0c08"},
]

const NAMES := [
	["Опушка леса", "Берёзовая роща", "Лесная чаща", "Тёмный бор"],
	["Торговый тракт", "Караванный путь", "Старый тракт", "Развилка"],
	["Болотная тропа", "Топи", "Трясина", "Гнилой мост"],
	["Осенний перевал", "Кленовый склон", "Золотая долина", "Сухой овраг"],
	["Крепость огра", "Стены цитадели", "Внутренний двор", "Дозорная башня"],
	["Пустынный караван", "Барханы", "Оазис", "Выжженные пески"],
	["Ледяной перевал", "Замёрзшее озеро", "Снежные пики", "Вечная мерзлота"],
	["Ночная трасса", "Тёмный переулок", "Луна над стенами", "Полночь"],
	["Подземелье", "Катакомбы", "Крипта", "Забытые залы"],
	["Вулкан", "Лавовые поля", "Огненная кузница", "Пепелище"],
]

const ROMAN := ["I", "II", "III"]


func _ready() -> void:
	LEVELS = _build_levels()


func get_tower(id: String) -> Dictionary:
	for t in TOWERS:
		if t["id"] == id:
			return t
	return {}


func tower_upgrade_cost(tower_data: Dictionary, current_level: int) -> int:
	## level 1 -> 2 costs 90% of base, level 2 -> 3 costs 180%.
	return int(round(tower_data["cost"] * 0.9 * current_level))


func tower_damage(tower_data: Dictionary, level: int) -> float:
	return tower_data["damage"] * pow(1.55, level - 1)


func tower_range(tower_data: Dictionary, level: int) -> float:
	return tower_data["range"] * (1.0 + 0.12 * (level - 1))


func tower_rate(tower_data: Dictionary, level: int) -> float:
	return tower_data["rate"] * pow(1.18, level - 1)


func tavern_buff(level: int) -> float:
	return [0.25, 0.4, 0.55][clampi(level - 1, 0, 2)]


# ---------------------------------------------------------------- levels

func _build_levels() -> Array:
	var levels: Array = []
	for i in LEVEL_COUNT:
		var cycle := i / 10
		var pos := i % 10
		var theme_idx := (pos + cycle * 3) % 10
		var family := pos % 4
		var variant := pos / 4 + cycle
		var path := _gen_path(family, variant)
		if path.size() < 3:
			path = [[0, 7], [29, 7]]
		levels.append({
			"name": NAMES[theme_idx][cycle],
			"path": path,
			"gold": 150 + i * 8,
			"lives": 20,
			"theme": THEMES[theme_idx],
		})
	return levels


func _gen_path(family: int, variant: int) -> Array:
	match family:
		0:
			return _path_snake_rows(variant)
		1:
			return _path_snake_cols(variant)
		2:
			return _path_comb(variant)
	return _path_stairs(variant)


func _path_snake_rows(variant: int) -> Array:
	var top := 1 + variant % 2
	var gap := 2 + (variant / 2) % 3
	var rows := (GRID_H - 1 - top) / gap + 1
	if rows % 2 == 0:
		gap = maxi(2, gap - 1)
		rows = (GRID_H - 1 - top) / gap + 1
		if rows % 2 == 0:
			top = 0
			rows = (GRID_H - 1) / gap + 1
			if rows % 2 == 0:
				rows -= 1
	var pts: Array = [[0, top]]
	var y := top
	var right := true
	for r in range(1, rows):
		y = top + r * gap
		pts.append([pts[pts.size() - 1][0], y])
		right = not right
		pts.append([GRID_W - 1 if right else 0, y])
	if pts[pts.size() - 1][0] != GRID_W - 1:
		pts.append([GRID_W - 1, y])
	return pts


func _path_snake_cols(variant: int) -> Array:
	var left := 1 + variant % 2
	var gap := 2 + (variant / 2) % 3
	var cols := (GRID_W - 1 - left) / gap + 1
	if cols % 2 == 0:
		gap = maxi(2, gap - 1)
		cols = (GRID_W - 1 - left) / gap + 1
	var pts: Array = [[left, 0]]
	var x := left
	var down := true
	for c in range(1, cols):
		x = left + c * gap
		pts.append([x, pts[pts.size() - 1][1]])
		down = not down
		pts.append([x, GRID_H - 1 if down else 0])
	pts.append([GRID_W - 1, pts[pts.size() - 1][1]])
	return pts


func _path_comb(variant: int) -> Array:
	var top := 1 + variant % 2
	var bottom := GRID_H - 2 + variant % 2
	var width := 2 + variant % 2
	var pts: Array = [[0, top]]
	var x := 0
	var down := true
	while x + width <= GRID_W - 2:
		x += width
		pts.append([x, pts[pts.size() - 1][1]])
		var ny := bottom if down else top
		pts.append([x, ny])
		down = not down
	pts.append([GRID_W - 1, pts[pts.size() - 1][1]])
	return pts


func _path_stairs(variant: int) -> Array:
	var step_r := 3 + variant % 3
	var step_d := 2 + variant % 2
	var pts: Array = [[0, 2 + variant % 3]]
	var x := 0
	var y: int = pts[0][1]
	var down := true
	while x + step_r <= GRID_W - 2:
		x += step_r
		pts.append([x, y])
		if down:
			y = mini(GRID_H - 2, y + step_d)
		else:
			y = maxi(1, y - step_d)
		pts.append([x, y])
		down = not down
	pts.append([GRID_W - 1, y])
	return pts


# ---------------------------------------------------------------- waves

func wave_count(level_index: int) -> int:
	## 8 waves per level, +1 boss wave every 10th level.
	var lv := level_index + 1
	return 9 if lv % 10 == 0 else 8


func hp_scale_for(level_index: int, wave: int) -> float:
	## Formula-driven difficulty curve across 40 levels.
	var lv := float(level_index + 1)
	return pow(1.048, lv - 1.0) * pow(1.065, float(wave - 1))


func is_boss_level(level_index: int) -> bool:
	return (level_index + 1) % 10 == 0


func boss_tier(level_index: int) -> int:
	return clampi(level_index / 10, 0, BOSS_IDS.size() - 1)


func build_waves(level_index: int) -> Array:
	var lv := level_index + 1
	var total := wave_count(level_index)
	var waves: Array = []
	for w in range(1, total + 1):
		var hp_mult := hp_scale_for(level_index, w)
		var groups: Array = []
		groups.append({"type": "goblin", "count": mini(5 + lv / 2 + w * 2, 55), "interval": 0.62, "delay": 0.0, "hp_mult": hp_mult})
		if lv >= 2:
			groups.append({"type": "orc", "count": mini(1 + (lv + w) / 3, 10), "interval": 1.35, "delay": 2.0, "hp_mult": hp_mult})
		if lv >= 3:
			groups.append({"type": "slime", "count": mini(1 + (lv + w) / 4, 8), "interval": 1.1, "delay": 4.0, "hp_mult": hp_mult})
		if lv >= 5 and w >= 3:
			groups.append({"type": "wolf", "count": mini(1 + lv / 4, 8), "interval": 0.9, "delay": 6.0, "hp_mult": hp_mult})
		if lv >= 7 and w >= 4:
			groups.append({"type": "skeleton", "count": mini(1 + lv / 5, 7), "interval": 1.0, "delay": 8.0, "hp_mult": hp_mult})
		if lv >= 10 and w >= 5:
			groups.append({"type": "bat", "count": mini(2 + lv / 5, 8), "interval": 0.7, "delay": 10.0, "hp_mult": hp_mult})
		if lv >= 13 and w >= 6:
			groups.append({"type": "troll", "count": mini(1 + lv / 8, 4), "interval": 1.6, "delay": 12.0, "hp_mult": hp_mult})
		if lv >= 16 and w >= 7:
			groups.append({"type": "shaman", "count": mini(1 + lv / 9, 4), "interval": 1.4, "delay": 14.0, "hp_mult": hp_mult})
		if lv >= 20 and w >= 8:
			groups.append({"type": "knight", "count": mini(1 + lv / 10, 3), "interval": 1.8, "delay": 16.0, "hp_mult": hp_mult})
		if lv >= 25 and w >= 8:
			groups.append({"type": "ogre", "count": mini(1 + lv / 20, 2), "interval": 4.0, "delay": 20.0, "hp_mult": hp_mult})
		if is_boss_level(level_index) and w == total:
			var boss_id: String = BOSS_IDS[boss_tier(level_index)]
			groups.append({"type": boss_id, "count": 1 + boss_tier(level_index) / 2, "interval": 6.0, "delay": 1.0, "hp_mult": hp_mult * 0.45})
		waves.append({"groups": groups})
	return waves


func wave_bonus(level_index: int, wave: int) -> int:
	return 24 + level_index * 3 + wave * 4


func start_gold(level_index: int) -> int:
	if level_index < LEVELS.size():
		return int(LEVELS[level_index]["gold"])
	return 150
