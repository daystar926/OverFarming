extends Node
## Tab 창: 아이템 / 시너지 / 특성 / 스탯 / 도감 (+ 닫기). main_game.tscn 의 detail 노드를 이어서 씀
## (ui_layer.gd 가 _ready 에서 만들어 붙임. 기존 노드는 지우지 않고 숨기거나 다시 배치만 함)
## - 버튼 6개를 한 줄에: button 2(32×16)를 NinePatch 로 26×16 → 208×128 (8배 그대로)
## - 판(panel 7): 181×105 × 8 = 1448×840 (예전 가로 1498 은 8.28배라 픽셀이 늘어나 보였음)
## - 패드: L1/R1 로 탭 넘김

const PX := 8
const BTN_NORMAL := preload("res://Assets/images/UI/button 2 normal.png")
const BTN_PRESSED := preload("res://Assets/images/UI/button 2 pressed.png")
const BTN_HOVER := preload("res://Assets/images/UI/button 2 hover.png")
const CRYSTAL := preload("res://Assets/images/UI/crystal.png")
const PANEL_TX := Vector2(181, 105)
const BTN_TX := Vector2(26, 16)
const BTN_GAP := 40.0
const BTN_Y := 858.0
const BTN_FONT := 48
const MARGIN := [40, 96, 40, 40]          # 판 안쪽 여백 (왼, 위, 오른, 아래) = 5, 12, 5, 5 픽셀
const INNER_W := 1368.0                   # 1448 - 40 - 40
const NAMES := ["아이템", "시너지", "특성", "스탯", "도감"]
const ROW_BG := Color(0.99250287, 0.9426725, 0.8968076, 1)  # 스탯 탭에 원래 쓰던 바탕색

## 아이템 탭 보기: true = 아이템 상자(새안), false = 기존 카드 (비교용)
static var item_view_box := true

var ui: Node
var detail: Control
var panel: TextureRect
var buttons: Array[TextureButton] = []   # 6개, 마지막 = 닫기
var pages: Array[Control] = []           # 5개
var current := 0

var _item_page: MarginContainer
var _synergy_page: MarginContainer
var _trait_page: MarginContainer
var _stat_rows: VBoxContainer
var _stat_label: Label
var _guide: GuidebookPanel

func setup(ui_layer: Node) -> void:
	ui = ui_layer
	detail = ui.get_node("detail")
	panel = detail.get_node("panel")
	# 판 크기 8배로
	panel.offset_left = -PANEL_TX.x * PX / 2.0
	panel.offset_right = PANEL_TX.x * PX / 2.0
	panel.offset_bottom = PANEL_TX.y * PX
	panel.pivot_offset = PANEL_TX * PX / 2.0

	# 버튼: 기존 4개(가방·스탯·도감·닫기) + 새로 2개(시너지·특성)
	var inv: TextureButton = detail.get_node("inventory button")
	var syn := _clone_button(inv, "synergy button")
	var trt := _clone_button(inv, "trait button")
	buttons = [inv, syn, trt, detail.get_node("stat button"), detail.get_node("guidebook button"),
		detail.get_node("detail panel close button")]
	var label_names := NAMES + ["닫기"]
	var x := 960.0 - PANEL_TX.x * PX / 2.0
	for i in buttons.size():
		var b := buttons[i]
		_to_patch_button(b)
		b.position = Vector2(x, BTN_Y)
		x += BTN_TX.x * PX + BTN_GAP
		for c in b.get_children():
			if c is Label:
				c.text = label_names[i]
				# 폭이 208 로 줄어서 글자도 한 단계 작게 (6개 모두 같은 크기)
				c.label_settings = c.label_settings.duplicate()
				c.label_settings.font_size = BTN_FONT
	# 기존 연결(가방/스탯/도감)은 ui_layer 쪽 함수가 select 를 부름. 새 버튼만 여기서 연결
	syn.pressed.connect(select.bind(1))
	trt.pressed.connect(select.bind(2))
	if not ui.detail_buttons.has(syn):
		ui.detail_buttons.append(syn)
		ui.detail_buttons.append(trt)
	syn.disabled = inv.disabled
	trt.disabled = inv.disabled

	# 쪽: 아이템(상자) / 시너지 / 특성 은 새로, 스탯·도감은 기존 칸을 채움
	_item_page = _new_page("item box con")
	_synergy_page = _new_page("synergy con")
	_trait_page = _new_page("trait con")
	var inven_con: MarginContainer = panel.get_node("inven con")
	var stat_con: MarginContainer = panel.get_node("stat con")
	var guide_con: MarginContainer = panel.get_node("guidebook con")
	for c in [inven_con, stat_con, guide_con]:
		_set_margins(c)
	# 카드 보기(기존): 카드 280 × 5장 = 1400 이 들어가게 좌우 여백만 20
	inven_con.add_theme_constant_override("margin_left", 20)
	inven_con.add_theme_constant_override("margin_right", 20)
	_setup_stat(stat_con)
	_setup_guide(guide_con)
	pages = [_item_page, _synergy_page, _trait_page, stat_con, guide_con]
	select(0)

## Tab 창을 열 때
func refresh() -> void:
	select(current)

func select(i: int) -> void:
	current = i
	ItemTooltip.hide_all()
	var inven_con: Control = panel.get_node("inven con")
	inven_con.visible = (i == 0 and not item_view_box)
	for j in pages.size():
		pages[j].visible = (j == i) and not (j == 0 and not item_view_box)
	for j in buttons.size() - 1:
		buttons[j].set_meta("selected", j == i)
		buttons[j].queue_redraw()
	match i:
		0:
			if item_view_box:
				_build_items()
			else:
				ui.inven_refresh()
		1: _build_synergies()
		2: _build_traits()
		3: _fill_stat()
		4: pass

func _input(event: InputEvent) -> void:
	if not ui.is_detail_opened:
		return
	if event.is_action_pressed("slot_prev"):
		select(wrapi(current - 1, 0, NAMES.size()))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("slot_next"):
		select(wrapi(current + 1, 0, NAMES.size()))
		get_viewport().set_input_as_handled()

# ---------------- 버튼 ----------------
func _clone_button(src: TextureButton, n: String) -> TextureButton:
	# 신호 연결은 빼고 복제 (원래 버튼의 "가방" 함수가 같이 불리지 않게)
	var b: TextureButton = src.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS | Node.DUPLICATE_USE_INSTANTIATION)
	b.name = n
	detail.add_child(b)
	b.mouse_entered.connect(Callable(b, "_on_mouse_entered"))
	b.mouse_exited.connect(Callable(b, "_on_mouse_exited"))
	b.pressed.connect(Callable(b, "_on_pressed"))
	return b

## 32×16 버튼 그림을 26×16 NinePatch 로 그려서 8배를 유지한 채 폭만 줄임
func _to_patch_button(b: TextureButton) -> void:
	if b.has_meta("patch"):
		return
	b.texture_normal = null
	b.texture_pressed = null
	b.texture_hover = null
	b.ignore_texture_size = true
	var s := BTN_TX * PX
	b.custom_minimum_size = s
	b.set("custom_maximum_size", s)
	b.size = s
	b.pivot_offset = s / 2.0
	var p := NinePatchRect.new()
	p.texture = BTN_NORMAL
	for m in ["patch_margin_left", "patch_margin_top", "patch_margin_right", "patch_margin_bottom"]:
		p.set(m, 4)
	p.size = BTN_TX
	p.scale = Vector2(PX, PX)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(p)
	b.move_child(p, 0)
	b.set_meta("patch", p)
	b.draw.connect(func():
		var t: Texture2D = BTN_NORMAL
		match b.get_draw_mode():
			BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
				t = BTN_PRESSED
			BaseButton.DRAW_HOVER:
				t = BTN_HOVER
		if b.get_meta("selected", false):
			t = BTN_PRESSED
		if p.texture != t:
			p.texture = t)

# ---------------- 쪽 공용 ----------------
func _set_margins(c: MarginContainer) -> void:
	c.add_theme_constant_override("margin_left", MARGIN[0])
	c.add_theme_constant_override("margin_top", MARGIN[1])
	c.add_theme_constant_override("margin_right", MARGIN[2])
	c.add_theme_constant_override("margin_bottom", MARGIN[3])

func _new_page(n: String) -> MarginContainer:
	var m := MarginContainer.new()
	m.name = n
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.visible = false
	_set_margins(m)
	panel.add_child(m)
	var sc := ScrollContainer.new()
	sc.name = "scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add_child(sc)
	var v := VBoxContainer.new()
	v.name = "list"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 16)
	sc.add_child(v)
	return m

func _clear(page: MarginContainer) -> VBoxContainer:
	var v: VBoxContainer = page.get_node("scroll/list")
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	(page.get_node("scroll") as ScrollContainer).scroll_vertical = 0
	return v

func _grid(parent: Control, cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	parent.add_child(g)
	return g

func _msg(parent: Control, text: String) -> void:
	var l := UIFactory.label(UIFactory.wrap_words(text, 40, INNER_W - 80, 15), 40, UIFactory.COLOR_TEXT, 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(INNER_W - 40, 200)
	parent.add_child(l)

## 컨테이너 안에서도 글 길이 때문에 칸이 넓어지지 않게 (넘치면 fit_label 로 글자를 줄임)
func _fixed(l: Label, s: Vector2) -> void:
	l.custom_minimum_size = s
	l.size = s
	l.clip_text = true

func _cell_w() -> float:
	return floorf((INNER_W - 40 - 16) / 2.0)

# ---------------- 아이템 ----------------
func _build_items() -> void:
	var v := _clear(_item_page)
	if Global.item_inventory.is_empty():
		_msg(v, "아직 획득한 아이템이 없습니다.")
		return
	var g := _grid(v, 6)
	for it in Global.item_inventory:
		g.add_child(ItemBox.make(it, 0, ItemBox.BOX_TX, true))

# ---------------- 시너지 ----------------
func _build_synergies() -> void:
	var v := _clear(_synergy_page)
	if Global.synergy_levels.is_empty():
		_msg(v, "아직 얻은 시너지가 없어요.\n라운드 보상 화면의 시너지 봉투에서 얻을 수 있어요.")
		return
	var g := _grid(v, 2)
	for id in Global.synergy_levels:
		var lv := int(Global.synergy_levels[id])
		var it := Synergy.make_item(id)
		it.item_option = Synergy.DATA[id]["desc"]
		g.add_child(GuidebookPanel.make_info_cell(ItemBox.make(it, lv), "%s  Lv%d" % [it.item_name, lv], it.item_option, _cell_w()))

# ---------------- 특성 ----------------
func _build_traits() -> void:
	var v := _clear(_trait_page)
	# 윗줄: 크리스탈 + 숙련 + 특성 찍기 버튼
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	v.add_child(top)
	var cry := TextureRect.new()
	cry.texture = CRYSTAL
	cry.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cry.custom_minimum_size = CRYSTAL.get_size() * PX
	cry.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(cry)
	var left: int = Global.crystal - Global.skill_cost_sum(Global.skills)
	var info := UIFactory.label("크리스탈 %d / %d" % [left, Global.crystal], 44, UIFactory.COLOR_TEXT, 16)
	_fixed(info, Vector2(360, 104))
	top.add_child(info)
	UIFactory.fit_label(info, 20)
	var lines: Array = []
	for d in Global.skill_dirs(Global.skills):
		var m: int = Global.skill_mastery(d)
		var n := 0
		for id in Global.skills:
			if SkillList.get_data(id)["dir"] == d:
				n += 1
		var dinfo: Dictionary = SkillList.DIRS[d]
		var val: String = dinfo["mastery"] % (["%.2f" % (1.0 + m / 100.0)] if d == 3 else [m])
		lines.append("%s 숙련 %d칸: %s" % [dinfo["name"], n, val])
	# 윗줄 = 크리스탈 56 + 글 360 + 빈칸 + 버튼 360 (+ 사이 24×3) = 1328
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1328 - 56 - 360 - 360 - 72, 0)
	top.add_child(spacer)
	var open := UIFactory.button("특성 찍기", Vector2(360, 104), 44)
	open.pressed.connect(_open_skill_tree)
	top.add_child(open)
	# 숙련은 아랫줄 전체 폭으로
	var mastery := UIFactory.label("\n".join(lines) if not lines.is_empty() else "한 방향으로 깊게 찍을수록 숙련 보너스가 커져요", 30, UIFactory.COLOR_TEXT, 12)
	_fixed(mastery, Vector2(1328, 36 * maxi(lines.size(), 1) + 8))
	v.add_child(mastery)
	UIFactory.fit_label(mastery, 16)

	if Global.skills.is_empty():
		_msg(v, "아직 찍은 특성이 없어요.")
		return
	var g := _grid(v, 2)
	var ids: Array = Global.skills.duplicate()
	ids.sort_custom(func(a, b):
		var da: Dictionary = SkillList.get_data(a)
		var db: Dictionary = SkillList.get_data(b)
		return da["dir"] * 10 + da["tier"] < db["dir"] * 10 + db["tier"])
	for id in ids:
		var d: Dictionary = SkillList.get_data(id)
		var it := ItemResource.new()
		it.item_id = 3000 if int(d["tier"]) == 5 else 0   # ★(5단) 은 금색 상자
		it.item_name = d["name"]
		it.item_option = Settings.ctl(String(d["desc"])).replace("\n", " ")
		it.icon = load(d["icon"])
		it.set_meta("kind", "%s %d단 특성" % [SkillList.DIRS[d["dir"]]["name"], d["tier"]])
		var title := "%s  (%s %d단)" % [d["name"], SkillList.DIRS[d["dir"]]["name"], d["tier"]]
		g.add_child(GuidebookPanel.make_info_cell(ItemBox.make(it), title, it.item_option, _cell_w()))

func _open_skill_tree() -> void:
	ui._on_skill_button_pressed()
	if ui.skill_tree_panel and not ui.skill_tree_panel.closed.is_connected(_build_traits):
		ui.skill_tree_panel.closed.connect(_build_traits)

# ---------------- 스탯 ----------------
func _setup_stat(stat_con: MarginContainer) -> void:
	var v: VBoxContainer = stat_con.get_node("ScrollContainer/VBoxContainer")
	_stat_label = v.get_node("HBoxContainer/ColorRect/Label")
	# 예전 자리 표시용 작물 줄(쌀·밀 두 줄)은 숨기고 9종을 새로 만듦
	for n in ["margin 2", "rice", "wheat"]:
		var c := v.get_node_or_null(n)
		if c:
			c.visible = false
	_stat_rows = VBoxContainer.new()
	_stat_rows.name = "crop rows"
	_stat_rows.add_theme_constant_override("separation", 16)
	v.add_child(_stat_rows)
	v.add_theme_constant_override("separation", 16)

func _fill_stat() -> void:
	Global.stat_refresh()
	var bonus := "%d G" % Global.bonus_gold
	if Global.bonus_gold_percent != 0:
		bonus += "  (+%d%%)" % Global.bonus_gold_percent
	_stat_label.text = "\n".join([
		"시작 아이템: %s" % Global.start_item_name.get(Global.start_item, "없음"),
		"이동속도: %d" % Global.total_move_speed,
		"수확 보너스 골드: %s" % bonus,
		"아이템 보상 레벨: %d" % Global.get_reward_level(),
		"수확물 끌어오는 거리: %d" % Global.drop_item_distance_total,
		"이번 판 번 골드: %s G" % _comma(Global.total_gold),
	])
	UIFactory.fit_label(_stat_label, 16)

	for c in _stat_rows.get_children():
		_stat_rows.remove_child(c)
		c.queue_free()
	var planted := {}
	for pos in Global.occupied_fields:
		var p = Global.occupied_fields[pos]
		if is_instance_valid(p):
			planted[p.crop_id] = int(planted.get(p.crop_id, 0)) + 1
	for i in GuidebookPanel.CROPS.size():
		var c: Dictionary = GuidebookPanel.CROPS[i]
		_stat_rows.add_child(_crop_row(c, int(planted.get(i + 1, 0))))

func _crop_row(c: Dictionary, planted: int) -> Control:
	var k: String = c["key"]
	var row := Control.new()
	row.custom_minimum_size = Vector2(INNER_W - 40, 240)
	var bg := ColorRect.new()
	bg.color = ROW_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bg)
	var box := ItemBox.make(GuidebookPanel.crop_item(c, GuidebookPanel.base_text(k).replace("\n", "\n기본 ").insert(0, "기본 ")))
	box.position = Vector2(16, 16)
	row.add_child(box)
	var name_l := UIFactory.label(c["name"], 44, UIFactory.COLOR_TEXT, 16)
	name_l.position = Vector2(248, 12)
	name_l.size = Vector2(400, 60)
	row.add_child(name_l)
	var regrow := Global.REGROW_CROPS.has(k)
	var cells := [
		"가격 %d G" % Global.get("fa_total_" + k),
		"성장 %s초" % _sec(Global.get("gt_total_" + k)),
		("다시 열림 %s초" % _sec(Global.get("bgt_total_" + k))) if regrow else "다시 열림 -",
		"추가 수확 %d%%" % Global.get("da_chance_" + k),
		"남은 씨앗 %d개" % Global.get("sa_total_" + k),
		"밭에 %d개" % planted,
		"한 번에 %d개" % Global.get("da_total_" + k),
		"번 골드 %s G" % _comma(int(Global.crop_gold.get(k, 0))),
	]
	for j in cells.size():
		var l := UIFactory.label(cells[j], 30, UIFactory.COLOR_TEXT, 12)
		l.position = Vector2(248 + (j % 4) * 270, 88 + (j / 4) * 72)
		l.size = Vector2(262, 64)
		row.add_child(l)
		UIFactory.fit_label(l, 16)
	return row

func _sec(v) -> String:
	var f := float(v)
	return str(int(f)) if is_equal_approx(f, roundf(f)) else "%.1f" % f

func _comma(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

# ---------------- 도감 ----------------
func _setup_guide(guide_con: MarginContainer) -> void:
	# 예전 자리 표시용 내용은 숨기고 도감(준비 화면과 같은 것)을 넣음
	for c in guide_con.get_children():
		c.visible = false
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_con.add_child(holder)
	_guide = GuidebookPanel.new()
	_guide.size = Vector2(INNER_W, PANEL_TX.y * PX - MARGIN[1] - MARGIN[3])
	holder.add_child(_guide)
