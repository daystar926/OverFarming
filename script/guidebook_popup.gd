extends Control
## 준비 화면 책: 도감만 창으로 띄움. GuidebookPanel.open_popup(부모) 로 연다
## 배경 0→0.8 + 창이 화면 위에서 내려옴 (UIFactory.drop_in, 게임 화면 Tab 창과 같은 움직임), 닫기 = 버튼 / Esc / Tab / 패드 B

signal closed

const PX := 8
const PANEL_SIZE := Vector2(181, 105) * PX   # panel 7 원본 × 8 = 1448×840
const INNER := Rect2(40, 96, 1368, 704)       # 판 안쪽 (Tab 창과 같은 여백)

var _dim: ColorRect
var _frame: Control
var _closing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1920, 1080)
	z_index = 20
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.8)
	_dim.size = Vector2(1920, 1080)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_frame = Control.new()
	_frame.size = Vector2(PANEL_SIZE.x, PANEL_SIZE.y + 24 + 104)
	_frame.position = ((Vector2(1920, 1080) - _frame.size) / 2.0).floor()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	var bg := TextureRect.new()
	bg.texture = GuidebookPanel.PANEL7
	bg.size = PANEL_SIZE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.add_child(bg)

	var book := GuidebookPanel.new()
	book.position = INNER.position
	book.size = INNER.size
	book.use_shoulder_keys = true
	_frame.add_child(book)

	var close_btn := UIFactory.button("닫기", Vector2(360, 104), 50)
	close_btn.position = Vector2((PANEL_SIZE.x - 360) / 2.0, PANEL_SIZE.y + 24)
	close_btn.pressed.connect(close)
	_frame.add_child(close_btn)

	AudioManager.play_sfx("card hover")
	UIFactory.drop_in(self, _frame, _dim)

func _input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed("escape") or event.is_action_pressed("tab") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func close() -> void:
	if _closing:
		return
	_closing = true
	ItemTooltip.hide_all()
	UIFactory.drop_out(self, _frame, _dim, func():
		closed.emit()
		queue_free())
