extends RefCounted
class_name PixelArt

const INK := Color("#211b24")
const OUTLINE := Color("#3b2b2a")
const GOLD := Color("#f0c85b")
const CREAM := Color("#f6df9a")

static func _block(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(maxi(0, y), mini(image.get_height(), y + h)):
		for px in range(maxi(0, x), mini(image.get_width(), x + w)):
			image.set_pixel(px, py, color)

static func building_icon(kind: String) -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var roof := Color("#c75b45")
	var wall := Color("#d9b46a")
	var shade := Color("#76513b")
	var accent := Color("#5eb5c7")
	if kind in ["farm"]:
		_block(image, 4, 19, 24, 8, Color("#527b42"))
		_block(image, 7, 15, 18, 5, Color("#c99b45"))
		_block(image, 10, 8, 3, 12, Color("#4b873e"))
		_block(image, 17, 5, 3, 15, Color("#68a64d"))
		_block(image, 23, 11, 3, 9, Color("#4b873e"))
	elif kind in ["port", "shipyard"]:
		_block(image, 2, 23, 28, 5, Color("#397a9d"))
		_block(image, 5, 18, 22, 5, Color("#d9e1d7"))
		_block(image, 9, 14, 14, 4, accent)
		_block(image, 15, 5, 2, 10, INK)
		_block(image, 17, 7, 7, 2, Color("#f0d99a"))
		if kind == "shipyard":
			_block(image, 4, 10, 6, 7, roof)
			_block(image, 6, 7, 2, 3, GOLD)
	else:
		_block(image, 4, 12, 24, 16, shade)
		_block(image, 6, 14, 20, 12, wall)
		_block(image, 3, 10, 26, 5, roof)
		_block(image, 8, 5, 5, 7, roof)
		_block(image, 19, 5, 5, 7, roof)
		_block(image, 10, 18, 4, 5, Color("#3c5365"))
		_block(image, 19, 18, 4, 5, Color("#3c5365"))
		if kind in ["factory", "artillery_depot"]:
			_block(image, 21, 2, 4, 9, INK)
			_block(image, 23, 0, 5, 3, Color("#9caaa5"))
		elif kind in ["lab", "radar"]:
			_block(image, 14, 2, 4, 8, accent)
			_block(image, 11, 3, 10, 3, Color("#e7f1e8"))
		elif kind in ["missile_silo", "air_defense"]:
			_block(image, 14, 2, 4, 8, Color("#bd5148"))
			_block(image, 12, 1, 8, 3, GOLD)
		elif kind in ["fortress", "barracks", "army_base"]:
			_block(image, 14, 1, 4, 9, Color("#bd5148"))
			_block(image, 11, 4, 10, 3, Color("#e7e4d4"))
		elif kind == "market":
			_block(image, 6, 7, 20, 5, Color("#4d9b68"))
			_block(image, 10, 2, 3, 6, GOLD)
		elif kind == "city":
			_block(image, 5, 8, 7, 20, Color("#6b9eaa"))
			_block(image, 14, 3, 8, 25, Color("#d9b46a"))
			_block(image, 24, 12, 4, 16, Color("#9c6955"))
	_block(image, 2, 27, 28, 3, OUTLINE)
	return ImageTexture.create_from_image(image)

static func naval_icon(kind: String) -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_block(image, 3, 21, 26, 5, Color("#3e7fa7"))
	_block(image, 6, 17, 20, 5, Color("#d8ded6"))
	_block(image, 10, 12, 12, 5, Color("#9baeb3"))
	_block(image, 14, 6, 3, 7, INK)
	_block(image, 17, 7, 7, 2, Color("#f4e4b5"))
	_block(image, 5, 26, 22, 2, Color("#244d70"))
	if kind == "warship":
		_block(image, 8, 10, 3, 4, Color("#bd5148"))
		_block(image, 23, 12, 4, 2, GOLD)
	else:
		_block(image, 12, 8, 8, 5, Color("#c7a46c"))
	return ImageTexture.create_from_image(image)

static func unit_icon(kind: String) -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	if kind == "soldier":
		_block(image, 13, 3, 7, 7, Color("#e0b47b"))
		_block(image, 10, 9, 13, 4, Color("#4e8a54"))
		_block(image, 8, 13, 17, 10, Color("#557b49"))
		_block(image, 10, 22, 5, 7, Color("#51403a"))
		_block(image, 19, 22, 5, 7, Color("#51403a"))
		_block(image, 7, 8, 18, 3, Color("#c7a24d"))
		_block(image, 21, 11, 3, 12, Color("#c5cbd0"))
	elif kind == "tank":
		_block(image, 3, 18, 26, 9, Color("#456b3d"))
		_block(image, 7, 14, 18, 6, Color("#6f9850"))
		_block(image, 12, 10, 9, 5, Color("#89a85c"))
		_block(image, 18, 11, 11, 2, Color("#424b39"))
		for x in [7, 14, 21]:
			_block(image, x, 24, 4, 3, Color("#29332b"))
	else:
		_block(image, 4, 21, 24, 5, Color("#4c5963"))
		_block(image, 9, 14, 14, 8, Color("#a7b7bb"))
		_block(image, 14, 6, 4, 10, Color("#d7e1df"))
		_block(image, 10, 9, 12, 3, Color("#d7e1df"))
		_block(image, 16, 2, 2, 6, Color("#bd5148"))
	_block(image, 2, 28, 28, 2, INK)
	return ImageTexture.create_from_image(image)

static var _frame_cache: Dictionary = {}

static func unit_frame(kind: String, frame: int) -> Texture2D:
	var frame_id := posmod(frame, 2)
	var cache_key := "unit:%s:%d" % [kind, frame_id]
	if _frame_cache.has(cache_key):
		return _frame_cache[cache_key]
	var image := unit_icon(kind).get_image()
	if kind == "soldier":
		var leg_color := Color("#51403a")
		if frame_id == 0:
			_block(image, 10, 24, 5, 5, leg_color)
			_block(image, 19, 22, 5, 7, leg_color)
		else:
			_block(image, 10, 22, 5, 7, leg_color)
			_block(image, 19, 24, 5, 5, leg_color)
	elif kind == "tank":
		var tread := Color("#29332b") if frame_id == 0 else Color("#526344")
		_block(image, 5, 25, 5, 3, tread)
		_block(image, 21, 25, 5, 3, tread)
		if frame_id == 1:
			_block(image, 13, 8, 3, 2, Color("#d2df9a"))
	else:
		var wake := Color("#a5d9df") if frame_id == 0 else Color("#d5e9dc")
		_block(image, 4, 28, 7, 2, wake)
		_block(image, 19, 28, 8, 2, wake)
	var texture := ImageTexture.create_from_image(image)
	_frame_cache[cache_key] = texture
	return texture

static func naval_frame(kind: String, frame: int) -> Texture2D:
	var frame_id := posmod(frame, 2)
	var cache_key := "naval:%s:%d" % [kind, frame_id]
	if _frame_cache.has(cache_key):
		return _frame_cache[cache_key]
	var image := naval_icon(kind).get_image()
	var wave := Color("#b8e3e4") if frame_id == 0 else Color("#6fb2c5")
	_block(image, 3, 28, 8, 2, wave)
	_block(image, 20, 28, 9, 2, wave)
	if frame_id == 1:
		_block(image, 11, 25, 3, 2, Color("#d6edf0"))
	var texture := ImageTexture.create_from_image(image)
	_frame_cache[cache_key] = texture
	return texture
