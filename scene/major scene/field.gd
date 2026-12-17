extends Control
@onready var slots: Control = $"../UI layer/slots"
@onready var main_game: Control = $".."
@onready var grid: GridContainer = $GridContainer
@onready var actual_field: Node = $"../actual field"

var plants_list: Dictionary = {
	1: preload("res://scene/plants/rice.tscn"),
	2: preload("res://scene/plants/wheat.tscn"),
	3: preload("res://scene/plants/cabbage.tscn"),
	4: preload("res://scene/plants/grape.tscn"),
	5: preload("res://scene/plants/onion.tscn"),
	6: preload("res://scene/plants/corn.tscn"),
	7: preload("res://scene/plants/bean.tscn"),
	8: preload("res://scene/plants/pumpkin.tscn"),
	9: preload("res://scene/plants/tomato.tscn")
}

const COLS := 8  # 밭 가로 칸 수
const ROWS := 5  # 밭 세로 칸 수
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIRS8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

func _ready() -> void:
	add_to_group("farm_field")  # 작물 특성(script/plants/crop_skill.gd)이 이 노드를 찾아 씀
	Global.field_changed.connect(refresh_synergy)
	Global.skills_changed.connect(_on_skills_changed)
	for field in grid.get_children():
		for child in field.get_children():
			if child is Area2D:
				child.area_entered.connect(_on_field_area_entered.bind(field))
	_on_skills_changed()

func _on_field_area_entered(area: Area2D, field: Control) -> void:
	var crop_id: int = slots.current_selected
	var raw_index: int = int(field.name.substr(6))
	var grid_pos := Vector2i((raw_index - 1) % 8, (raw_index - 1) / 8)

	# 이미 심어진 칸이면 무시
	if Global.is_occupied(grid_pos):
		return
	# 남은 모종 없으면 무시
	if Global.get_sa(crop_id) <= 0:
		return

	AudioManager.play_sfx("plant")
	Global.use_sa(crop_id, 1)
	print(Global.get_sa(crop_id))
	_spawn_plant(grid_pos, crop_id)
	print(grid_pos)

## y 정렬 기준점: 작물 그림의 밑동(땅에 닿는 줄). 캐릭터 발보다 밑동이 아래면 작물이 앞에 그려짐
## 노드는 이만큼 내리고 자식(그림·판정)은 그만큼 올려서 보이는 위치는 그대로
const SORT_OFFSET := 32.0

## 칸에 작물 하나 심기 (모종 계산은 부르는 쪽에서)
func _spawn_plant(grid_pos: Vector2i, crop_id: int) -> Node:
	var pixel_pos := Vector2(grid_pos.x * 128 + 64, grid_pos.y * 128 + 64 + 5)
	var plant = plants_list[crop_id].instantiate()
	plant.position = pixel_pos + Vector2(0, SORT_OFFSET)
	for c in plant.get_children():
		if c is Node2D:
			c.position.y -= SORT_OFFSET
	plant.add_child(RipeIndicator.new())  # 다 자라면 표시 (script/plants/ripe_indicator.gd)
	plant.set("crop_id", crop_id)
	plant.set("grid_pos", grid_pos)
	# 아침 이슬(스킬 트리): 아침에 심은 작물은 +25%
	if Global.has_skill("g3") and Global.is_morning():
		plant.set_meta("skill_speed", 1.25)
	# 물리 콜백 도중이므로 지연 추가 (즉시 추가 시 "flushing queries" 오류)
	actual_field.add_child.call_deferred(plant)
	# 속성 재배(스킬 트리): 양배추·콩은 절반 자란 상태로 시작 (_ready 뒤에 적용)
	if Global.has_skill("g2b") and (crop_id == 3 or crop_id == 7):
		(func():
			if is_instance_valid(plant):
				plant.base_grow_time *= 0.5).call_deferred()
	Global.set_occupied(grid_pos, plant)
	return plant

func plants_check():
	var plants_num = slots.current_selected
	var plants_instance = plants_list[plants_num].instantiate()
	return plants_instance


## 자리 시너지 다시 계산해서 각 작물에 넣어줌 (심기/수확/회수/시너지 구매 때 Global.field_changed 로 호출)
const SYNERGY_TINT := Color(1.18, 1.12, 0.82)  # 시너지가 켜진 작물은 살짝 노랗게 (임시 표시)
func refresh_synergy() -> void:
	var crops := {}
	for pos in Global.occupied_fields:
		var plant = Global.occupied_fields[pos]
		if is_instance_valid(plant):
			crops[pos] = plant.crop_id
	# 시너지 대가(스킬 트리): 가진 시너지 전부 Lv +1
	var levels: Dictionary = Global.synergy_levels.duplicate()
	if Global.has_skill("p5a"):
		for id in levels:
			levels[id] = int(levels[id]) + 1
	var result := Synergy.compute(crops, levels)
	var field_bonus: float = Global.skill_mastery(4) / 100.0  # 밭 숙련
	if Global.has_skill("p1"):  # 밭갈이
		field_bonus += 0.05
	for pos in result:
		var b: Dictionary = result[pos]
		# 겹시너지(스킬 트리): 시너지가 2개 이상 걸린 칸은 효과 한 번 더
		if Global.has_skill("p5b") and int(b.get("hits", 0)) >= 2:
			b["speed"] *= b["speed"]
			b["regrow"] *= b["regrow"]
			b["price"] *= b["price"]
			b["extra"] *= 2
			b["chance"] *= 2.0
		var active := Synergy.is_active(b)
		if active and field_bonus > 0.0:
			b["price"] *= 1.0 + field_bonus
			b["speed"] *= 1.0 + Global.skill_mastery(4) / 100.0
		# 콩의 은혜(스킬 트리): 콩과 맞닿은 작물 추가 수확 확률 +15%
		if Global.has_skill("p4b") and crops[pos] != 7:
			for d in DIRS4:
				if crops.get(pos + d, 0) == 7:
					b["chance"] += 15.0
					break
		var plant = Global.occupied_fields[pos]
		plant.syn = b
		plant.modulate = SYNERGY_TINT if active else Color.WHITE
func tween_ddiyong(node):
	var tween = create_tween()
	tween.tween_property(node, "scale", Vector2(1.2, 0.8), 0.07)
	tween.tween_property(node, "scale", Vector2(1, 1), 0.07)


## ================= 스킬 트리 특성용 밭 기능 (docs/design/skill_tree.md) =================

func _in_field(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < COLS and pos.y < ROWS

func plant_at(pos: Vector2i) -> Node:
	var p = Global.occupied_fields.get(pos)
	return p if p != null and is_instance_valid(p) else null

## 이 칸 작물이 다 자랐으면 수확 (회오리, 호박 마차, 사계절)
func harvest_at(pos: Vector2i) -> bool:
	var p := plant_at(pos)
	if p == null or not CropSkill.is_ripe(p):
		return false
	p._harvest()
	return true

## 맞닿은 같은 작물이 다 자랐으면 조금 뒤에 줄줄이 수확 (회오리)
func harvest_near(pos: Vector2i, crop_id: int) -> void:
	for d in DIRS4:
		var p := plant_at(pos + d)
		if p and p.crop_id == crop_id and CropSkill.is_ripe(p):
			get_tree().create_timer(0.12).timeout.connect(harvest_at.bind(pos + d))

## 주변 작물 수확시간 당기기 (눈물 바람: 4칸, 토마토 축제: 8칸)
func pull_around(pos: Vector2i, sec: float, diag: bool) -> void:
	for d in (DIRS8 if diag else DIRS4):
		var p := plant_at(pos + d)
		if p:
			CropSkill.pull(p, sec)

## 모종 없이 저절로 심기 (이모작, 넝쿨손). 수확한 칸이 비워진 뒤에 심도록 지연
func auto_plant(pos: Vector2i, crop_id: int) -> void:
	_auto_plant.call_deferred(pos, crop_id)

func _auto_plant(pos: Vector2i, crop_id: int) -> void:
	if not _in_field(pos) or Global.is_occupied(pos):
		return
	_spawn_plant(pos, crop_id)

## 넝쿨손: 맞닿은 빈 칸 하나에 포도
func grow_vine(pos: Vector2i) -> void:
	var empty: Array = []
	for d in DIRS4:
		if _in_field(pos + d) and not Global.is_occupied(pos + d):
			empty.append(pos + d)
	if not empty.is_empty():
		auto_plant(empty.pick_random(), 4)

## 호박 마차: 호박이 굴러가며 같은 가로줄의 다 자란 작물을 전부 수확
var cart_running := false
func pumpkin_cart(row: int) -> void:
	if cart_running:
		return
	cart_running = true
	var cart := Sprite2D.new()
	cart.texture = preload("res://Assets/images/plants/pumkin item.png")  # 임시 그림
	cart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cart.scale = Vector2(7, 7)
	cart.position = Vector2(-64, row * 128 + 64)
	cart.z_index = 20
	actual_field.add_child(cart)
	cart.create_tween().tween_property(cart, "rotation", TAU * 4.0, 0.13 * (COLS + 1))
	var t := create_tween()
	for x in COLS:
		t.tween_property(cart, "position:x", x * 128 + 64, 0.13)
		t.tween_callback(harvest_at.bind(Vector2i(x, row)))
	t.tween_property(cart, "position:x", COLS * 128 + 64, 0.13)
	t.tween_callback(func():
		cart.queue_free()
		cart_running = false)

## 다 자란 채로 둔 시간 세기 (완숙 가격, 사계절 자동 수확)
func _process(delta: float) -> void:
	if not (Global.has_skill("g4b") or Global.has_skill("g5b")):
		return
	for pos in Global.occupied_fields.keys():
		var p := plant_at(pos)
		if p == null or not p.growable or not CropSkill.is_full(p):
			continue
		var t: float = p.get_meta("ripe_time", 0.0) + delta
		p.set_meta("ripe_time", t)
		if Global.has_skill("g5b") and t >= 20.0:  # 사계절
			p.set_meta("ripe_time", 0.0)
			harvest_at(pos)

## 허수아비 일꾼: 특성을 확정하면 밭에 나타남
var scarecrow: Node2D = null
func _on_skills_changed() -> void:
	if Global.has_skill("f5a") and scarecrow == null:
		scarecrow = preload("res://script/scarecrow.gd").new()
		scarecrow.cols = COLS
		scarecrow.rows = ROWS
		actual_field.add_child(scarecrow)
	refresh_synergy()
