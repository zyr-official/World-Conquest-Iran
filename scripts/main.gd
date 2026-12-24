extends Control

const BG := Color("#101827")
const PANEL := Color("#1b2940")
const PANEL_2 := Color("#243650")
const ACCENT := Color("#e6b84f")
const OWN := Color("#247b67")
const ENEMY := Color("#9a4b55")
const TEXT := Color("#f2f4f8")

var gold := 180
var manpower := 120
var turn := 1
var selected := -1
var territories := [
	{"name":"ایران","owner":0,"troops":30,"income":18,"neighbors":[1,2,3]},
	{"name":"عراق","owner":1,"troops":24,"income":12,"neighbors":[0,2,4]},
	{"name":"ترکیه","owner":1,"troops":28,"income":14,"neighbors":[0,1,5]},
	{"name":"افغانستان","owner":1,"troops":18,"income":9,"neighbors":[0,6]},
	{"name":"سوریه","owner":1,"troops":16,"income":8,"neighbors":[1,5]},
	{"name":"یونان","owner":1,"troops":22,"income":11,"neighbors":[2,4,7]},
	{"name":"پاکستان","owner":1,"troops":20,"income":10,"neighbors":[3,8]},
	{"name":"ایتالیا","owner":1,"troops":26,"income":13,"neighbors":[5,9]},
	{"name":"هند","owner":1,"troops":32,"income":16,"neighbors":[6,10]},
	{"name":"فرانسه","owner":1,"troops":30,"income":15,"neighbors":[7,11]},
	{"name":"چین","owner":1,"troops":38,"income":19,"neighbors":[8,11]},
	{"name":"آلمان","owner":1,"troops":27,"income":14,"neighbors":[9,10]}
]
var territory_buttons: Array[Button] = []
var info_label: Label
var status_label: Label
var gold_label: Label
var manpower_label: Label

func _ready() -> void:
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 12)
	root.add_theme_constant_override("margin_left", 20)
	root.add_theme_constant_override("margin_right", 20)
	root.add_theme_constant_override("margin_top", 24)
	root.add_theme_constant_override("margin_bottom", 20)
	add_child(root)
	var header := Label.new()
	header.text = "WORLD CONQUEST  •  IRAN"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 25)
	header.add_theme_color_override("font_color", ACCENT)
	root.add_child(header)
	var resources := HBoxContainer.new()
	root.add_child(resources)
	gold_label = _make_label(resources, "طلا: ۱۸۰")
	manpower_label = _make_label(resources, "نیروی انسانی: ۱۲۰")
	var turn_label := Label.new()
	turn_label.name = "TurnLabel"
	turn_label.text = "نوبت ۱"
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label.add_theme_color_override("font_color", TEXT)
	root.add_child(turn_label)
	var map_panel := PanelContainer.new()
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_panel.add_theme_stylebox_override("panel", _style(PANEL, 16))
	root.add_child(map_panel)
	var map_box := VBoxContainer.new()
	map_box.add_theme_constant_override("separation", 8)
	map_panel.add_child(map_box)
	var hint := Label.new()
	hint.text = "نقشه منطقه‌ای آزمایشی — یک سرزمین را انتخاب کن"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", TEXT)
	map_box.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	map_box.add_child(grid)
	for i in territories.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 105)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(_on_territory_pressed.bind(i))
		grid.add_child(b)
		territory_buttons.append(b)
	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", _style(PANEL, 12))
	root.add_child(info_panel)
	info_label = Label.new()
	info_label.text = "برای مشاهده اطلاعات، یک سرزمین را انتخاب کن."
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.add_theme_color_override("font_color", TEXT)
	info_panel.add_child(info_label)
	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	root.add_child(actions)
	_add_action(actions, "استخدام سرباز  •  ۵۰ طلا", _recruit)
	_add_action(actions, "حمله و تصرف", _attack)
	_add_action(actions, "پایان نوبت", _end_turn)
	_add_action(actions, "راهنما", _show_help)
	status_label = Label.new()
	status_label.text = "ایران را انتخاب کن و ارتشت را گسترش بده."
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
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(callback)
	parent.add_child(b)

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _on_territory_pressed(index: int) -> void:
	selected = index
	var t: Dictionary = territories[index]
	var owner_text := "تحت کنترل ایران" if t.owner == 0 else "کشور مستقل"
	info_label.text = "%s  |  %s  |  سرباز: %d  |  درآمد: %d" % [t.name, owner_text, t.troops, t.income]
	_refresh()

func _recruit() -> void:
	if selected < 0 or territories[selected].owner != 0:
		status_label.text = "ابتدا یکی از سرزمین‌های خودت را انتخاب کن."
		return
	if gold < 50:
		status_label.text = "طلای کافی نداری."
		return
	gold -= 50
	manpower += 10
	territories[selected].troops += 10
	status_label.text = "۱۰ سرباز جدید استخدام شدند."
	_refresh()

func _attack() -> void:
	if selected < 0:
		status_label.text = "ابتدا یک کشور همسایه را انتخاب کن."
		return
	if territories[selected].owner == 0:
		status_label.text = "این سرزمین از قبل متعلق به توست."
		return
	var adjacent_owned := false
	for n in territories[selected].neighbors:
		if territories[n].owner == 0:
			adjacent_owned = true
			break
	if not adjacent_owned:
		status_label.text = "برای حمله باید سرزمین همسایه را در اختیار داشته باشی."
		return
	var army := 0
	for t in territories:
		if t.owner == 0:
			army += int(t.troops)
	var defense := int(territories[selected].troops)
	if army < defense + 12:
		status_label.text = "ارتش کافی نیست؛ حداقل %d نیرو لازم داری." % (defense + 12)
		return
	var committed := defense + 12
	for i in territories.size():
		if territories[i].owner == 0:
			var loss := int(ceil(float(committed) / max(1, _owned_count())))
			territories[i].troops = max(1, int(territories[i].troops) - loss)
	territories[selected].owner = 0
	territories[selected].troops = max(5, int(territories[selected].troops) / 2)
	status_label.text = "%s تصرف شد! نوبت بعد درآمد بیشتری می‌گیری." % territories[selected].name
	_refresh()

func _owned_count() -> int:
	var count := 0
	for t in territories:
		if t.owner == 0:
			count += 1
	return count

func _end_turn() -> void:
	turn += 1
	var income := 0
	for t in territories:
		if t.owner == 0:
			income += int(t.income)
	gold += income
	var turn_node := find_child("TurnLabel", true, false)
	if turn_node:
		turn_node.text = "نوبت %d" % turn
	status_label.text = "درآمد این نوبت: %d طلا" % income
	_refresh()

func _show_help() -> void:
	status_label.text = "کشورهای مجاور ایران را انتخاب کن؛ برای حمله ارتش کافی لازم داری. با پایان نوبت درآمد دریافت می‌کنی."

func _refresh() -> void:
	gold_label.text = "طلا: %d" % gold
	manpower_label.text = "نیروی انسانی: %d" % manpower
	for i in territory_buttons.size():
		var t: Dictionary = territories[i]
		var prefix := "★ " if t.owner == 0 else ""
		territory_buttons[i].text = "%s%s\n⚔ %d\n+%d طلا" % [prefix, t.name, t.troops, t.income]
		var color: Color = OWN if t.owner == 0 else ENEMY
		territory_buttons[i].add_theme_stylebox_override("normal", _style(color, 10))
		territory_buttons[i].add_theme_stylebox_override("hover", _style(color.lightened(0.12), 10))
		territory_buttons[i].add_theme_stylebox_override("pressed", _style(color.darkened(0.12), 10))
