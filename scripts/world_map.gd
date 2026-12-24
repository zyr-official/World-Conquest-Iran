extends Control
class_name WorldMap

signal country_selected(country_id: String)

const MAP_FILE := "res://data/world_map.json"
const LAND := Color("#34465c")
const BORDER := Color("#71849b")
const OWN := Color("#258b70")
const ENEMY := Color("#8b4c58")
const SELECTED := Color("#e2b34c")
const OCEAN := Color("#101d2d")

var features: Array = []
var owners: Dictionary = {}
var selected_id := "IRN"
var map_ready := false
var view_min_lat := -58.0
var view_max_lat := 85.0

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
	for country in country_list:
		if country is Dictionary:
			owners[str(country.get("id", ""))] = int(country.get("owner", 1))
	selected_id = current_selection
	queue_redraw()

func _project(lon: float, lat: float) -> Vector2:
	var usable := Rect2(8, 8, max(1.0, size.x - 16), max(1.0, size.y - 16))
	var scale := minf(usable.size.x / 360.0, usable.size.y / (view_max_lat - view_min_lat))
	var map_size := Vector2(360.0 * scale, (view_max_lat - view_min_lat) * scale)
	var offset := usable.position + (usable.size - map_size) * 0.5
	var x := (lon + 180.0) * scale
	var clamped_lat := clampf(lat, view_min_lat, view_max_lat)
	var y := (view_max_lat - clamped_lat) * scale
	return offset + Vector2(x, y)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), OCEAN)
	if not map_ready:
		draw_string(ThemeDB.fallback_font, Vector2(16, 28), "World map data unavailable", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		return
	for feature in features:
		var id := str(feature.get("id", ""))
		var owner := int(owners.get(id, -1))
		var fill := LAND
		if owner == 0:
			fill = OWN
		elif owner == 1:
			fill = ENEMY
		if id == selected_id:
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
			draw_polyline(points, BORDER, 0.8, true)
	if size.x > 400:
		draw_string(ThemeDB.fallback_font, Vector2(14, size.y - 12), "WORLD MAP • Select a highlighted campaign country", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#aebdd0"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick_country(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_pick_country(event.position)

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
