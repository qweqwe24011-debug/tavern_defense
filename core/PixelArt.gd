class_name PixelArt
extends RefCounted
## All graphics are generated from code: ASCII sprite maps + a palette.
## Textures are baked once into ImageTexture and cached.

const PALETTE := {
	"k": "#150f0a", "w": "#f2ead8", "e": "#8a8898", "E": "#5a5868",
	"s": "#a8a8b8", "S": "#787888", "b": "#a8703e", "B": "#6e4626",
	"g": "#5aa83e", "G": "#3a742c", "l": "#b8f0a0", "r": "#d84a3a",
	"R": "#8e2a24", "y": "#ffc83c", "o": "#e8863a", "c": "#6ae0e8",
	"C": "#3a78c8", "p": "#5a9ad8", "P": "#3a6a9a", "n": "#f0c090",
	"N": "#c89060", "d": "#2a2233", "h": "#e8f0f8", "f": "#ff8844",
	"F": "#ffcc22", "u": "#4ac8e8", "U": "#a0e8ff",
	# medieval materials & extra shades
	"K": "#3a2a1a", "m": "#8a8a82", "x": "#5a5a52", "W": "#ece6d6",
	"v": "#b8ae98", "i": "#a0e8ff", "z": "#ff7a3a", "q": "#e8c05a",
}

const SPRITES := {
	# ---------------------------------------------------------------- enemies
	"goblin": [
		"............",
		"...k....k...",
		"..kgk..kgk..",
		"..kggggggk..",
		".kgggggggggk",
		".kggwggwgggk",
		".kgggggggggk",
		"..kggrrggk..",
		"..kggggggk..",
		"..kGggggGk..",
		"...kGkkGk...",
		"....kk.kk...",
	],
	"orc": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..knnnnnnk..",
		"..knwkkwnk..",
		"..knnnnnnk..",
		".kknrrrrnkk.",
		".kbnnnnnnbk.",
		".kbnnnnnnbk.",
		"..knNNNNnk..",
		"..kNN..NNk..",
		"...kk..kk...",
	],
	"slime": [
		"..........",
		"...kkkk...",
		"..kggggk..",
		".kggggggk.",
		".kgwggwgk.",
		".kggggggk.",
		".kggrrggk.",
		".kggggggk.",
		"..kGggGk..",
		"...kkkk...",
	],
	"wolf": [
		"............",
		"..kk...kk...",
		".kEEk.kEEk..",
		".kEsEkkEsEk.",
		".kEssssssEk.",
		"..kswkwksk..",
		"..kssssssk..",
		"..ksrrrrsk..",
		".ksssssssk..",
		".ksk...ksk..",
		".kk.....kk..",
		"............",
	],
	"skeleton": [
		"....kkkk....",
		"...kWWWWk...",
		"..kWWkkWWk..",
		"..kWkWWkWk..",
		"..kWWWWWWk..",
		"...kWkkWk...",
		"..kkWWWWkk..",
		".kWkWWWWkWk.",
		".kWkWWWWkWk.",
		"..kkWWWWkk..",
		"...kWkkWk...",
		"...kk..kk...",
	],
	"troll": [
		"....kkkk....",
		"...kggggk...",
		"..kggggggk..",
		"..kgwggwgk..",
		"..kggggggk..",
		".kkggrrggkk.",
		".kGggggggGk.",
		".kGggggggGk.",
		"..kgGGGGgk..",
		"..kGG..GGk..",
		"..kGG..GGk..",
		"...kk..kk...",
	],
	"bat": [
		"............",
		"..k......k..",
		".kpk....kpk.",
		".kppk..kppk.",
		"..kppkkppk..",
		"...kpwwpk...",
		"...kppppk...",
		"....kppk....",
		"....krrk....",
		".....kk.....",
		"............",
		"............",
	],
	"knight": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..ksEwwEsk..",
		"..kssssssk..",
		".kksrrrrskk.",
		".ksssssssssk",
		".ksSSSSSSsk.",
		"..kssssssk..",
		"..kSS..SSk..",
		"..kSS..SSk..",
		"...kk..kk...",
	],
	"shaman": [
		"....kkkk....",
		"...kppppk...",
		"..kppppppk..",
		"..kpwwwwpk..",
		"..kpwkkwpk..",
		"..kpwwwwpk..",
		"...kppppk...",
		"..kPppppPk..",
		"..kPppppPk..",
		"..kPpggpPk..",
		"..kPPggPPk..",
		"...kk..kk...",
	],
	"ogre": [
		".....kkkk.....",
		"....kyyyyk....",
		"...kssssssk...",
		"..knnnnnnnnk..",
		"..knwwkkwwnk..",
		"..knnnnnnnnk..",
		".kknrrrrrrnkk.",
		".kbnnnnnnnnbk.",
		".kbnnnnnnnnbk.",
		"..knnNNNNnnk..",
		"..kNN....NNk..",
		"..kNN....NNk..",
		"...kk....kk...",
		"....k....k....",
	],
	"dragon": [
		"..............",
		"..kk......kk..",
		".krrk....krrk.",
		".krrrk..krrrk.",
		"..krrrkkrrrk..",
		"...krwwwwrk...",
		"...krrrrrrk...",
		"..krrryyrrrk..",
		".krrrrrrrrrrk.",
		"..krrrrrrrrk..",
		"...krr..rrk...",
		"...kk....kk...",
	],
	"lich": [
		"....kkkk....",
		"...kppppk...",
		"..kppppppk..",
		"..kpwwwwpk..",
		"..kpwkkwpk..",
		"..kpwwwwpk..",
		"...kppppk...",
		"..kPppppPk..",
		".kPPpggpPPk.",
		".kPpggggpPk.",
		"..kPPggPPk..",
		"...kk..kk...",
	],
	"demon": [
		"....kkkk....",
		"...krrrrk...",
		"..krrrrrrk..",
		"..krwwwwrk..",
		"..krwkkwrk..",
		"..krrrrrrk..",
		".kkrrrrrrkk.",
		".krrRrrRrrk.",
		".krrrrrrrrk.",
		"..krrrrrrk..",
		"..krk..krk..",
		"..kk....kk..",
	],
	# ---------------------------------------------------------------- towers
	"archer": [
		"........kkkk........",
		".......kggggk.......",
		"......kggggggk......",
		".....kggggggggk.....",
		"....kggggggggggk....",
		"....kGggggggggGk....",
		"..kkkkkkkkkkkkkkkk..",
		"..kbbbbbbbbbbbbbbk..",
		"..kbBbbbbbbbbbbBbk..",
		"..kbbkkbbbbbbkkbbk..",
		"..kbkwwkbbbbkwwkbk..",
		"..kbkwwkbbbbkwwkbk..",
		"..kbbkkbbbbbbkkbbk..",
		"..kbbbbbbbbbbbbbbk..",
		"..kbbbbbbkykbbbbbk..",
		"..kbbbbkyyyykbbbbk..",
		"..kbbbbbbkykbbbbbk..",
		"..kbbbbbbbbbbbbbbk..",
		"..kkkkkkkkkkkkkkkk..",
		"..kssssssssssssssk..",
		"..kSssSssSssSssSsk..",
		"..kkkkkkkkkkkkkkkk..",
	],
	"cannon": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..ksSSSSsk..",
		"..kssssssk..",
		".kkkkkkkkkk.",
		".kEEEEEEEEk.",
		".kEkkkkkkEk.",
		".kEEEEEEEEk.",
		"..kBBBBBBk..",
		"..kBwBBwBk..",
		"...kkkkkk...",
	],
	"frost": [
		"...kkkkkk...",
		"..khhccchk..",
		"..khiiichk..",
		"..khcccccchk",
		"..kCcccccCk.",
		"...kCCCCk...",
		"...kssssk...",
		"..ksSSSSsk..",
		"..kssssssk..",
		"..kSssssSk..",
		"..kBBBBBBk..",
		"...kkkkkk...",
	],
	"mage": [
		"....kkkk....",
		"...kPppPk...",
		"..kPppppPk..",
		"..kppccppk..",
		"..kpcuucpk..",
		"..kppccppk..",
		"...kppppk...",
		"...kPPPPk...",
		"..kPPPPPPk..",
		"..kPppppPk..",
		"..kPPppPPk..",
		"...kkkkkk...",
	],
	"tavern": [
		".....kkk......",
		"....krrrk.....",
		"...krrrrrk....",
		"..krrrrrrrk...",
		".krrrrrrrrrk..",
		".kkkkkkkkkkk..",
		".kbbbbbbbbbk..",
		".kbwwbbybbbk..",
		".kbwwbbbbbbk..",
		".kbbbbbbbbbk..",
		".kbBBbbBBbbk..",
		".kbbbbbbbbbk..",
		".kkkkkkkkkkk..",
		"..kkk...kkk...",
	],
	"ballista": [
		"....kkkk....",
		"...kbbbbk...",
		"..kbbbbbbk..",
		".kkkkkkkkkk.",
		"..kbssssbk..",
		"..kbsyysbk..",
		"..kbssssbk..",
		".kkkkkkkkkk.",
		".kbbbbbbbbk.",
		".kBBBBBBBBk.",
		".kbbbbbbbbk.",
		".kkkkkkkkkk.",
	],
	"poison": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..ksggggsk..",
		"..ksglggsk..",
		"..ksggggsk..",
		"...kssssk...",
		"...kSSSSk...",
		"..kSSSSSSk..",
		"..kSssssSk..",
		"..kSSssSSk..",
		"...kkkkkk...",
	],
	"lightning": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..ksyyyysk..",
		"..ksyFFysk..",
		"..ksyyyysk..",
		"...kssssk...",
		"...kSSSSk...",
		"..kSssssSk..",
		"..kSSssSSk..",
		"..kSssssSk..",
		"...kkkkkk...",
	],
	"flame": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..kssffssk..",
		"..ksffFfsk..",
		"..ksFFFFsk..",
		"...kssssk...",
		"...kssssk...",
		"..ksSSSSsk..",
		"..kSssssSk..",
		"..kSSssSSk..",
		"...kkkkkk...",
	],
	"holy": [
		"....kkkk....",
		"...kssssk...",
		"..kssssssk..",
		"..kswyywsk..",
		"..kswyywsk..",
		"..kssssssk..",
		"...kssssk...",
		"...kSSSSk...",
		"..kSssssSk..",
		"..kssssssk..",
		"..kSssssSk..",
		"...kkkkkk...",
	],
	# ---------------------------------------------------------------- scenery
	"cave": [
		"................",
		"......kkkk......",
		"....kksssskk....",
		"...kssssssssk...",
		"..kssSSSSSSssk..",
		".kssSSddddSSssk.",
		".ksSSddddddSSsk.",
		"ksSSddddddddSSsk",
		"ksSddddddddddSsk",
		"kkkkkkkkkkkkkkkk",
		"................",
		"................",
	],
	"tree": [
		"....kk....",
		"...kggk...",
		"..kggggk..",
		".kgglgggk.",
		".kggggggk.",
		"kggggggggk",
		"kgglgggggk",
		".kGGGGGGk.",
		"..kGGGGk..",
		"...kBBk...",
		"...kBBk...",
		"...kkkk...",
	],
	"rock": [
		"...kkkk...",
		"..kssssk..",
		".kssssssk.",
		"kssSSssssk",
		"kSSSSSSSSk",
		".kkkkkkkk.",
	],
	"flower": [
		"..k...",
		".kgk..",
		"kgygk.",
		".kgk..",
		"..k...",
		"......",
	],
	"mushroom": [
		"...kk...",
		"..krrk..",
		".krrrrk.",
		"krrrrrrk",
		"kkkkkkkk",
		"..kwwk..",
		"..kwwk..",
		"..kkkk..",
	],
	"moon": [
		"....kkkk....",
		"..kkyyyykk..",
		".kyyyyyyyyk.",
		"kyyyyyyyyyyk",
		"kyyyyyyyyyyk",
		"kyyyyyyyyyyk",
		"kyyyyyyyyyyk",
		"kyyyyyyyyyyk",
		".kyyyyyyyyk.",
		"..kkyyyykk..",
		"....kkkk....",
		"............",
	],
	"fence": [
		"............",
		"............",
		".kkkkkkkkkkk",
		".kbbbbbbbbbk",
		".kkkkkkkkkkk",
		"..kbk...kbk.",
		"..kbk...kbk.",
		"..kkk...kkk.",
	],
	"barrel": [
		"...kkkk...",
		"..kbbbbk..",
		".kbBBBBbk.",
		".kbKKKKbk.",
		".kbBBBBbk.",
		".kbKKKKbk.",
		".kbBBBBbk.",
		"..kbbbbk..",
		"...kkkk...",
	],
	"bones": [
		"..kkkk..",
		".kwwwwk.",
		"kwwkkwwk",
		"kwkkkkwk",
		"kwwkkwwk",
		".kwwwwk.",
		"..kkkk..",
	],
	"bush": [
		"..kkkk..",
		".kglggk.",
		"kggggggk",
		"kgglgggk",
		".kGGGGk.",
		"..kkkk..",
	],
	"statue": [
		"...kkkk...",
		"..kssssk..",
		"..kswssk..",
		"..kssssk..",
		"..kssssk..",
		".kssssssk.",
		".ksSSSSsk.",
		".kssssssk.",
		"..kSSSSk..",
		"...kkkk...",
	],
}

static var _cache: Dictionary = {}


static func color(hex: String) -> Color:
	return Color(hex)


static var _override_cache: Dictionary = {}


static func get_override_texture(sprite_name: String) -> Texture2D:
	if _override_cache.has(sprite_name):
		return _override_cache[sprite_name]
	var path := "res://art/%s.png" % sprite_name
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_override_cache[sprite_name] = tex
	return tex


static func get_texture(sprite_name: String) -> ImageTexture:
	if _cache.has(sprite_name):
		return _cache[sprite_name]
	var rows: Array = SPRITES.get(sprite_name, [])
	if rows.is_empty():
		return null
	var w := 0
	for r in rows:
		w = maxi(w, String(r).length())
	var h := rows.size()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row := String(rows[y])
		for x in row.length():
			var ch := row[x]
			if ch == "." or not PALETTE.has(ch):
				continue
			img.set_pixel(x, y, color(PALETTE[ch]))
	# cheap volume: lighten top rims, darken bottom rims
	var shaded := img.duplicate()
	for y in h:
		for x in w:
			var col := img.get_pixel(x, y)
			if col.a == 0.0:
				continue
			var above := img.get_pixel(x, y - 1) if y > 0 else Color(0, 0, 0, 0)
			var below := img.get_pixel(x, y + 1) if y < h - 1 else Color(0, 0, 0, 0)
			if above.a == 0.0:
				shaded.set_pixel(x, y, col.lightened(0.12))
			elif below.a == 0.0:
				shaded.set_pixel(x, y, col.darkened(0.16))
	var tex := ImageTexture.create_from_image(shaded)
	_cache[sprite_name] = tex
	return tex


static func draw_sprite(canvas: CanvasItem, sprite_name: String, center: Vector2, scale: int) -> Vector2:
	var tex := get_texture(sprite_name)
	if tex == null:
		return Vector2.ZERO
	var size := Vector2(tex.get_size()) * scale
	canvas.draw_texture_rect(tex, Rect2(center - size * 0.5, size), false)
	return size


static func draw_shadow(canvas: CanvasItem, center: Vector2, rx: float, ry: float, alpha: float = 0.25) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, Color(0, 0, 0, alpha))


static func hash01(x: int, y: int, s: int = 0) -> float:
	var h := (x * 73856093) ^ (y * 19349663) ^ (s * 83492791)
	h = h & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	h = h & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0


static func shade(c: Color, amount: float) -> Color:
	return Color(
		clampf(c.r * amount, 0.0, 1.0),
		clampf(c.g * amount, 0.0, 1.0),
		clampf(c.b * amount, 0.0, 1.0),
		c.a
	)
