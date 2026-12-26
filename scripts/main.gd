extends Control

const PIXEL_ART = preload("res://scripts/pixel_art.gd")
const BG := Color("#17110f")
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

const BUILDING_COSTS := {"farm": 140, "factory": 200, "market": 180, "lab": 220, "city": 160, "port": 250, "shipyard": 320, "barracks": 180, "army_base": 280, "fortress": 260, "missile_silo": 350, "air_defense": 240, "radar": 300, "artillery_depot": 290}
const BUILDING_NAMES := {"farm": "مزرعه", "factory": "کارخانه", "market": "بازار", "lab": "آزمایشگاه", "city": "شهر", "port": "بندرگاه", "shipyard": "کارخانه کشتی‌سازی", "barracks": "پادگان", "army_base": "پایگاه ارتش", "fortress": "دژ دفاعی", "missile_silo": "سیلوی موشک", "air_defense": "پدافند هوایی", "radar": "رادار", "artillery_depot": "انبار توپخانه"}
const BUILDING_ICONS := {"farm": "🌾", "factory": "🏭", "market": "💰", "lab": "🧪", "city": "🏙️", "port": "⚓", "shipyard": "🚢", "barracks": "🪖", "army_base": "🎖️", "fortress": "🏰", "missile_silo": "🚀", "air_defense": "🛡️", "radar": "📡", "artillery_depot": "💣"}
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
var research_label: Label
var income_label: Label
var empire_progress_label: Label
var empire_progress_bar: ProgressBar
var info_label: Label
var status_label: Label
var rng := RandomNumberGenerator.new()
var active_battles: Array[Dictionary] = []
var active_reclaims: Array[Dictionary] = []
var battle_clock := 0.0
var ceasefire_remaining := START_CEASEFIRE
var attack_force_ratio := 0.65
var battle_label: Label
var attack_force_slider: HSlider
var ai_decision_timer := 3.5
var diplomacy: Dictionary = {}
var diplomacy_turns: Dictionary = {}
var pending_building := ""
var building_card_buttons: Dictionary = {}
var research_points := 0
var technology_level := 0
var research_levels: Dictionary = {"weapons": 0, "defense": 0, "logistics": 0, "economy": 0, "population": 0, "artillery": 0}
var event_log: Array[String] = []
var experience := 0
var player_rank := "Recruit"
var medals: Array[String] = []
var victory_threshold := 0.5
var campaign_won := false
var daily_challenge_active := false
var daily_challenge_completed := false
var daily_challenge_date := ""
var daily_challenge_rule := ""
var daily_challenge_streak := 0
var historical_campaigns: Array[Dictionary] = []
var active_historical_campaign := ""
var daily_last_completed_date := ""
const DAILY_CHALLENGE_GOAL := 8
const COASTAL_COUNTRIES := {"IRN": true, "USA": true, "CAN": true, "MEX": true, "BRA": true, "ARG": true, "CHL": true, "PER": true, "COL": true, "VEN": true, "GBR": true, "FRA": true, "ESP": true, "PRT": true, "ITA": true, "DEU": true, "NLD": true, "BEL": true, "NOR": true, "SWE": true, "FIN": true, "DNK": true, "POL": true, "UKR": true, "RUS": true, "TUR": true, "GRC": true, "EGY": true, "LBY": true, "TUN": true, "DZA": true, "MAR": true, "MRT": true, "SEN": true, "GHA": true, "CIV": true, "NGA": true, "CMR": true, "GAB": true, "AGO": true, "NAM": true, "ZAF": true, "MOZ": true, "TZA": true, "KEN": true, "SOM": true, "ERI": true, "DJI": true, "SDN": true, "SAU": true, "YEM": true, "OMN": true, "PAK": true, "IND": true, "BGD": true, "MMR": true, "THA": true, "KHM": true, "VNM": true, "MYS": true, "SGP": true, "IDN": true, "PHL": true, "CHN": true, "PRK": true, "KOR": true, "JPN": true, "AUS": true, "NZL": true, "PNG": true, "FJI": true, "CUB": true, "HTI": true, "DOM": true, "JAM": true, "ISL": true, "IRL": true, "HRV": true, "ALB": true, "MNE": true, "EST": true, "LVA": true, "LTU": true, "GEO": true, "AZE": true, "KWT": true, "QAT": true, "BHR": true, "IRQ": true, "ISR": true, "LBN": true, "SYR": true, "JOR": true}
const UNIT_DATA := {
	"tank": {"name": "تانک", "cost": 180, "power": 28, "manpower": 8},
	"artillery": {"name": "توپخانه", "cost": 150, "power": 22, "manpower": 6},
	"aircraft": {"name": "هواپیما", "cost": 260, "power": 38, "manpower": 10}
}
const RESEARCH_NAMES := {"weapons": "تسلیحات", "defense": "دفاع", "logistics": "لجستیک", "economy": "اقتصاد", "population": "جمعیت", "artillery": "توپخانه"}

func _ready() -> void:
	rng.randomize()
	_load_country_data()
	_load_historical_campaigns()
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
		_update_reclaims()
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
			c["base_income"] = int(c.get("income", 0))
			c["base_population"] = int(c.get("population", 5000000))
			c["troops"] = int(c.get("army", 50))
			c["gold"] = int(c.get("gold", 0))
			c["population"] = int(c.get("population", 5000000))
			c["stability"] = int(c.get("stability", 70))
			c["level"] = int(c.get("level", 1))
			c["units"] = c.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
			c["ruins"] = bool(c.get("ruins", false))
			countries.append(c)

func _load_historical_campaigns() -> void:
	var file := FileAccess.open("res://data/campaigns.json", FileAccess.READ)
	if file == null:
		push_error("Historical campaign data is missing")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and parsed.get("campaigns") is Array:
		historical_campaigns.clear()
		for item in parsed["campaigns"]:
			if item is Dictionary:
				historical_campaigns.append(item)

func _show_historical_campaign_menu() -> void:
	if historical_campaigns.is_empty():
		_set_status("داده کمپین‌ها بارگذاری نشده است.")
		return
	var menu := PopupMenu.new()
	for i in range(historical_campaigns.size()):
		var scenario: Dictionary = historical_campaigns[i]
		menu.add_item("%s (%s)" % [str(scenario.get("name", "Campaign")), str(scenario.get("year", ""))], i)
	menu.id_pressed.connect(_start_historical_campaign)
	add_child(menu)
	menu.popup_centered(Vector2i(330, mini(420, historical_campaigns.size() * 42 + 20)))

func _start_historical_campaign(index: int) -> void:
	if index < 0 or index >= historical_campaigns.size():
		return
	var scenario: Dictionary = historical_campaigns[index]
	var start_id := str(scenario.get("player_start", "IRN"))
	if _country(start_id).is_empty():
		_set_status("کشور شروع سناریو در نقشه نیست.")
		return
	selected_id = start_id
	_start_with_selected_country()
	active_historical_campaign = str(scenario.get("id", ""))
	var start_country := _country(start_id)
	start_country["troops"] = int(scenario.get("starting_troops", start_country.get("troops", 60)))
	gold = int(scenario.get("starting_gold", gold))
	if str(scenario.get("modifier", "")) == "short_truce":
		ceasefire_remaining = 10.0
	elif str(scenario.get("modifier", "")) == "low_resources":
		manpower = 65
	elif str(scenario.get("modifier", "")) == "strong_enemies":
		for target_id in scenario.get("target_countries", []):
			var target := _country(str(target_id))
			if not target.is_empty():
				target["troops"] = int(target.get("troops", 0)) + 40
	_log_event("کمپین تاریخی %s آغاز شد." % str(scenario.get("name", "")))
	_set_status("کمپین %s آغاز شد. هدف: %s" % [str(scenario.get("name", "")), str(scenario.get("objective", ""))])
	_refresh()
func _build_ui() -> void:
	# Full-screen strategy layout: compact resource HUD, playable map, command dock.
	var background := ColorRect.new()
	background.color = Color("#17110f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var map_frame := PanelContainer.new()
	map_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_frame.anchor_left = 0.0
	map_frame.anchor_top = 0.14
	map_frame.anchor_right = 1.0
	map_frame.anchor_bottom = 0.735
	map_frame.offset_left = 5
	map_frame.offset_top = 2
	map_frame.offset_right = -5
	map_frame.offset_bottom = -2
	map_frame.add_theme_stylebox_override("panel", _style(Color("#493323"), 0))
	add_child(map_frame)

	world_map = preload("res://scripts/world_map.gd").new()
	world_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_map.custom_minimum_size = Vector2(340, 300)
	world_map.country_selected.connect(_on_map_country_selected)
	map_frame.add_child(world_map)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.anchor_bottom = 0.14
	top.offset_left = 5
	top.offset_top = 5
	top.offset_right = -5
	top.offset_bottom = -2
	top.add_theme_stylebox_override("panel", _style(Color("#38271d"), 0))
	add_child(top)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 2)
	top.add_child(top_box)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_box.add_child(title_row)
	var title := Label.new()
	title.text = "WORLD CONQUEST"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var pause_button := Button.new()
	pause_button.text = "Ⅱ"
	pause_button.custom_minimum_size = Vector2(38, 30)
	pause_button.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_button.pressed.connect(func() -> void: get_tree().paused = not get_tree().paused)
	title_row.add_child(pause_button)

	var resources := HBoxContainer.new()
	resources.add_theme_constant_override("separation", 4)
	top_box.add_child(resources)
	gold_label = _make_label(resources, "▣ %d" % gold)
	manpower_label = _make_label(resources, "♟ %d" % manpower)
	turn_label = _make_label(resources, "#%d" % turn)
	turn_label.add_theme_color_override("font_color", ACCENT)
	research_label = _make_label(resources, "✦ %d" % research_points)
	income_label = _make_label(resources, "+0 /s")
	income_label.add_theme_color_override("font_color", Color("#9bd68b"))

	var empire_row := HBoxContainer.new()
	empire_row.add_theme_constant_override("separation", 7)
	top_box.add_child(empire_row)
	empire_progress_label = Label.new()
	empire_progress_label.text = "LAND 0.0% / 50%"
	empire_progress_label.add_theme_font_size_override("font_size", 10)
	empire_progress_label.add_theme_color_override("font_color", Color("#f3d27c"))
	empire_row.add_child(empire_progress_label)
	empire_progress_bar = ProgressBar.new()
	empire_progress_bar.min_value = 0
	empire_progress_bar.max_value = 100
	empire_progress_bar.value = 0
	empire_progress_bar.show_percentage = false
	empire_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empire_progress_bar.custom_minimum_size.y = 10
	empire_progress_bar.add_theme_stylebox_override("background", _pixel_style(Color("#241b16")))
	empire_progress_bar.add_theme_stylebox_override("fill", _pixel_style(Color("#d7a943")))
	empire_row.add_child(empire_progress_bar)

	var map_controls := HBoxContainer.new()
	map_controls.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_controls.anchor_left = 1.0
	map_controls.anchor_right = 1.0
	map_controls.anchor_top = 0.12
	map_controls.anchor_bottom = 0.12
	map_controls.offset_left = -142
	map_controls.offset_top = 8
	map_controls.offset_right = -8
	map_controls.offset_bottom = 48
	map_controls.alignment = BoxContainer.ALIGNMENT_END
	add_child(map_controls)
	_add_map_control(map_controls, "−", Callable(world_map, "zoom_out"))
	_add_map_control(map_controls, "+", Callable(world_map, "zoom_in"))
	_add_map_control(map_controls, "⌖", Callable(world_map, "reset_view"))

	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.anchor_top = 0.72
	dock.anchor_bottom = 1.0
	dock.offset_left = 5
	dock.offset_top = 0
	dock.offset_right = -5
	dock.offset_bottom = -5
	dock.add_theme_stylebox_override("panel", _style(Color("#17263a"), 0))
	add_child(dock)
	var dock_box := VBoxContainer.new()
	dock_box.add_theme_constant_override("separation", 3)
	dock.add_child(dock_box)

	info_label = Label.new()
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.add_theme_font_size_override("font_size", 12)
	info_label.add_theme_color_override("font_color", TEXT)
	dock_box.add_child(info_label)

	var force_caption := Label.new()
	force_caption.text = "نیروی اعزامی: ۶۵٪"
	force_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	force_caption.add_theme_font_size_override("font_size", 11)
	force_caption.add_theme_color_override("font_color", ACCENT)
	dock_box.add_child(force_caption)
	attack_force_slider = HSlider.new()
	attack_force_slider.min_value = 0.2
	attack_force_slider.max_value = 0.9
	attack_force_slider.step = 0.05
	attack_force_slider.value = attack_force_ratio
	attack_force_slider.custom_minimum_size.y = 18
	attack_force_slider.value_changed.connect(func(value: float) -> void:
		attack_force_ratio = value
		force_caption.text = "نیروی اعزامی: %d%%" % int(round(value * 100.0))
	)
	dock_box.add_child(attack_force_slider)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 11)
	dock_box.add_child(tabs)

	var economy_tab := GridContainer.new()
	economy_tab.name = "اقتصاد"
	economy_tab.columns = 3
	tabs.add_child(economy_tab)
	_add_action(economy_tab, "استخدام\n۵۰🪙", _recruit)
	_add_action(economy_tab, "توسعه\n۱۰۰🪙", _upgrade_economy)
	_add_action(economy_tab, "کارخانه\n۱۵۰🪙", _build_industry)

	var military_tab := GridContainer.new()
	military_tab.name = "ارتش"
	military_tab.columns = 3
	tabs.add_child(military_tab)
	_add_action(military_tab, "تقویت دفاع\n۸۰🪙", _fortify)
	_add_action(military_tab, "پناهگاه\n۱۲۰🪙", _build_bunker)
	_add_action(military_tab, "اعلان جنگ", _attack)

	var diplomacy_tab := GridContainer.new()
	diplomacy_tab.name = "دیپلماسی"
	diplomacy_tab.columns = 3
	tabs.add_child(diplomacy_tab)
	_add_action(diplomacy_tab, "اتحاد", _toggle_alliance)
	_add_action(diplomacy_tab, "پیمان صلح", _offer_peace)
	_add_action(diplomacy_tab, "ارسال هدیه ۷۵🪙", _send_gift)
	_add_action(diplomacy_tab, "پایان نوبت", _end_turn)

	var system_tab := GridContainer.new()
	system_tab.name = "بازی"
	system_tab.columns = 3
	tabs.add_child(system_tab)
	_add_action(system_tab, "ذخیره", _save_game)
	_add_action(system_tab, "بارگذاری", _load_game)
	_add_action(system_tab, "انتخاب کشور", _start_with_selected_country)
	_add_action(system_tab, "پیروزی ۵۰٪", func() -> void: _set_victory_threshold(0.5))
	_add_action(system_tab, "پیروزی ۶۰٪", func() -> void: _set_victory_threshold(0.6))
	_add_action(system_tab, "پیروزی ۷۵٪", func() -> void: _set_victory_threshold(0.75))
	_add_action(system_tab, "چالش روزانه", _start_daily_challenge)
	_add_action(system_tab, "کمپین تاریخی", _show_historical_campaign_menu)

	var construction_tabs := TabContainer.new()
	construction_tabs.name = "ساخت‌وساز"
	construction_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(construction_tabs)

	var economy_buildings := GridContainer.new()
	economy_buildings.name = "Empire Economy"
	economy_buildings.columns = 4
	economy_buildings.add_theme_constant_override("h_separation", 4)
	economy_buildings.add_theme_constant_override("v_separation", 4)
	construction_tabs.add_child(economy_buildings)
	for key in ["farm", "factory", "market", "lab", "city"]:
		_add_building_card(economy_buildings, key)

	var navy_buildings := GridContainer.new()
	navy_buildings.name = "Navy"
	navy_buildings.columns = 3
	navy_buildings.add_theme_constant_override("h_separation", 4)
	navy_buildings.add_theme_constant_override("v_separation", 4)
	construction_tabs.add_child(navy_buildings)
	_add_building_card(navy_buildings, "port")
	_add_building_card(navy_buildings, "shipyard")
	_add_naval_card(navy_buildings, "warship", "ناو جنگی", 300)
	_add_naval_card(navy_buildings, "transport", "ناو ترابری", 250)
	_add_action(navy_buildings, "وضعیت ناوگان", _show_navy)
	_add_action(navy_buildings, "تهاجم دریایی", _naval_invasion)

	var military_buildings := GridContainer.new()
	military_buildings.name = "Military"
	military_buildings.columns = 4
	military_buildings.add_theme_constant_override("h_separation", 4)
	military_buildings.add_theme_constant_override("v_separation", 4)
	construction_tabs.add_child(military_buildings)
	for key in ["barracks", "army_base", "fortress", "missile_silo", "air_defense", "radar", "artillery_depot"]:
		_add_building_card(military_buildings, key)

	var arsenal_tab := GridContainer.new()
	arsenal_tab.name = "زرادخانه"
	arsenal_tab.columns = 3
	tabs.add_child(arsenal_tab)
	_add_action(arsenal_tab, "تانک\n۱۸۰🪙", func() -> void: _buy_unit("tank"))
	_add_action(arsenal_tab, "توپخانه\n۱۵۰🪙", func() -> void: _buy_unit("artillery"))
	_add_action(arsenal_tab, "هواپیما\n۲۶۰🪙", func() -> void: _buy_unit("aircraft"))
	_add_action(arsenal_tab, "حمله هوایی", _launch_airstrike)
	_add_action(arsenal_tab, "گزارش زرادخانه", _show_arsenal)

	var events_tab := GridContainer.new()
	events_tab.name = "Events"
	events_tab.columns = 2
	tabs.add_child(events_tab)
	_add_action(events_tab, "گزارش رویدادها", _show_events)
	_add_action(events_tab, "رتبه و مدال‌ها", _show_progress)
	_add_action(events_tab, "عقب‌نشینی از نبرد", _retreat_selected_battle)

	var research_tab := GridContainer.new()
	research_tab.name = "Research"
	research_tab.columns = 2
	tabs.add_child(research_tab)
	_add_action(research_tab, "ارتقای فناوری\n۵۰ امتیاز", _upgrade_technology)
	_add_action(research_tab, "تسلیحات", func() -> void: _research_track("weapons"))
	_add_action(research_tab, "دفاع", func() -> void: _research_track("defense"))
	_add_action(research_tab, "لجستیک", func() -> void: _research_track("logistics"))
	_add_action(research_tab, "اقتصاد", func() -> void: _research_track("economy"))
	_add_action(research_tab, "جمعیت", func() -> void: _research_track("population"))
	_add_action(research_tab, "توپخانه", func() -> void: _research_track("artillery"))
	_add_action(research_tab, "گزارش تحقیق", _show_research)

	var strikes_tab := GridContainer.new()
	strikes_tab.name = "Strikes"
	strikes_tab.columns = 2
	tabs.add_child(strikes_tab)
	_add_action(strikes_tab, "حمله موشکی\n۲۵۰🪙", _launch_strike)
	_add_action(strikes_tab, "اطلاعات هدف", _show_target_intel)

	battle_label = Label.new()
	battle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_label.add_theme_font_size_override("font_size", 10)
	battle_label.add_theme_color_override("font_color", ACCENT)
	dock_box.add_child(battle_label)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 10)
	status_label.add_theme_color_override("font_color", Color("#f1d18a"))
	dock_box.add_child(status_label)
	world_map.set_campaign_state(countries, selected_id)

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
	button.text = caption.replace("⚓ ", "").replace("🚢 ", "")
	if caption.contains("ناو جنگی"):
		button.icon = PIXEL_ART.naval_icon("warship")
	elif caption.contains("ناو ترابری"):
		button.icon = PIXEL_ART.naval_icon("transport")
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", Color("#f4f0d8"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.add_theme_stylebox_override("normal", _pixel_style(Color("#382a20")))
	button.add_theme_stylebox_override("hover", _pixel_style(Color("#5b4630")))
	button.add_theme_stylebox_override("pressed", _pixel_style(Color("#a47a39")))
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
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = Color("#8d693b")
	style.shadow_color = Color("#100d0b")
	style.shadow_size = 3
	style.shadow_offset = Vector2(2, 2)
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
	if not pending_building.is_empty():
		_place_building(id)
		return
	if bool(_country(id).get("ruins", false)):
		_begin_reclaim(id)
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

func _compact_number(value: int) -> String:
	if value >= 1000000:
		return "%.1fm" % (float(value) / 1000000.0)
	if value >= 1000:
		return "%.1fk" % (float(value) / 1000.0)
	return str(value)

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
		country["income"] = int(country.get("base_income", country.get("income", 0)))
		country["population"] = int(country.get("base_population", country.get("population", 5000000)))
		country["troops"] = int(country.get("army", 50))
		country["stability"] = 70
		country["level"] = 1
		country["farm_level"] = 0
		country["factory_level"] = 0
		country["market_level"] = 0
		country["industry_level"] = 0
		country["lab_level"] = 0
		country["barracks_level"] = 0
		country["port_level"] = 0
		country["shipyard_level"] = 0
		country["fortress_level"] = 0
		country["radar_level"] = 0
		country["artillery_depot_level"] = 0
		country["naval_units"] = {"warship": 0, "transport": 0}
		country["city_level"] = 0
		country["army_base_level"] = 0
		country["air_base_level"] = 0
		country["missile_silo_level"] = 0
		country["air_defense_level"] = 0
		country["research_income"] = 0
		country["recruit_bonus"] = 0
		country["naval_capacity"] = 0
		country["ships"] = 0
		country["bunker_level"] = 0
		country["population_cap"] = 5000000
		country["units"] = {"tank": 0, "artillery": 0, "aircraft": 0}
		country["ruins"] = false
	chosen["owner"] = 0
	chosen["troops"] = max(60, int(chosen.get("army", 60)))
	chosen["stability"] = 80
	gold = max(150, int(chosen.get("income", 10)) * 8)
	manpower = 120
	turn = 1
	research_points = 0
	technology_level = 0
	research_levels = {"weapons": 0, "defense": 0, "logistics": 0, "economy": 0, "population": 0, "artillery": 0}
	event_log.clear()
	experience = 0
	player_rank = "Recruit"
	medals.clear()
	victory_threshold = 0.5
	active_battles.clear()
	active_reclaims.clear()
	campaign_won = false
	active_historical_campaign = ""
	daily_challenge_active = false
	daily_challenge_rule = ""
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
	country["troops"] = int(country.get("troops", 0)) + RECRUIT_AMOUNT + int(country.get("recruit_bonus", 0)) + technology_level * 2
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

func _begin_building(building_type: String) -> void:
	var current := _country(selected_id)
	if current.is_empty() or int(current.get("owner", 1)) != 0:
		_set_status("ابتدا یکی از قلمروهای خودت را انتخاب کن.")
		return
	pending_building = building_type
	_set_status("حالت ساخت %s فعال شد؛ حالا روی یکی از قلمروهای خودت روی نقشه بزن." % BUILDING_NAMES.get(building_type, building_type))

func _add_building_card(parent: Control, building_key: String) -> void:
	var selected := _country(selected_id)
	var level := int(selected.get(building_key + "_level", 0)) if not selected.is_empty() else 0
	var base_cost := int(BUILDING_COSTS.get(building_key, 999999))
	var next_cost := base_cost * (level + 1)
	var button := Button.new()
	button.text = "%s\n%d%s" % [str(BUILDING_NAMES.get(building_key, building_key)), next_cost, " MAX" if level >= 5 else " G"]
	button.icon = PIXEL_ART.building_icon(building_key)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.icon_max_width = 38
	button.custom_minimum_size = Vector2(68, 88)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 9)
	button.tooltip_text = "%s | سطح %d از ۵ | هزینه ارتقا: %d طلا" % [str(BUILDING_NAMES.get(building_key, building_key)), level, next_cost]
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_stylebox_override("normal", _pixel_style(Color("#38251b")))
	button.add_theme_stylebox_override("hover", _pixel_style(Color("#62442b")))
	button.add_theme_stylebox_override("pressed", _pixel_style(Color("#9a7134")))
	button.pressed.connect(func() -> void: _begin_building(building_key))
	parent.add_child(button)
	building_card_buttons[building_key] = button

func _add_naval_card(parent: Control, unit_type: String, title: String, cost: int) -> void:
	var button := Button.new()
	button.text = "%s\n%d G" % [title, cost]
	button.icon = PIXEL_ART.naval_icon(unit_type)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.icon_max_width = 38
	button.custom_minimum_size = Vector2(68, 88)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 9)
	button.add_theme_color_override("font_color", Color("#f4df9a"))
	button.add_theme_stylebox_override("normal", _pixel_style(Color("#241e1a")))
	button.add_theme_stylebox_override("hover", _pixel_style(Color("#55402b")))
	button.add_theme_stylebox_override("pressed", _pixel_style(Color("#9a7134")))
	button.pressed.connect(func() -> void: _build_naval_unit(unit_type))
	parent.add_child(button)

func _build_naval_unit(unit_type: String) -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای ساخت ناو، قلمرو خودت را انتخاب کن.")
		return
	if not COASTAL_COUNTRIES.has(selected_id):
		_set_status("کشور انتخابی ساحلی نیست.")
		return
	if int(country.get("port_level", 0)) < 1 or int(country.get("shipyard_level", 0)) < 1:
		_set_status("برای ساخت ناو، بندرگاه و کارخانه کشتی‌سازی بساز.")
		return
	var costs := {"warship": 300, "transport": 250}
	var cost := int(costs.get(unit_type, 999999))
	var naval_units: Dictionary = country.get("naval_units", {"warship": 0, "transport": 0})
	var total_ships := int(naval_units.get("warship", 0)) + int(naval_units.get("transport", 0))
	if total_ships >= int(country.get("naval_capacity", 0)):
		_set_status("ظرفیت ناوگان پر شده؛ بندرگاه را ارتقا بده.")
		return
	if gold < cost:
		_set_status("طلای کافی برای ساخت این شناور نداری.")
		return
	gold -= cost
	naval_units[unit_type] = int(naval_units.get(unit_type, 0)) + 1
	country["naval_units"] = naval_units
	country["ships"] = total_ships + 1
	_log_event("%s یک شناور %s ساخت." % [country.get("name", selected_id), "جنگی" if unit_type == "warship" else "ترابری"])
	_set_status("شناور جدید به ناوگان اضافه شد.")
	_select_country(selected_id)

func _place_building(country_id: String) -> void:
	var target := _country(country_id)
	if target.is_empty() or int(target.get("owner", 1)) != 0:
		_set_status("ساختمان فقط در قلمرو تحت کنترل خودت قابل ساخت است.")
		return
	var key := pending_building
	var cost := int(BUILDING_COSTS.get(key, 999999))
	if gold < cost:
		pending_building = ""
		_set_status("طلای کافی برای ساخت این ساختمان نداری.")
		return
	var levels_key := key + "_level"
	var current_level := int(target.get(levels_key, 0))
	if current_level >= 5:
		pending_building = ""
		_set_status("این ساختمان به حداکثر سطح ۵ رسیده است.")
		return
	if (key == "port" or key == "shipyard") and not COASTAL_COUNTRIES.has(country_id):
		pending_building = ""
		_set_status("بندر فقط در کشور ساحلی قابل ساخت است.")
		return
	cost *= current_level + 1
	if gold < cost:
		pending_building = ""
		_set_status("برای ارتقای این ساختمان به %d طلا نیاز داری." % cost)
		return
	gold -= cost
	target[levels_key] = current_level + 1
	match key:
		"farm":
			target["farm_level"] = int(target.get("farm_level", 0)) + 1
		"factory":
			target["income"] = int(target.get("income", 0)) + 6
		"market":
			target["income"] = int(target.get("income", 0)) + 5
		"lab":
			target["research_income"] = int(target.get("research_income", 0)) + 5
		"barracks":
			target["recruit_bonus"] = int(target.get("recruit_bonus", 0)) + 5
		"port":
			target["naval_capacity"] = int(target.get("naval_capacity", 0)) + 2
		"shipyard":
			target["naval_capacity"] = int(target.get("naval_capacity", 0)) + 1
		"fortress":
			target["bunker_level"] = int(target.get("bunker_level", 0)) + 1
		"radar":
			target["radar_level"] = int(target.get("radar_level", 0)) + 1
		"artillery_depot":
			target["artillery_depot_level"] = int(target.get("artillery_depot_level", 0)) + 1
		"city":
			target["population_cap"] = int(target.get("population_cap", 5000000)) + 5000000
			target["income"] = int(target.get("income", 0)) + 2
		"army_base":
			target["recruit_bonus"] = int(target.get("recruit_bonus", 0)) + 8
			target["air_base_level"] = int(target.get("air_base_level", 0)) + 1
		"missile_silo":
			target["missile_silo_level"] = int(target.get("missile_silo_level", 0)) + 1
		"air_defense":
			target["air_defense_level"] = int(target.get("air_defense_level", 0)) + 1
	pending_building = ""
	_set_status("ساختمان با موفقیت در %s ساخته شد." % target.get("name", country_id))
	_select_country(country_id)


func _buy_unit(unit_type: String) -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0 or not UNIT_DATA.has(unit_type):
		_set_status("برای خرید یگان، قلمرو خودت را انتخاب کن.")
		return
	var data: Dictionary = UNIT_DATA[unit_type]
	if gold < int(data["cost"]) or manpower < int(data["manpower"]):
		_set_status("طلا یا نیروی انسانی کافی برای خرید این یگان نداری.")
		return
	gold -= int(data["cost"])
	manpower -= int(data["manpower"])
	var units: Dictionary = country.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
	units[unit_type] = int(units.get(unit_type, 0)) + 1
	country["units"] = units
	_log_event("%s یک یگان %s خرید." % [country.get("name", selected_id), data["name"]])
	_set_status("یک یگان %s در %s مستقر شد." % [data["name"], country.get("name", selected_id)])
	_select_country(selected_id)

func _unit_power(country: Dictionary) -> int:
	var units: Dictionary = country.get("units", {})
	var power := 0
	for unit_type in UNIT_DATA.keys():
		power += int(units.get(unit_type, 0)) * int(UNIT_DATA[unit_type]["power"])
	return power

func _show_arsenal() -> void:
	var country := _country(selected_id)
	if country.is_empty():
		return
	var units: Dictionary = country.get("units", {})
	_set_status("زرادخانه %s: تانک %d | توپخانه %d | هواپیما %d | ناو %d" % [country.get("name", selected_id), int(units.get("tank", 0)), int(units.get("artillery", 0)), int(units.get("aircraft", 0)), int(country.get("ships", 0))])

func _launch_airstrike() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.get("owner", 1)) == 0:
		_set_status("برای حمله هوایی یک کشور دشمن را انتخاب کن.")
		return
	var base: Dictionary = {}
	for country in countries:
		if int(country.get("owner", 1)) == 0 and int(country.get("air_base_level", 0)) > 0:
			base = country
			break
	if base.is_empty():
		_set_status("برای حمله هوایی ابتدا پایگاه ارتش بساز.")
		return
	var units: Dictionary = base.get("units", {})
	if int(units.get("aircraft", 0)) < 1:
		_set_status("برای حمله هوایی حداقل یک هواپیما لازم داری.")
		return
	units["aircraft"] = int(units.get("aircraft", 0)) - 1
	base["units"] = units
	var damage := maxi(5, 18 + int(research_levels.get("weapons", 0)) * 4 - int(target.get("air_defense_level", 0)) * 8 - int(target.get("radar_level", 0)) * 3)
	target["troops"] = maxi(0, int(target.get("troops", 0)) - damage)
	_log_event("حمله هوایی به %s؛ %d تلفات." % [target.get("name", selected_id), damage])
	_set_status("حمله هوایی انجام شد؛ %d نیروی دشمن از بین رفت." % damage)
	_refresh()

func _show_events() -> void:
	if event_log.is_empty():
		_set_status("هنوز رویدادی ثبت نشده است.")
		return
	_set_status("آخرین رویدادها:\n" + "\n".join(event_log.slice(maxi(0, event_log.size() - 4), event_log.size())))

func _log_event(message: String) -> void:
	event_log.append("نوبت %d: %s" % [turn, message])
	while event_log.size() > 12:
		event_log.pop_front()

func _show_progress() -> void:
	_set_status("رتبه: %s | XP: %d | مدال‌ها: %s" % [player_rank, experience, ", ".join(medals) if not medals.is_empty() else "هنوز مدالی نگرفتی"])

func _award_progress(amount: int) -> void:
	experience += amount
	if experience >= 1000:
		player_rank = "Emperor"
	elif experience >= 600:
		player_rank = "King"
	elif experience >= 300:
		player_rank = "General"
	elif experience >= 100:
		player_rank = "Commander"
	else:
		player_rank = "Recruit"
	if experience >= 100 and not medals.has("اولین فتوحات"):
		medals.append("اولین فتوحات")
	if experience >= 500 and not medals.has("فرمانده بزرگ"):
		medals.append("فرمانده بزرگ")

func _research_track(track: String) -> void:
	if not research_levels.has(track):
		return
	var level := int(research_levels[track])
	if level >= 5:
		_set_status("این شاخه تحقیق به سطح ۵ رسیده است.")
		return
	var cost := 25 + level * 15
	if research_points < cost:
		_set_status("برای این تحقیق %d امتیاز لازم داری." % cost)
		return
	research_points -= cost
	research_levels[track] = level + 1
	_log_event("شاخه تحقیق %s به سطح %d رسید." % [RESEARCH_NAMES[track], level + 1])
	_set_status("تحقیق %s به سطح %d ارتقا یافت." % [RESEARCH_NAMES[track], level + 1])
	_refresh()


func _naval_invasion() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.get("owner", 1)) == 0:
		_set_status("برای تهاجم دریایی یک کشور دشمن را انتخاب کن.")
		return
	if not COASTAL_COUNTRIES.has(selected_id):
		_set_status("این کشور در فهرست مناطق ساحلی قابل دسترسی دریایی نیست.")
		return
	if _is_protected(selected_id):
		_set_status("با این کشور پیمان داری و نمی‌توانی به آن حمله کنی.")
		return
	if ceasefire_remaining > 0.0:
		_set_status("تا پایان آتش‌بس امکان تهاجم دریایی وجود ندارد.")
		return
	for battle in active_battles:
		if str(battle.get("target", "")) == selected_id:
			_set_status("برای این کشور در حال حاضر عملیات نظامی جریان دارد.")
			return
	var source: Dictionary = {}
	for country in countries:
		if int(country.get("owner", 1)) != 0 or int(country.get("port_level", 0)) < 1:
			continue
		if int(country.get("ships", 0)) < 1 or int(country.get("troops", 0)) < 10:
			continue
		if source.is_empty() or int(country.get("ships", 0)) > int(source.get("ships", 0)):
			source = country
	if source.is_empty():
		_set_status("برای تهاجم دریایی به بندر فعال، ناو و نیروی زمینی نیاز داری.")
		return
	var committed := int(floor(float(source.get("troops", 0)) * attack_force_ratio))
	var ships_needed := maxi(1, int(ceil(float(committed) / 25.0)))
	if committed < 5:
		_set_status("نیروی زمینی کافی برای عملیات وجود ندارد.")
		return
	if int(source.get("ships", 0)) < ships_needed:
		_set_status("برای انتقال %d سرباز حداقل %d ناو لازم داری." % [committed, ships_needed])
		return
	source["troops"] = int(source.get("troops", 0)) - committed
	source["ships"] = int(source.get("ships", 0)) - ships_needed
	active_battles.append({
		"source": str(source.get("id", "")),
		"target": selected_id,
		"troops": committed,
		"units": {"tank": 0, "artillery": 0, "aircraft": 0},
		"elapsed": 0.0,
		"duration": BATTLE_DURATION * 1.6,
		"attacker_owner": 0,
		"naval": true,
		"ships": ships_needed
	})
	_log_event("ناوگان %s با %d سرباز به %s یورش برد." % [source.get("name", ""), committed, target.get("name", selected_id)])
	_set_status("تهاجم دریایی به %s آغاز شد؛ %d ناو و %d سرباز اعزام شدند." % [target.get("name", selected_id), ships_needed, committed])
	_refresh()

func _retreat_selected_battle() -> void:
	for i in range(active_battles.size() - 1, -1, -1):
		var battle: Dictionary = active_battles[i]
		if str(battle.get("target", "")) != selected_id or int(battle.get("attacker_owner", 0)) != 0:
			continue
		var source := _country(str(battle.get("source", "")))
		if source.is_empty():
			_set_status("مبدأ این عملیات دیگر در دسترس نیست.")
			return
		var committed := int(battle.get("troops", 0))
		var survivors := int(floor(float(committed) * 0.75))
		source["troops"] = int(source.get("troops", 0)) + survivors
		if bool(battle.get("naval", false)):
			source["ships"] = int(source.get("ships", 0)) + int(floor(float(battle.get("ships", 0)) * 0.75))
		var units: Dictionary = battle.get("units", {})
		var source_units: Dictionary = source.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
		for unit_type in UNIT_DATA.keys():
			source_units[unit_type] = int(source_units.get(unit_type, 0)) + int(floor(float(units.get(unit_type, 0)) * 0.75))
		source["units"] = source_units
		active_battles.remove_at(i)
		_log_event("عملیات علیه %s لغو شد؛ ۲۵٪ نیروی اعزامی از دست رفت." % _country(selected_id).get("name", selected_id))
		_set_status("عقب‌نشینی انجام شد؛ %d سرباز برگشتند و ۲۵٪ نیرو از دست رفت." % survivors)
		_refresh()
		return
	_set_status("برای این کشور عملیات فعالی از طرف تو وجود ندارد.")

func _send_gift() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.get("owner", 1)) == 0:
		_set_status("برای ارسال هدیه یک کشور دیگر را انتخاب کن.")
		return
	var gift_cost := 75
	if gold < gift_cost:
		_set_status("برای ارسال هدیه به ۷۵ طلا نیاز داری.")
		return
	gold -= gift_cost
	target["gold"] = int(target.get("gold", 0)) + gift_cost
	target["stability"] = mini(100, int(target.get("stability", 70)) + 5)
	diplomacy[selected_id] = "gift"
	diplomacy_turns[selected_id] = 2
	_log_event("برای %s هدیه‌ای به ارزش ۷۵ طلا فرستادی." % target.get("name", selected_id))
	_set_status("هدیه به %s رسید؛ رابطه برای دو نوبت دوستانه‌تر شد." % target.get("name", selected_id))
	_refresh()


func _start_daily_challenge() -> void:
	if countries.size() < DAILY_CHALLENGE_GOAL:
		_set_status("داده کشورها برای شروع چالش روزانه کافی نیست.")
		return
	var date := Time.get_date_dict_from_system()
	var date_key := "%04d-%02d-%02d" % [int(date.get("year", 2026)), int(date.get("month", 1)), int(date.get("day", 1))]
	if daily_challenge_date == date_key and daily_challenge_completed:
		_set_status("چالش امروز را قبلاً کامل کرده‌ای؛ فردا چالش تازه‌ای می‌آید.")
		return
	var day_seed := int(date.get("year", 2026)) * 10000 + int(date.get("month", 1)) * 100 + int(date.get("day", 1))
	var chosen_index := day_seed % countries.size()
	var chosen_id := str(countries[chosen_index].get("id", "IRN"))
	selected_id = chosen_id
	_start_with_selected_country()
	daily_challenge_active = true
	daily_challenge_completed = false
	daily_challenge_date = date_key
	var rule_index := day_seed % 3
	if rule_index == 0:
		daily_challenge_rule = "خزانه محدود: شروع با ۱۰۰ طلا"
		gold = 100
	elif rule_index == 1:
		daily_challenge_rule = "آتش‌بس کوتاه: فقط ۱۰ ثانیه"
		ceasefire_remaining = 10.0
	else:
		daily_challenge_rule = "ارتش کوچک: ۲۰ سرباز کمتر"
		var start_country := _country(selected_id)
		start_country["troops"] = maxi(20, int(start_country.get("troops", 60)) - 20)
	_set_status("چالش روزانه آغاز شد! %s | هدف: تصرف %d کشور | قانون امروز: %s" % [countries[chosen_index].get("name", chosen_id), DAILY_CHALLENGE_GOAL, daily_challenge_rule])
	_log_event("چالش روزانه %s شروع شد." % date_key)
	_refresh()

func _complete_daily_challenge() -> void:
	if not daily_challenge_active or daily_challenge_completed:
		return
	daily_challenge_active = false
	daily_challenge_completed = true
	gold += 200
	_award_progress(100)
	if not medals.has("قهرمان چالش روزانه"):
		medals.append("قهرمان چالش روزانه")
	var today := Time.get_date_dict_from_system()
	var yesterday_unix := Time.get_unix_time_from_datetime_dict(today) - 86400
	var yesterday := Time.get_datetime_dict_from_unix_time(yesterday_unix)
	var yesterday_key := "%04d-%02d-%02d" % [int(yesterday.get("year", 0)), int(yesterday.get("month", 0)), int(yesterday.get("day", 0))]
	daily_challenge_streak = daily_challenge_streak + 1 if daily_last_completed_date == yesterday_key else 1
	daily_last_completed_date = daily_challenge_date
	_log_event("چالش روزانه کامل شد؛ ۲۰۰ طلا و ۱۰۰ XP جایزه گرفتی. زنجیره: %d روز." % daily_challenge_streak)
	_save_game()
	_set_status("چالش روزانه کامل شد! ۲۰۰ طلا، ۱۰۰ XP و مدال ویژه دریافت کردی.")
	_refresh()

func _set_victory_threshold(value: float) -> void:
	if campaign_won:
		_set_status("پس از پیروزی، شرط پایان این کارزار دیگر تغییر نمی‌کند.")
		return
	victory_threshold = clampf(value, 0.5, 0.75)
	_set_status("شرط پیروزی روی کنترل %d٪ قلمرو تنظیم شد." % int(victory_threshold * 100.0))
	_check_victory()

func _check_victory() -> void:
	if countries.is_empty():
		return
	if daily_challenge_active and not daily_challenge_completed:
		var daily_owned := 0
		for daily_country in countries:
			if int(daily_country.get("owner", 1)) == 0:
				daily_owned += 1
		if daily_owned >= DAILY_CHALLENGE_GOAL:
			_complete_daily_challenge()
	if campaign_won:
		return
	if not active_historical_campaign.is_empty():
		for scenario in historical_campaigns:
			if str(scenario.get("id", "")) != active_historical_campaign:
				continue
			var objective_complete := true
			for target_id in scenario.get("target_countries", []):
				var objective_country := _country(str(target_id))
				if objective_country.is_empty() or int(objective_country.get("owner", 1)) != 0:
					objective_complete = false
					break
			if objective_complete:
				campaign_won = true
				_award_progress(200)
				var campaign_medal := "فاتح تاریخ: " + str(scenario.get("name", ""))
				if not medals.has(campaign_medal):
					medals.append(campaign_medal)
				_log_event("هدف کمپین تاریخی %s تکمیل شد." % str(scenario.get("name", "")))
				_set_status("پیروزی در کمپین %s!" % str(scenario.get("name", "")))
				return
			_set_status("هدف کمپین %s: %s" % [str(scenario.get("name", "")), str(scenario.get("objective", ""))])
			return
	var owned := 0
	for country in countries:
		if int(country.get("owner", 1)) == 0:
			owned += 1
	var ratio := float(owned) / float(countries.size())
	if ratio >= victory_threshold:
		campaign_won = true
		_award_progress(150)
		if not medals.has("فرمانروای قاره‌ها"):
			medals.append("فرمانروای قاره‌ها")
		_log_event("پیروزی! کنترل %d%% قلمرو جهان به دست آمد." % int(ratio * 100.0))
		_set_status("پیروزی بزرگ! %d٪ از قلمرو جهان را کنترل می‌کنی." % int(ratio * 100.0))

func _build_ship() -> void:
	var country := _country(selected_id)
	if country.is_empty() or int(country.get("owner", 1)) != 0:
		_set_status("برای ساخت ناو، قلمرو خودت را انتخاب کن.")
		return
	if not COASTAL_COUNTRIES.has(selected_id):
		_set_status("برای ساخت ناو باید کشور ساحلی انتخاب کنی.")
		return
	if int(country.get("port_level", 0)) < 1 or int(country.get("shipyard_level", 0)) < 1 or int(country.get("naval_capacity", 0)) <= int(country.get("ships", 0)):
		_set_status("ابتدا بندرگاه و کارخانه کشتی‌سازی بساز و ظرفیت ناوگان را افزایش بده.")
		return
	if gold < 300:
		_set_status("برای ساخت ناو ۳۰۰ طلا لازم داری.")
		return
	gold -= 300
	country["ships"] = int(country.get("ships", 0)) + 1
	_set_status("یک ناو به ناوگان %s اضافه شد." % country.get("name", selected_id))
	_select_country(selected_id)

func _show_navy() -> void:
	var ships := 0
	var ports := 0
	for country in countries:
		if int(country.get("owner", 1)) == 0:
			ships += int(country.get("ships", 0))
			ports += int(country.get("port_level", 0))
	_set_status("ناوگان: %d ناو | بنادر فعال: %d" % [ships, ports])

func _show_research() -> void:
	_set_status("امتیاز تحقیق: %d | سطح فناوری: %d | تولید تحقیق با آزمایشگاه‌ها در پایان هر نوبت." % [research_points, technology_level])

func _upgrade_technology() -> void:
	if research_points < 50:
		_set_status("برای ارتقای فناوری به ۵۰ امتیاز تحقیق نیاز داری.")
		return
	research_points -= 50
	technology_level += 1
	_set_status("فناوری به سطح %d رسید؛ قدرت نیروهای ارتش افزایش یافت." % technology_level)

func _show_target_intel() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.get("owner", 1)) == 0:
		_set_status("برای شناسایی، یک کشور رقیب را انتخاب کن.")
		return
	_set_status("اطلاعات %s: %d سرباز | درآمد %d | ثبات %d%%" % [target.get("name", selected_id), int(target.get("troops", 0)), int(target.get("income", 0)), int(target.get("stability", 70))])

func _launch_strike() -> void:
	var target := _country(selected_id)
	if target.is_empty() or int(target.get("owner", 1)) == 0:
		_set_status("برای حمله ویژه یک کشور رقیب را انتخاب کن.")
		return
	var has_silo := false
	for country in countries:
		if int(country.get("owner", 1)) == 0 and int(country.get("missile_silo_level", 0)) > 0:
			has_silo = true
			break
	if not has_silo:
		_set_status("برای حمله موشکی ابتدا سیلوی موشک بساز.")
		return
	if gold < 250:
		_set_status("برای حمله موشکی ۲۵۰ طلا لازم داری.")
		return
	gold -= 250
	var damage := 20 + technology_level * 5
	var actual_damage := maxi(0, damage - int(target.get("air_defense_level", 0)) * 12)
	var remaining := maxi(0, int(target.get("troops", 0)) - actual_damage)
	target["troops"] = remaining
	if remaining == 0:
		target["ruins"] = true
		target["factory_level"] = 0
		target["lab_level"] = 0
		target["barracks_level"] = 0
		target["income"] = maxi(1, int(target.get("income", 0)) / 2)
	_log_event("حمله موشکی به %s؛ %d تلفات." % [target.get("name", selected_id), actual_damage])
	_set_status("حمله موشکی به %s انجام شد؛ %d نیروی دشمن از بین رفت." % [target.get("name", selected_id), actual_damage])
	_refresh()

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
	if relation == "gift":
		return "دوستانه • %d نوبت" % remaining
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
	var source_units: Dictionary = source.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
	var committed_units: Dictionary = {}
	for unit_type in UNIT_DATA.keys():
		var count := int(floor(float(source_units.get(unit_type, 0)) * attack_force_ratio))
		committed_units[unit_type] = count
		source_units[unit_type] = int(source_units.get(unit_type, 0)) - count
	source["units"] = source_units
	if committed < 5 and _unit_dict_total(committed_units) == 0:
		_set_status("نیروی کافی برای اعزام وجود ندارد.")
		return
	source["troops"] = available - committed
	active_battles.append({
		"source": str(source.get("id", "")),
		"target": selected_id,
		"troops": committed,
		"units": committed_units,
		"elapsed": 0.0,
		"duration": BATTLE_DURATION,
		"attacker_owner": 0
	})
	_set_status("ارتش %d نفره از %s به سمت %s حرکت کرد." % [
		committed, str(source.get("name", "")), str(target.get("name", selected_id))
	])
	_refresh()


func _begin_reclaim(country_id: String) -> void:
	var target := _country(country_id)
	if target.is_empty() or not bool(target.get("ruins", false)):
		return
	for reclaim in active_reclaims:
		if str(reclaim.get("target", "")) == country_id:
			_set_status("بازپس‌گیری این منطقه در حال انجام است.")
			return
	var adjacent := false
	for country in countries:
		if int(country.get("owner", 1)) == 0 and country_id in country.get("neighbors", []):
			adjacent = true
			break
	if not adjacent:
		_set_status("برای بازپس‌گیری ویرانه باید قلمرو هم‌مرز خودت را داشته باشی.")
		return
	var duration := rng.randf_range(5.0, 15.0)
	active_reclaims.append({"target": country_id, "owner": 0, "elapsed": 0.0, "duration": duration})
	_set_status("عملیات بازپس‌گیری %s آغاز شد؛ %.0f ثانیه زمان می‌برد." % [target.get("name", country_id), duration])

func _update_reclaims() -> void:
	for i in range(active_reclaims.size() - 1, -1, -1):
		var reclaim: Dictionary = active_reclaims[i]
		reclaim["elapsed"] = float(reclaim.get("elapsed", 0.0)) + 0.25
		if float(reclaim.get("elapsed", 0.0)) < float(reclaim.get("duration", 5.0)):
			continue
		var target := _country(str(reclaim.get("target", "")))
		var reclaim_owner := int(reclaim.get("owner", 0))
		if not target.is_empty() and bool(target.get("ruins", false)):
			target["ruins"] = false
			target["owner"] = reclaim_owner
			target["troops"] = 5
			target["stability"] = 35
			if reclaim_owner == 0:
				_award_progress(10)
				_log_event("ویرانه %s بازپس‌گیری شد." % target.get("name", reclaim.get("target", "")))
				_set_status("منطقه %s دوباره به قلمرو تو برگشت." % target.get("name", reclaim.get("target", "")))
			else:
				_log_event("رقبا ویرانه %s را بازپس‌گیری کردند." % target.get("name", reclaim.get("target", "")))
		active_reclaims.remove_at(i)
		_refresh()

func _unit_dict_total(units: Dictionary) -> int:
	var total := 0
	for value in units.values():
		total += int(value)
	return total

func _battle_unit_power(battle: Dictionary) -> int:
	var units: Dictionary = battle.get("units", {})
	var power := 0
	for unit_type in UNIT_DATA.keys():
		power += int(units.get(unit_type, 0)) * int(UNIT_DATA[unit_type]["power"])
	return power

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
				var returned_units: Dictionary = source.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
				for unit_type in UNIT_DATA.keys():
					returned_units[unit_type] = int(returned_units.get(unit_type, 0)) + int(battle.get("units", {}).get(unit_type, 0))
				source["units"] = returned_units
			active_battles.remove_at(i)
			continue
		if float(battle.get("elapsed", 0.0)) < float(battle.get("duration", BATTLE_DURATION)):
			continue
		var attackers := int(battle.get("troops", 0))
		var attack_power := attackers + _battle_unit_power(battle) + int(research_levels.get("weapons", 0)) * 5 + int(research_levels.get("artillery", 0)) * 4
		attack_power += int(source.get("artillery_depot_level", 0)) * 4
		var defenders := int(target.get("troops", 0)) + _unit_power(target) + int(target.get("bunker_level", 0)) * BUNKER_DEFENSE + int(target.get("fortress_level", 0)) * 12 + technology_level * 2 + int(research_levels.get("defense", 0)) * 6
		if attack_power > defenders:
			if world_map != null:
				world_map.show_capture_effect(str(battle.get("target", "")), true, str(battle.get("source", "")), attacker_owner)
			var survivors := maxi(5, attack_power - int(ceil(float(defenders) * 0.65)) + technology_level * 2)
			target["owner"] = attacker_owner
			target["troops"] = survivors
			var captured_units: Dictionary = battle.get("units", {})
			var target_units: Dictionary = target.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
			for unit_type in UNIT_DATA.keys():
				target_units[unit_type] = int(target_units.get(unit_type, 0)) + int(captured_units.get(unit_type, 0))
			target["units"] = target_units
			target["ruins"] = false
			target["stability"] = 45
			_award_progress(25)
			_log_event("%s تصرف شد." % target.get("name", battle.get("target", "")))
			if bool(battle.get("naval", false)):
				_log_event("تهاجم دریایی به %s با موفقیت ساحل را تصرف کرد." % target.get("name", battle.get("target", "")))
			var defeated_owner := 1 - attacker_owner
			var remaining_enemy_lands := 0
			for owned in countries:
				if int(owned.get("owner", 1)) == defeated_owner:
					remaining_enemy_lands += 1
			if remaining_enemy_lands <= 2:
				for owned in countries:
					if int(owned.get("owner", 1)) == defeated_owner:
						owned["owner"] = attacker_owner
				_log_event("کشور پس از سقوط پایتخت تسلیم شد.")
				_set_status("کشور با سقوط پایتخت تسلیم شد؛ قلمروهای باقی‌مانده تصرف شدند.")
			else:
				for owned in countries:
					if int(owned.get("owner", 1)) == defeated_owner:
						owned["troops"] = int(int(owned.get("troops", 0)) * 0.67)
			_set_status("پیروزی! %s تصرف شد؛ %d سرباز باقی ماند." % [
				str(target.get("name", battle.get("target", ""))), survivors
			])
		else:
			if world_map != null:
				world_map.show_capture_effect(str(battle.get("target", "")), false)
			var defender_losses := mini(defenders, int(ceil(float(attack_power) * 0.55)))
			target["troops"] = max(1, defenders - defender_losses)
			var returned_units: Dictionary = source.get("units", {"tank": 0, "artillery": 0, "aircraft": 0})
			var lost_units: Dictionary = battle.get("units", {})
			for unit_type in UNIT_DATA.keys():
				returned_units[unit_type] = int(returned_units.get(unit_type, 0)) + int(int(lost_units.get(unit_type, 0)) * 0.5)
			source["units"] = returned_units
			if bool(battle.get("naval", false)):
				source["troops"] = int(source.get("troops", 0)) + int(floor(float(attackers) * 0.5))
				_log_event("تهاجم دریایی به %s دفع شد؛ ناوهای اعزامی از دست رفتند." % target.get("name", battle.get("target", "")))
			_log_event("حمله به %s دفع شد." % target.get("name", battle.get("target", "")))
			_set_status("حمله به %s دفع شد؛ مدافعان %d نیرو از دست دادند." % [
				str(target.get("name", battle.get("target", ""))), defender_losses
			])
		active_battles.remove_at(i)
		_check_victory()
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
			var battle_type := "تهاجم دریایی" if bool(battle.get("naval", false)) else "نبرد زمینی"
			lines.append("%s با %s • پیشرفت %d%% • مهاجمان %d" % [
				battle_type, str(target.get("name", battle.get("target", ""))),
				progress, int(battle.get("troops", 0))
			])
	battle_label.text = "\n".join(lines)
	if world_map != null:
		world_map.set_battles(active_battles)


func _end_turn() -> void:
	turn += 1
	_tick_diplomacy()
	var income := 0
	var research_gain := 0
	var population_growth := 0
	for country in countries:
		if int(country.get("owner", 1)) == 0:
			research_gain += int(country.get("research_income", 0))
			var stability := int(country.get("stability", 70))
			var tax_modifier := 0.5 + float(stability) / 200.0
			tax_modifier *= 1.0 + float(research_levels.get("economy", 0)) * 0.05
			income += int(round(float(country.get("income", 0)) * tax_modifier))
			var country_growth: int = maxi(1, int(country.get("population", 0)) / 1000000) + int(country.get("farm_level", 0)) * 2
			population_growth += country_growth
			country["population"] = mini(int(country.get("population_cap", 5000000)), int(country.get("population", 0)) + country_growth * 100)
			income += int(country.get("market_level", 0)) * 2
			country["stability"] = min(100, stability + 1)
		else:
			country["gold"] = int(country.get("gold", 0)) + int(country.get("income", 0))
	gold += income
	research_points += research_gain
	manpower += mini(25, population_growth + int(research_levels.get("population", 0)) * 2)
	_log_event("درآمد %d طلا و %d امتیاز تحقیق دریافت شد." % [income, research_gain])
	_run_ai_turns()
	_check_victory()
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


func _run_ai_reclaims() -> void:
	for ruined in countries:
		if not bool(ruined.get("ruins", false)):
			continue
		var ruined_id := str(ruined.get("id", ""))
		var already_claimed := false
		for reclaim in active_reclaims:
			if str(reclaim.get("target", "")) == ruined_id:
				already_claimed = true
				break
		if already_claimed:
			continue
		var adjacent_ai := false
		for neighbor in countries:
			if int(neighbor.get("owner", 1)) == 1 and ruined_id in neighbor.get("neighbors", []):
				adjacent_ai = true
				break
		if adjacent_ai:
			active_reclaims.append({"target": ruined_id, "owner": 1, "elapsed": 0.0, "duration": rng.randf_range(1.0, 2.0)})
			_log_event("نیروهای رقیب برای بازپس‌گیری ویرانه %s اقدام کردند." % ruined.get("name", ruined_id))
			break

func _run_ai_realtime() -> void:
	_run_ai_reclaims()
	if active_battles.size() >= 3:
		return
	var candidates: Array[Dictionary] = []
	for country in countries:
		if int(country.get("owner", 1)) != 1:
			continue
		var target: Dictionary = {}
		for other in countries:
			if int(other.get("owner", 1)) != 0 or _is_protected(str(other.get("id", ""))) or str(diplomacy.get(str(other.get("id", "")), "")) == "gift":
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
	var state := {"gold": gold, "manpower": manpower, "turn": turn, "selected_id": selected_id, "countries": countries, "active_battles": active_battles, "ceasefire_remaining": ceasefire_remaining, "diplomacy": diplomacy, "diplomacy_turns": diplomacy_turns, "research_points": research_points, "technology_level": technology_level, "research_levels": research_levels, "event_log": event_log, "experience": experience, "player_rank": player_rank, "medals": medals, "active_reclaims": active_reclaims, "victory_threshold": victory_threshold, "campaign_won": campaign_won, "daily_challenge_active": daily_challenge_active, "daily_challenge_completed": daily_challenge_completed, "daily_challenge_date": daily_challenge_date, "daily_challenge_rule": daily_challenge_rule, "daily_challenge_streak": daily_challenge_streak, "daily_last_completed_date": daily_last_completed_date, "active_historical_campaign": active_historical_campaign}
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
	active_reclaims.clear()
	for item in state.get("active_reclaims", []):
		if item is Dictionary:
			active_reclaims.append(item)
	var saved_battles: Variant = state.get("active_battles", [])
	if saved_battles is Array:
		for item in saved_battles:
			if item is Dictionary:
				active_battles.append(item)
	ceasefire_remaining = float(state.get("ceasefire_remaining", 0.0))
	ai_decision_timer = 3.5
	diplomacy = state.get("diplomacy", {})
	diplomacy_turns = state.get("diplomacy_turns", {})
	research_points = int(state.get("research_points", 0))
	technology_level = int(state.get("technology_level", 0))
	research_levels = state.get("research_levels", research_levels)
	event_log.clear()
	for entry in state.get("event_log", []):
		event_log.append(str(entry))
	experience = int(state.get("experience", 0))
	player_rank = str(state.get("player_rank", "Recruit"))
	medals = state.get("medals", [])
	victory_threshold = float(state.get("victory_threshold", 0.5))
	campaign_won = bool(state.get("campaign_won", false))
	daily_challenge_active = bool(state.get("daily_challenge_active", false))
	daily_challenge_completed = bool(state.get("daily_challenge_completed", false))
	daily_challenge_date = str(state.get("daily_challenge_date", ""))
	daily_challenge_rule = str(state.get("daily_challenge_rule", ""))
	daily_challenge_streak = int(state.get("daily_challenge_streak", 0))
	daily_last_completed_date = str(state.get("daily_last_completed_date", ""))
	active_historical_campaign = str(state.get("active_historical_campaign", ""))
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
	for building_key in building_card_buttons.keys():
		var selected_building_country := _country(selected_id)
		var current_level := int(selected_building_country.get(str(building_key) + "_level", 0)) if not selected_building_country.is_empty() else 0
		var next_cost := int(BUILDING_COSTS.get(building_key, 999999)) * (current_level + 1)
		var card: Button = building_card_buttons[building_key]
		card.text = "%s\n%d%s" % [str(BUILDING_NAMES.get(building_key, building_key)), next_cost, " MAX" if current_level >= 5 else " G"]
		card.tooltip_text = "%s | سطح %d از ۵ | هزینه ارتقا: %d طلا" % [str(BUILDING_NAMES.get(building_key, building_key)), current_level, next_cost]
		card.disabled = current_level >= 5
	gold_label.text = "▣ %s" % _compact_number(gold)
	manpower_label.text = "♟ %s" % _compact_number(manpower)
	turn_label.text = "#%d" % turn
	research_label.text = "✦ %d" % research_points
	var owned_count := 0
	var total_income := 0
	for country in countries:
		if int(country.get("owner", 1)) == 0:
			owned_count += 1
			total_income += int(country.get("income", 0))
	var land_ratio := float(owned_count) / maxf(1.0, float(countries.size())) * 100.0
	if income_label != null:
		income_label.text = "+%s /s" % _compact_number(total_income)
	if empire_progress_label != null:
		empire_progress_label.text = "LAND %.1f%% / %d%%" % [land_ratio, int(victory_threshold * 100.0)]
	if empire_progress_bar != null:
		empire_progress_bar.value = land_ratio
	if world_map != null:
		world_map.set_campaign_state(countries, selected_id)
		world_map.set_battles(active_battles)
	_update_battle_display()
	if not _country(selected_id).is_empty() and info_label != null:
		var current := _country(selected_id)
		var owner_name := "بازیکن" if int(current.get("owner", 1)) == 0 else "رقیب"
		var relation := _relation_text(selected_id)
		info_label.text = "%s | پایتخت: %s\nکنترل: %s | نیرو: %d | درآمد: %d\nجمعیت: %s | ثبات: %d%% | اقتصاد: %d\nکارخانه: %d | آزمایشگاه: %d | پادگان: %d | بندر: %d\nناوگان: %d | فناوری: %d | دیپلماسی: %s" % [
			str(current.get("name", selected_id)), str(current.get("capital", "نامشخص")), owner_name,
			int(current.get("troops", 0)), int(current.get("income", 0)),
			_format_population(int(current.get("population", 0))), int(current.get("stability", 70)),
			int(current.get("level", 1)), int(current.get("factory_level", current.get("industry_level", 0))), int(current.get("lab_level", 0)),
			int(current.get("barracks_level", 0)), int(current.get("port_level", 0)),
			int(current.get("ships", 0)), technology_level, relation
		]
