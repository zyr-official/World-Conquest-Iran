extends Control

const BG := Color("#101827")
const PANEL := Color("#1b2940")
const ACCENT := Color("#e6b84f")
const TEXT := Color("#f2f4f8")
const COUNTRY_DATA := "res://data/countries.json"

const RECRUIT_COST := 50
const RECRUIT_MANPOWER := 10
const RECRUIT_AMOUNT := 10
const ECONOMY_COST := 100
const ECONOMY_INCOME_GAIN := 3
const FORTIFY_COST := 80
const FORTIFY_AMOUNT := 20
const BATTLE_DURATION := 9.0
const START_CEASEFIRE := 25.0

const INDUSTRY_COST := 150
const INDUSTRY_INCOME_GAIN := 5
const BUNKER_COST := 120
const BUNKER_DEFENSE := 20
const ALLIANCE_TURNS := 4
const PEACE_TURNS := 3

var gold := 180
var manpower := 120
var turn := 1
var selected_id := "IRN"
var countries: Array[Dictionary] = []
var world_map: Control
var gold_label: Label
var manpower_label: Label
var turn_label: Label
var info_label: Label
var status_label: Label
var rng := RandomNumberGenerator.new()
var active_battles: Array[Dictionary] = []
var battle_clock := 0.0
var ceasefire_remaining := START_CEASEFIRE
var attack_force_ratio := 0.65
var battle_label: Label
var attack_force_slider: HSlider
var ai_decision_timer := 3.5
var diplomacy: Dictionary = {}
var diplomacy_turns: Dictionary = {}

func _ready() -> void:
	rng.randomize()
	_load_country_data()
	_build_ui()
	if not _country(selected_id).is_empty():
		_select_country(selected_id)
	elif not countries.is_empty():
		_select_country(str(countries[0].get("id", "")))
	_refresh()

func _process(delta: float) -> void:
	if ceasefire_remaining > 0.0:
		ceasefire_remaining = maxf(0.0, ceasefire_remaining - delta)
	battle_clock += delta
	if battle_clock >= 0.25:
		battle_clock = 0.0
		_update_battles()
		_update_battle_display()
	if ceasefire_remaining <= 0.0:
		ai_decision_timer -= delta
		if ai_decision_timer <= 0.0:
			ai_decision_timer = 3.5
			_run_ai_realtime()

func _load_country_data() -> void:
	var file := FileAccess.open(COUNTRY_DATA, FileAccess.READ)
	if file == null:
		push_error("Cannot open countries.json")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not parsed.get("countries") is Array:
		push_error("countries.json has an invalid format")
		return
	countries.clear()
	for raw in parsed["countries"]:
		if raw is Dictionary:
			var c: Dictionary = raw.duplicate(true)
			c["owner"] = 0 if str(c.get("id", "")) == "IRN" else 1
			c["troops"] = int(c.get("army", 50))
			c["gold"] = int(c.get("gold", 0))
			c["population"] = int(c.get("population", 5000000))
			c["stability"] = int(c.get("stability", 70))
			c["level"] = int(c.get("level", 1))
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
	header.add_theme_color_override("font_shadow_color", Color("#000000"))
	header.add_theme_constant_override("shadow_offset_x", 2)
	header.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(header)

	var subtitle := Label.new()
	subtitle.text = "فرماندهی جهان • اقتصاد، ارتش و جنگ"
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
	map_hint.text = "انتخاب کشور: ضربه بزن • جابه‌جایی: بکش"
	map_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_hint.add_theme_color_override("font_color", TEXT)
	map_box.add_child(map_hint)

	world_map = preload("res://scripts/world_map.gd").new()
	world_map.custom_minimum_size = Vector2(0, 310)
	world_map.country_selected.connect(_on_map_country_selected)
	map_box.add_child(world_map)
	var map_controls := HBoxContainer.new()
	map_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	map_box.add_child(map_controls)
	_add_map_control(map_controls, "−", Callable(world_map, "zoom_out"))
	_add_map_control(map_controls, "بازنشانی", Callable(world_map, "reset_view"))
	_add_map_control(map_controls, "+", Callable(world_map, "zoom_in"))
	world_map.set_campaign_state(countries, selected_id)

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
	_add_action(actions, "توسعه اقتصاد • ۱۰۰ طلا", _upgrade_economy)
	_add_action(actions, "تقویت دفاع • ۸۰ طلا", _fortify)
	_add_action(actions, "ساخت کارخانه • ۱۵۰ طلا", _build_industry)
	_add_action(actions, "ساخت پناهگاه • ۱۲۰ طلا", _build_bunker)
	_add_action(actions, "اعزام ارتش به قلمرو انتخابی", _attack)
	_add_action(actions, "اتحاد / لغو اتحاد", _toggle_alliance)
	_add_action(actions, "پیمان صلح • ۳ نوبت", _offer_peace)
	var force_caption := Label.new()
	force_caption.text = "درصد نیروی اعزامی: ۶۵٪"
	force_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	force_caption.add_theme_color_override("font_color", TEXT)
	root.add_child(force_caption)
	attack_force_slider = HSlider.new()
	attack_force_slider.min_value = 0.2
	attack_force_slider.max_value = 0.9
	attack_force_slider.step = 0.05
	attack_force_slider.value = attack_force_ratio
	attack_force_slider.value_changed.connect(func(value: float) -> void:
		attack_force_ratio = value
		force_caption.text = "درصد نیروی اعزامی: %d%%" % int(round(value * 100.0))
	)
	root.add_child(attack_force_slider)
	battle_label = Label.new()
	battle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_label.add_theme_color_override("font_color", ACCENT)
	root.add_child(battle_label)
	_add_action(actions, "پایان نوبت", _end_turn)
	_add_action(actions, "ذخیره بازی", _save_game)
	_add_action(actions, "بارگذاری بازی", _load_game)
	_add_action(actions, "شروع با کشور انتخاب‌شده", _start_with_selected_country)
	_add_action(actions, "راهنما", _show_help)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", ACCENT)
	root.add_child(status_label)

func _add_map_control(parent: Control, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(76, 38)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_stylebox_override("normal", _pixel_style(Color("#344b45")))
	button.add_theme_stylebox_override("hover", _pixel_style(Color("#496b5b")))
	button.pressed.connect(callback)
	parent.add_child(button)

func _make_label(parent: Control, value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", TEXT)
	parent.add_child(label)
	return label

func _add_action(parent: Control, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 54)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#f4f0d8"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.add_theme_stylebox_override("normal", _pixel_style(Color("#344b45")))
	button.add_theme_stylebox_override("hover", _pixel_style(Color("#496b5b")))
	button.add_theme_stylebox_override("pressed", _pixel_style(Color("#b58a3b")))
	button.add_theme_stylebox_override("focus", _pixel_style(Color("#496b5b")))
	button.pressed.connect(callback)
	parent.add_child(button)

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(0)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color("#0b141d")
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _pixel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(0)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color("#0b141d")
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _country(id: String) -> Dictionary:
	for country in countries:
		if str(country.get("id", "")) == id:
			return country
	return {}

func _on_map_country_selected(id: String) -> void:
	if _country(id).is_empty():
		_set_status("این کشور هنوز در داده‌های قابل‌بازی نیست.")
		return
	_select_country(id)

func _select_country(id: String) -> void:
	selected_id = id
	var country := _country(id)
	if country.is_empty():
		return
	var owner_name := "بازیکن" if int(country.get("owner", 1)) == 0 else "رقیب"
	info_label.text = "%s | پایتخت: %s\nکنترل: %s | نیرو: %d | درآمد: %d\nجمعیت: %s | ثبات: %d%% | سطح اقتصاد: %d" % [
		str(country.get("name", id)), str(country.get("capital", "نامشخص")), owner_name,
		int(country.get("troops", 0)), int(country.get("income", 0)),
		_format_population(int(country.get("population", 0))), int(country.get("stability", 70)),
		int(country.get("level", 1))
	]
	_refresh()

func _format_population(value: int) -> String:
	if value >= 1000000:
		return "%.1f میلیون" % (float(value) / 1000000.0)
	return str(value)

func _start_with_selected_country() -> void:
	var chosen := _country(selected_id)
	if chosen.is_empty():
		_set_status("ابتدا یک کشور را انتخاب کن.")
		return
	for country in countries:
		country["owner"] = 1
		country["gold"] = 0
	chosen["owner"] = 0
	chosen["troops"] = max(60, int(chosen.get("army", 60)))
	chosen["stability"] = 80
	gold = max(150, int(chosen.get("income", 10)) * 8)
	manpower = 120
	turn = 1
	active_battles.clear()
	diplomacy.clear()
	diplomacy_turns.clear()
	ceasefire_remaining = START_CEASEFIRE
	_set_status("کارزار جدید با کشور %s آغاز شد؛ آتش‌بس ۲۵ ثانیه‌ای برقرار است." % str(chosen.get("name", selected_id)))
	_select_country(selected_id)

func _recruit() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای استخدام باید قلمرو خودت را انتخاب کنی.")
		return
	if gold < RECRUIT_COST or manpower < RECRUIT_MANPOWER:
		_set_status("طلا یا نیروی انسانی کافی نداری.")
		return
	gold -= RECRUIT_COST
	manpower -= RECRUIT_MANPOWER
	country["troops"] = int(country.get("troops", 0)) + RECRUIT_AMOUNT
	_set_status("۱۰ سرباز در %s استخدام شدند." % country.get("name", selected_id))
	_select_country(selected_id)

func _upgrade_economy() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای توسعه اقتصاد، قلمرو خودت را انتخاب کن.")
		return
	if gold < ECONOMY_COST:
		_set_status("برای توسعه اقتصاد ۱۰۰ طلا لازم داری.")
		return
	gold -= ECONOMY_COST
	country["level"] = int(country.get("level", 1)) + 1
	country["income"] = int(country.get("income", 0)) + ECONOMY_INCOME_GAIN
	country["stability"] = min(100, int(country.get("stability", 70)) + 2)
	_set_status("اقتصاد %s ارتقا یافت؛ درآمد هر نوبت ۳ واحد بیشتر شد." % country.get("name", selected_id))
	_select_country(selected_id)

func _fortify() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای تقویت دفاع، قلمرو خودت را انتخاب کن.")
		return
	if gold < FORTIFY_COST:
		_set_status("برای ساخت استحکامات ۸۰ طلا لازم داری.")
		return
	gold -= FORTIFY_COST
	country["troops"] = int(country.get("troops", 0)) + FORTIFY_AMOUNT
	country["stability"] = min(100, int(country.get("stability", 70)) + 1)
	_set_status("دفاع %s تقویت شد؛ ۲۰ نیروی دفاعی اضافه شد." % country.get("name", selected_id))
	_select_country(selected_id)


func _build_industry() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای ساخت کارخانه باید قلمرو خودت را انتخاب کنی.")
		return
	if gold < INDUSTRY_COST:
		_set_status("برای ساخت کارخانه ۱۵۰ طلا لازم داری.")
		return
	gold -= INDUSTRY_COST
	country["income"] = int(country.get("income", 0)) + INDUSTRY_INCOME_GAIN
	country["industry_level"] = int(country.get("industry_level", 0)) + 1
	country["stability"] = min(100, int(country.get("stability", 70)) + 2)
	_set_status("کارخانه ساخته شد؛ درآمد این قلمرو در هر نوبت ۵ واحد افزایش یافت.")
	_select_country(selected_id)


func _build_bunker() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای ساخت پناهگاه باید قلمرو خودت را انتخاب کنی.")
		return
	if gold < BUNKER_COST:
		_set_status("برای ساخت پناهگاه ۱۲۰ طلا لازم داری.")
		return
	gold -= BUNKER_COST
	country["bunker_level"] = int(country.get("bunker_level", 0)) + 1
	_set_status("پناهگاه نظامی ساخته شد؛ قدرت دفاعی این کشور ۲۰ واحد افزایش یافت.")
	_select_country(selected_id)

func _toggle_alliance() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) == 0:
		_set_status("برای دیپلماسی، یک کشور رقیب را انتخاب کن.")
		return
	if str(diplomacy.get(selected_id, "")) == "alliance":
		diplomacy.erase(selected_id)
		diplomacy_turns.erase(selected_id)
		_set_status("اتحاد با %s لغو شد." % str(country.get("name", selected_id)))
	else:
		diplomacy[selected_id] = "alliance"
		diplomacy_turns[selected_id] = ALLIANCE_TURNS
		_set_status("اتحاد چهار نوبته با %s برقرار شد." % str(country.get("name", selected_id)))
	_refresh()

func _offer_peace() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) == 0:
		_set_status("برای پیمان صلح، یک کشور رقیب را انتخاب کن.")
		return
	if str(diplomacy.get(selected_id, "")) == "alliance":
		_set_status("با این کشور متحد هستی.")
		return
	diplomacy[selected_id] = "peace"
	diplomacy_turns[selected_id] = PEACE_TURNS
	_set_status("پیمان صلح سه نوبته با %s برقرار شد." % str(country.get("name", selected_id)))
	_refresh()

func _is_protected(country_id: String) -> bool:
	var relation := str(diplomacy.get(country_id, ""))
	return relation == "alliance" or relation == "peace"

func _relation_text(country_id: String) -> String:
	var relation := str(diplomacy.get(country_id, ""))
	var remaining := int(diplomacy_turns.get(country_id, 0))
	if relation == "alliance":
		return "متحد • %d نوبت" % remaining
	if relation == "peace":
		return "پیمان صلح • %d نوبت" % remaining
	return "بدون پیمان"

func _tick_diplomacy() -> void:
	for country_id in diplomacy_turns.keys():
		diplomacy_turns[country_id] = int(diplomacy_turns[country_id]) - 1
		if int(diplomacy_turns[country_id]) <= 0:
			diplomacy_turns.erase(country_id)
			diplomacy.erase(country_id)


func _attack() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.get("owner", 1)) == 0:
		_set_status("یک قلمرو دشمن را انتخاب کن.")
		return
	if _is_protected(selected_id):
		_set_status("با این کشور اتحاد یا پیمان صلح داری؛ ابتدا رابطه را لغو کن.")
		return
	if ceasefire_remaining > 0.0:
		_set_status("آتش‌بس آغاز بازی فعال است؛ %.0f ثانیه دیگر." % ceil(ceasefire_remaining))
		return
	for battle in active_battles:
		if str(battle.get("target", "")) == selected_id:
			_set_status("در حال حاضر برای این کشور نبردی جریان دارد.")
			return
	var source: Dictionary = {}
	for country in countries:
		if int(country.get("owner", 1)) != 0:
			continue
		if str(country.get("id", "")) not in target.get("neighbors", []):
			continue
		if int(country.get("troops", 0)) > int(source.get("troops", -1)):
			source = country
	if source.is_empty():
		_set_status("برای حمله باید یک قلمرو خودت را انتخاب کنی که با دشمن مرز دارد.")
		return
	var available := int(source.get("troops", 0))
	var committed := int(floor(float(available) * attack_force_ratio))
	if committed < 5:
		_set_status("نیروی کافی برای اعزام وجود ندارد.")
		return
	source["troops"] = available - committed
	active_battles.append({
		"source": str(source.get("id", "")),
		"target": selected_id,
		"troops": committed,
		"elapsed": 0.0,
		"duration": BATTLE_DURATION,
		"attacker_owner": 0
	})
	_set_status("ارتش %d نفره از %s به سمت %s حرکت کرد." % [
		committed, str(source.get("name", "")), str(target.get("name", selected_id))
	])
	_refresh()

func _update_battles() -> void:
	for i in range(active_battles.size() - 1, -1, -1):
		var battle: Dictionary = active_battles[i]
		battle["elapsed"] = float(battle.get("elapsed", 0.0)) + 0.25
		var target := _country(str(battle.get("target", "")))
		var source := _country(str(battle.get("source", "")))
		var attacker_owner := int(battle.get("attacker_owner", 0))
		if target.is_empty() or source.is_empty() or int(target.get("owner", 1)) == attacker_owner or _is_protected(str(battle.get("target", ""))):
			if not source.is_empty():
				source["troops"] = int(source.get("troops", 0)) + int(battle.get("troops", 0))
			active_battles.remove_at(i)
			continue
		if float(battle.get("elapsed", 0.0)) < float(battle.get("duration", BATTLE_DURATION)):
			continue
		var attackers := int(battle.get("troops", 0))
		var defenders := int(target.get("troops", 0)) + int(target.get("bunker_level", 0)) * BUNKER_DEFENSE
		if attackers > defenders:
			var survivors := max(5, attackers - int(ceil(float(defenders) * 0.65)))
			target["owner"] = attacker_owner
			target["troops"] = survivors
			target["stability"] = 45
			_set_status("پیروزی! %s تصرف شد؛ %d سرباز باقی ماند." % [
				str(target.get("name", battle.get("target", ""))), survivors
			])
		else:
			var defender_losses := min(defenders, int(ceil(float(attackers) * 0.55)))
			target["troops"] = max(1, defenders - defender_losses)
			_set_status("حمله به %s دفع شد؛ مدافعان %d نیرو از دست دادند." % [
				str(target.get("name", battle.get("target", ""))), defender_losses
			])
		active_battles.remove_at(i)
		_refresh()

func _update_battle_display() -> void:
	if battle_label == null:
		return
	var lines: PackedStringArray = []
	if ceasefire_remaining > 0.0:
		lines.append("آتش‌بس آغاز بازی: %d ثانیه" % int(ceil(ceasefire_remaining)))
	if active_battles.is_empty():
		lines.append("نبرد فعالی وجود ندارد")
	else:
		for battle in active_battles:
			var target := _country(str(battle.get("target", "")))
			var elapsed := float(battle.get("elapsed", 0.0))
			var duration := float(battle.get("duration", BATTLE_DURATION))
			var progress := int(clampf(elapsed / duration, 0.0, 1.0) * 100.0)
			lines.append("درگیری با %s • پیشرفت %d%% • مهاجمان %d" % [
				str(target.get("name", battle.get("target", ""))),
				progress, int(battle.get("troops", 0))
			])
	battle_label.text = "\n".join(lines)
	if world_map != null:
		world_map.set_battles(active_battles)


func _end_turn() -> void:
	turn += 1
	_tick_diplomacy()
	var income := 0
	var population_growth := 0
	for country in countries:
		if int(country.get("owner", 1)) == 0:
			var stability := int(country.get("stability", 70))
			var tax_modifier := 0.5 + float(stability) / 200.0
			income += int(round(float(country.get("income", 0)) * tax_modifier))
			population_growth += max(1, int(int(country.get("population", 0)) / 1000000))
			country["population"] = int(country.get("population", 0)) + population_growth * 100
			country["stability"] = min(100, stability + 1)
		else:
			country["gold"] = int(country.get("gold", 0)) + int(country.get("income", 0))
	gold += income
	manpower += min(25, population_growth)
	_run_ai_turns()
	_set_status("درآمد این نوبت: %d طلا | نیروی انسانی جدید: %d" % [income, min(25, population_growth)])
	_refresh()

func _run_ai_turns() -> void:
	# AI income and recruitment remain turn-based; all invasions are handled
	# by _run_ai_realtime() so territory is never captured instantly here.
	for country in countries:
		if int(country.get("owner", 1)) == 0:
			continue
		country["gold"] = int(country.get("gold", 0)) + int(country.get("income", 0))
		var treasury := int(country.get("gold", 0))
		if treasury >= RECRUIT_COST and int(country.get("troops", 0)) < 250:
			country["gold"] = treasury - RECRUIT_COST
			country["troops"] = int(country.get("troops", 0)) + RECRUIT_AMOUNT

func _run_ai_realtime() -> void:
	if active_battles.size() >= 3:
		return
	var candidates: Array[Dictionary] = []
	for country in countries:
		if int(country.get("owner", 1)) != 1:
			continue
		var target: Dictionary = {}
		for other in countries:
			if int(other.get("owner", 1)) != 0 or _is_protected(str(other.get("id", ""))):
				continue
			if str(other.get("id", "")) not in country.get("neighbors", []):
				continue
			var already_engaged := false
			for battle in active_battles:
				if str(battle.get("target", "")) == str(other.get("id", "")):
					already_engaged = true
					break
			if already_engaged:
				continue
			if target.is_empty() or int(other.get("troops", 0)) < int(target.get("troops", 0)):
				target = other
		if target.is_empty():
			continue
		var force := int(country.get("troops", 0))
		var defense := int(target.get("troops", 0))
		if force >= 35 and force * 0.45 > defense + 8:
			candidates.append({"source": country, "target": target, "force": force})
	if candidates.is_empty():
		return
	candidates.shuffle()
	var chosen: Dictionary = candidates[0]
	var source: Dictionary = chosen["source"]
	var target: Dictionary = chosen["target"]
	var committed := int(floor(float(chosen["force"]) * 0.45))
	if committed < 12:
		return
	source["troops"] = int(source.get("troops", 0)) - committed
	active_battles.append({
		"source": str(source.get("id", "")),
		"target": str(target.get("id", "")),
		"troops": committed,
		"elapsed": 0.0,
		"duration": BATTLE_DURATION * rng.randf_range(0.85, 1.2),
		"attacker_owner": 1
	})
	_set_status("هشدار! %s به %s حمله کرد." % [
		str(source.get("name", "رقیب")),
		str(target.get("name", "قلمرو تو"))
	])
	_refresh()

func _save_game() -> void:
	var state := {"gold": gold, "manpower": manpower, "turn": turn, "selected_id": selected_id, "countries": countries, "active_battles": active_battles, "ceasefire_remaining": ceasefire_remaining, "diplomacy": diplomacy, "diplomacy_turns": diplomacy_turns}
	var result: Error = SaveManager.save_campaign(state)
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
		for item in saved:
			if item is Dictionary:
				countries.append(item)
	active_battles.clear()
	var saved_battles: Variant = state.get("active_battles", [])
	if saved_battles is Array:
		for item in saved_battles:
			if item is Dictionary:
				active_battles.append(item)
	ceasefire_remaining = float(state.get("ceasefire_remaining", 0.0))
	ai_decision_timer = 3.5
	diplomacy = state.get("diplomacy", {})
	diplomacy_turns = state.get("diplomacy_turns", {})
	_set_status("ذخیره بازی بارگذاری شد.")
	_select_country(selected_id)
	_refresh()

func _show_help() -> void:
	_set_status("درآمد را با توسعه اقتصاد افزایش بده، دفاع را تقویت کن، سرباز استخدام کن و قلمروهای هم‌مرز را تصرف کن. ثبات بالاتر درآمد مالیاتی را بیشتر می‌کند.")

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
		world_map.set_battles(active_battles)
	_update_battle_display()
	if not _country(selected_id).is_empty() and info_label != null:
		var current := _country(selected_id)
		var owner_name := "بازیکن" if int(current.get("owner", 1)) == 0 else "رقیب"
		var relation := _relation_text(selected_id)
		info_label.text = "%s | پایتخت: %s\nکنترل: %s | نیرو: %d | درآمد: %d\nجمعیت: %s | ثبات: %d%% | سطح اقتصاد: %d\nدیپلماسی: %s" % [
			str(current.get("name", selected_id)), str(current.get("capital", "نامشخص")), owner_name,
			int(current.get("troops", 0)), int(current.get("income", 0)),
			_format_population(int(current.get("population", 0))), int(current.get("stability", 70)),
			int(current.get("level", 1)), relation
		]
