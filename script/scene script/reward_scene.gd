extends Control
@onready var title_ui: Control = $"title ui"
@onready var inventory_ui: Control = $"inventory ui"
@onready var extra_shop_ui: Control = $"extra shop ui"
@onready var grid_container: GridContainer = $"inventory ui/MarginContainer/ScrollContainer/GridContainer"

@onready var synergy_1: Control = $"synergy 1"
@onready var synergy_1_color_mat: ColorRect = $"synergy 1/synergy 1 color mat"
@onready var synergy_1_paper_bag: TextureRect = $"synergy 1/synergy 1 paper bag"
@onready var synergy_1_close_button: TextureButton = $"synergy 1/synergy 1 close button"
@onready var synergy_1_buy_button: TextureButton = $"synergy 1/synergy 1 buy button"
@onready var synergy_1_panel: Control = $"synergy 1/synergy 1 panel"

@onready var synergy_2: Control = $"synergy 2"
@onready var synergy_2_color_mat: ColorRect = $"synergy 2/synergy 2 color mat"
@onready var synergy_2_paper_bag: TextureRect = $"synergy 2/synergy 2 paper bag"
@onready var synergy_2_close_button: TextureButton = $"synergy 2/synergy 2 close button"
@onready var synergy_2_buy_button: TextureButton = $"synergy 2/synergy 2 buy button"
@onready var synergy_2_panel: Control = $"synergy 2/synergy 2 panel"

@onready var synergy_3: Control = $"synergy 3"
@onready var synergy_3_color_mat: ColorRect = $"synergy 3/synergy 3 color mat"
@onready var synergy_3_paper_bag: TextureRect = $"synergy 3/synergy 3 paper bag"
@onready var synergy_3_close_button: TextureButton = $"synergy 3/synergy 3 close button"
@onready var synergy_3_buy_button: TextureButton = $"synergy 3/synergy 3 buy button"
@onready var synergy_3_panel: Control = $"synergy 3/synergy 3 panel"

@onready var skip_select_button: TextureButton = $"skip select button"
@onready var plants_check_button: TextureButton = $"plants check button"
@onready var reroll_button: TextureButton = $"reroll button"

@onready var crystal_amount: Label = $"extra shop ui/crystal amount2"
@onready var reroll_button_label: Label = $"reroll button/reroll button label"

@onready var slot_1: Node2D = $"slot 1"
@onready var slot_2: Node2D = $"slot 2"
@onready var slot_3: Node2D = $"slot 3"
@onready var slots: Array = [
	slot_1, slot_2, slot_3
]
var slot_instances: Array = [null, null, null]
var selected_slot_num = 0 # 0이면 스킵할거냐 질문, 1, 2, 3, 이면 slot_instance 쟤들 적용 
var selectable = false

var drawn_item_ids: Array = []
func _ready() -> void:
	# 제목 패널을 글에 맞춤 (주황 부분 기준 글자 크기 절반 여유)
	UIFactory.fit_panel($"title ui/NinePatchRect", $"title ui/Label")
	_setup_skills()
	_setup_inven_tabs()
	crystal_changed()
	spawn_tween()

## ================= 스킬 트리 특성 (docs/design/skill_tree.md) =================
var picks_left := 1          # 이번 밤에 고를 수 있는 아이템 수 (욕심쟁이 = 2)
var free_envelope := false   # 단골 손님: 1장 봉투 1번 무료
var coin_button: TextureButton = null

func _setup_skills() -> void:
	# 네잎클로버: 새로고침 +1 / 욕심쟁이: 2개 고르는 대신 새로고침 못 함
	if Global.has_skill("l5b"):
		picks_left = 2
		reroll_chance = 0
	else:
		reroll_chance = 2 + Global.reroll_bonus
	reroll_button_label.text = "새로고침 (" + str(reroll_chance) + ")"
	free_envelope = Global.has_skill("p3")
	# 보물 상자: 3일마다 카드 4장
	if Global.has_skill("l4b") and Global.current_round % 3 == 0:
		_add_fourth_slot()
	# 행운의 동전: 동전 던지기 버튼 (안 해도 됨)
	if Global.has_skill("l3"):
		coin_button = UIFactory.button("동전 던지기", Vector2(360, 84), 34)
		coin_button.position = Vector2(104, 222)  # 카드 위 왼쪽 빈자리
		coin_button.pressed.connect(_on_coin_pressed)
		add_child(coin_button)

func _add_fourth_slot() -> void:
	var s4 := Node2D.new()
	s4.name = "slot 4"
	s4.z_index = 10
	add_child(s4)
	move_child(s4, slot_3.get_index() + 1)
	slots.append(s4)
	slot_instances.append(null)
	# 4장이 들어가게 카드를 조금 작게 (360×480 → ×0.82)
	for i in slots.size():
		slots[i].scale = Vector2(0.82, 0.82)
		slots[i].position = Vector2(50 + 325 * i, 364)

func _on_coin_pressed() -> void:
	if coin_button.disabled:
		return
	var n := Global.skill_coin_flip()
	coin_button.disabled = true
	coin_button.modulate = Color(0.75, 0.75, 0.8)
	var l: Label = coin_button.get_node("Label")
	l.text = ("앞면! +%s G" if n >= 0 else "뒷면.. -%s G") % Global.format_with_commas(absi(n))
	UIFactory.fit_label(l)
	AudioManager.play_sfx("highlight" if n >= 0 else "button")
	crystal_changed()

func _process(delta: float) -> void:
	pass

## 시너지 봉투는 남은 골드로 산다 (예전: 보석). 함수 이름은 씬 연결 때문에 그대로 둠
## 가격은 봉투를 눌러 연 팝업 안에서만 보임. 가격표는 Global.get_envelope_price (라운드별)
func crystal_changed():
	crystal_amount.text = Global.format_with_commas(Global.current_gold) + " G"
	# "보유 골드: 100 G"를 한 라벨에 (띄어쓰기 맞춤). 숫자 라벨(crystal amount2)은 숨김
	crystal_amount.visible = false
	var gold_label: Label = $"extra shop ui/crystal amount"
	gold_label.text = "보유 골드: " + crystal_amount.text
	UIFactory.fit_label(gold_label)
	for i in 3:
		# 바깥 봉투 밑 가격 줄(보석 아이콘·X·숫자)은 숨김 (삭제하지 않음)
		var box := $"extra shop ui/con/MarginContainer/HBoxContainer".get_child(i)
		for n in ["TextureRect", "Label", "Label2"]:
			box.get_node(n).visible = false
		# 팝업 안 가격: 못 사면 빨간 글씨
		var price := envelope_price(i)
		var label: Label = price_box(i).get_node("price label")
		label.text = "무료" if price == 0 else Global.format_with_commas(price) + " G"
		label.modulate = Color.WHITE if Global.current_gold >= price else Color(1, 0.45, 0.45)

# ================= 시너지 봉투 =================
const ENVELOPE_CHOICES := [1, 3, 5]  # 봉투별 보기 개수 (n개 중 1개)

func envelope_price(i: int) -> int:
	if i == 0 and free_envelope:  # 단골 손님 (스킬 트리)
		return 0
	return Global.get_envelope_price(i)

func price_box(i: int) -> Control:
	return get_node("synergy %d/synergy %d price" % [i + 1, i + 1])

## 팝업 가격 칸 등장/퇴장 (봉투 팝업 트윈과 같은 EASE·TRANS)
func price_show_tween(i: int) -> void:
	crystal_changed()
	var box := price_box(i)
	box.scale = Vector2.ZERO
	var t := create_tween()
	t.tween_property(box, "scale", Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART).set_delay(0.45)

func price_hide_tween(i: int) -> void:
	var t := create_tween()
	t.tween_property(price_box(i), "scale", Vector2.ZERO, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)

func buy_envelope(i: int) -> void:
	var price := envelope_price(i)
	if Global.current_gold < price:
		# 골드 부족: 팝업 안 가격 칸을 좌우로 흔들어 알림
		var box := price_box(i)
		var x := box.position.x
		var t := create_tween()
		for dx in [-14, 14, -10, 10, 0]:
			t.tween_property(box, "position:x", x + dx, 0.05)
		return
	Global.spend_gold(price)
	if i == 0:
		free_envelope = false
	crystal_changed()
	[synergy_1_hide_tween, synergy_2_hide_tween, synergy_3_hide_tween][i].call()
	price_hide_tween(i)
	var ids: Array = Synergy.DATA.keys()
	ids.shuffle()
	var p = preload("res://scene/synergy_pick_panel.tscn").instantiate()
	p.options = ids.slice(0, ENVELOPE_CHOICES[i])
	p.finished.connect(inven_refresh)  # 새 시너지를 보유 목록에 바로 반영
	add_child(p)

func spawn_tween():
	var tween = create_tween()
	tween.tween_property(title_ui, "position", Vector2(0, 0), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween.tween_interval(0.4)
	var tween2 = create_tween()
	tween2.tween_interval(0.2)
	tween2.tween_property(inventory_ui, "position", Vector2(0, 0), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween2.parallel().tween_property(skip_select_button, "position", Vector2(515, 881), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween2.parallel().tween_property(plants_check_button, "position", Vector2(104, 881), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween2.parallel().tween_property(reroll_button, "position", Vector2(928, 881), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	var tween3 = create_tween()
	tween3.tween_interval(0.4)
	tween3.tween_property(extra_shop_ui, "position", Vector2(0, 0), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func(): item_slot_setting())

func item_slot_setting():
	slot_instances = []
	slot_instances.resize(slots.size())
	drawn_item_ids.clear()
	var tween = create_tween()
	for i in slots.size():
		if i > 0:
			tween.tween_interval(0.15)
		tween.tween_callback(_fill_slot.bind(i))
	tween.tween_callback(func():selectable = true)

func item_slot_setting1() -> void:
	_fill_slot(0)

func item_slot_setting2() -> void:
	_fill_slot(1)

func item_slot_setting3() -> void:
	_fill_slot(2)

## 카드 칸 i 에 아이템 카드 하나 뽑아 넣기
func _fill_slot(i: int) -> void:
	for child in slots[i].get_children():
		child.queue_free()

	var slot_ins = preload("res://scene/item card.tscn").instantiate()
	var item_id: int = get_random_item_id()
	var item_data: ItemResource = Global.get_item_by_id(item_id)
	print(item_data)
	if item_data == null:
		print("아이템 데이터를 찾을 수 없습니다: %d" % item_id)
		return
	
	slots[i].add_child(slot_ins)
	slot_ins.set_item(item_data)
	slot_ins.slot_num = i
	slot_ins.selected.connect(_on_slot_selected)
	slot_ins.disappeared.connect(_on_card_disappeared)
	slot_instances[i] = slot_ins

## 고른 카드가 날아간 뒤: 더 고를 수 있으면(욕심쟁이) 다시 고르기, 아니면 끝
func _on_card_disappeared() -> void:
	if picks_left > 0:
		inven_refresh()
		selectable = true
		return
	grid_refresh()

func _on_slot_selected(slot_num: int) -> void:
	if not selectable:
		return
	if slot_instances[slot_num] == null or slot_instances[slot_num].already_selected:
		return
	selectable = false
	picks_left -= 1
	# 욕심쟁이: 아직 더 고를 수 있으면 고른 카드만 가져가고 나머지는 남김
	if picks_left > 0:
		slot_instances[slot_num].play_selected()
		return

	for i in range(slot_instances.size()):
		if i == slot_num:
			slot_instances[i].play_selected()
		elif slot_instances[i]:
			slot_instances[i].cancel_selection()

const RARITY_WEIGHTS: Dictionary = {
	1: {1: 90.0, 2: 8.0, 3: 1.5, 4: 0.5},
	2: {1: 84.0, 2: 11.75, 3: 3.0, 4: 1.25},
	3: {1: 78.0, 2: 15.5, 3: 4.5, 4: 2.0},
	4: {1: 72.0, 2: 19.25, 3: 6.0, 4: 2.75},
	5: {1: 66.0, 2: 23.0, 3: 7.5, 4: 3.5},
	6: {1: 60.0, 2: 26.75, 3: 9.0, 4: 4.25},
	7: {1: 54.0, 2: 30.5, 3: 10.5, 4: 5.0},
	8: {1: 48.0, 2: 34.25, 3: 12.0, 4: 5.75},
	9: {1: 42.0, 2: 38.0, 3: 13.5, 4: 6.5},
	10: {1: 36.0, 2: 41.75, 3: 15.0, 4: 7.25},
	11: {1: 30.0, 2: 45.5, 3: 16.5, 4: 8.0},
	12: {1: 24.0, 2: 49.25, 3: 18.0, 4: 8.75},
	13: {1: 18.0, 2: 53.0, 3: 19.5, 4: 9.5},
	14: {1: 12.0, 2: 56.75, 3: 21.0, 4: 10.25},
	15: {1: 6.0, 2: 60.5, 3: 22.5, 4: 11.0},
	16: {1: 0.0, 2: 64.25, 3: 24.0, 4: 11.75},
	17: {1: 0.0, 2: 58.25, 3: 28.0, 4: 13.75},
	18: {1: 0.0, 2: 52.25, 3: 32.0, 4: 15.75},
	19: {1: 0.0, 2: 46.25, 3: 36.0, 4: 17.75},
	20: {1: 0.0, 2: 40.25, 3: 40.0, 4: 19.75},
	21: {1: 0.0, 2: 34.25, 3: 44.0, 4: 21.75},
	22: {1: 0.0, 2: 28.25, 3: 48.0, 4: 23.75},
	23: {1: 0.0, 2: 22.25, 3: 52.0, 4: 25.75},
	24: {1: 0.0, 2: 16.25, 3: 56.0, 4: 27.75},
	25: {1: 0.0, 2: 10.25, 3: 60.0, 4: 29.75},
	26: {1: 0.0, 2: 4.25, 3: 64.0, 4: 31.75},
	27: {1: 0.0, 2: 0.0, 3: 65.08, 4: 34.92},
	28: {1: 0.0, 2: 0.0, 3: 59.08, 4: 40.92},
	29: {1: 0.0, 2: 0.0, 3: 53.08, 4: 46.92},
	30: {1: 0.0, 2: 0.0, 3: 47.08, 4: 52.92},
}

# 레어도별 아이템 ID 목록
var rarity_item_pool: Dictionary = {
	1: [1001, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009,
		1010, 1011, 1012, 1013, 1014, 1015, 1016, 1017, 1018,
		1019, 1020, 1021, 1022, 1023, 1024],
	2: [2001, 2002, 2003, 2004, 2005, 2006, 2007, 2008, 2009,
		2010, 2011, 2012, 2013, 2014, 2015, 2016, 2017, 2018,
		2019, 2020, 2021, 2022],
	3: [3001, 3002, 3003, 3004, 3005, 3006, 3007, 3008, 3009, 3010, 3011, 3012, 3013],
	4: [4001, 4002, 4003],
}


func get_random_item_id() -> int:
	for attempt in range(30):
		var rarity: int = _get_random_rarity(Global.get_reward_level())
		var item_id: int = _get_random_item_by_rarity(rarity)
		if item_id != -1:
			drawn_item_ids.append(item_id)
			return item_id

	# 30회 안에 못 뽑았을 때의 예비 처리
	for rarity in rarity_item_pool.keys():
		for id in rarity_item_pool[rarity]:
			if not drawn_item_ids.has(id):
				drawn_item_ids.append(id)
				return id

	return -1


func _get_random_rarity(reward_level: int) -> int:
	var weights: Dictionary = RARITY_WEIGHTS.get(reward_level, RARITY_WEIGHTS[1]).duplicate()
	# 난이도별 첫 등장일 전이면 3성/유니크 확률을 2성으로 옮긴다
	for r in [3, 4]:
		if not Global.rarity_unlocked(r):
			weights[2] += weights[r]
			weights[r] = 0.0

	# 소수점 확률이 잘리지 않도록 실수로 굴린다
	var total_weight := 0.0
	for weight in weights.values():
		total_weight += float(weight)
	var roll := randf() * total_weight
	var cumulative := 0.0
	for rarity in weights.keys():
		cumulative += float(weights[rarity])
		if roll < cumulative:
			return rarity
	return 2


func _get_random_item_by_rarity(rarity: int) -> int:
	var pool: Array = rarity_item_pool.get(rarity, [])
	var available: Array = []
	for id in pool:
		if not drawn_item_ids.has(id):
			available.append(id)

	if available.is_empty():
		return -1

	return available[randi() % available.size()]


func _on_debug_button_1_pressed() -> void:
	selectable = false
	item_slot_setting()

## 오른쪽 아래 보유 목록: 0 = 보유 아이템, 1 = 보유 시너지 (위쪽 탭 두 개)
## 칸에 마우스를 올리면 정보 창 (ItemTooltip)
var inven_mode := 0
@onready var inven_tab_button: TextureButton = $"inventory ui/inven button"
@onready var synergy_tab_button: TextureButton = $"inventory ui/current synergy button"

func _setup_inven_tabs() -> void:
	inven_tab_button.pressed.connect(_on_inven_tab.bind(0))
	synergy_tab_button.pressed.connect(_on_inven_tab.bind(1))
	_set_inven_mode(0)

func _on_inven_tab(m: int) -> void:
	AudioManager.play_sfx("button")
	_set_inven_mode(m)

func _set_inven_mode(m: int) -> void:
	inven_mode = m
	# 둘 중 하나만 눌린 모양
	inven_tab_button.set_pressed_no_signal(m == 0)
	synergy_tab_button.set_pressed_no_signal(m == 1)
	inven_refresh()

func inven_refresh():
	ItemTooltip.hide_all()
	for child in grid_container.get_children():
		grid_container.remove_child(child)
		child.queue_free()

	if inven_mode == 0:
		for item in Global.item_inventory:
			var slot = preload("res://scene/inventory_slot.tscn").instantiate()
			grid_container.add_child(slot)
			slot.set_item(item)
	else:
		for id in Global.synergy_levels:
			var it := Synergy.make_item(id)
			it.item_option = Synergy.DATA[id]["desc"]
			var slot = preload("res://scene/inventory_slot.tscn").instantiate()
			grid_container.add_child(slot)
			slot.set_item(it, int(Global.synergy_levels[id]))

func grid_refresh():
	inven_refresh()
	exit_tween()
	
func _unhandled_key_input(event: InputEvent) -> void:
	if Input.is_key_pressed(KEY_COMMA):
		return
	if Input.is_key_pressed(KEY_PERIOD):
		return

signal reward_exit

func exit_tween():
	var tween = create_tween()
	tween.tween_property(title_ui, "position", Vector2(0, -300), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween.tween_interval(0.6)
	var tween2 = create_tween()
	tween2.tween_interval(0.2)
	tween2.tween_property(inventory_ui, "position", Vector2(700, 0), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween2.parallel().tween_property(skip_select_button, "position", Vector2(515, 1100), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween2.parallel().tween_property(plants_check_button, "position", Vector2(104, 1100), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween2.parallel().tween_property(reroll_button, "position", Vector2(928, 1100), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	var tween3 = create_tween()
	tween3.tween_interval(0.3)
	tween3.tween_property(extra_shop_ui, "position", Vector2(700, 0), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	var tween4 = create_tween()
	tween4.tween_interval(0.4)
	tween4.tween_property(slot_1, "position", Vector2(-1000, 321), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween4.parallel().tween_property(slot_2, "position", Vector2(-800, 321), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween4.parallel().tween_property(slot_3, "position", Vector2(-600, 321), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	if slots.size() > 3:  # 보물 상자 4번째 칸
		tween4.parallel().tween_property(slots[3], "position", Vector2(-400, 321), 0.3)\
			.set_ease(Tween.EASE_OUT)\
			.set_trans(Tween.TRANS_CUBIC)
	var tween5 = create_tween()
	tween5.tween_interval(0.4)
	tween5.tween_property(skip_select_button, "position", Vector2(515, 1200), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween5.parallel().tween_property(plants_check_button, "position", Vector2(104, 1200), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween5.parallel().tween_property(reroll_button, "position", Vector2(928, 1200), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func(): reward_exit.emit())
	tween.tween_callback(func(): queue_free())



func synergy_1_show_tween():
	synergy_1_color_mat.color = Color(0,0,0,0)
	synergy_1_paper_bag.scale = Vector2(0, 0)
	synergy_1_close_button.scale = Vector2(0, 0)
	synergy_1_buy_button.scale = Vector2(0, 0)
	synergy_1_panel.position = Vector2(-700, 431)
	synergy_1.visible = true
	var tween = create_tween()
	tween.tween_property(synergy_1_color_mat, "color", Color(0,0,0,0.8), 0.5)
	tween.parallel().tween_property(synergy_1_paper_bag, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.3)
	tween.parallel().tween_property(synergy_1_close_button, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.45)
	tween.parallel().tween_property(synergy_1_buy_button, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.6)
	tween.parallel().tween_property(synergy_1_panel, "position", Vector2(60, 431), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.6)
	tween.tween_callback(func():
		synergy_1_buy_button.mouse_filter = Control.MOUSE_FILTER_STOP
		synergy_1_close_button.mouse_filter = Control.MOUSE_FILTER_STOP
		)

func synergy_1_hide_tween():
	synergy_1_buy_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	synergy_1_close_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween = create_tween()
	
	tween.tween_property(synergy_1_paper_bag, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(synergy_1_close_button, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(synergy_1_buy_button, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.2)
	tween.parallel().tween_property(synergy_1_panel, "position", Vector2(-700, 431), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.3)
	tween.parallel().tween_property(synergy_1_color_mat, "color", Color(0,0,0,0), 0.5)\
		.set_delay(0.6)
	tween.tween_callback(func(): synergy_1.visible = false)

func synergy_2_show_tween():
	synergy_2_color_mat.color = Color(0,0,0,0)
	synergy_2_paper_bag.scale = Vector2(0, 0)
	synergy_2_close_button.scale = Vector2(0, 0)
	synergy_2_buy_button.scale = Vector2(0, 0)
	synergy_2_panel.position = Vector2(-700, 431)
	synergy_2.visible = true
	var tween = create_tween()
	tween.tween_property(synergy_2_color_mat, "color", Color(0,0,0,0.8), 0.5)
	tween.parallel().tween_property(synergy_2_paper_bag, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.3)
	tween.parallel().tween_property(synergy_2_close_button, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.45)
	tween.parallel().tween_property(synergy_2_buy_button, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.6)
	tween.parallel().tween_property(synergy_2_panel, "position", Vector2(60, 431), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.6)
	tween.tween_callback(func():
		synergy_2_buy_button.mouse_filter = Control.MOUSE_FILTER_STOP
		synergy_2_close_button.mouse_filter = Control.MOUSE_FILTER_STOP
		)

func synergy_2_hide_tween():
	synergy_2_buy_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	synergy_2_close_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween = create_tween()
	
	tween.tween_property(synergy_2_paper_bag, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(synergy_2_close_button, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(synergy_2_buy_button, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.2)
	tween.parallel().tween_property(synergy_2_panel, "position", Vector2(-700, 431), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.3)
	tween.parallel().tween_property(synergy_2_color_mat, "color", Color(0,0,0,0), 0.5)\
		.set_delay(0.6)
	tween.tween_callback(func(): synergy_2.visible = false)
	
func synergy_3_show_tween():
	synergy_3_color_mat.color = Color(0,0,0,0)
	synergy_3_paper_bag.scale = Vector2(0, 0)
	synergy_3_close_button.scale = Vector2(0, 0)
	synergy_3_buy_button.scale = Vector2(0, 0)
	synergy_3_panel.position = Vector2(-700, 431)
	synergy_3.visible = true
	var tween = create_tween()
	tween.tween_property(synergy_3_color_mat, "color", Color(0,0,0,0.8), 0.5)
	tween.parallel().tween_property(synergy_3_paper_bag, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.3)
	tween.parallel().tween_property(synergy_3_close_button, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.45)
	tween.parallel().tween_property(synergy_3_buy_button, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.6)
	tween.parallel().tween_property(synergy_3_panel, "position", Vector2(60, 431), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.6)
	tween.tween_callback(func():
		synergy_3_buy_button.mouse_filter = Control.MOUSE_FILTER_STOP
		synergy_3_close_button.mouse_filter = Control.MOUSE_FILTER_STOP
		)

func synergy_3_hide_tween():
	synergy_3_buy_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	synergy_3_close_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween = create_tween()
	
	tween.tween_property(synergy_3_paper_bag, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(synergy_3_close_button, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(synergy_3_buy_button, "scale", Vector2(0, 0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.2)
	tween.parallel().tween_property(synergy_3_panel, "position", Vector2(-700, 431), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(0.3)
	tween.parallel().tween_property(synergy_3_color_mat, "color", Color(0,0,0,0), 0.5)\
		.set_delay(0.6)
	tween.tween_callback(func(): synergy_3.visible = false)


func _on_synergy_1_pressed() -> void:
	synergy_1_show_tween()
	price_show_tween(0)

func _on_synergy_1_close_button_pressed() -> void:
	synergy_1_hide_tween()
	price_hide_tween(0)


func _on_synergy_2_pressed() -> void:
	synergy_2_show_tween()
	price_show_tween(1)

func _on_synergy_2_close_button_pressed() -> void:
	synergy_2_hide_tween()
	price_hide_tween(1)


func _on_synergy_3_pressed() -> void:
	synergy_3_show_tween()
	price_show_tween(2)

func _on_synergy_3_close_button_pressed() -> void:
	synergy_3_hide_tween()
	price_hide_tween(2)


func _on_skip_select_button_pressed() -> void:
	exit_tween()


var reroll_chance = 2
func _on_reroll_button_pressed() -> void:
	if reroll_chance > 0:
		reroll_chance -= 1
		reroll_button_label.text = "새로고침 (" + str(reroll_chance) + ")"
		selectable = false
		item_slot_setting()
		

func _on_synergy_1_buy_button_pressed() -> void:
	buy_envelope(0)


func _on_synergy_2_buy_button_pressed() -> void:
	buy_envelope(1)

func _on_synergy_3_buy_button_pressed() -> void:
	buy_envelope(2)
