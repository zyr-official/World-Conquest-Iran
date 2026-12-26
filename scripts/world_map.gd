extends Control
class_name WorldMap

const PIXEL_ART = preload("res://scripts/pixel_art.gd")

signal country_selected(country_id: String)

const MAP_FILE := "res://data/world_map.json"
const LAND := Color("#70945a")
const BORDER := Color("#293a2b")
const OWN := Color("#66bd58")
const ENEMY := Color("#d65b4d")
const SELECTED := Color("#f5d36a")
const OCEAN := Color("#315d73")
const GRID := Color("#3d6a79")
const PIXEL_STEP := 4.0
const TERRAIN_TILE := 8.0
const WATER_DARK := Color("#244866")
const WATER_LIGHT := Color("#315d73")

var features: Array = []
var owners: Dictionary = {}
var country_details: Dictionary = {}
var active_battles: Array = []
var capture_effects: Array[Dictionary] = []
var selected_id := "IRN"
var map_ready := false
var view_min_lat := -58.0
var view_max_lat := 85.0
var zoom := 1.0
var pan := Vector2.ZERO
var pointer_down := false
var dragging := false
var last_pointer := Vector2.ZERO
var drag_distance := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(340, 260)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_map()
	queue_redraw()

func _load_map() -> void:
	if not FileAccess.file_exists(MAP_FILE):
		push_error("World map data is missing: " + MAP_FILE)
		return
	var file := FileAccess.open(MAP_FILE, FileAccess.READ)
	if file == null:
		push_error("Could not open world map data")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and parsed.get("features") is Array:
		features = parsed["features"]
		map_ready = true

func set_campaign_state(country_list: Array, current_selection: String) -> void:
	owners.clear()
	country_details.clear()
	for country in country_list:
		if country is Dictionary:
			var country_id := str(country.get("id", ""))
			owners[country_id] = int(country.get("owner", 1))
			country_details[country_id] = {
				"name": str(country.get("name", country_id)),
				"capital": str(country.get("capital", "")),
				"troops": int(country.get("troops", 0)),
				"ruins": bool(country.get("ruins", false)),
				"factory": int(country.get("factory_level", country.get("industry_level", 0))),
				"city": int(country.get("city_level", 0)),
				"lab": int(country.get("lab_level", 0)),
				"base": int(country.get("air_base_level", 0)),
				"port": int(country.get("port_level", 0)),
				"farm": int(country.get("farm_level", 0)),
				"market": int(country.get("market_level", 0)),
				"shipyard": int(country.get("shipyard_level", 0)),
				"barracks": int(country.get("barracks_level", 0)),
				"fortress": int(country.get("fortress_level", 0)),
				"radar": int(country.get("radar_level", 0)),
				"missile_silo": int(country.get("missile_silo_level", 0)),
				"air_defense": int(country.get("air_defense_level", 0)),
				"artillery_depot": int(country.get("artillery_depot_level", 0)),
				"units": country.get("units", {}).duplicate(true),
				"ships": int(country.get("ships", 0))
			}
	selected_id = current_selection
	set_process(_has_animated_details())
	queue_redraw()

func set_battles(battles: Array) -> void:
	active_battles = battles.duplicate(true)
	set_process(_has_animated_details() or not capture_effects.is_empty())
	queue_redraw()

func _has_animated_details() -> bool:
	if not active_battles.is_empty():
		return true
	for details in country_details.values():
		if int(details.get("factory", 0)) > 0 or int(details.get("ships", 0)) > 0:
			return true
	return false

func show_capture_effect(country_id: String, successful: bool, source_id: String = "", new_owner: int = -1) -> void:
	var previous_owner := int(owners.get(country_id, 1))
	var origin := _country_center(source_id) if not source_id.is_empty() else _country_center(country_id)
	var effect := {
		"country": country_id,
		"time": 0.0,
		"success": successful,
		"from_owner": previous_owner,
		"to_owner": new_owner if new_owner >= 0 else 1 - previous_owner,
		"origin": origin,
		"tiles": _build_capture_tiles(country_id, origin, new_owner if new_owner >= 0 else 1 - previous_owner) if successful else []
	}
	capture_effects.append(effect)
	set_process(true)
	queue_redraw()

func _capture_transition_for(country_id: String) -> Dictionary:
	for i in range(capture_effects.size() - 1, -1, -1):
		var effect: Dictionary = capture_effects[i]
		if str(effect.get("country", "")) == country_id and bool(effect.get("success", false)):
			return effect
	return {}

func _build_capture_tiles(country_id: String, origin: Vector2, new_owner: int) -> Array:
	var feature_data: Dictionary = {}
	for feature in features:
		if str(feature.get("id", "")) == country_id:
			feature_data = feature
			break
	if feature_data.is_empty():
		return []
	var rings: Array = feature_data.get("rings", [])
	if rings.is_empty() or not rings[0] is Array:
		return []
	var polygon := PackedVector2Array()
	for coordinate in rings[0]:
		if coordinate is Array and coordinate.size() >= 2:
			polygon.append(_project(float(coordinate[0]), float(coordinate[1])))
	if polygon.size() < 3:
		return []
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		bounds = bounds.expand(point)
	var start_x := maxi(0, int(floor(bounds.position.x / TERRAIN_TILE)))
	var end_x := mini(int(ceil(size.x / TERRAIN_TILE)), int(ceil(bounds.end.x / TERRAIN_TILE)))
	var start_y := maxi(0, int(floor(bounds.position.y / TERRAIN_TILE)))
	var end_y := mini(int(ceil(size.y / TERRAIN_TILE)), int(ceil(bounds.end.y / TERRAIN_TILE)))
	var direction := _country_center(country_id) - origin
	if direction.length_squared() < 1.0:
		direction = Vector2.RIGHT
	var direction_length_squared := maxf(1.0, direction.length_squared())
	var new_color := OWN if new_owner == 0 else ENEMY if new_owner == 1 else LAND
	var country_seed := absi(country_id.hash())
	var tiles: Array = []
	for gy in range(start_y, end_y):
		for gx in range(start_x, end_x):
			var tile_origin := Vector2(gx, gy) * TERRAIN_TILE
			var center := tile_origin + Vector2(TERRAIN_TILE * 0.5, TERRAIN_TILE * 0.5)
			if not Geometry2D.is_point_in_polygon(center, polygon):
				continue
			var advance := clampf((center - origin).dot(direction) / direction_length_squared, 0.0, 1.0)
			var variation := absi(country_seed + gx * 92821 + gy * 68917) % 9
			var tile_color := new_color
			if variation <= 2:
				tile_color = new_color.lightened(0.10)
			elif variation >= 7:
				tile_color = new_color.darkened(0.10)
			tiles.append({"rect": Rect2(tile_origin, Vector2(TERRAIN_TILE, TERRAIN_TILE)), "advance": advance, "color": tile_color})
	return tiles

func _draw_capture_terrain_transition(effect: Dictionary) -> void:
	var progress := clampf(float(effect.get("time", 0.0)) / 1.25, 0.0, 1.0)
	for tile in effect.get("tiles", []):
		if float(tile.get("advance", 0.0)) <= progress:
			draw_rect(tile.get("rect", Rect2()), tile.get("color", OWN))

func _process(delta: float) -> void:
	for effect in capture_effects:
		effect["time"] = float(effect.get("time", 0.0)) + delta
	while not capture_effects.is_empty() and float(capture_effects[0].get("time", 0.0)) >= 1.25:
		capture_effects.pop_front()
	if capture_effects.is_empty() and not _has_animated_details():
		set_process(false)
		return
	queue_redraw()

func _country_center(country_id: String) -> Vector2:
	for feature in features:
		if str(feature.get("id", "")) != country_id:
			continue
		var rings: Array = feature.get("rings", [])
		if rings.is_empty() or not rings[0] is Array or rings[0].is_empty():
			return Vector2.ZERO
		var lon_sum := 0.0
		var lat_sum := 0.0
		var count := 0
		for coordinate in rings[0]:
			if coordinate is Array and coordinate.size() >= 2:
				lon_sum += float(coordinate[0])
				lat_sum += float(coordinate[1])
				count += 1
		if count > 0:
			return _project(lon_sum / count, lat_sum / count)
	return Vector2.ZERO

func _project(lon: float, lat: float) -> Vector2:
	var usable := Rect2(8, 8, max(1.0, size.x - 16), max(1.0, size.y - 16))
	var scale := minf(usable.size.x / 360.0, usable.size.y / (view_max_lat - view_min_lat))
	var map_size := Vector2(360.0 * scale, (view_max_lat - view_min_lat) * scale)
	var offset := usable.position + (usable.size - map_size) * 0.5
	var x := (lon + 180.0) * scale
	var clamped_lat := clampf(lat, view_min_lat, view_max_lat)
	var y := (view_max_lat - clamped_lat) * scale
	var base_point := offset + Vector2(x, y)
	var center := usable.get_center()
	var point := center + (base_point - center) * zoom + pan
	return Vector2(round(point.x / PIXEL_STEP) * PIXEL_STEP, round(point.y / PIXEL_STEP) * PIXEL_STEP)

func _draw() -> void:
	_draw_pixel_ocean()
	if not map_ready:
		draw_string(ThemeDB.fallback_font, Vector2(16, 28), "WORLD MAP DATA MISSING", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		return
	for x in range(0, int(size.x), 16):
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID, 1.0, false)
	for y in range(0, int(size.y), 16):
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID, 1.0, false)
	for feature in features:
		var id := str(feature.get("id", ""))
		var owner := int(owners.get(id, -1))
		var transition: Dictionary = _capture_transition_for(id)
		var fill := LAND
		if owner == 0:
			fill = OWN
		elif owner == 1:
			fill = ENEMY
		if bool(country_details.get(id, {}).get("ruins", false)):
			fill = Color("#777b83")
		if not transition.is_empty() and bool(transition.get("success", false)):
			var previous_owner := int(transition.get("from_owner", 1))
			fill = OWN if previous_owner == 0 else ENEMY if previous_owner == 1 else LAND
		elif id == selected_id:
			fill = SELECTED
		for ring in feature.get("rings", []):
			var points := PackedVector2Array()
			for coordinate in ring:
				if coordinate is Array and coordinate.size() >= 2:
					points.append(_project(float(coordinate[0]), float(coordinate[1])))
			if points.size() < 3:
				continue
			var xs: Array[float] = []
			for point in points:
				xs.append(point.x)
			xs.sort()
			if xs.size() > 1 and xs[xs.size() - 1] - xs[0] > size.x * 0.75:
				continue
			draw_colored_polygon(points, fill)
			_draw_pixel_terrain(points, fill, id)
			if not transition.is_empty() and bool(transition.get("success", false)):
				_draw_capture_terrain_transition(transition)
			draw_polyline(points, Color("#17231f"), 5.0, false)
			var owner_edge := Color("#a5d982") if owner == 0 else Color("#e58a72") if owner == 1 else Color("#c8bd8c")
			draw_polyline(points, owner_edge, 2.0, false)
	_draw_infrastructure_details()
	_draw_country_labels()
	_draw_capital_markers()
	_draw_building_markers()
	_draw_battles()
	_draw_capture_effects()
	_draw_legend()

func _draw_pixel_ocean() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), OCEAN)
	var tile := 16.0
	for y in range(0, int(size.y / tile) + 1):
		for x in range(0, int(size.x / tile) + 1):
			var seed_value := (x * 17 + y * 31) % 11
			var origin := Vector2(x * tile, y * tile)
			if seed_value == 0 or seed_value == 4:
				var shade := WATER_LIGHT if seed_value == 0 else WATER_DARK
				draw_rect(Rect2(origin, Vector2(tile, tile)), shade)
			if seed_value == 1 or seed_value == 5 or seed_value == 8:
				var wave_y := 3.0 + float((x + y) % 3) * 4.0
				var wave_color := Color("#4b8190") if seed_value != 8 else Color("#244b65")
				draw_rect(Rect2(origin + Vector2(2, wave_y), Vector2(7, 2)), wave_color)
				draw_rect(Rect2(origin + Vector2(10, wave_y + 3), Vector2(4, 2)), wave_color.lightened(0.08))

func _draw_pixel_terrain(polygon: PackedVector2Array, base: Color, country_id: String) -> void:
	if polygon.size() < 3:
		return
	var bounds: Rect2 = Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		bounds = bounds.expand(point)
	var start_x := maxi(0, int(floor(bounds.position.x / TERRAIN_TILE)))
	var end_x := mini(int(ceil(size.x / TERRAIN_TILE)), int(ceil(bounds.end.x / TERRAIN_TILE)))
	var start_y := maxi(0, int(floor(bounds.position.y / TERRAIN_TILE)))
	var end_y := mini(int(ceil(size.y / TERRAIN_TILE)), int(ceil(bounds.end.y / TERRAIN_TILE)))
	var country_seed := absi(country_id.hash())
	for gy in range(start_y, end_y):
		for gx in range(start_x, end_x):
			var tile_origin := Vector2(gx, gy) * TERRAIN_TILE
			var center := tile_origin + Vector2(TERRAIN_TILE * 0.5, TERRAIN_TILE * 0.5)
			if not Geometry2D.is_point_in_polygon(center, polygon):
				continue
			var variation := absi(country_seed + gx * 92821 + gy * 68917) % 17
			var tile_color := base
			if variation <= 3:
				tile_color = base.lightened(0.10)
			elif variation >= 13:
				tile_color = base.darkened(0.12)
			draw_rect(Rect2(tile_origin, Vector2(TERRAIN_TILE, TERRAIN_TILE)), tile_color)
			# Small terrain motifs make the map read as a tiled pixel-art world.
			if variation == 4 or variation == 5:
				var tree_color := Color("#315b3d") if variation == 4 else Color("#416b43")
				draw_rect(Rect2(tile_origin + Vector2(2, 1), Vector2(4, 3)), tree_color)
				draw_rect(Rect2(tile_origin + Vector2(3, 4), Vector2(2, 3)), Color("#594b32"))
			elif variation == 8:
				var hill_color := base.lightened(0.22)
				draw_rect(Rect2(tile_origin + Vector2(1, 4), Vector2(6, 2)), hill_color)
				draw_rect(Rect2(tile_origin + Vector2(3, 2), Vector2(3, 2)), hill_color)
			elif variation == 10 or variation == 11:
				var field_color := Color("#b5a45e") if base.get_luminance() < 0.48 else base.darkened(0.16)
				draw_rect(Rect2(tile_origin + Vector2(1, 2), Vector2(6, 1)), field_color)
				draw_rect(Rect2(tile_origin + Vector2(1, 5), Vector2(6, 1)), field_color)
			elif variation == 15:
				draw_rect(Rect2(tile_origin + Vector2(2, 2), Vector2(3, 3)), base.lightened(0.18))

func _draw_infrastructure_details() -> void:
	for country_id in country_details.keys():
		var details: Dictionary = country_details[country_id]
		var center := _country_center(str(country_id))
		if center == Vector2.ZERO or not Rect2(Vector2.ZERO, size).has_point(center):
			continue
		var city_level := int(details.get("city", 0))
		var factory_level := int(details.get("factory", 0))
		var port_level := int(details.get("port", 0))
		if zoom >= 1.45 and (city_level > 0 or factory_level > 0):
			var road_end := center + Vector2(25.0 + float(city_level) * 3.0, 19.0)
			var road_steps := 7
			for step in range(road_steps):
				var t := float(step) / float(road_steps - 1)
				var point := center.lerp(road_end, t)
				var snapped := Vector2(round(point.x / 4.0) * 4.0, round(point.y / 4.0) * 4.0)
				draw_rect(Rect2(snapped - Vector2(3, 3), Vector2(8, 8)), Color("#403b35"))
				draw_rect(Rect2(snapped - Vector2(1, 1), Vector2(4, 4)), Color("#b69a70"))
		if factory_level > 0 and zoom >= 1.2:
			var chimney := center + Vector2(25, -25)
			var smoke_frame := int(Time.get_ticks_msec() / 260) % 2
			draw_rect(Rect2(chimney, Vector2(6, 15)), Color("#574637"))
			draw_rect(Rect2(chimney + Vector2(1, -4 - smoke_frame * 3), Vector2(4, 4)), Color("#b5b7a5"))
			draw_rect(Rect2(chimney + Vector2(5, -8 - smoke_frame * 2), Vector2(3, 3)), Color("#858f8b"))
		if port_level > 0 and zoom >= 1.15:
			var dock := center + Vector2(-27.0, 25.0)
			var snapped_dock := Vector2(round(dock.x / 4.0) * 4.0, round(dock.y / 4.0) * 4.0)
			draw_rect(Rect2(snapped_dock - Vector2(7, 3), Vector2(30, 13)), Color("#172f3b"))
			draw_rect(Rect2(snapped_dock - Vector2(5, 2), Vector2(26, 9)), Color("#b58b57"))
			draw_rect(Rect2(snapped_dock - Vector2(3, 1), Vector2(22, 5)), Color("#d3ae70"))
			for pier_x in [1, 12, 23]:
				draw_rect(Rect2(snapped_dock + Vector2(pier_x, -6), Vector2(3, 8)), Color("#e0c17a"))
			if int(details.get("ships", 0)) > 0:
				var ship_frame := int(Time.get_ticks_msec() / 320) % 2
				draw_texture_rect(PIXEL_ART.naval_frame("warship", ship_frame), Rect2(snapped_dock + Vector2(7, -20), Vector2(18, 18)), false)

func _draw_building_markers() -> void:
	var font := ThemeDB.fallback_font
	var building_keys := ["farm", "factory", "market", "lab", "city", "port", "shipyard", "barracks", "fortress", "missile_silo", "air_defense", "radar", "artillery_depot"]
	for country_id in country_details.keys():
		if int(owners.get(country_id, 1)) != 0:
			continue
		if country_id != selected_id and zoom < 1.3:
			continue
		var details: Dictionary = country_details[country_id]
		var center := _country_center(str(country_id))
		if center == Vector2.ZERO or not Rect2(Vector2.ZERO, size).has_point(center):
			continue
		var active: Array[String] = []
		for key in building_keys:
			var level_key := str(key)
			var level := int(details.get(level_key, 0))
			if level > 0:
				active.append(level_key)
		var columns := 4
		var icon_size := 17.0 if country_id == selected_id else 13.0
		var gap := 2.0
		var rows := ceili(float(active.size()) / float(columns))
		for i in range(active.size()):
			var key := active[i]
			var icon := PIXEL_ART.building_icon(key)
			var col := i % columns
			var row := int(i / columns)
			var pos := center + Vector2((col - minf(float(active.size() - 1), 3.0) * 0.5) * (icon_size + gap) - icon_size * 0.5, 10.0 + row * (icon_size + gap))
			draw_rect(Rect2(pos - Vector2(1, 1), Vector2(icon_size + 2, icon_size + 2)), Color("#211b18"))
			draw_texture_rect(icon, Rect2(pos, Vector2(icon_size, icon_size)), false)
			var level := int(details.get(key, 0))
			draw_rect(Rect2(pos + Vector2(icon_size - 5, icon_size - 6), Vector2(7, 7)), Color("#2a2119"))
			draw_string(font, pos + Vector2(icon_size - 4, icon_size), str(level), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffe28a"))
		if country_id == selected_id or zoom >= 1.35:
			var units: Dictionary = details.get("units", {})
			var unit_y := center.y - (31.0 if country_id == selected_id else 22.0)
			var unit_size := 17.0 if country_id == selected_id else 12.0
			draw_texture_rect(PIXEL_ART.unit_icon("soldier"), Rect2(center.x - unit_size - 2.0, unit_y, unit_size, unit_size), false)
			draw_string(font, Vector2(center.x + 1.0, unit_y + unit_size - 2.0), str(int(details.get("troops", 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 8 if country_id == selected_id else 7, Color("#fff2c7"))
			if int(units.get("tank", 0)) > 0:
				draw_texture_rect(PIXEL_ART.unit_icon("tank"), Rect2(center.x + 17.0, unit_y, unit_size, unit_size), false)
			if int(units.get("artillery", 0)) > 0:
				draw_texture_rect(PIXEL_ART.unit_icon("artillery"), Rect2(center.x + 17.0, unit_y + unit_size, unit_size, unit_size), false)
			if int(details.get("ships", 0)) > 0:
				draw_texture_rect(PIXEL_ART.naval_icon("warship"), Rect2(center.x + 34.0, unit_y + unit_size, unit_size, unit_size), false)

func _draw_capital_markers() -> void:
	if zoom < 1.35:
		return
	for feature in features:
		var country_id := str(feature.get("id", ""))
		if not country_details.has(country_id):
			continue
		var center := _country_center(country_id)
		if center == Vector2.ZERO or not Rect2(Vector2.ZERO, size).has_point(center):
			continue
		var details: Dictionary = country_details[country_id]
		var capital_name := str(details.get("capital", ""))
		if capital_name.is_empty():
			continue
		var marker := Vector2(round(center.x / 4.0) * 4.0, round(center.y / 4.0) * 4.0)
		var city_level := int(details.get("city", 0))
		var city_scale := 1.0 + minf(float(city_level), 4.0) * 0.12
		var roof := Color("#e7b85d") if int(owners.get(country_id, 1)) == 0 else Color("#c87958")
		var wall := Color("#ead9ad")
		var shadow := Color("#28211c")
		# Tiny pixel-art capital: three buildings, dark outlines, lit windows and a flag.
		var base := marker + Vector2(-11, -7)
		_draw_pixel_building(base, Vector2(9, 10) * city_scale, roof, wall, shadow)
		_draw_pixel_building(base + Vector2(11, -5), Vector2(11, 15) * city_scale, roof.lightened(0.12), wall, shadow)
		_draw_pixel_building(base + Vector2(24, 1), Vector2(8, 9) * city_scale, roof.darkened(0.08), wall, shadow)
		draw_rect(Rect2(marker + Vector2(16, -19), Vector2(2, 15)), shadow)
		var flag_color := Color("#65bd59") if int(owners.get(country_id, 1)) == 0 else Color("#d65b4d")
		draw_rect(Rect2(marker + Vector2(18, -19), Vector2(9, 6)), flag_color)
		draw_rect(Rect2(marker + Vector2(18, -13), Vector2(9, 2)), Color("#f3e8ce"))
		if zoom >= 1.8:
			var font := ThemeDB.fallback_font
			var label_size := font.get_string_size(capital_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 8)
			draw_string(font, marker + Vector2(18 - label_size.x * 0.5, 15), capital_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff0cf"))

func _draw_pixel_building(origin: Vector2, building_size: Vector2, roof: Color, wall: Color, outline: Color) -> void:
	var body := Rect2(origin, building_size)
	draw_rect(body.grow(1.0), outline)
	draw_rect(body, wall)
	var roof_height := maxf(3.0, building_size.y * 0.32)
	draw_rect(Rect2(origin + Vector2(-1, 0), Vector2(building_size.x + 2, roof_height)), roof)
	draw_rect(Rect2(origin + Vector2(2, roof_height + 3), Vector2(2, 3)), Color("#6d9ac0"))
	draw_rect(Rect2(origin + Vector2(building_size.x - 4, roof_height + 3), Vector2(2, 3)), Color("#6d9ac0"))
	draw_rect(Rect2(origin + Vector2(building_size.x * 0.5 - 1, building_size.y - 4), Vector2(3, 4)), outline)

func _draw_country_labels() -> void:
	var font := ThemeDB.fallback_font
	for feature in features:
		var id := str(feature.get("id", ""))
		if not country_details.has(id):
			continue
		if id != selected_id and zoom < 1.55:
			continue
		var center := _country_center(id)
		if center == Vector2.ZERO or not Rect2(Vector2.ZERO, size).has_point(center):
			continue
		var details: Dictionary = country_details[id]
		var country_name := str(details.get("name", id))
		var troop_count := int(details.get("troops", 0))
		var label_text := "%s  %d" % [country_name, troop_count]
		var font_size := 9 if id == selected_id else 7
		var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var label_rect := Rect2(center.x - text_size.x * 0.5 - 4, center.y - 15, text_size.x + 8, 20)
		draw_rect(label_rect, Color("#101827dd"))
		draw_rect(label_rect, SELECTED if id == selected_id else BORDER, false, 1.0)
		draw_string(font, Vector2(center.x - text_size.x * 0.5, center.y - 2), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#fff4d5"))
		var symbols := ""
		if int(details.get("factory", 0)) > 0:
			symbols += "F"
		if int(details.get("lab", 0)) > 0:
			symbols += "R"
		if int(details.get("base", 0)) > 0:
			symbols += "A"
		if int(details.get("port", 0)) > 0:
			symbols += "P"
		if bool(details.get("ruins", false)):
			symbols = "X"
		if not symbols.is_empty():
			draw_string(font, Vector2(center.x - 4, center.y + 12), symbols, HORIZONTAL_ALIGNMENT_CENTER, -1, 8, Color("#ffd36e"))

func _draw_pixel_route(start: Vector2, finish: Vector2, color: Color) -> void:
	var distance := start.distance_to(finish)
	var steps := maxi(1, int(distance / 7.0))
	for i in range(steps + 1):
		var point := start.lerp(finish, float(i) / float(steps))
		var snapped := Vector2(round(point.x / 4.0) * 4.0, round(point.y / 4.0) * 4.0)
		draw_rect(Rect2(snapped - Vector2(2, 2), Vector2(4, 4)), color)

func _draw_battles() -> void:
	for battle in active_battles:
		var start := _country_center(str(battle.get("source", "")))
		var finish := _country_center(str(battle.get("target", "")))
		if start == Vector2.ZERO or finish == Vector2.ZERO:
			continue
		var attacker_owner := int(battle.get("attacker_owner", 0))
		var is_naval := bool(battle.get("naval", false))
		var route_color := Color("#f5d36b") if attacker_owner == 0 else Color("#ed806e")
		if is_naval:
			_draw_pixel_route(start, finish, Color("#78c6e8"))
		else:
			_draw_pixel_route(start, finish, route_color)
		var progress := clampf(float(battle.get("elapsed", 0.0)) / maxf(0.1, float(battle.get("duration", 9.0))), 0.0, 1.0)
		var marker := start.lerp(finish, progress)
		if not is_naval:
			var battle_units: Dictionary = battle.get("units", {})
			var artillery_count := int(battle_units.get("artillery", 0))
			if artillery_count > 0:
				_draw_artillery_salvo(start, finish, progress, artillery_count)
		var snapped_marker := Vector2(round(marker.x / 4.0) * 4.0, round(marker.y / 4.0) * 4.0)
		var sprite_frame := int(Time.get_ticks_msec() / 170) % 2
		_draw_troop_convoy(start, finish, progress, battle, is_naval, route_color, sprite_frame)
		var force_text := str(int(battle.get("troops", 0)))
		draw_string(ThemeDB.fallback_font, snapped_marker + Vector2(11, 3), force_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff2c7"))
		draw_rect(Rect2(finish - Vector2(5, 5), Vector2(10, 10)), Color("#211b17"))
		draw_rect(Rect2(finish - Vector2(3, 3), Vector2(6, 6)), route_color)
		if progress >= 0.72:
			var impact_phase := clampf((progress - 0.72) / 0.28, 0.0, 1.0)
			var impact_radius := 5.0 + impact_phase * 15.0
			var impact_color := Color("#ffd36b") if sprite_frame == 0 else Color("#ed7951")
			impact_color.a = 1.0 - impact_phase * 0.65
			for spark in range(8):
				var spark_angle := TAU * float(spark) / 8.0
				var spark_pos := finish + Vector2(cos(spark_angle), sin(spark_angle)) * impact_radius
				var spark_pixel := Vector2(round(spark_pos.x / 4.0) * 4.0, round(spark_pos.y / 4.0) * 4.0)
				draw_rect(Rect2(spark_pixel - Vector2(2, 2), Vector2(4, 4)), impact_color)

func _draw_troop_convoy(start: Vector2, finish: Vector2, progress: float, battle: Dictionary, is_naval: bool, route_color: Color, sprite_frame: int) -> void:
	var direction := finish - start
	if direction.length_squared() < 1.0:
		return
	var forward := direction.normalized()
	var side := Vector2(-forward.y, forward.x)
	var troops := maxi(1, int(battle.get("troops", 1)))
	var count := 3 if is_naval else clampi(int(ceil(sqrt(float(troops) / 8.0))), 3, 9)
	var units: Dictionary = battle.get("units", {})
	var moving_kind := "tank" if int(units.get("tank", 0)) > 0 else "soldier"
	for index in range(count):
		var row := int(index / 3)
		var column := (index % 3) - 1
		var lag := float(row) * 0.035 + float(absi(column)) * 0.012
		var unit_progress := clampf(progress - lag, 0.0, 1.0)
		var lateral_offset := float(column) * (8.0 if is_naval else 10.0)
		var trail_offset := float(row) * (7.0 if is_naval else 9.0)
		var position := start.lerp(finish, unit_progress) + side * lateral_offset - forward * trail_offset
		var snapped := Vector2(round(position.x / 4.0) * 4.0, round(position.y / 4.0) * 4.0)
		var unit_size := 18.0 if index == 0 else 13.0
		draw_rect(Rect2(snapped - Vector2(unit_size * 0.5 + 1.0, unit_size * 0.5), Vector2(unit_size + 2.0, unit_size)), Color("#171719"))
		if is_naval:
			draw_texture_rect(PIXEL_ART.naval_frame("warship", (sprite_frame + index) % 2), Rect2(snapped - Vector2(unit_size * 0.5, unit_size * 0.5), Vector2(unit_size, unit_size)), false)
		else:
			draw_texture_rect(PIXEL_ART.unit_frame(moving_kind, (sprite_frame + index) % 2), Rect2(snapped - Vector2(unit_size * 0.5, unit_size * 0.5), Vector2(unit_size, unit_size)), false)
		draw_rect(Rect2(snapped - Vector2(unit_size * 0.5 + 1.0, unit_size * 0.5), Vector2(unit_size + 2.0, unit_size)), route_color, false, 1.0)

func _draw_artillery_salvo(start: Vector2, finish: Vector2, progress: float, artillery_count: int) -> void:
	var distance := start.distance_to(finish)
	var shell_count := mini(3, maxi(1, int(ceil(float(artillery_count) / 3.0))))
	for shell_index in range(shell_count):
		var phase := fposmod(progress + float(shell_index) / float(shell_count), 1.0)
		var point := start.lerp(finish, phase)
		point.y -= sin(phase * PI) * minf(28.0, distance * 0.12)
		var snapped := Vector2(round(point.x / 4.0) * 4.0, round(point.y / 4.0) * 4.0)
		draw_rect(Rect2(snapped - Vector2(4, 4), Vector2(8, 8)), Color("#3b2418"))
		draw_rect(Rect2(snapped - Vector2(2, 2), Vector2(4, 4)), Color("#ffd477"))
		var trail := snapped - Vector2(4, -4)
		draw_rect(Rect2(trail, Vector2(3, 3)), Color("#f08b45"))

func _draw_capture_effects() -> void:
	for effect in capture_effects:
		var center := _country_center(str(effect.get("country", "")))
		if center == Vector2.ZERO:
			continue
		var progress := clampf(float(effect.get("time", 0.0)) / 1.25, 0.0, 1.0)
		var radius := 8.0 + progress * 34.0
		var color := Color("#f4d36f") if bool(effect.get("success", false)) else Color("#e36b59")
		color.a = 1.0 - progress
		for i in range(16):
			var angle := TAU * float(i) / 16.0
			var point := center + Vector2(cos(angle), sin(angle)) * radius
			var snapped := Vector2(round(point.x / 4.0) * 4.0, round(point.y / 4.0) * 4.0)
			draw_rect(Rect2(snapped - Vector2(2, 2), Vector2(4, 4)), color)
		draw_rect(Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0)), color, false, 2.0)

func _draw_legend() -> void:
	var y := size.y - 15.0
	draw_rect(Rect2(10, y - 9, 9, 9), OWN)
	draw_string(ThemeDB.fallback_font, Vector2(23, y), "YOUR LAND", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f4f0d8"))
	draw_rect(Rect2(105, y - 9, 9, 9), ENEMY)
	draw_string(ThemeDB.fallback_font, Vector2(118, y), "RIVAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f4f0d8"))
	draw_rect(Rect2(174, y - 9, 9, 9), SELECTED)
	draw_string(ThemeDB.fallback_font, Vector2(187, y), "SELECTED", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f4f0d8"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.15)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.15)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pointer_down = true
				dragging = false
				drag_distance = 0.0
				last_pointer = event.position
			else:
				pointer_down = false
				if not dragging:
					_pick_country(event.position)
				dragging = false
	elif event is InputEventMouseMotion and pointer_down:
		_apply_drag(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			pointer_down = true
			dragging = false
			drag_distance = 0.0
			last_pointer = event.position
		else:
			pointer_down = false
			if not dragging:
				_pick_country(event.position)
			dragging = false
	elif event is InputEventScreenDrag:
		_apply_drag(event.position)

func _apply_drag(position: Vector2) -> void:
	var movement := position - last_pointer
	drag_distance += movement.length()
	if drag_distance > 7.0:
		dragging = true
	if dragging:
		pan += movement
		pan.x = clampf(pan.x, -size.x * zoom, size.x * zoom)
		pan.y = clampf(pan.y, -size.y * zoom, size.y * zoom)
		queue_redraw()
	last_pointer = position

func zoom_in() -> void:
	_zoom_at(size * 0.5, 1.25)

func zoom_out() -> void:
	_zoom_at(size * 0.5, 0.8)

func reset_view() -> void:
	zoom = 1.0
	pan = Vector2.ZERO
	queue_redraw()

func _zoom_at(point: Vector2, factor: float) -> void:
	var previous_zoom := zoom
	zoom = clampf(zoom * factor, 1.0, 4.5)
	if is_equal_approx(previous_zoom, zoom):
		return
	var center := size * 0.5
	var relative := point - center - pan
	pan = point - center - relative * (zoom / previous_zoom)
	pan.x = clampf(pan.x, -size.x * zoom, size.x * zoom)
	pan.y = clampf(pan.y, -size.y * zoom, size.y * zoom)
	queue_redraw()

func _pick_country(point: Vector2) -> void:
	for feature in features:
		var id := str(feature.get("id", ""))
		if not owners.has(id):
			continue
		for ring in feature.get("rings", []):
			var polygon := PackedVector2Array()
			for coordinate in ring:
				polygon.append(_project(float(coordinate[0]), float(coordinate[1])))
			if polygon.size() >= 3 and Geometry2D.is_point_in_polygon(point, polygon):
				country_selected.emit(id)
				return
