class_name UIFactory
extends RefCounted
## 기존 UI 에셋으로 라벨/버튼을 만드는 공용 함수 모음 (설정 창, 난이도 창 등에서 사용)

const BTN_NORMAL := preload("res://Assets/images/UI/button 45x13 normal.png")
const BTN_PRESSED := preload("res://Assets/images/UI/button 45x13 pressed.png")
const BTN_HOVER := preload("res://Assets/images/UI/button 45x13 hover.png")
const ARROW := preload("res://Assets/images/UI/arrow.png")
const FONT := preload("res://Assets/fonts/Galmuri/Galmuri11-Bold.ttf")
const BUTTON_TWEEN := preload("res://script/buttons_tween_3.gd")

const COLOR_TEXT := Color(0.9764706, 0.98039216, 0.9411765, 1)
const COLOR_OUTLINE := Color(0.13725491, 0.12941177, 0.23921569, 1)
const COLOR_DARK := Color(0.13725491, 0.12941177, 0.23921569, 1)

static func label(text: String, size: int, color: Color = COLOR_TEXT, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = FONT
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = COLOR_OUTLINE
	l.label_settings = ls
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

## button 45x13 텍스처 버튼 + 기존 눌림 연출(buttons_tween_3)
static func button(text: String, size: Vector2, font_size: int) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = BTN_NORMAL
	b.texture_pressed = BTN_PRESSED
	b.texture_hover = BTN_HOVER
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.custom_minimum_size = size
	b.pivot_offset = size / 2
	b.focus_mode = Control.FOCUS_NONE
	_add_tween(b)
	var l := label(text, font_size, COLOR_TEXT, 16)
	l.name = "Label"
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = 5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b

static func arrow(flip: bool) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = ARROW
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(64, 64)
	b.pivot_offset = Vector2(32, 32)
	b.flip_h = flip
	b.focus_mode = Control.FOCUS_NONE
	_add_tween(b)
	return b

static func _add_tween(b: TextureButton) -> void:
	b.set_script(BUTTON_TWEEN)
	b.mouse_entered.connect(Callable(b, "_on_mouse_entered"))
	b.mouse_exited.connect(Callable(b, "_on_mouse_exited"))
	b.pressed.connect(Callable(b, "_on_pressed"))
