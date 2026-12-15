extends Control
## 설정 화면. 카테고리 탭과 항목 줄은 Settings.CATEGORIES 를 보고 자동으로 만든다.
## 열기: var p = preload("res://scene/settings_panel.tscn").instantiate(); 부모.add_child(p)

signal closed

const TAB_NORMAL := preload("res://Assets/images/UI/button 45x13 normal.png")
const TAB_PRESSED := preload("res://Assets/images/UI/button 45x13 pressed.png")
const TAB_HOVER := preload("res://Assets/images/UI/button 45x13 hover.png")
const ARROW := preload("res://Assets/images/UI/arrow.png")
const FONT := preload("res://Assets/fonts/Galmuri/Galmuri11-Bold.ttf")
const BUTTON_TWEEN := preload("res://script/buttons_tween_3.gd")

const COLOR_TEXT := Color(0.9764706, 0.98039216, 0.9411765, 1)
const COLOR_OUTLINE := Color(0.13725491, 0.12941177, 0.23921569, 1)
const COLOR_DARK := Color(0.13725491, 0.12941177, 0.23921569, 1)

@onready var frame: Control = $frame
@onready var tabs: HBoxContainer = $frame/tabs
@onready var rows: VBoxContainer = $frame/rows

var current_category := 0
var tab_buttons: Array[TextureButton] = []

func _ready() -> void:
	for i in Settings.CATEGORIES.size():
		var tab := _make_button(Settings.CATEGORIES[i]["name"], Vector2(260, 80), 40)
		tab.pressed.connect(_select_category.bind(i))
		tabs.add_child(tab)
		tab_buttons.append(tab)
	_select_category(0)
	# 열릴 때 살짝 튀어나오는 연출
	frame.scale = Vector2(0.8, 0.8)
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(frame, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("escape") or event.is_action_pressed("tab"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("slot_prev"):
		get_viewport().set_input_as_handled()
		_select_category(wrapi(current_category - 1, 0, tab_buttons.size()))
	elif event.is_action_pressed("slot_next"):
		get_viewport().set_input_as_handled()
		_select_category(wrapi(current_category + 1, 0, tab_buttons.size()))

func close() -> void:
	closed.emit()
	queue_free()

func _select_category(index: int) -> void:
	current_category = index
	for i in tab_buttons.size():
		# 선택된 탭은 눌린 모양으로 고정
		tab_buttons[i].texture_normal = TAB_PRESSED if i == index else TAB_NORMAL
	for child in rows.get_children():
		child.queue_free()
	for item in Settings.CATEGORIES[index]["items"]:
		rows.add_child(_make_row(item))

# ---------------- 줄 만들기 ----------------

func _make_row(item: Dictionary) -> Control:
	if item["type"] == "info":
		var box := VBoxContainer.new()
		box.add_child(_make_label(item["label"], 36, COLOR_DARK, 0))
		for line in item["lines"]:
			box.add_child(_make_label("  " + line, 27, COLOR_DARK, 0))
		return box

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var name_label := _make_label(item["label"], 44, COLOR_DARK, 0)
	name_label.custom_minimum_size = Vector2(380, 0)
	row.add_child(name_label)

	var left := _make_arrow(true)
	var value_label := _make_label("", 44, COLOR_TEXT, 14)
	value_label.custom_minimum_size = Vector2(280, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := _make_arrow(false)
	row.add_child(left)
	row.add_child(value_label)
	row.add_child(right)

	var key: String = item["key"]
	var refresh := func(): value_label.text = _value_text(item, Settings.get_value(key))
	left.pressed.connect(func():
		Settings.set_value(key, _step(item, Settings.get_value(key), -1))
		refresh.call())
	right.pressed.connect(func():
		Settings.set_value(key, _step(item, Settings.get_value(key), 1))
		refresh.call())
	refresh.call()
	return row

func _step(item: Dictionary, value, dir: int):
	match item["type"]:
		"percent":
			return clampi(int(value) + dir * 10, 0, 100)
		"choice":
			return wrapi(int(value) + dir, 0, item["options"].size())
	return value

func _value_text(item: Dictionary, value) -> String:
	match item["type"]:
		"percent":
			return str(value) + "%"
		"choice":
			return item["options"][int(value)]
	return str(value)

# ---------------- 기존 에셋으로 위젯 만들기 ----------------

func _make_label(text: String, size: int, color: Color, outline: int) -> Label:
	var label := Label.new()
	label.text = text
	var ls := LabelSettings.new()
	ls.font = FONT
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = COLOR_OUTLINE
	label.label_settings = ls
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _make_button(text: String, size: Vector2, font_size: int) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = TAB_NORMAL
	b.texture_pressed = TAB_PRESSED
	b.texture_hover = TAB_HOVER
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.custom_minimum_size = size
	b.pivot_offset = size / 2
	b.focus_mode = Control.FOCUS_NONE
	b.set_script(BUTTON_TWEEN)
	b.mouse_entered.connect(Callable(b, "_on_mouse_entered"))
	b.mouse_exited.connect(Callable(b, "_on_mouse_exited"))
	b.pressed.connect(Callable(b, "_on_pressed"))
	var label := _make_label(text, font_size, COLOR_TEXT, 16)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_top = 5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(label)
	return b

func _make_arrow(flip: bool) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = ARROW
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(64, 64)
	b.pivot_offset = Vector2(32, 32)
	b.flip_h = flip
	b.focus_mode = Control.FOCUS_NONE
	b.set_script(BUTTON_TWEEN)
	b.mouse_entered.connect(Callable(b, "_on_mouse_entered"))
	b.mouse_exited.connect(Callable(b, "_on_mouse_exited"))
	b.pressed.connect(Callable(b, "_on_pressed"))
	return b
