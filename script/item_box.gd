class_name ItemBox
extends Control
## 아이템 상자 칸: 희귀도 색 상자(inven slot texture 1~5) + 아이콘, 둘 다 8배.
## 마우스를 올리거나(패드는 포커스) 하면 ItemTooltip 으로 정보를 띄운다.
## 만들기: ItemBox.make(아이템, 시너지 레벨, 한 변 원본 픽셀 수, 아래에 이름 표시, 아이콘 크기)
## 아이콘 크기(icon_px): 0 = 원래 크기 × 8. 값을 주면 그 크기에 가장 가까운 정수 배율로 (도감: 작물 아이콘과 같은 96px)
## 임시 아이콘(낫 그림)을 같이 쓰는 아이템이 많아서, 목록에서는 이름을 아래에 붙여 구분한다

const PX := 8
const BOX_TX := 26   # 상자 한 변 (원본 픽셀) → 208px. 아이콘(18픽셀) 둘레에 4픽셀씩 여유
const BOX_TEX := [
	null,
	preload("res://Assets/images/UI/inven slot texture 1.png"),
	preload("res://Assets/images/UI/inven slot texture 2.png"),
	preload("res://Assets/images/UI/inven slot texture 3.png"),
	preload("res://Assets/images/UI/inven slot texture 4.png"),
	preload("res://Assets/images/UI/inven slot texture 5.png"),
]

var item: ItemResource
var level := 0
var box_tx := BOX_TX
var show_name := false
var icon_px := 0
var _icon: TextureRect
var _icon_y := 0.0

static func make(it: ItemResource, lv: int = 0, tx: int = BOX_TX, with_name: bool = false, icon: int = 0) -> ItemBox:
	var b := ItemBox.new()
	b.icon_px = icon
	b.item = it
	b.level = lv
	b.box_tx = tx
	b.show_name = with_name
	return b

func _ready() -> void:
	var side := box_tx * PX
	custom_minimum_size = Vector2(side, side + (48 if show_name else 0))
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL

	var bg := NinePatchRect.new()
	bg.texture = BOX_TEX[ItemTooltip.rarity_index(item)]
	for m in ["patch_margin_left", "patch_margin_top", "patch_margin_right", "patch_margin_bottom"]:
		bg.set(m, 4)
	bg.size = Vector2(box_tx, box_tx)
	bg.scale = Vector2(PX, PX)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 아이콘은 원래 크기 × 8 그대로, 상자 가운데 (8px 단위로 맞춤)
	_icon = TextureRect.new()
	_icon.texture = item.icon
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_size := item.icon.get_size() if item.icon else Vector2(18, 18)
	_icon.size = tex_size * PX
	_icon_y = floorf((box_tx - tex_size.y) / 2.0) * PX
	_icon.position = Vector2(floorf((box_tx - tex_size.x) / 2.0) * PX, _icon_y)
	if icon_px > 0:
		# 정수 배율만 써서 픽셀 크기가 고르게 (18픽셀 아이콘 → 5배 = 90px)
		var k := maxf(1.0, roundf(icon_px / maxf(tex_size.x, tex_size.y)))
		_icon.size = tex_size * k
		_icon_y = floorf((side - _icon.size.y) / 2.0)
		_icon.position = Vector2(floorf((side - _icon.size.x) / 2.0), _icon_y)
	add_child(_icon)

	if level > 0:
		var lv := UIFactory.label("Lv%d" % level, 32, UIFactory.COLOR_TEXT, 12)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv.size = Vector2(side - 24, 40)
		lv.position = Vector2(0, side - 52)
		lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lv)

	if show_name:
		var nl := UIFactory.label(item.item_name, 26, UIFactory.COLOR_TEXT, 10)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = Vector2(-8, side + 4)
		nl.size = Vector2(side + 16, 40)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(nl)
		UIFactory.fit_label(nl, 14)

	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	focus_entered.connect(_hover.bind(true))
	focus_exited.connect(_hover.bind(false))

func _exit_tree() -> void:
	ItemTooltip.hide_for(self)

## 올리면 아이콘이 1픽셀(8px) 떠오르고 정보 창이 뜬다
func _hover(on: bool) -> void:
	_icon.position.y = _icon_y - (PX if on else 0)
	if on:
		ItemTooltip.show_for(self, item, level)
	else:
		ItemTooltip.hide_for(self)
