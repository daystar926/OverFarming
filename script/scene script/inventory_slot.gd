extends Control
## 보상 화면 오른쪽 아래 보유 목록 한 칸 (아이템 또는 시너지)
## 마우스를 올리면 정보 창(ItemTooltip). 시너지는 오른쪽 아래에 Lv

@onready var texture: TextureRect = $TextureRect
var item_data
var level := 0

const ICON_SCALE := 3  # 60px 칸에 아이콘(18픽셀)을 정수 배율로: 54px (예전엔 60/18 = 3.33배라 픽셀이 들쭉날쭉)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))

func _exit_tree() -> void:
	ItemTooltip.hide_for(self)

func set_item(item, lv: int = 0):
	item_data = item
	level = lv
	if item_data.icon != null:
		texture.texture = item_data.icon
		var s: Vector2 = item_data.icon.get_size() * ICON_SCALE
		texture.set_anchors_preset(Control.PRESET_TOP_LEFT)
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_SCALE
		texture.size = s
		texture.position = ((custom_minimum_size - s) / 2.0).floor()
	if lv > 0:
		var l := UIFactory.label("Lv%d" % lv, 20, UIFactory.COLOR_TEXT, 8)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.position = Vector2(0, 36)
		l.size = Vector2(60, 24)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)

## 올리면 아이콘이 1픽셀(3px) 떠오르고 정보 창
func _hover(on: bool) -> void:
	if item_data == null:
		return
	texture.position.y = ((custom_minimum_size.y - texture.size.y) / 2.0) - (ICON_SCALE if on else 0)
	if on:
		ItemTooltip.show_for(self, item_data, level)
	else:
		ItemTooltip.hide_for(self)
