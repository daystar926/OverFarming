class_name GuidebookPanel
extends Control
## 도감: 작물 / 아이템 / 시너지. Tab 창 "도감" 탭과 준비 화면 책(도감만 창으로)에서 같은 것을 씀
## 크기는 만든 쪽에서 size 로 정한다 (Tab 창 안쪽 칸 크기)
## 조작: 위쪽 작은 탭 클릭. 패드는 L1/R1 (Tab 창 안에서는 Tab 창이 L1/R1 을 쓰므로 클릭만)

const TAB_NORMAL := preload("res://Assets/images/UI/button normal inven or synergy.png")
const TAB_PRESSED := preload("res://Assets/images/UI/button pressed inven or synergy.png")
const PANEL7 := preload("res://Assets/images/UI/panel 7.png")
const PX := 8
const PAGES := ["작물", "아이템", "시너지"]
const RARITY_HEAD := ["", "1성", "2성", "3성", "유니크"]
## 도감 아이템·시너지 아이콘 크기: 작물 아이콘(12픽셀 × 8 = 96px)과 맞춤 (원래 18픽셀 × 8 = 144px 라 상자에 꽉 찼음)
const ICON_PX := 96
## 효과(옵션) 글 줄간격 (도감·Tab 창 칸, 정보 창 공통)
const OPTION_LINE_SPACING := 10.0

## 작물 9종 (밭 crop_id 1~9 순서). 스탯 탭도 이 표를 씀
const CROPS := [
	{"key": "rice", "name": "쌀", "icon": "res://Assets/images/plants/rice item.png"},
	{"key": "wheat", "name": "밀", "icon": "res://Assets/images/plants/wheat item.png"},
	{"key": "cabbage", "name": "양배추", "icon": "res://Assets/images/plants/cabbage item.png"},
	{"key": "grape", "name": "포도", "icon": "res://Assets/images/plants/grape item.png"},
	{"key": "onion", "name": "양파", "icon": "res://Assets/images/plants/onion item.png"},
	{"key": "corn", "name": "옥수수", "icon": "res://Assets/images/plants/corn item.png"},
	{"key": "bean", "name": "콩", "icon": "res://Assets/images/plants/bean item.png"},
	{"key": "pumpkin", "name": "호박", "icon": "res://Assets/images/plants/pumkin item.png"},
	{"key": "tomato", "name": "토마토", "icon": "res://Assets/images/plants/tomato item.png"},
]

## true 면 L1/R1 로 페이지를 넘김 (준비 화면 단독 창일 때)
var use_shoulder_keys := false
var current := 0
var _tabs: Array[TextureButton] = []
var _scroll: ScrollContainer
var _page_root: VBoxContainer

static func crop_item(c: Dictionary, option: String) -> ItemResource:
	var it := ItemResource.new()
	it.item_id = 0  # 상자 색: 1성(갈색)
	it.item_name = c["name"]
	it.item_option = option
	it.icon = load(c["icon"])
	it.set_meta("kind", "작물")
	return it

## 기본값 (아이템·특성 없이)
static func base_text(key: String) -> String:
	var k: Dictionary = Global.get_script().get_script_constant_map()
	var up := key.to_upper()
	var t := "가격 %d G\n성장 %d초" % [k["FA_BASE_" + up], k["GT_BASE_" + up]]
	if k.has("BGT_BASE_" + up):
		t += "\n다시 열림 %d초" % k["BGT_BASE_" + up]
	return t

## 준비 화면용: 도감만 창으로 띄움 (배경 어둡게 + panel 7 + 닫기)
static func open_popup(parent: Node) -> Control:
	var root := Control.new()
	root.set_script(load("res://script/guidebook_popup.gd"))
	parent.add_child(root)
	return root

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var x := 0.0
	for i in PAGES.size():
		var b := TextureButton.new()
		b.texture_normal = TAB_NORMAL
		b.texture_pressed = TAB_PRESSED
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(x, 0)
		b.scale = Vector2(PX, PX)   # 28×8 → 224×64
		b.pressed.connect(select.bind(i))
		add_child(b)
		var l := UIFactory.label(PAGES[i], 35, UIFactory.COLOR_TEXT, 13)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(x, 8)
		l.size = Vector2(224, 48)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_tabs.append(b)
		x += 224 + 16
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0, 88)
	_scroll.size = Vector2(size.x, size.y - 88)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_page_root = VBoxContainer.new()
	_page_root.custom_minimum_size.x = size.x - 24
	_page_root.add_theme_constant_override("separation", 16)
	_scroll.add_child(_page_root)
	select(current)

func _input(event: InputEvent) -> void:
	if not use_shoulder_keys or not is_visible_in_tree():
		return
	if event.is_action_pressed("slot_prev"):
		select(wrapi(current - 1, 0, PAGES.size()))
	elif event.is_action_pressed("slot_next"):
		select(wrapi(current + 1, 0, PAGES.size()))

func select(i: int) -> void:
	current = i
	for j in _tabs.size():
		_tabs[j].set_pressed_no_signal(j == i)
	ItemTooltip.hide_all()
	for c in _page_root.get_children():
		_page_root.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	match i:
		0: _build_crops()
		1: _build_items()
		2: _build_synergies()

# ---------------- 페이지 ----------------
func _build_crops() -> void:
	var grid := _grid(2)
	for c in CROPS:
		var text := base_text(c["key"])
		grid.add_child(info_cell(ItemBox.make(crop_item(c, text)), c["name"], text))
	_page_root.add_child(_note("기본값이에요. 지금 판의 값은 Tab 창 \"스탯\"에서 볼 수 있어요."))

func _build_items() -> void:
	var by_rarity := {1: [], 2: [], 3: [], 4: []}
	var ids: Array = Global.item_database.keys()
	ids.sort()
	for id in ids:
		var it: ItemResource = Global.item_database[id]
		var r := ItemTooltip.rarity_index(it)
		if by_rarity.has(r):
			by_rarity[r].append(it)
	for r in [1, 2, 3, 4]:
		if by_rarity[r].is_empty():
			continue
		_page_root.add_child(_head("%s  (%d)" % [RARITY_HEAD[r], by_rarity[r].size()]))
		var grid := _grid(6)
		for it in by_rarity[r]:
			grid.add_child(ItemBox.make(it, 0, ItemBox.BOX_TX, true, ICON_PX))

func _build_synergies() -> void:
	var grid := _grid(2)
	var ids: Array = Synergy.DATA.keys()
	ids.sort()
	for id in ids:
		var it := Synergy.make_item(id)
		it.item_option = Synergy.DATA[id]["desc"]
		var lv := int(Global.synergy_levels.get(id, 0))
		var title: String = it.item_name + ("  Lv%d" % lv if lv > 0 else "")
		grid.add_child(info_cell(ItemBox.make(it, lv, ItemBox.BOX_TX, false, ICON_PX), title, it.item_option))

# ---------------- 공용 조각 ----------------
func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	_page_root.add_child(g)
	return g

func _head(text: String) -> Label:
	var l := UIFactory.label(text, 40, UIFactory.COLOR_TEXT, 16)
	l.custom_minimum_size = Vector2(0, 56)
	return l

func _note(text: String) -> Label:
	var l := UIFactory.label(UIFactory.wrap_words(text, 28, size.x - 56, 12), 28, UIFactory.COLOR_TEXT, 12)
	l.custom_minimum_size = Vector2(size.x - 48, 0)
	return l

## 상자 + 오른쪽 글 (제목, 내용). 2칸 격자에 맞는 너비
func info_cell(box: ItemBox, title: String, body: String) -> Control:
	return make_info_cell(box, title, body, floorf((size.x - 24 - 16) / 2.0))

## 상자 + 오른쪽 글. Tab 창 시너지·특성 탭도 씀 (w = 칸 너비)
static func make_info_cell(box: ItemBox, title: String, body: String, w: float) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(w, 0)
	row.add_theme_constant_override("separation", 24)
	row.add_child(box)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	var tw := w - box.box_tx * PX - 24
	var t := UIFactory.label(title, 40, UIFactory.COLOR_TEXT, 16)
	t.custom_minimum_size = Vector2(tw, 52)
	col.add_child(t)
	var b := UIFactory.label(UIFactory.wrap_words(body, 28, tw - 8, 12), 28, UIFactory.COLOR_TEXT, 12)
	b.label_settings.line_spacing = OPTION_LINE_SPACING
	b.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	b.custom_minimum_size = Vector2(tw, 0)
	col.add_child(b)
	row.add_child(col)
	return row
