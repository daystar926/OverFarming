class_name ItemTooltip
extends Control
## 아이템·시너지 정보 창. 칸에 마우스를 올리면(패드는 포커스) 칸 옆에 뜬다.
## Tab 창, 보상 화면 보유 목록, 도감에서 같이 씀
## 쓰는 법: ItemTooltip.show_for(칸, 아이템, 시너지 레벨) / ItemTooltip.hide_for(칸)
## 배경: panel 5.png 를 8배 NinePatch (여백 4). 창 크기도 8px 단위로 맞춰 픽셀 크기가 안 섞이게 함

const PANEL := preload("res://Assets/images/UI/panel 5.png")
const PX := 8
const WIDTH := 608.0          # 창 너비 (76픽셀 × 8)
const PAD := 48.0             # 안쪽 여백: 테두리 24 + 제목 글자(40) 절반 남짓 (UIFactory.text_pad), 8px 단위
const GAP := 16.0             # 칸과 창 사이
const SCREEN := Vector2(1920, 1080)
const LAYER := 4              # 마우스 커서(GlobalCanvas, 5) 바로 아래
const RARITY_NAME := ["", "1성 아이템", "2성 아이템", "3성 아이템", "유니크 아이템", "시너지"]

static var _inst: ItemTooltip

var _anchor: Control
var _bg: NinePatchRect
var _labels: Array[Label] = []   # 이름, 등급, 효과, 설명

static func show_for(anchor: Control, item: ItemResource, level: int = 0) -> void:
	if item == null or not anchor.is_inside_tree() or not _still_pointed(anchor):
		return
	_get_inst(anchor)._show(anchor, item, level)

static func hide_for(anchor: Control) -> void:
	if is_instance_valid(_inst) and _inst._anchor == anchor:
		_inst.visible = false
		_inst._anchor = null

## 칸이 사라질 때(목록 새로고침) 창이 남지 않게
static func hide_all() -> void:
	if is_instance_valid(_inst):
		_inst.visible = false
		_inst._anchor = null

static func rarity_index(item: ItemResource) -> int:
	var id := item.item_id
	if id < 1900:
		return 1
	elif id < 2900:
		return 2
	elif id < 3900:
		return 3
	elif id < 4900:
		return 4
	return 5

static func _get_inst(from: Node) -> ItemTooltip:
	if not is_instance_valid(_inst):
		# 장면이 바뀌어도 남도록 루트 밑 CanvasLayer 에 하나만 만든다
		var layer := CanvasLayer.new()
		layer.layer = LAYER
		layer.name = "item tooltip layer"
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		from.get_tree().root.add_child(layer)
		_inst = ItemTooltip.new()
		layer.add_child(_inst)
	return _inst

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_bg = NinePatchRect.new()
	_bg.texture = PANEL
	_bg.patch_margin_left = 4
	_bg.patch_margin_top = 4
	_bg.patch_margin_right = 4
	_bg.patch_margin_bottom = 4
	_bg.scale = Vector2(PX, PX)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	for spec in [[40, 16], [26, 10], [30, 12], [24, 10]]:
		var l := UIFactory.label("", spec[0], UIFactory.COLOR_TEXT, spec[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_labels.append(l)
	_labels[3].modulate = Color(1, 1, 1, 0.8)  # 설명(농담)은 살짝 흐리게
	_labels[2].label_settings.line_spacing = GuidebookPanel.OPTION_LINE_SPACING  # 효과 글 줄간격

func _process(_delta: float) -> void:
	# 칸이 사라지거나 숨겨지면 같이 닫음
	if visible and (not is_instance_valid(_anchor) or not _anchor.is_visible_in_tree()):
		hide_all()
		return
	# 창이 닫히며 칸이 화면 밖으로 밀려나면 mouse_exited 가 안 올 수 있음 (Tab 창 닫은 뒤 정보 창이 남던 버그)
	# → 커서가 실제로 칸 위에 있거나, 패드 포커스가 화면 안 칸에 있을 때만 유지
	if visible and not _still_pointed(_anchor):
		hide_all()

static func _anchor_rect(anchor: Control) -> Rect2:
	var xf := anchor.get_global_transform_with_canvas()
	return Rect2(xf.origin, anchor.size * xf.get_scale())

static func _still_pointed(anchor: Control) -> bool:
	var rect := _anchor_rect(anchor)
	if rect.has_point(anchor.get_viewport().get_mouse_position()):
		return true
	return anchor.has_focus() and Rect2(Vector2.ZERO, SCREEN).encloses(rect)

func _show(anchor: Control, item: ItemResource, level: int) -> void:
	_anchor = anchor
	var r := rarity_index(item)
	var rarity_text: String = RARITY_NAME[r]
	# 작물·특성처럼 아이템이 아닌 칸은 meta "kind" 로 둘째 줄 글을 바꿈 ("" 이면 숨김)
	if item.has_meta("kind"):
		rarity_text = item.get_meta("kind")
		r = 0
	elif r == 5 and level > 0:
		rarity_text = "시너지  Lv.%d" % level
	var texts := [item.item_name, rarity_text, item.item_option, item.discription]
	# 시너지 설명 칸은 다음 레벨 안내라 보유 목록에서는 뺌
	if r == 5:
		texts[3] = ""
	var y := PAD
	for i in _labels.size():
		var l := _labels[i]
		var w := WIDTH - PAD * 2
		l.text = UIFactory.wrap_words(texts[i], l.label_settings.font_size, w, l.label_settings.outline_size)
		l.visible = texts[i] != ""
		if not l.visible:
			continue
		l.position = Vector2(PAD, y)
		l.size = Vector2(WIDTH - PAD * 2, 0)
		var h := _text_height(l)
		l.size.y = h
		y += h + (12.0 if i < 3 else 0.0)
	# 높이를 8px 단위로 올림 → NinePatch 가 원본 픽셀 단위로 늘어남
	var height := ceilf((y + PAD) / PX) * PX
	_bg.size = Vector2(WIDTH / PX, height / PX)
	size = Vector2(WIDTH, height)
	_place(anchor)
	visible = true

func _text_height(l: Label) -> float:
	var n := maxi(l.get_line_count(), 1)
	return n * l.get_line_height() + (n - 1) * l.label_settings.line_spacing

## 칸 오른쪽에. 화면 밖이면 왼쪽, 위아래는 화면 안으로
func _place(anchor: Control) -> void:
	var xf := anchor.get_global_transform_with_canvas()
	var rect := Rect2(xf.origin, anchor.size * xf.get_scale())
	var x := rect.end.x + GAP
	if x + size.x > SCREEN.x - GAP:
		x = rect.position.x - GAP - size.x
	var y := clampf(rect.position.y, GAP, SCREEN.y - size.y - GAP)
	position = Vector2(roundf(x), roundf(y))
