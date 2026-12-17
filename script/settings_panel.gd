extends Control
## 설정 화면. 카테고리 탭과 항목 줄은 Settings.CATEGORIES 를 보고 자동으로 만든다.
## 열기: var p = preload("res://scene/settings_panel.tscn").instantiate(); 부모.add_child(p)

signal closed

const TAB_NORMAL := UIFactory.BTN_NORMAL
const TAB_PRESSED := UIFactory.BTN_PRESSED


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
	# 패드/키보드를 바꾸면 조작 안내도 그 장치 것으로
	Settings.input_device_changed.connect(func(_pad): _select_category(current_category))
	# 열릴 때 살짝 튀어나오는 연출
	UIFactory.popup_in(self, frame, $dim)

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

var closing := false
func close() -> void:
	if closing:
		return
	closing = true
	UIFactory.popup_out(self, frame, $dim, func():
		closed.emit()
		queue_free())

func _select_category(index: int) -> void:
	current_category = index
	for i in tab_buttons.size():
		# 선택된 탭은 눌린 모양으로 고정
		tab_buttons[i].texture_normal = TAB_PRESSED if i == index else TAB_NORMAL
	for child in rows.get_children():
		child.queue_free()
	for item in Settings.CATEGORIES[index]["items"]:
		var device: String = item.get("device", "")
		if device != "" and (device == "pad") != Settings.using_pad:
			continue
		rows.add_child(_make_row(item))

# ---------------- 줄 만들기 ----------------

func _make_row(item: Dictionary) -> Control:
	if item["type"] == "info":
		var box := VBoxContainer.new()
		box.add_child(_make_label(item["label"], 36, UIFactory.COLOR_DARK, 0))
		for line in item["lines"]:
			box.add_child(_make_label("  " + line, 27, UIFactory.COLOR_DARK, 0))
		return box
	if item["type"] == "button":
		return _make_action_row(item)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var name_label := _make_label(item["label"], 44, UIFactory.COLOR_DARK, 0)
	name_label.custom_minimum_size = Vector2(380, 0)
	row.add_child(name_label)

	var left := _make_arrow(true)
	var value_label := _make_label("", 44, UIFactory.COLOR_TEXT, 14)
	value_label.custom_minimum_size = Vector2(280, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := _make_arrow(false)
	row.add_child(left)
	row.add_child(value_label)
	row.add_child(right)

	var key: String = item["key"]
	# 고를 글이 길면(예: "한 번 깜빡") 칸을 넓히지 않고 글자를 줄임
	value_label.clip_text = true
	value_label.size = value_label.custom_minimum_size + Vector2(0, 64)
	var refresh := func():
		value_label.text = _value_text(item, Settings.get_value(key))
		UIFactory.fit_label(value_label, 24)
	left.pressed.connect(func():
		Settings.set_value(key, _step(item, Settings.get_value(key), -1))
		refresh.call())
	right.pressed.connect(func():
		Settings.set_value(key, _step(item, Settings.get_value(key), 1))
		refresh.call())
	refresh.call()
	return row

## 한 번 누르는 버튼 줄 (예: 튜토리얼 켜기). 누르면 버튼이 꺼지고 done 글로 바뀜
func _make_action_row(item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var name_label := _make_label(item["label"], 44, UIFactory.COLOR_DARK, 0)
	name_label.custom_minimum_size = Vector2(380, 0)
	row.add_child(name_label)
	var btn := _make_button(item["button"], Vector2(440, 96), 36)
	row.add_child(btn)
	var action: String = item["action"]
	var refresh := func():
		var done := Settings.action_done(action)
		btn.disabled = done
		btn.modulate = Color(1, 1, 1, 0.6) if done else Color.WHITE
		btn.get_node("Label").text = item["done"] if done else item["button"]
	btn.pressed.connect(func():
		Settings.run_action(action)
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

# 위젯은 script/ui_factory.gd (UIFactory) 에서 만든다
func _make_label(text: String, size: int, color: Color, outline: int) -> Label:
	return UIFactory.label(text, size, color, outline)

func _make_button(text: String, size: Vector2, font_size: int) -> TextureButton:
	return UIFactory.button(text, size, font_size)

func _make_arrow(flip: bool) -> TextureButton:
	return UIFactory.arrow(flip)
