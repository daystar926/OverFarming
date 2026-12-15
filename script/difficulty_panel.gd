extends Control
## 난이도 선택 창 (준비 화면 계단에서 열림). 난이도 목록은 Global.DIFFICULTIES.
## 조작: 마우스 클릭 / 위·아래(스틱·WASD) 이동 + Space·A 결정 / Esc·Start 취소

signal closed
signal chosen(index: int)

@onready var frame: Control = $frame
@onready var rows: VBoxContainer = $frame/rows

var buttons: Array[TextureButton] = []
var selected := 0

func _ready() -> void:
	for i in Global.DIFFICULTIES.size():
		var d: Dictionary = Global.DIFFICULTIES[i]
		var locked: bool = i > Global.unlocked_difficulty
		var b := UIFactory.button("%s  ·  %d일" % [d["name"], d["rounds"]], Vector2(620, 110), 50)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if locked:
			b.disabled = true
			b.modulate = Color(0.55, 0.55, 0.6)
			(b.get_node("Label") as Label).text = "%s  ·  잠김" % d["name"]
		b.pressed.connect(_choose.bind(i))
		b.mouse_entered.connect(_select.bind(i))
		rows.add_child(b)
		buttons.append(b)
	var hint := UIFactory.label("앞 난이도를 클리어하면 다음 난이도가 열려요", 28, UIFactory.COLOR_DARK)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(hint)
	_select(mini(Global.difficulty, Global.unlocked_difficulty))
	UIFactory.popup_in(self, frame, $dim)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("escape"):
		close()
	elif event.is_action_pressed("ui_up"):
		_select(wrapi(selected - 1, 0, Global.unlocked_difficulty + 1))
	elif event.is_action_pressed("ui_down"):
		_select(wrapi(selected + 1, 0, Global.unlocked_difficulty + 1))
	elif event.is_action_pressed("SPACEBAR"):
		_choose(selected)
	else:
		return
	get_viewport().set_input_as_handled()

## 선택된 버튼은 눌린 모양으로 표시
func _select(i: int) -> void:
	if i > Global.unlocked_difficulty:
		return
	selected = i
	for k in buttons.size():
		buttons[k].texture_normal = UIFactory.BTN_PRESSED if k == i else UIFactory.BTN_NORMAL

func _choose(i: int) -> void:
	if i > Global.unlocked_difficulty:
		return
	if closing:
		return
	closing = true
	AudioManager.play_sfx("button")
	UIFactory.popup_out(self, frame, $dim, func():
		chosen.emit(i)
		queue_free())

var closing := false
func close() -> void:
	if closing:
		return
	closing = true
	UIFactory.popup_out(self, frame, $dim, func():
		closed.emit()
		queue_free())
