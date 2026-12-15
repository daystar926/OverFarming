extends Control
## 시너지 봉투를 연 뒤 카드 n장(1/3/5) 중 1장을 고르는 화면. 카드는 아이템 보상과 같은 item card.tscn.
## 열기: p.options = [5001, 5004, ...]; 부모.add_child(p). 취소 없음 (이미 돈을 냈으므로)
## 조작: 마우스 클릭 / 좌·우(스틱·방향키) + Space·A

signal finished

const CARD := preload("res://scene/item card.tscn")
const CARD_SIZE := Vector2(360, 480)

@onready var dim: ColorRect = $dim

var options: Array = []
var cards: Array = []
var focus := -1
var selectable := false

func _ready() -> void:
	var title := UIFactory.label("시너지 고르기  (%d장 중 1장)" % options.size(), 64, UIFactory.COLOR_TEXT, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1920, 100)
	title.position = Vector2(0, 90)
	add_child(title)

	# 카드 배치: 5장이면 조금 작게
	var card_scale := 1.0 if options.size() <= 3 else 0.88
	var gap := 411.0 if options.size() <= 3 else 360.0
	var start_x := 960.0 - gap * (options.size() - 1) / 2.0 - CARD_SIZE.x * card_scale / 2.0

	# 사용자 패턴: 배경 0→0.8 페이드 후 카드가 0.15초 간격으로 차례로 등장
	var tween := create_tween()
	tween.tween_property(dim, "color", Color(0, 0, 0, 0.8), 0.3)
	for i in options.size():
		tween.tween_callback(_spawn_card.bind(i, Vector2(start_x + gap * i, 300), card_scale))
		tween.tween_interval(0.15)
	tween.tween_callback(func(): selectable = true)

func _spawn_card(i: int, pos: Vector2, card_scale: float) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.scale = Vector2.ONE * card_scale
	add_child(holder)
	var card = CARD.instantiate()
	holder.add_child(card)
	card.set_item(Synergy.make_item(options[i]))
	card.slot_num = i
	card.selected.connect(_on_card_selected)
	cards.append(card)

func _input(event: InputEvent) -> void:
	if not selectable or cards.is_empty():
		return
	if event.is_action_pressed("ui_left"):
		_move_focus(-1)
	elif event.is_action_pressed("ui_right"):
		_move_focus(1)
	elif event.is_action_pressed("SPACEBAR") and focus >= 0:
		_on_card_selected(focus)
	else:
		return
	get_viewport().set_input_as_handled()

## 패드/키보드: 카드에 마우스를 올린 것과 같은 연출
func _move_focus(d: int) -> void:
	if focus >= 0:
		cards[focus]._on_mouse_exited()
	focus = wrapi(focus + d, 0, cards.size()) if focus >= 0 else 0
	cards[focus]._on_mouse_entered()

func _on_card_selected(i: int) -> void:
	if not selectable:
		return
	selectable = false
	for k in cards.size():
		if k == i:
			cards[k].play_selected()  # 여기서 Global.apply_item → add_synergy
		else:
			cards[k].cancel_selection()
	cards[i].disappeared.connect(_close)

func _close() -> void:
	var tween := create_tween()
	tween.tween_property(dim, "color", Color(0, 0, 0, 0), 0.3)
	tween.tween_callback(func():
		finished.emit()
		queue_free())
