extends Control

const BG := Color("#101827")
const PANEL := Color("#1b2940")
const ACCENT := Color("#e6b84f")
const OWN := Color("#247b67")
const ENEMY := Color("#874653")
const TEXT := Color("#f2f4f8")
const COUNTRY_DATA := "res://data/countries.json"

var gold := 180
var manpower := 120
var turn := 1
var selected_id := "IRN"
var countries: Array[Dictionary] = []
var country_buttons: Dictionary = {}
var world_map
var gold_label: Label
var manpower_label: Label
var turn_label: Label
var info_label: Label
var status_label: Label
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_load_country_data()
	_build_ui()
	_select_country(selected_id)
	_refresh()

func _load_country_data() -> void:
	var file := FileAccess.open(COUNTRY_DATA, FileAccess.READ)
	if file == null:
		status_label = null
		push_error("Cannot open countries.json")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not parsed.get("countries") is Array:
		push_error("countries.json has an invalid format")
		return
	countries.clear()
	for raw in parsed["countries"]:
		if not raw is Dictionary:
			continue
		var c: Dictionary = raw.duplicate(true)
		c["owner"] = 0 if str(c.get("id", "")) == "IRN" else 1
		c["troops"] = int(c.get("army", 0))
		c["gold"] = 0
		countries.append(c)

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 12
	scroll.offset_top = 12
	scroll.offset_right = -12
	scroll.offset_bottom = -12
	add_child(scroll)

	var root := VBoxContainer.new()
	root.custom_minimum_size.x = 380
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 10)
	scroll.add_child(root)

	var header := Label.new()
	header.text = "WORLD CONQUEST"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 27)
	header.add_theme_color_override("font_color", ACCENT)
	root.add_child(header)

	var subtitle := Label.new()
	subtitle.text = "فرماندهی جهان • نسخه آزمایشی"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", TEXT)
	root.add_child(subtitle)

	var resources := HBoxContainer.new()
	root.add_child(resources)
	gold_label = _make_label(resources, "طلا: ۱۸۰")
	manpower_label = _make_label(resources, "نیروی انسانی: ۱۲۰")

	turn_label = Label.new()
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label.add_theme_color_override("font_color", ACCENT)
	root.add_child(turn_label)

	var map_panel := PanelContainer.new()
	map_panel.add_theme_stylebox_override("panel", _style(PANEL, 14))
	root.add_child(map_panel)
	var map_box := VBoxContainer.new()
	map_panel.add_child(map_box)
	var map_hint := Label.new()
	map_hint.text = "نقشه جهان — برای انتخاب کشور روی آن ضربه بزن"
	map_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_hint.add_theme_color_override("font_color", TEXT)
	map_box.add_child(map_hint)

	world_map = preload("res://scripts/world_map.gd").new()
	world_map.custom_minimum_size = Vector2(0, 310)
	world_map.country_selected.connect(_on_map_country_selected)
	map_box.add_child(world_map)
	world_map.set_campaign_state(countries, selected_id)
	country_buttons.clear()

	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", _style(PANEL, 12))
	root.add_child(info_panel)
	info_label = Label.new()
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.add_theme_color_override("font_color", TEXT)
	info_panel.add_child(info_label)

	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 7)
	actions.add_theme_constant_override("v_separation", 7)
	root.add_child(actions)
	_add_action(actions, "استخدام ۱۰ سرباز • ۵۰ طلا", _recruit)
	_add_action(actions, "حمله به قلمرو انتخابی", _attack)
	_add_action(actions, "پایان نوبت", _end_turn)
	_add_action(actions, "ذخیره بازی", _save_game)
	_add_action(actions, "بارگذاری بازی", _load_game)
	_add_action(actions, "شروع با کشور انتخاب‌شده", _start_with_selected_country)\n\t_add_action(actions, "راهنما", _show_help)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", ACCENT)
	root.add_child(status_label)

func _make_label(parent: Control, value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", TEXT)
	parent.add_child(label)
	return label

func _add_action(parent: Control, caption: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(callback)
	parent.add_child(b)

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _country(id: String) -> Dictionary:
	for c in countries:
		if str(c.get("id", "")) == id:
			return c
	return {}

func _on_map_country_selected(id: String) -> void:
	if _country(id).is_empty():
		_set_status("این کشور در نسخه فعلی قابل بازی نیست؛ در نقشه فقط نمایش داده می‌شود.")
		return
	_select_country(id)

func _select_country(id: String) -> void:
	selected_id = id
	var c := _country(id)
	if c.is_empty():
		return
	var owner_name := "بازیکن" if int(c.owner) == 0 else "رقیب"
	info_label.text = "%s  |  پایتخت: %s\nکنترل: %s  |  نیرو: %d  |  درآمد هر نوبت: %d" % [c.name, c.capital, owner_name, int(c.troops), int(c.income)]
	_refresh()

func _start_with_selected_country() -> void:
	var chosen := _country(selected_id)
	if chosen.is_empty():
		_set_status("ابتدا یک کشور را از روی نقشه انتخاب کن.")
		return
	for c in countries:
		c["owner"] = 1
		c["gold"] = 0
	chosen["owner"] = 0
	chosen["troops"] = max(60, int(chosen.get("army", 60)))
	gold = max(120, int(chosen.get("income", 10)) * 8)
	manpower = 120
	turn = 1
	_set_status("بازی جدید آغاز شد؛ کشور شما: %s" % chosen.name)
	_select_country(selected_id)

func _recruit() -> void:
	var c := _country(selected_id)
	if c.is_empty() or int(c.owner) != 0:
		_set_status("برای استخدام باید قلمرو خودت را انتخاب کنی.")
		return
	if gold < 50 or manpower < 10:
		_set_status("منابع کافی نداری.")
		return
	gold -= 50
	manpower -= 10
	c["troops"] = int(c.troops) + 10
	_set_status("۱۰ سرباز در %s استخدام شدند." % c.name)
	_refresh()

func _attack() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.owner) == 0:
		_set_status("یک قلمرو دشمن را انتخاب کن.")
		return
	var adjacent := false
	for c in countries:
		if int(c.owner) == 0 and str(c.id) in target.get("neighbors", []):
			adjacent = true
			break
	if not adjacent:
		_set_status("این قلمرو با مرز زمینی به قلمروهای تو متصل نیست.")
		return
	var army := 0
	for c in countries:
		if int(c.owner) == 0:
			army += int(c.troops)
	var defense := int(target.troops)
	var required := defense + 20
	if army < required:
		_set_status("نیروی کافی نیست؛ مجموع ارتش تو %d و نیروی لازم %d است." % [army, required])
		return
	var loss := int(ceil(float(defense) * 0.45))
	var remaining := army - loss
	var owned: Array[Dictionary] = []
	for c in countries:
		if int(c.owner) == 0:
			owned.append(c)
	var per_country := int(ceil(float(loss) / max(1, owned.size())))
	for c in owned:
		c["troops"] = max(1, int(c.troops) - per_country)
	target["owner"] = 0
	target["troops"] = max(8, int(remaining / max(1, owned.size() + 1)))
	_set_status("قلمرو %s تصرف شد!" % target.name)
	_refresh()

func _end_turn() -> void:
	turn += 1
	var income := 0
	for c in countries:
		if int(c.owner) == 0:
			income += int(c.income)
		else:
			c["gold"] = int(c.get("gold", 0)) + int(c.income)
	gold += income
	_run_ai_turns()
	_set_status("درآمد تو: %d طلا • نوبت %d آغاز شد." % [income, turn])
	_refresh()

func _run_ai_turns() -> void:
	for c in countries:
		if int(c.owner) == 0:
			continue
		var treasury := int(c.get("gold", 0))
		if treasury >= 50 and int(c.troops) < 240:
			c["gold"] = treasury - 50
			c["troops"] = int(c.troops) + 10
			continue
		var candidates: Array[Dictionary] = []
		for other in countries:
			if int(other.owner) == 0 and str(other.id) in c.get("neighbors", []):
				candidates.append(other)
		if candidates.is_empty():
			continue
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.troops) < int(b.troops)
		)
		var target: Dictionary = candidates[0]
		if int(c.troops) > int(target.troops) + 28 and rng.randf() < 0.18:
			var attack_power := int(c.troops)
			var defense := int(target.troops)
			if attack_power > defense + 15:
				target["owner"] = int(c.owner)
				target["troops"] = max(6, int((attack_power - defense) / 2))
				c["troops"] = max(5, int(attack_power * 0.55))

func _save_game() -> void:
	var state := {"gold": gold, "manpower": manpower, "turn": turn, "selected_id": selected_id, "countries": countries}
	var result := SaveManager.save_campaign(state)
	_set_status("بازی ذخیره شد." if result == OK else "ذخیره بازی ناموفق بود.")
	
func _load_game() -> void:
	var state := SaveManager.load_campaign()
	if state.is_empty():
		_set_status("فایل ذخیره‌ای پیدا نشد.")
		return
	gold = int(state.get("gold", gold))
	manpower = int(state.get("manpower", manpower))
	turn = int(state.get("turn", turn))
	selected_id = str(state.get("selected_id", "IRN"))
	var saved: Variant = state.get("countries", [])
	if saved is Array:
		countries.clear()
		for c in saved:
			if c is Dictionary:
				countries.append(c)
	_set_status("ذخیره بازی بارگذاری شد.")
	_select_country(selected_id)
	_refresh()

func _show_help() -> void:
	_set_status("قلمروهای هم‌مرز را تصرف کن، نیرو استخدام کن و با پایان هر نوبت درآمد بگیر. دشمنان نیز نوبت خود را بازی می‌کنند.")

func _set_status(message: String) -> void:
	if status_label != null:
		status_label.text = message

func _refresh() -> void:
	if gold_label == null:
		return
	gold_label.text = "طلا: %d" % gold
	manpower_label.text = "نیروی انسانی: %d" % manpower
	turn_label.text = "نوبت %d" % turn
	if world_map != null:
		world_map.set_campaign_state(countries, selected_id)
