extends Node
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	load_progress()
	_load_all_items()
	stat_refresh()
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
	
# ================ 게임 결과 변수 ===============
var play_time: float = 0
var total_plants: int = 0
var total_gold = 0

var crystal = 0  # 보유 크리스탈 (스킬 트리 예산, 판이 끝나면 도달한 일차만큼 쌓이고 줄지 않음. save.cfg 에 저장)
var current_gold = 0
var current_ticket = 0
var reward_level = 0  # 아이템·특성으로 더하는 보너스 레벨 (기본 레벨은 get_reward_level 이 날짜로 계산)
### bgt = base grow time 기본 성장 시간
### gt = grow time 수확 시간
### fa = farming amount 가격
### sa = seed amount 모종 갯수
### 성장시간은 bgt
### 성장시간은 gt (다시 자라는 작물은 첫 수확 뒤 bgt)
### 아이템 보상 희귀도 레벨은 reward_level
### 추가 수확은 da increase
### 추사 수확 확률은 da chance
const GT_BASE_RICE = 90
const GT_BASE_WHEAT = 60
const GT_BASE_CABBAGE = 30
const GT_BASE_GRAPE = 30
const BGT_BASE_GRAPE = 30
const GT_BASE_ONION = 50
const GT_BASE_CORN = 50
const BGT_BASE_CORN = 50
const GT_BASE_BEAN = 30
const BGT_BASE_BEAN = 20
const GT_BASE_PUMPKIN = 90
const GT_BASE_TOMATO = 40
const BGT_BASE_TOMATO = 40

const FA_BASE_RICE = 10
const FA_BASE_WHEAT = 7
const FA_BASE_CABBAGE = 3
const FA_BASE_GRAPE = 4
const FA_BASE_ONION = 7
const FA_BASE_CORN = 5
const FA_BASE_BEAN = 2
const FA_BASE_TOMATO = 4
const FA_BASE_PUMPKIN = 16

const DA_BASE_RICE = 1
const DA_BASE_WHEAT = 1
const DA_BASE_CABBAGE = 1
const DA_BASE_GRAPE = 1
const DA_BASE_ONION = 1
const DA_BASE_CORN = 1
const DA_BASE_BEAN = 1
const DA_BASE_PUMPKIN = 1
const DA_BASE_TOMATO = 1

# ===== 배율 (곱하기) — 아이템의 % 효과는 여기에 곱해진다. 1.0 = 변화 없음 =====
var fa_mult_all_plants: float = 1.0
var fa_mult_rice: float = 1.0
var gt_mult_rice: float = 1.0
var fa_mult_wheat: float = 1.0
var gt_mult_wheat: float = 1.0
var fa_mult_cabbage: float = 1.0
var gt_mult_cabbage: float = 1.0
var fa_mult_grape: float = 1.0
var gt_mult_grape: float = 1.0
var bgt_mult_grape: float = 1.0
var fa_mult_onion: float = 1.0
var gt_mult_onion: float = 1.0
var fa_mult_corn: float = 1.0
var gt_mult_corn: float = 1.0
var bgt_mult_corn: float = 1.0
var fa_mult_bean: float = 1.0
var gt_mult_bean: float = 1.0
var bgt_mult_bean: float = 1.0
var fa_mult_pumpkin: float = 1.0
var gt_mult_pumpkin: float = 1.0
var fa_mult_tomato: float = 1.0
var gt_mult_tomato: float = 1.0
var bgt_mult_tomato: float = 1.0

var additional_move_speed = 0
var decrease_move_speed = 0
var base_move_speed = 400
var total_move_speed = 0
var move_mult: float = 1.0  # 이동속도 배율 (스킬 트리 숙련 등)
var gt_reduce_all_plants = 0
var gt_increase_all_plants = 0
### DA
# rice
var da_chance_rice = 0
var da_increase_rice = 0

# wheat
var da_chance_wheat = 0
var da_increase_wheat = 0

# cabbage
var da_chance_cabbage = 0
var da_increase_cabbage = 0

# grape
var da_chance_grape = 0
var da_increase_grape = 0

# onion
var da_chance_onion = 0
var da_increase_onion = 0

# corn
var da_chance_corn = 0
var da_increase_corn = 0

# bean
var da_chance_bean = 0
var da_increase_bean = 0

# pumpkin
var da_chance_pumpkin = 0
var da_increase_pumpkin = 0

# tomato
var da_chance_tomato = 0
var da_increase_tomato = 0

#############

# rice
var gt_reduce_rice = 0
var gt_increase_rice = 0
var fa_increase_rice = 0
var fa_reduce_rice = 0
var sa_add_rice = 0
#var sa_base_rice = 3

# wheat
var gt_reduce_wheat = 0
var gt_increase_wheat = 0
var fa_increase_wheat = 0
var fa_reduce_wheat = 0
var sa_add_wheat = 0
#var sa_base_wheat = 3

# cabbage
var gt_reduce_cabbage = 0
var gt_increase_cabbage = 0
var fa_increase_cabbage = 0
var fa_reduce_cabbage = 0
var sa_add_cabbage = 0
#var sa_base_cabbage = 0

# grape
var gt_reduce_grape = 0
var gt_increase_grape = 0
var fa_increase_grape = 0
var fa_reduce_grape = 0
var sa_add_grape = 0
# grape bgt
var bgt_reduce_grape = 0
var bgt_increase_grape = 0
#var sa_base_grape = 0

# onion
var gt_reduce_onion = 0
var gt_increase_onion = 0
var fa_increase_onion = 0
var fa_reduce_onion = 0
var sa_add_onion = 0
#var sa_base_onion = 0

# corn
var gt_reduce_corn = 0
var gt_increase_corn = 0
var fa_increase_corn = 0
var fa_reduce_corn = 0
var sa_add_corn = 0
# corn bgt
var bgt_reduce_corn = 0
var bgt_increase_corn = 0
#var sa_base_corn = 0

# bean
var gt_reduce_bean = 0
var gt_increase_bean = 0
var fa_increase_bean = 0
var fa_reduce_bean = 0
var sa_add_bean = 0
# bean bgt
var bgt_reduce_bean = 0
var bgt_increase_bean = 0
#var sa_base_bean = 0

# pumpkin
var gt_reduce_pumpkin = 0
var gt_increase_pumpkin = 0
var fa_increase_pumpkin = 0
var fa_reduce_pumpkin = 0
var sa_add_pumpkin = 0
#var sa_base_pumpkin = 0

# tomato
var gt_reduce_tomato = 0
var gt_increase_tomato = 0
var fa_increase_tomato = 0
var fa_reduce_tomato = 0
var sa_add_tomato = 0
# tomato bgt
var bgt_reduce_tomato = 0
var bgt_increase_tomato = 0
#var sa_base_tomato = 0

# rice total
var gt_total_rice = 0
var fa_total_rice = 0
var sa_total_rice = 2

# wheat total
var gt_total_wheat = 0
var fa_total_wheat = 0
var sa_total_wheat = 2

# cabbage total
var gt_total_cabbage = 0
var fa_total_cabbage = 0
var sa_total_cabbage = 2

# grape total
var gt_total_grape = 0
var bgt_total_grape = 0
var fa_total_grape = 0
var sa_total_grape = 2

# onion total
var gt_total_onion = 0
var fa_total_onion = 0
var sa_total_onion = 2

# corn total
var gt_total_corn = 0
var bgt_total_corn = 0
var fa_total_corn = 0
var sa_total_corn = 2

# bean total
var gt_total_bean = 0
var bgt_total_bean = 0
var fa_total_bean = 0
var sa_total_bean = 2


# pumpkin total
var gt_total_pumpkin = 0
var fa_total_pumpkin = 0
var sa_total_pumpkin = 2

# tomato total
var gt_total_tomato = 0
var bgt_total_tomato = 0
var fa_total_tomato = 0
var sa_total_tomato = 2

# rice total
var da_total_rice = 0

# wheat total
var da_total_wheat = 0

# cabbage total
var da_total_cabbage = 0

# grape total
var da_total_grape = 0

# onion total
var da_total_onion = 0

# corn total
var da_total_corn = 0

# bean total
var da_total_bean = 0

# pumpkin total
var da_total_pumpkin = 0

# tomato total
var da_total_tomato = 0

var da_add_all = 0
var item_reward_chance = 1

const DROP_ITEM_DISTANCE_BASE = 350
var drop_item_distance_increase = 0
var drop_item_distance_decrease = 0
var drop_item_distance_total = 0

signal all_stat_refresh

# 작물 ID로 현재 모종 수 읽기
func get_sa(crop_id: int) -> int:
	match crop_id:
		1:
			return sa_total_rice
		2:
			return sa_total_wheat
		3:
			return sa_total_cabbage
		4:
			return sa_total_grape
		5:
			return sa_total_onion
		6:
			return sa_total_corn
		7:
			return sa_total_bean
		8:
			return sa_total_pumpkin
		9:
			return sa_total_tomato
		_:
			return 0

# 심을 때 — 모종 1개 차감
func use_sa(crop_id: int, amount: int = 1) -> void:
	match crop_id:
		1:
			sa_total_rice -= amount
		2:
			sa_total_wheat -= amount
		3:
			sa_total_cabbage -= amount
		4:
			sa_total_grape -= amount
		5:
			sa_total_onion -= amount
		6:
			sa_total_corn -= amount
		7:
			sa_total_bean -= amount
		8:
			sa_total_pumpkin -= amount
		9:
			sa_total_tomato -= amount

# 회수할 때 — 모종 1개 복구
func add_sa(crop_id: int, amount: int = 1) -> void:
	match crop_id:
		1:
			sa_total_rice += amount
		2:
			sa_total_wheat += amount
		3:
			sa_total_cabbage += amount
		4:
			sa_total_grape += amount
		5:
			sa_total_onion += amount
		6:
			sa_total_corn += amount
		7:
			sa_total_bean += amount
		8:
			sa_total_pumpkin += amount
		9:
			sa_total_tomato += amount

## % 효과 적용: 배율 변수에 (1 + pct/100)을 곱한다. 예) +50% → ×1.5, -30% → ×0.7
func _pct_apply(stat: String, pct: float) -> void:
	set(stat, get(stat) * maxf(1.0 + pct / 100.0, 0.05))

## % 효과 해제: 적용할 때 곱한 값으로 나눈다
func _pct_remove(stat: String, pct: float) -> void:
	set(stat, get(stat) / maxf(1.0 + pct / 100.0, 0.05))

## 다시 자라는 작물: 첫 수확 뒤에는 bgt(다시 자라는 시간)로 자람
const REGROW_CROPS := ["grape", "corn", "bean", "tomato"]

## 성장시간 % 효과. 다시 자라는 작물은 첫 수확(gt)과 다시 자라는 시간(bgt) 둘 다에 적용
## 예) -30 → 성장시간 ×0.7 (가속 30%), +40 → ×1.4
func _time_pct(crop: String, pct: float) -> void:
	_pct_apply("gt_mult_" + crop, pct)
	if crop in REGROW_CROPS:
		_pct_apply("bgt_mult_" + crop, pct)

func _time_pct_remove(crop: String, pct: float) -> void:
	_pct_remove("gt_mult_" + crop, pct)
	if crop in REGROW_CROPS:
		_pct_remove("bgt_mult_" + crop, pct)

## 성장시간 초 단위 단축 (음수면 되돌림). 다시 자라는 작물은 둘 다
func _time_sec(crop: String, sec: float) -> void:
	set("gt_reduce_" + crop, get("gt_reduce_" + crop) + sec)
	if crop in REGROW_CROPS:
		set("bgt_reduce_" + crop, get("bgt_reduce_" + crop) + sec)

func _reset_multipliers() -> void:
	fa_mult_all_plants = 1.0
	move_mult = 1.0
	for c in ["rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]:
		set("fa_mult_" + c, 1.0)
		set("gt_mult_" + c, 1.0)
		if c in ["grape", "corn", "bean", "tomato"]:
			set("bgt_mult_" + c, 1.0)

func stat_refresh():
	total_move_speed = clamp((base_move_speed + additional_move_speed - decrease_move_speed) * move_mult, 50, 1000) #(아이템으로 증가 가능한 벨류)
	
## 최종값 = (기본 + 고정 증감) × 배율들
	# rice
	gt_total_rice = clamp((GT_BASE_RICE + gt_increase_rice - gt_reduce_rice) * gt_mult_rice, 0.5, 999999.0)
	fa_total_rice = maxi(int(round((FA_BASE_RICE + fa_increase_rice - fa_reduce_rice) * fa_mult_rice * fa_mult_all_plants)), 0)
	# wheat
	gt_total_wheat = clamp((GT_BASE_WHEAT + gt_increase_wheat - gt_reduce_wheat) * gt_mult_wheat, 0.5, 999999.0)
	fa_total_wheat = maxi(int(round((FA_BASE_WHEAT + fa_increase_wheat - fa_reduce_wheat) * fa_mult_wheat * fa_mult_all_plants)), 0)
	# cabbage
	gt_total_cabbage = clamp((GT_BASE_CABBAGE + gt_increase_cabbage - gt_reduce_cabbage) * gt_mult_cabbage, 0.5, 999999.0)
	fa_total_cabbage = maxi(int(round((FA_BASE_CABBAGE + fa_increase_cabbage - fa_reduce_cabbage) * fa_mult_cabbage * fa_mult_all_plants)), 0)
	# grape
	gt_total_grape = clamp((GT_BASE_GRAPE + gt_increase_grape - gt_reduce_grape) * gt_mult_grape, 0.5, 999999.0)
	bgt_total_grape = clamp((BGT_BASE_GRAPE + bgt_increase_grape - bgt_reduce_grape) * bgt_mult_grape, 0.5, 999999.0)
	fa_total_grape = maxi(int(round((FA_BASE_GRAPE + fa_increase_grape - fa_reduce_grape) * fa_mult_grape * fa_mult_all_plants)), 0)
	# onion
	gt_total_onion = clamp((GT_BASE_ONION + gt_increase_onion - gt_reduce_onion) * gt_mult_onion, 0.5, 999999.0)
	fa_total_onion = maxi(int(round((FA_BASE_ONION + fa_increase_onion - fa_reduce_onion) * fa_mult_onion * fa_mult_all_plants)), 0)
	# corn
	gt_total_corn = clamp((GT_BASE_CORN + gt_increase_corn - gt_reduce_corn) * gt_mult_corn, 0.5, 999999.0)
	bgt_total_corn = clamp((BGT_BASE_CORN + bgt_increase_corn - bgt_reduce_corn) * bgt_mult_corn, 0.5, 999999.0)
	fa_total_corn = maxi(int(round((FA_BASE_CORN + fa_increase_corn - fa_reduce_corn) * fa_mult_corn * fa_mult_all_plants)), 0)
	# bean
	gt_total_bean = clamp((GT_BASE_BEAN + gt_increase_bean - gt_reduce_bean) * gt_mult_bean, 0.5, 999999.0)
	bgt_total_bean = clamp((BGT_BASE_BEAN + bgt_increase_bean - bgt_reduce_bean) * bgt_mult_bean, 0.5, 999999.0)
	fa_total_bean = maxi(int(round((FA_BASE_BEAN + fa_increase_bean - fa_reduce_bean) * fa_mult_bean * fa_mult_all_plants)), 0)
	# pumpkin
	gt_total_pumpkin = clamp((GT_BASE_PUMPKIN + gt_increase_pumpkin - gt_reduce_pumpkin) * gt_mult_pumpkin, 0.5, 999999.0)
	fa_total_pumpkin = maxi(int(round((FA_BASE_PUMPKIN + fa_increase_pumpkin - fa_reduce_pumpkin) * fa_mult_pumpkin * fa_mult_all_plants)), 0)
	# tomato
	gt_total_tomato = clamp((GT_BASE_TOMATO + gt_increase_tomato - gt_reduce_tomato) * gt_mult_tomato, 0.5, 999999.0)
	bgt_total_tomato = clamp((BGT_BASE_TOMATO + bgt_increase_tomato - bgt_reduce_tomato) * bgt_mult_tomato, 0.5, 999999.0)
	fa_total_tomato = maxi(int(round((FA_BASE_TOMATO + fa_increase_tomato - fa_reduce_tomato) * fa_mult_tomato * fa_mult_all_plants)), 0)
	# rice
	da_total_rice = clamp(DA_BASE_RICE + da_increase_rice + da_add_all, 0, 999999)
	
	# wheat
	da_total_wheat = clamp(DA_BASE_WHEAT + da_increase_wheat + da_add_all, 0, 999999)

	# cabbage
	da_total_cabbage = clamp(DA_BASE_CABBAGE + da_increase_cabbage + da_add_all, 0, 999999)

	# grape
	da_total_grape = clamp(DA_BASE_GRAPE + da_increase_grape + da_add_all, 0, 999999)

	# onion
	da_total_onion = clamp(DA_BASE_ONION + da_increase_onion + da_add_all, 0, 999999)

	# corn
	da_total_corn = clamp(DA_BASE_CORN + da_increase_corn + da_add_all, 0, 999999)

	# bean
	da_total_bean = clamp(DA_BASE_BEAN + da_increase_bean + da_add_all, 0, 999999)

	# pumpkin
	da_total_pumpkin = clamp(DA_BASE_PUMPKIN + da_increase_pumpkin + da_add_all, 0, 999999)

	# tomato
	da_total_tomato = clamp(DA_BASE_TOMATO + da_increase_tomato + da_add_all, 0, 999999)
	
	drop_item_distance_total = \
	clamp(DROP_ITEM_DISTANCE_BASE + drop_item_distance_increase - drop_item_distance_decrease, 100, 1000)
	
	emit_signal("all_stat_refresh")
	
	
	
func da_chance_cul(plants: String) -> bool:
	var chance = 0
	var rand = randi_range(1, 100)
	match plants:
		"rice":
			chance = da_chance_rice
		"wheat":
			chance = da_chance_wheat
		"cabbage":
			chance = da_chance_cabbage
		"grape":
			chance = da_chance_grape
		"onion":
			chance = da_chance_onion
		"corn":
			chance = da_chance_corn
		"bean":
			chance = da_chance_bean
		"pumpkin":
			chance = da_chance_pumpkin
		"tomato":
			chance = da_chance_tomato


	# 행운(스킬 트리): 확률로 터지는 효과 전부 × luck_mult
	if chance * luck_mult() >= rand:
		return true
	else:
		return false

func da_amount_cul(plants: String) -> int:
	var da_additional = 0

	match plants:
		"rice":
			da_additional = da_total_rice
		"wheat":
			da_additional = da_total_wheat
		"cabbage":
			da_additional = da_total_cabbage
		"grape":
			da_additional = da_total_grape
		"onion":
			da_additional = da_total_onion
		"corn":
			da_additional = da_total_corn
		"bean":
			da_additional = da_total_bean
		"pumpkin":
			da_additional = da_total_pumpkin
		"tomato":
			da_additional = da_total_tomato

	if da_chance_cul(plants):
		da_additional += 1
		# 연쇄 수확(스킬 트리): 같은 확률로 최대 3번 더
		if has_skill("h5a"):
			for k in 3:
				if not da_chance_cul(plants):
					break
				da_additional += 1
	return da_additional

# var total_gold = 0
var bonus_gold = 0
var bonus_gold_percent = 0

signal gold_changed
## 작물별로 번 골드 (Tab 창 스탯 "총 획득 골드"). 키: "rice" 등
var crop_gold: Dictionary = {}
func add_gold(amount, crop: String = ""):
	var gained := int(round(amount * clamp(1+ (bonus_gold_percent * 0.01), 1, 100000000000) + bonus_gold))
	current_gold += gained
	total_gold += gained
	if crop != "":
		crop_gold[crop] = int(crop_gold.get(crop, 0)) + gained
	emit_signal("gold_changed")

## 골드 차감 (라운드 목표 금액 납부 등). 표시 UI 갱신을 위해 반드시 이 함수를 쓸 것
func spend_gold(amount: int) -> void:
	current_gold -= amount
	gold_changed.emit()

func tween_ddiyong(node):
	var tween = node.create_tween()  # 노드 기준 (일시정지 중 UI 버튼도 움직이게)
	tween.tween_property(node, "scale", Vector2(1.2, 0.8), 0.07)
	tween.tween_property(node, "scale", Vector2(1, 1), 0.07)



##############################
#     수확물 관련 함수         #
##############################

# 1. 스폰 애니메이션
func create_spawn_tween(node: Node, duration_min: float, duration_max: float) -> Tween:
	var tween = create_tween()
	var scale_tween = create_tween()
	var angle = randf() * TAU
	var distance = randf_range(100, drop_item_distance_total)
	var target = node.position + Vector2(cos(angle), sin(angle)) * distance
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_EXPO)
	tween.tween_property(node, "position", target, randf_range(duration_min, duration_max))
	tween.set_speed_scale(game_speed)  # 2배속이면 퍼지고 주울 수 있기까지도 2배 빠르게
	node.set_meta("spawn_tween", tween)  # 라운드 끝 빨아들이기 때 멈춤 (PickupFeel.vacuum)
	
	scale_tween.tween_property(node, "scale", Vector2(2, 2), 0.3)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_CIRC)
	scale_tween.parallel().tween_property(node, "scale", Vector2(1, 1), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_CIRC)
	return tween

# 2. 수확(마커로 빨려들어가기) 애니메이션
func create_collect_tween(node: Node) -> Tween:
	var first_scale = node.scale
	var minus_scale = Vector2(2, -3)
	var target_scale = first_scale - minus_scale

	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(node, "scale", target_scale, 0.05)
	tween.parallel().tween_property(node, "modulate", Color(10,10,10,1), 0.08)
	tween.tween_property(node, "scale", Vector2(0, 0), 0.13)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_EXPO)
	AudioManager.play_sfx("item collect", 0.0, PickupFeel.next_pitch())  # 연속으로 주우면 높아짐 (script/pickup_feel.gd)
	return tween

# 3. CanvasLayer로 reparent (화면 좌표계 유지)
func reparent_to_canvas_layer(node: Node, marker: Node) -> void:
	var current_screen_pos = node.get_global_transform_with_canvas().origin
	var canvas = marker.get_parent()
	node.get_parent().remove_child(node)
	canvas.add_child(node)
	node.global_position = current_screen_pos



var occupied_fields: Dictionary = {}  # Vector2i -> 식물 노드 위치

## ================= 자리 시너지 =================
## 시너지 id -> 레벨. 같은 시너지를 또 얻으면 레벨 +1 (효과가 거듭 곱해짐). 규칙은 script/synergy.gd
var synergy_levels: Dictionary = {}
signal field_changed  # 밭 배치나 시너지가 바뀌면 (field.gd 가 시너지를 다시 계산)
var _field_change_queued := false

func notify_field_changed() -> void:
	# 한 프레임에 여러 번 바뀌어도 계산은 한 번만
	if _field_change_queued:
		return
	_field_change_queued = true
	(func():
		_field_change_queued = false
		field_changed.emit()).call_deferred()

func add_synergy(id: int) -> void:
	synergy_levels[id] = int(synergy_levels.get(id, 0)) + 1
	notify_field_changed()

## 시너지로 늘어나는 수확 개수 (고정 + 확률)
func synergy_bonus_count(b: Dictionary) -> int:
	var n: int = b.get("extra", 0)
	if randf() * 100.0 < b.get("chance", 0.0) * luck_mult():
		n += 1
	return n

func set_occupied(grid_pos: Vector2i, plant_node: Node) -> void:
	occupied_fields[grid_pos] = plant_node
	notify_field_changed()

func is_occupied(grid_pos: Vector2i) -> bool:
	return occupied_fields.has(grid_pos)

func clear_occupied(grid_pos: Vector2i) -> void:
	if occupied_fields.has(grid_pos):
		occupied_fields.erase(grid_pos)
		notify_field_changed()


signal time_stop_signal
signal time_start_signal

## ================= 일시정지 =================
## 엔진 배속(Engine.time_scale)을 0으로 만들지 않고 씬 트리를 멈춘다 (get_tree().paused).
## 멈추는 것: 월드(캐릭터·작물·시계·수확물). 안 멈추는 것: process_mode = ALWAYS 인 노드 (UI layer, GlobalCanvas, AudioManager, 창들)
## 이유별로 켜고 끈다. 하나라도 켜져 있으면 멈춤 ("speed" 배속 버튼, "menu" 일시정지 메뉴, "detail" Tab 창)
var _pause_reasons: Dictionary = {}
signal game_paused_changed(paused: bool)

## 게임 배속 (1 또는 2). Engine.time_scale 은 늘 1 로 두고, 아래 네 가지에만 곱한다 (이펙트·연출은 원래 속도)
##   작물 성장 (CropSkill.speed), 캐릭터 이동 (main_character.gd), 수확물 퍼지는 시간 (create_spawn_tween), 하루 시계 (canvas_modulate.gd)
## 배속 버튼: ui_layer.gd engine_speed_setting()
var game_speed: float = 1.0

func set_game_paused(reason: String, on: bool) -> void:
	if on:
		_pause_reasons[reason] = true
	else:
		_pause_reasons.erase(reason)
	_apply_game_pause()

func is_game_paused() -> bool:
	return get_tree().paused

## 장면을 바꿀 때 등: 모든 멈춤을 풀고 배속도 1배로
func clear_game_pause() -> void:
	_pause_reasons.clear()
	Engine.time_scale = 1.0
	game_speed = 1.0
	_apply_game_pause()

func _apply_game_pause() -> void:
	var p := not _pause_reasons.is_empty()
	if get_tree().paused != p:
		get_tree().paused = p
		game_paused_changed.emit(p)

func time_stop():
	time_stop_signal.emit()
	

func time_start():
	time_start_signal.emit()
	
	
signal to_next_morning
func next_morning():
	time_start()
	to_next_morning.emit()
	current_round += 1
	

### 라운드 클리어 작물 양 기준
var current_round = 1
## ================= 난이도 =================
## 목표 금액표는 tools/balance_sim.py 로 계산한 값 (수입 중앙값 × 점점 오르는 비율)
## 앞 난이도를 클리어하면 다음 난이도가 열린다
const DIFFICULTIES: Array = [
	{
		"name": "이지",
		"rounds": 15,
		# 아이템 희귀도: 하루마다 레벨 +step, 3성/유니크는 그날부터 등장 (docs/design/item_rarity.md)
		"rarity_step": 1.0, "epic_from": 3, "unique_from": 7,
		"goals": [
			140, 170, 210, 280, 340, 410, 490, 600, 740, 910,
			1100, 1300, 1500, 2000, 2500,
		],
	},
	{
		"name": "하드",
		"rounds": 30,
		"rarity_step": 0.6, "epic_from": 5, "unique_from": 12,
		"goals": [
			160, 190, 220, 280, 330, 400, 470, 570, 650, 790,
			930, 1100, 1300, 1500, 1800, 2100, 2500, 3000, 3400, 4200,
			4700, 6200, 6900, 8200, 9600, 11000, 14000, 16000, 19000, 20000,
		],
	},
	{
		"name": "도전",
		"rounds": 45,
		"rarity_step": 0.5, "epic_from": 8, "unique_from": 18,
		"goals": [
			170, 200, 230, 280, 350, 410, 490, 580, 670, 820,
			940, 1100, 1300, 1500, 1700, 2000, 2300, 2700, 3300, 4000,
			4500, 5400, 6400, 7400, 8900, 10000, 12000, 14000, 16000, 19000,
			22000, 27000, 32000, 33000, 35000, 42000, 46000, 53000, 63000, 83000,
			88000, 98000, 110000, 120000, 150000,
		],
	},
]

## ================= 시너지 봉투 가격 (1장 / 3장 / 5장 중 1장) =================
## 기본: 그날 목표 금액 × 비율을 보기 좋게 반올림 → 라운드가 오르면 가격도 같이 오름
const ENVELOPE_PRICE_RATIO: Array = [0.3, 0.5, 0.9]
## 특정 라운드만 직접 정하기: {난이도 번호: {라운드: [1장, 3장, 5장]}} (0 이지, 1 하드, 2 도전)
## 예) 0: {1: [20, 40, 70], 2: [30, 50, 90]}  → 이지 1일째·2일째 가격을 이 숫자로
const ENVELOPE_PRICE_OVERRIDE: Dictionary = {
	0: {},
	1: {},
	2: {},
}

## 오늘 보상 화면의 희귀도 레벨 (1~30) = 1 + (날짜-1)×난이도 step + 아이템·특성 보너스
func get_reward_level() -> int:
	var d: Dictionary = DIFFICULTIES[difficulty]
	return clampi(1 + int(floor((current_round - 1) * float(d["rarity_step"]))) + reward_level, 1, 30)

## 오늘 3성/유니크가 나올 수 있는지 (난이도별 첫 등장일 전이면 그 확률은 2성으로 옮긴다)
func rarity_unlocked(rarity: int) -> bool:
	var d: Dictionary = DIFFICULTIES[difficulty]
	match rarity:
		3: return current_round >= int(d["epic_from"])
		4: return current_round >= int(d["unique_from"])
	return true

## kind: 0 = 1장 봉투, 1 = 3장 봉투, 2 = 5장 봉투
func get_envelope_price(kind: int, round_num: int = -1) -> int:
	var price := _envelope_base_price(kind, round_num)
	if has_skill("p4c"):  # 봉투 할인 (스킬 트리)
		price = _nice_price(price * 0.7)
	return price

func _envelope_base_price(kind: int, round_num: int) -> int:
	if round_num < 0:
		round_num = current_round
	var table: Dictionary = ENVELOPE_PRICE_OVERRIDE.get(difficulty, {})
	if table.has(round_num):
		return int(table[round_num][kind])
	return _nice_price(get_clear_requirement(round_num) * ENVELOPE_PRICE_RATIO[kind])

## 5 / 10 / 100 / 1000 단위로 반올림
func _nice_price(v: float) -> int:
	var step := 5
	if v >= 10000: step = 1000
	elif v >= 1000: step = 100
	elif v >= 100: step = 10
	return maxi(int(round(v / step)) * step, 5)

const SAVE_PATH := "user://save.cfg"
var difficulty: int = 0          # 이번 판 난이도 (DIFFICULTIES 번호)
var unlocked_difficulty: int = 0 # 열린 난이도 중 가장 높은 번호
var tutorial_seen: bool = false   # 튜토리얼 복도를 본 적 있음 → 다음부터는 바로 게임 화면 (설정 > 조작 > 튜토리얼 켜기 로 다시 봄)

## 튜토리얼 복도를 볼지 정하고 저장 (복도에 들어가면 true, 설정의 "튜토리얼 켜기" 는 false)
func set_tutorial_seen(on: bool) -> void:
	tutorial_seen = on
	save_progress()

func get_max_round() -> int:
	return DIFFICULTIES[difficulty]["rounds"]

func get_difficulty_name() -> String:
	return DIFFICULTIES[difficulty]["name"]

## 그날 목표 금액
func get_clear_requirement(round_num: int) -> int:
	var goals: Array = DIFFICULTIES[difficulty]["goals"]
	return goals[clampi(round_num - 1, 0, goals.size() - 1)]

func is_final_round() -> bool:
	return current_round >= get_max_round()

## 마지막 날을 클리어했을 때 호출. 새로 열린 난이도 이름을 돌려준다 (없으면 "")
func unlock_next_difficulty() -> String:
	if difficulty == unlocked_difficulty and unlocked_difficulty < DIFFICULTIES.size() - 1:
		unlocked_difficulty += 1
		save_progress()
		return DIFFICULTIES[unlocked_difficulty]["name"]
	return ""

func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("progress", "unlocked_difficulty", unlocked_difficulty)
	cfg.set_value("progress", "crystal", crystal)
	cfg.set_value("progress", "tutorial_seen", tutorial_seen)
	cfg.set_value("progress", "unlocked_start_items", unlocked_start_items)
	cfg.save(SAVE_PATH)

func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		unlocked_difficulty = cfg.get_value("progress", "unlocked_difficulty", 0)
		crystal = int(cfg.get_value("progress", "crystal", 0))
		tutorial_seen = bool(cfg.get_value("progress", "tutorial_seen", false))
		unlocked_start_items = cfg.get_value("progress", "unlocked_start_items", [])

var round_clear = false

func round_clear_check():
	if current_gold < get_clear_requirement(current_round):
		print("라운드 클리어 실패")
		round_clear = false
	else:
		print("라운드 클리어")
		round_clear = true


signal ui_hide_signal
func ui_hide():
	ui_hide_signal.emit()

signal ui_show_signal
func ui_show():
	ui_show_signal.emit()


### ### ### ### ### ### ### 
# 포맷
##############################

func format_with_commas(n: int) -> String:
	if n < 0:
		return "-" + format_with_commas(-n)
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3, 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

func format_num_custom(value: int) -> String:
	if value >= 1_000_000_000_000: # 1조 이상이면 M 단위
		return format_with_commas(value / 1_000_000) + "M"
	elif value >= 100_000_000: # 1억 이상이면 K 단위
		return format_with_commas(value / 1_000) + "K"
	else:
		return format_with_commas(value)


##############################################
############## 아이템 ####################
###################################

func apply_item(item_id: int) -> void:
	print("[apply] id=%d tier=%d" % [item_id, item_id / 1000])
	match item_id / 1000:
		1:
			_apply_common_item(item_id)
		2:
			_apply_rare_item(item_id)
		3:
			_apply_epic_item(item_id)
		4:
			_apply_unique_item(item_id)
		5: # 시너지 (script/synergy.gd)
			add_synergy(item_id)
		_:
			push_error("알 수 없는 아이템 ID입니다: %d" % item_id)
	stat_refresh()
	print("  gt_rice=%s bgt_grape=%s fa_corn=%s spd=%s" % \
		[gt_total_rice, bgt_total_grape, fa_total_corn, total_move_speed])


func remove_item(item_id: int) -> void:
	match item_id / 1000:
		1:
			_remove_common_item(item_id)
		2:
			_remove_rare_item(item_id)
		3:
			_remove_epic_item(item_id)
		4:
			_remove_unique_item(item_id)
		_:
			push_error("알 수 없는 아이템 ID입니다: %d" % item_id)
	stat_refresh()
func _apply_common_item(item_id: int) -> void:
	match item_id:
		1001: # 조개껍질 — 모든 작물 가격 + 1 G
			fa_increase_rice += 1
			fa_increase_wheat += 1
			fa_increase_cabbage += 1
			fa_increase_grape += 1
			fa_increase_onion += 1
			fa_increase_corn += 1
			fa_increase_bean += 1
			fa_increase_pumpkin += 1
			fa_increase_tomato += 1
		1002: # 개똥 — 전체 작물 추가 수확 확률 + 10%, 작물 드랍 거리 + 30
			da_chance_rice += 10
			da_chance_wheat += 10
			da_chance_cabbage += 10
			da_chance_grape += 10
			da_chance_onion += 10
			da_chance_corn += 10
			da_chance_bean += 10
			da_chance_pumpkin += 10
			da_chance_tomato += 10
			drop_item_distance_increase += 30
		1003: # 똥 묻은 장화 — 이동속도 + 50, 아이템 보상 희귀도 Lv + 1
			additional_move_speed += 50
			reward_level += 1
		1004: # 삐걱이는 호미 — 쌀 가격 + 5 G, 쌀 씨앗 + 1개
			fa_increase_rice += 5
			sa_add_rice += 1
			sa_total_rice += 1
		1005: # 낡은 삽 — 양배추 가격 + 2 G, 양배추 씨앗 + 1개
			fa_increase_cabbage += 2
			sa_add_cabbage += 1
			sa_total_cabbage += 1
		1006: # 시큼한 포도즙 — 포도 성장시간 가속 + 30%, 포도 씨앗 + 1개
			_time_pct("grape", -30)
			sa_add_grape += 1
			sa_total_grape += 1
		1007: # 씁쓸한 양파즙 — 양파 성장시간 가속 + 30%, 양파 씨앗 + 1개
			_time_pct("onion", -30)
			sa_add_onion += 1
			sa_total_onion += 1
		1008: # 옥수수 수염차 — 옥수수 가격 + 3 G, 옥수수 씨앗 + 1개
			fa_increase_corn += 3
			sa_add_corn += 1
			sa_total_corn += 1
		1009: # 콩깍지 — 콩 성장시간 가속 + 3초, 콩 씨앗 + 2개
			_time_sec("bean", 3)
			sa_add_bean += 2
			sa_total_bean += 2
		1010: # 으스스한 호박 — 호박 가격 + 8 G, 호박 씨앗 + 1개
			fa_increase_pumpkin += 8
			sa_add_pumpkin += 1
			sa_total_pumpkin += 1
		1011: # 토마토 맛 토 — 토마토 성장시간 가속 + 30%, 토마토 씨앗 + 1개
			_time_pct("tomato", -30)
			sa_add_tomato += 1
			sa_total_tomato += 1
		1012: # 밀가루 — 밀 가격 + 4 G, 밀 씨앗 + 1개
			fa_increase_wheat += 4
			sa_add_wheat += 1
			sa_total_wheat += 1
		1013: # 성장 가속제 — 전체 작물 성장시간 가속 + 15%
			_time_pct("rice", -15)
			_time_pct("wheat", -15)
			_time_pct("cabbage", -15)
			_time_pct("grape", -15)
			_time_pct("onion", -15)
			_time_pct("corn", -15)
			_time_pct("bean", -15)
			_time_pct("pumpkin", -15)
			_time_pct("tomato", -15)
		1014: # 식물 영양제 — 전체 작물 가격 + 15%
			_pct_apply("fa_mult_all_plants", 15)
		1015: # 옥수수수수수 — 옥수수 가격 + 100%, 옥수수 성장시간 증가 + 15%
			_pct_apply("fa_mult_corn", 100)
			_time_pct("corn", 15)
		1016: # 보리보리 쌀 — 쌀 추가 수확 + 1개
			da_increase_rice += 1
		1017: # 밀가루 봉투 — 밀 성장시간 가속 + 45%
			_time_pct("wheat", -45)
		1018: # 김치찌개 — 양배추 성장시간 가속 + 45%
			_time_pct("cabbage", -45)
		1019: # 녹슨 물뿌리개 — 전체 작물 성장시간 가속 + 10%, 이동속도 + 30
			_time_pct("rice", -10)
			_time_pct("wheat", -10)
			_time_pct("cabbage", -10)
			_time_pct("grape", -10)
			_time_pct("onion", -10)
			_time_pct("corn", -10)
			_time_pct("bean", -10)
			_time_pct("pumpkin", -10)
			_time_pct("tomato", -10)
			additional_move_speed += 30
		1020: # 허수아비 — 쌀, 밀, 호박 추가 수확 확률 + 40%
			da_chance_rice += 40
			da_chance_wheat += 40
			da_chance_pumpkin += 40
		1021: # 포도 바구니 — 포도 가격 + 2 G, 포도 씨앗 + 1개
			fa_increase_grape += 2
			sa_add_grape += 1
			sa_total_grape += 1
		1022: # 케첩 한 방울 — 토마토 가격 + 2 G, 토마토 씨앗 + 1개
			fa_increase_tomato += 2
			sa_add_tomato += 1
			sa_total_tomato += 1
		1023: # 콩나물 시루 — 콩 씨앗 + 3개
			sa_add_bean += 3
			sa_total_bean += 3
		1024: # 양파링 — 양파 가격 + 4 G, 양파 씨앗 + 1개
			fa_increase_onion += 4
			sa_add_onion += 1
			sa_total_onion += 1
		_:
			push_error("등록되지 않은 Common 아이템입니다: %d" % item_id)
func _remove_common_item(item_id: int) -> void:
	match item_id:
		1001: # 조개껍질
			fa_increase_rice -= 1
			fa_increase_wheat -= 1
			fa_increase_cabbage -= 1
			fa_increase_grape -= 1
			fa_increase_onion -= 1
			fa_increase_corn -= 1
			fa_increase_bean -= 1
			fa_increase_pumpkin -= 1
			fa_increase_tomato -= 1
		1002: # 개똥
			da_chance_rice -= 10
			da_chance_wheat -= 10
			da_chance_cabbage -= 10
			da_chance_grape -= 10
			da_chance_onion -= 10
			da_chance_corn -= 10
			da_chance_bean -= 10
			da_chance_pumpkin -= 10
			da_chance_tomato -= 10
			drop_item_distance_increase -= 30
		1003: # 똥 묻은 장화
			additional_move_speed -= 50
			reward_level -= 1
		1004: # 삐걱이는 호미
			fa_increase_rice -= 5
			sa_add_rice -= 1
			sa_total_rice = maxi(sa_total_rice - 1, 0)
		1005: # 낡은 삽
			fa_increase_cabbage -= 2
			sa_add_cabbage -= 1
			sa_total_cabbage = maxi(sa_total_cabbage - 1, 0)
		1006: # 시큼한 포도즙
			_time_pct_remove("grape", -30)
			sa_add_grape -= 1
			sa_total_grape = maxi(sa_total_grape - 1, 0)
		1007: # 씁쓸한 양파즙
			_time_pct_remove("onion", -30)
			sa_add_onion -= 1
			sa_total_onion = maxi(sa_total_onion - 1, 0)
		1008: # 옥수수 수염차
			fa_increase_corn -= 3
			sa_add_corn -= 1
			sa_total_corn = maxi(sa_total_corn - 1, 0)
		1009: # 콩깍지
			_time_sec("bean", -3)
			sa_add_bean -= 2
			sa_total_bean = maxi(sa_total_bean - 2, 0)
		1010: # 으스스한 호박
			fa_increase_pumpkin -= 8
			sa_add_pumpkin -= 1
			sa_total_pumpkin = maxi(sa_total_pumpkin - 1, 0)
		1011: # 토마토 맛 토
			_time_pct_remove("tomato", -30)
			sa_add_tomato -= 1
			sa_total_tomato = maxi(sa_total_tomato - 1, 0)
		1012: # 밀가루
			fa_increase_wheat -= 4
			sa_add_wheat -= 1
			sa_total_wheat = maxi(sa_total_wheat - 1, 0)
		1013: # 성장 가속제
			_time_pct_remove("rice", -15)
			_time_pct_remove("wheat", -15)
			_time_pct_remove("cabbage", -15)
			_time_pct_remove("grape", -15)
			_time_pct_remove("onion", -15)
			_time_pct_remove("corn", -15)
			_time_pct_remove("bean", -15)
			_time_pct_remove("pumpkin", -15)
			_time_pct_remove("tomato", -15)
		1014: # 식물 영양제
			_pct_remove("fa_mult_all_plants", 15)
		1015: # 옥수수수수수
			_pct_remove("fa_mult_corn", 100)
			_time_pct_remove("corn", 15)
		1016: # 보리보리 쌀
			da_increase_rice -= 1
		1017: # 밀가루 봉투
			_time_pct_remove("wheat", -45)
		1018: # 김치찌개
			_time_pct_remove("cabbage", -45)
		1019: # 녹슨 물뿌리개
			_time_pct_remove("rice", -10)
			_time_pct_remove("wheat", -10)
			_time_pct_remove("cabbage", -10)
			_time_pct_remove("grape", -10)
			_time_pct_remove("onion", -10)
			_time_pct_remove("corn", -10)
			_time_pct_remove("bean", -10)
			_time_pct_remove("pumpkin", -10)
			_time_pct_remove("tomato", -10)
			additional_move_speed -= 30
		1020: # 허수아비
			da_chance_rice -= 40
			da_chance_wheat -= 40
			da_chance_pumpkin -= 40
		1021: # 포도 바구니
			fa_increase_grape -= 2
			sa_add_grape -= 1
			sa_total_grape = maxi(sa_total_grape - 1, 0)
		1022: # 케첩 한 방울
			fa_increase_tomato -= 2
			sa_add_tomato -= 1
			sa_total_tomato = maxi(sa_total_tomato - 1, 0)
		1023: # 콩나물 시루
			sa_add_bean -= 3
			sa_total_bean = maxi(sa_total_bean - 3, 0)
		1024: # 양파링
			fa_increase_onion -= 4
			sa_add_onion -= 1
			sa_total_onion = maxi(sa_total_onion - 1, 0)
		_:
			push_error("등록되지 않은 Common 아이템입니다: %d" % item_id)
			
func _apply_rare_item(item_id: int) -> void:
	match item_id:
		2001: # 날개달린 신발 — 이동속도 + 100, 아이템 보상 희귀도 Lv + 1
			additional_move_speed += 100
			reward_level += 1
		2002: # 갈대 피리 — 쌀 성장시간 가속 + 40%, 밀 성장시간 가속 + 40%
			_time_pct("rice", -40)
			_time_pct("wheat", -40)
		2003: # 곰팡이 핀 빵 — 작물 드랍 거리 - 50, 아이템 보상 희귀도 Lv + 1
			drop_item_distance_decrease += 50
			reward_level += 1
		2004: # 콩밥 — 쌀 가격 + 50%, 쌀 성장시간 가속 + 10초, 콩 가격 + 50%, 콩 성장시간 가속 + 5초
			_pct_apply("fa_mult_rice", 50)
			_time_sec("rice", 10)
			_pct_apply("fa_mult_bean", 50)
			_time_sec("bean", 5)
		2005: # 쌀벌레 한마리 — 쌀 성장시간 가속 + 60%, 쌀 가격 - 25%, 쌀 씨앗 + 2개
			_time_pct("rice", -60)
			_pct_apply("fa_mult_rice", -25)
			sa_add_rice += 2
			sa_total_rice += 2
		2006: # 밀짚모자 — 밀 가격 + 150%
			_pct_apply("fa_mult_wheat", 150)
		2007: # 고소한 콩가루 — 콩 가격 + 200%
			_pct_apply("fa_mult_bean", 200)
		2008: # 강한 중력 — 작물 드랍 거리 - 200, 이동속도 - 60
			drop_item_distance_decrease += 200
			decrease_move_speed += 60
		2009: # 쌀가마니 — 쌀 씨앗 + 2개, 쌀 가격 + 100%
			sa_add_rice += 2
			sa_total_rice += 2
			_pct_apply("fa_mult_rice", 100)
		2010: # 재활용 양배추 — 양배추 씨앗 + 3개, 양배추 성장시간 가속 + 30%
			sa_add_cabbage += 3
			sa_total_cabbage += 3
			_time_pct("cabbage", -30)
		2011: # 까도까도 양파 — 양파 씨앗 + 6개, 양파 외 작물 가격 - 15%
			sa_add_onion += 6
			sa_total_onion += 6
			_pct_apply("fa_mult_rice", -15)
			_pct_apply("fa_mult_wheat", -15)
			_pct_apply("fa_mult_cabbage", -15)
			_pct_apply("fa_mult_grape", -15)
			_pct_apply("fa_mult_corn", -15)
			_pct_apply("fa_mult_bean", -15)
			_pct_apply("fa_mult_pumpkin", -15)
			_pct_apply("fa_mult_tomato", -15)
		2012: # 나는 포도 도둑 — 포도 씨앗 + 10개, 포도 성장시간 증가 + 40%
			sa_add_grape += 10
			sa_total_grape += 10
			_time_pct("grape", 40)
		2013: # 옥수수를 심어 — 옥수수 씨앗 + 3개, 옥수수 성장시간 가속 + 30%
			sa_add_corn += 3
			sa_total_corn += 3
			_time_pct("corn", -30)
		2014: # 콩알탄 — 콩 추가 수확 + 2개, 작물 드랍 거리 + 500
			da_increase_bean += 2
			drop_item_distance_increase += 500
		2015: # 호박은 맛없어 — 호박 씨앗 + 2개, 호박 추가 수확 + 1개
			sa_add_pumpkin += 2
			sa_total_pumpkin += 2
			da_increase_pumpkin += 1
		2016: # 에너지드링크 — 전체 작물 가격 + 30%
			_pct_apply("fa_mult_all_plants", 30)
		2017: # 슈퍼드링크 — 전체 작물 성장시간 가속 + 20%, 이동속도 + 100
			_time_pct("rice", -20)
			_time_pct("wheat", -20)
			_time_pct("cabbage", -20)
			_time_pct("grape", -20)
			_time_pct("onion", -20)
			_time_pct("corn", -20)
			_time_pct("bean", -20)
			_time_pct("pumpkin", -20)
			_time_pct("tomato", -20)
			additional_move_speed += 100
		2018: # 행운의 삽 — 전체 작물 추가 수확 확률 + 30%
			da_chance_rice += 30
			da_chance_wheat += 30
			da_chance_cabbage += 30
			da_chance_grape += 30
			da_chance_onion += 30
			da_chance_corn += 30
			da_chance_bean += 30
			da_chance_pumpkin += 30
			da_chance_tomato += 30
		2019: # 비료 포대 — 전체 작물 가격 + 40%, 이동속도 - 50
			_pct_apply("fa_mult_all_plants", 40)
			decrease_move_speed += 50
		2020: # 호박 마차 — 호박 씨앗 + 4개, 호박 성장시간 가속 + 20%
			sa_add_pumpkin += 4
			sa_total_pumpkin += 4
			_time_pct("pumpkin", -20)
		2021: # 팝콘 기계 — 옥수수 추가 수확 + 2개, 옥수수 가격 - 10%
			da_increase_corn += 2
			_pct_apply("fa_mult_corn", -10)
		2022: # 양배추 롤 — 양배추 가격 + 150%
			_pct_apply("fa_mult_cabbage", 150)
		_:
			push_error("등록되지 않은 Rare 아이템입니다: %d" % item_id)
			
func _remove_rare_item(item_id: int) -> void:
	match item_id:
		2001: # 날개달린 신발
			additional_move_speed -= 100
			reward_level -= 1
		2002: # 갈대 피리
			_time_pct_remove("rice", -40)
			_time_pct_remove("wheat", -40)
		2003: # 곰팡이 핀 빵
			drop_item_distance_decrease -= 50
			reward_level -= 1
		2004: # 콩밥
			_pct_remove("fa_mult_rice", 50)
			_time_sec("rice", -10)
			_pct_remove("fa_mult_bean", 50)
			_time_sec("bean", -5)
		2005: # 쌀벌레 한마리
			_time_pct_remove("rice", -60)
			_pct_remove("fa_mult_rice", -25)
			sa_add_rice -= 2
			sa_total_rice = maxi(sa_total_rice - 2, 0)
		2006: # 밀짚모자
			_pct_remove("fa_mult_wheat", 150)
		2007: # 고소한 콩가루
			_pct_remove("fa_mult_bean", 200)
		2008: # 강한 중력
			drop_item_distance_decrease -= 200
			decrease_move_speed -= 60
		2009: # 쌀가마니
			sa_add_rice -= 2
			sa_total_rice = maxi(sa_total_rice - 2, 0)
			_pct_remove("fa_mult_rice", 100)
		2010: # 재활용 양배추
			sa_add_cabbage -= 3
			sa_total_cabbage = maxi(sa_total_cabbage - 3, 0)
			_time_pct_remove("cabbage", -30)
		2011: # 까도까도 양파
			sa_add_onion -= 6
			sa_total_onion = maxi(sa_total_onion - 6, 0)
			_pct_remove("fa_mult_rice", -15)
			_pct_remove("fa_mult_wheat", -15)
			_pct_remove("fa_mult_cabbage", -15)
			_pct_remove("fa_mult_grape", -15)
			_pct_remove("fa_mult_corn", -15)
			_pct_remove("fa_mult_bean", -15)
			_pct_remove("fa_mult_pumpkin", -15)
			_pct_remove("fa_mult_tomato", -15)
		2012: # 나는 포도 도둑
			sa_add_grape -= 10
			sa_total_grape = maxi(sa_total_grape - 10, 0)
			_time_pct_remove("grape", 40)
		2013: # 옥수수를 심어
			sa_add_corn -= 3
			sa_total_corn = maxi(sa_total_corn - 3, 0)
			_time_pct_remove("corn", -30)
		2014: # 콩알탄
			da_increase_bean -= 2
			drop_item_distance_increase -= 500
		2015: # 호박은 맛없어
			sa_add_pumpkin -= 2
			sa_total_pumpkin = maxi(sa_total_pumpkin - 2, 0)
			da_increase_pumpkin -= 1
		2016: # 에너지드링크
			_pct_remove("fa_mult_all_plants", 30)
		2017: # 슈퍼드링크
			_time_pct_remove("rice", -20)
			_time_pct_remove("wheat", -20)
			_time_pct_remove("cabbage", -20)
			_time_pct_remove("grape", -20)
			_time_pct_remove("onion", -20)
			_time_pct_remove("corn", -20)
			_time_pct_remove("bean", -20)
			_time_pct_remove("pumpkin", -20)
			_time_pct_remove("tomato", -20)
			additional_move_speed -= 100
		2018: # 행운의 삽
			da_chance_rice -= 30
			da_chance_wheat -= 30
			da_chance_cabbage -= 30
			da_chance_grape -= 30
			da_chance_onion -= 30
			da_chance_corn -= 30
			da_chance_bean -= 30
			da_chance_pumpkin -= 30
			da_chance_tomato -= 30
		2019: # 비료 포대
			_pct_remove("fa_mult_all_plants", 40)
			decrease_move_speed -= 50
		2020: # 호박 마차
			sa_add_pumpkin -= 4
			sa_total_pumpkin = maxi(sa_total_pumpkin - 4, 0)
			_time_pct_remove("pumpkin", -20)
		2021: # 팝콘 기계
			da_increase_corn -= 2
			_pct_remove("fa_mult_corn", -10)
		2022: # 양배추 롤
			_pct_remove("fa_mult_cabbage", 150)
		_:
			push_error("등록되지 않은 Rare 아이템입니다: %d" % item_id)
			
func _apply_epic_item(item_id: int) -> void:
	match item_id:
		3001: # 마법이 깃든 잎 — 전체 작물 추가 수확 확률 + 60%, 아이템 보상 희귀도 Lv + 1
			da_chance_rice += 60
			da_chance_wheat += 60
			da_chance_cabbage += 60
			da_chance_grape += 60
			da_chance_onion += 60
			da_chance_corn += 60
			da_chance_bean += 60
			da_chance_pumpkin += 60
			da_chance_tomato += 60
			reward_level += 1
		3002: # 떡케이크 — 쌀 씨앗 + 2개, 쌀 가격 + 200%
			sa_add_rice += 2
			sa_total_rice += 2
			_pct_apply("fa_mult_rice", 200)
		3003: # 지푸라기 인형 — 밀 추가 수확 + 3개
			da_increase_wheat += 3
		3004: # 김치 — 양배추 성장시간 가속 + 30%, 양배추 가격 + 200%
			_time_pct("cabbage", -30)
			_pct_apply("fa_mult_cabbage", 200)
		3005: # 포도알 부자 — 포도 추가 수확 + 5개, 포도 가격 - 30%
			da_increase_grape += 5
			_pct_apply("fa_mult_grape", -30)
		3006: # 갑옷입은 양파 — 양파 가격 + 1000%, 양파 성장시간 증가 + 150%
			_pct_apply("fa_mult_onion", 1000)
			_time_pct("onion", 150)
		3007: # 흰수염 옥수수 — 옥수수 추가 수확 + 2개, 옥수수 가격 + 3 G
			da_increase_corn += 2
			fa_increase_corn += 3
		3008: # 너무많은 콩 — 콩 추가 수확 + 2개, 콩 성장시간 가속 + 5초
			da_increase_bean += 2
			_time_sec("bean", 5)
		3009: # 펌킨킹 — 호박 씨앗 + 1개, 호박 가격 + 300%
			sa_add_pumpkin += 1
			sa_total_pumpkin += 1
			_pct_apply("fa_mult_pumpkin", 300)
		3010: # 토 맛 토마토 — 토마토 성장시간 가속 + 30%, 토마토 추가 수확 + 2개
			_time_pct("tomato", -30)
			da_increase_tomato += 2
		3011: # 황금 쌀알 — 쌀 가격 + 400%, 쌀 성장시간 증가 + 20%
			_pct_apply("fa_mult_rice", 400)
			_time_pct("rice", 20)
		3012: # 농부의 일기장 — 모든 작물 씨앗 + 1개, 전체 작물 가격 + 10%
			sa_add_rice += 1
			sa_total_rice += 1
			sa_add_wheat += 1
			sa_total_wheat += 1
			sa_add_cabbage += 1
			sa_total_cabbage += 1
			sa_add_grape += 1
			sa_total_grape += 1
			sa_add_onion += 1
			sa_total_onion += 1
			sa_add_corn += 1
			sa_total_corn += 1
			sa_add_bean += 1
			sa_total_bean += 1
			sa_add_pumpkin += 1
			sa_total_pumpkin += 1
			sa_add_tomato += 1
			sa_total_tomato += 1
			_pct_apply("fa_mult_all_plants", 10)
		3013: # 하늘까지 콩나무 — 콩 추가 수확 + 5개, 콩 외 작물 성장시간 증가 + 20%
			da_increase_bean += 5
			_time_pct("rice", 20)
			_time_pct("wheat", 20)
			_time_pct("cabbage", 20)
			_time_pct("grape", 20)
			_time_pct("onion", 20)
			_time_pct("corn", 20)
			_time_pct("pumpkin", 20)
			_time_pct("tomato", 20)
		_:
			push_error("등록되지 않은 Epic 아이템입니다: %d" % item_id)
			
func _remove_epic_item(item_id: int) -> void:
	match item_id:
		3001: # 마법이 깃든 잎
			da_chance_rice -= 60
			da_chance_wheat -= 60
			da_chance_cabbage -= 60
			da_chance_grape -= 60
			da_chance_onion -= 60
			da_chance_corn -= 60
			da_chance_bean -= 60
			da_chance_pumpkin -= 60
			da_chance_tomato -= 60
			reward_level -= 1
		3002: # 떡케이크
			sa_add_rice -= 2
			sa_total_rice = maxi(sa_total_rice - 2, 0)
			_pct_remove("fa_mult_rice", 200)
		3003: # 지푸라기 인형
			da_increase_wheat -= 3
		3004: # 김치
			_time_pct_remove("cabbage", -30)
			_pct_remove("fa_mult_cabbage", 200)
		3005: # 포도알 부자
			da_increase_grape -= 5
			_pct_remove("fa_mult_grape", -30)
		3006: # 갑옷입은 양파
			_pct_remove("fa_mult_onion", 1000)
			_time_pct_remove("onion", 150)
		3007: # 흰수염 옥수수
			da_increase_corn -= 2
			fa_increase_corn -= 3
		3008: # 너무많은 콩
			da_increase_bean -= 2
			_time_sec("bean", -5)
		3009: # 펌킨킹
			sa_add_pumpkin -= 1
			sa_total_pumpkin = maxi(sa_total_pumpkin - 1, 0)
			_pct_remove("fa_mult_pumpkin", 300)
		3010: # 토 맛 토마토
			_time_pct_remove("tomato", -30)
			da_increase_tomato -= 2
		3011: # 황금 쌀알
			_pct_remove("fa_mult_rice", 400)
			_time_pct_remove("rice", 20)
		3012: # 농부의 일기장
			sa_add_rice -= 1
			sa_total_rice = maxi(sa_total_rice - 1, 0)
			sa_add_wheat -= 1
			sa_total_wheat = maxi(sa_total_wheat - 1, 0)
			sa_add_cabbage -= 1
			sa_total_cabbage = maxi(sa_total_cabbage - 1, 0)
			sa_add_grape -= 1
			sa_total_grape = maxi(sa_total_grape - 1, 0)
			sa_add_onion -= 1
			sa_total_onion = maxi(sa_total_onion - 1, 0)
			sa_add_corn -= 1
			sa_total_corn = maxi(sa_total_corn - 1, 0)
			sa_add_bean -= 1
			sa_total_bean = maxi(sa_total_bean - 1, 0)
			sa_add_pumpkin -= 1
			sa_total_pumpkin = maxi(sa_total_pumpkin - 1, 0)
			sa_add_tomato -= 1
			sa_total_tomato = maxi(sa_total_tomato - 1, 0)
			_pct_remove("fa_mult_all_plants", 10)
		3013: # 하늘까지 콩나무
			da_increase_bean -= 5
			_time_pct_remove("rice", 20)
			_time_pct_remove("wheat", 20)
			_time_pct_remove("cabbage", 20)
			_time_pct_remove("grape", 20)
			_time_pct_remove("onion", 20)
			_time_pct_remove("corn", 20)
			_time_pct_remove("pumpkin", 20)
			_time_pct_remove("tomato", 20)
		_:
			push_error("등록되지 않은 Epic 아이템입니다: %d" % item_id)
			
func _apply_unique_item(item_id: int) -> void:
	match item_id:
		4001: # 이기적인 양파 — 양파 가격 + 1000%, 다른 작물 가격 - 30%
			_pct_apply("fa_mult_onion", 1000)
			_pct_apply("fa_mult_rice", -30)
			_pct_apply("fa_mult_wheat", -30)
			_pct_apply("fa_mult_cabbage", -30)
			_pct_apply("fa_mult_grape", -30)
			_pct_apply("fa_mult_corn", -30)
			_pct_apply("fa_mult_bean", -30)
			_pct_apply("fa_mult_pumpkin", -30)
			_pct_apply("fa_mult_tomato", -30)
		4002: # 왕관 쓴 호박 — 호박 가격 + 900%, 호박 외 작물 씨앗 - 1개
			_pct_apply("fa_mult_pumpkin", 900)
			sa_add_rice -= 1
			sa_total_rice = maxi(sa_total_rice - 1, 0)
			sa_add_wheat -= 1
			sa_total_wheat = maxi(sa_total_wheat - 1, 0)
			sa_add_cabbage -= 1
			sa_total_cabbage = maxi(sa_total_cabbage - 1, 0)
			sa_add_grape -= 1
			sa_total_grape = maxi(sa_total_grape - 1, 0)
			sa_add_onion -= 1
			sa_total_onion = maxi(sa_total_onion - 1, 0)
			sa_add_corn -= 1
			sa_total_corn = maxi(sa_total_corn - 1, 0)
			sa_add_bean -= 1
			sa_total_bean = maxi(sa_total_bean - 1, 0)
			sa_add_tomato -= 1
			sa_total_tomato = maxi(sa_total_tomato - 1, 0)
		4003: # 토마토 군단장 — 토마토 씨앗 + 10개, 토마토 가격 + 150%, 토마토 외 작물 가격 - 25%
			sa_add_tomato += 10
			sa_total_tomato += 10
			_pct_apply("fa_mult_tomato", 150)
			_pct_apply("fa_mult_rice", -25)
			_pct_apply("fa_mult_wheat", -25)
			_pct_apply("fa_mult_cabbage", -25)
			_pct_apply("fa_mult_grape", -25)
			_pct_apply("fa_mult_onion", -25)
			_pct_apply("fa_mult_corn", -25)
			_pct_apply("fa_mult_bean", -25)
			_pct_apply("fa_mult_pumpkin", -25)
		_:
			push_error("등록되지 않은 Unique 아이템입니다: %d" % item_id)


func _remove_unique_item(item_id: int) -> void:
	match item_id:
		4001: # 이기적인 양파
			_pct_remove("fa_mult_onion", 1000)
			_pct_remove("fa_mult_rice", -30)
			_pct_remove("fa_mult_wheat", -30)
			_pct_remove("fa_mult_cabbage", -30)
			_pct_remove("fa_mult_grape", -30)
			_pct_remove("fa_mult_corn", -30)
			_pct_remove("fa_mult_bean", -30)
			_pct_remove("fa_mult_pumpkin", -30)
			_pct_remove("fa_mult_tomato", -30)
		4002: # 왕관 쓴 호박
			_pct_remove("fa_mult_pumpkin", 900)
			sa_add_rice += 1
			sa_total_rice += 1
			sa_add_wheat += 1
			sa_total_wheat += 1
			sa_add_cabbage += 1
			sa_total_cabbage += 1
			sa_add_grape += 1
			sa_total_grape += 1
			sa_add_onion += 1
			sa_total_onion += 1
			sa_add_corn += 1
			sa_total_corn += 1
			sa_add_bean += 1
			sa_total_bean += 1
			sa_add_tomato += 1
			sa_total_tomato += 1
		4003: # 토마토 군단장
			sa_add_tomato -= 10
			sa_total_tomato = maxi(sa_total_tomato - 10, 0)
			_pct_remove("fa_mult_tomato", 150)
			_pct_remove("fa_mult_rice", -25)
			_pct_remove("fa_mult_wheat", -25)
			_pct_remove("fa_mult_cabbage", -25)
			_pct_remove("fa_mult_grape", -25)
			_pct_remove("fa_mult_onion", -25)
			_pct_remove("fa_mult_corn", -25)
			_pct_remove("fa_mult_bean", -25)
			_pct_remove("fa_mult_pumpkin", -25)
		_:
			push_error("등록되지 않은 Unique 아이템입니다: %d" % item_id)
	
	
	
	



var item_database: Dictionary = {} # item_id -> ItemResource
const PLACEHOLDER_ITEM_ICON: Texture2D = preload("res://Assets/images/item icons/ex tool 2.png")

func _load_all_items() -> void:
	item_database.clear()

	for res in ItemRegistry.ALL:
		if res is ItemResource:
			if item_database.has(res.item_id):
				push_error("아이템 ID가 중복되었습니다: %d" % res.item_id)
			# 아이콘이 비어 있는 아이템은 임시 아이콘으로 채운다 (정식 아이콘이 나오면 .tres에 지정만 하면 됨)
			if res.icon == null:
				res.icon = PLACEHOLDER_ITEM_ICON
			item_database[res.item_id] = res
		else:
			push_error("ItemResource가 아닌 항목이 명단에 있습니다.")

	print("아이템 로드 완료: %d개" % item_database.size())

func get_item_by_id(item_id: int) -> ItemResource:
	if not item_database.has(item_id):
		push_error("존재하지 않는 아이템 ID입니다: %d" % item_id)
		return null

	return item_database[item_id]
func money_get_label(money):
	var money_label = preload("res://scene/money_get_label.tscn").instantiate()
	add_child(money_label)
var item_inventory: Array = []

func format_time(total_seconds: int) -> String:
	var hours = total_seconds / 3600
	var minutes = (total_seconds % 3600) / 60
	var seconds = total_seconds % 60
	
	if hours > 0:
		return "%d시간 %02d분 %02d초" % [hours, minutes, seconds]
	elif minutes > 0:
		return "%02d분 %02d초" % [minutes, seconds]
	else:
		return "%02d초" % [seconds]


func reset_for_new_game() -> void:
	# 게임 결과 / 진행
	play_time = 0
	total_plants = 0
	total_gold = 0
	crop_gold.clear()
	current_gold = 0
	current_ticket = 0
	reward_level = 0
	current_round = 1
	round_clear = false

	# 이동 속도
	additional_move_speed = 0
	decrease_move_speed = 0
	total_move_speed = 0

	# 골드 보너스
	bonus_gold = 0
	bonus_gold_percent = 0

	# 드랍 범위
	drop_item_distance_increase = 0
	drop_item_distance_decrease = 0
	drop_item_distance_total = 0

	# 전체 작물 공용
	gt_reduce_all_plants = 0
	gt_increase_all_plants = 0
	_reset_multipliers()
	da_add_all = 0
	item_reward_chance = 1

	# 인벤토리 / 필드
	item_inventory.clear()
	occupied_fields.clear()
	synergy_levels.clear()

	# 작물별 스탯 초기화
	_reset_all_crop_stats()
	apply_start_item()

	# 스킬 트리: 특성은 판마다 처음부터 (크리스탈은 그대로)
	skills.clear()
	_mastery_applied.clear()
	reroll_bonus = 0
	skill_harvest_count = 0
	skill_rain_left = 0.0
	skill_freeze_left = 0.0
	skill_rice_boost_left = 0.0
	skill_rain_day = 0
	skill_freeze_day = 0
	_crystal_awarded = false
	clock_hour = 8
	clock_minute = 0

## 시작 아이템 효과 (준비 화면에서 고른 것)
func apply_start_item() -> void:
	# 잠긴 캐릭터로는 시작하지 않음 (준비 화면에서 잠긴 것은 적용 버튼이 꺼져 있음)
	if not is_start_item_unlocked(start_item):
		start_item = 1
	match start_item:
		2: # 버섯가죽 가방 — 모든 모종 +1개
			for c in ["rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]:
				set("sa_add_" + c, get("sa_add_" + c) + 1)
				set("sa_total_" + c, get("sa_total_" + c) + 1)




func _reset_all_crop_stats() -> void:
	var crops = ["rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]
	for c in crops:
		set("da_chance_" + c, 0)
		set("da_increase_" + c, 0)
		set("gt_reduce_" + c, 0)
		set("gt_increase_" + c, 0)
		set("fa_increase_" + c, 0)
		set("fa_reduce_" + c, 0)
		set("sa_add_" + c, 0)
		set("sa_total_" + c, 2)

	# bgt 계열이 있는 작물만 별도 처리
	var bgt_crops = ["grape", "corn", "bean", "tomato"]
	for c in bgt_crops:
		set("bgt_reduce_" + c, 0)
		set("bgt_increase_" + c, 0)
	stat_refresh()

signal cry_signal
func cry():
	cry_signal.emit()

signal skin_change_signal
func skin_change():
	skin_change_signal.emit()

signal skin_change_finishignal
func skin_change_finish():
	skin_change_finishignal.emit()


## ---------- 시작 아이템 (캐릭터) ----------
## 준비 화면 선반에서 고름. 3~12번은 기획 초안(docs/design/ending_unlock_endless.md 3절) 캐릭터로, 확정 전이라 잠금 + 글만 있음
## 스킨: start_item_list 의 SpriteFrames 경로. 전용 스킨이 오면 여기 경로만 바꾸면 됨 (지금 3~12번은 기본 스킨 normal.tres 임시)
const START_SKIN_PLACEHOLDER := "res://resource/start item/normal.tres"
var start_item_list: Dictionary = {
	1: "res://resource/start item/normal.tres",
	2: "res://resource/start item/start item 1.tres",
	3: START_SKIN_PLACEHOLDER,
	4: START_SKIN_PLACEHOLDER,
	5: START_SKIN_PLACEHOLDER,
	6: START_SKIN_PLACEHOLDER,
	7: START_SKIN_PLACEHOLDER,
	8: START_SKIN_PLACEHOLDER,
	9: START_SKIN_PLACEHOLDER,
	10: START_SKIN_PLACEHOLDER,
	11: START_SKIN_PLACEHOLDER,
	12: START_SKIN_PLACEHOLDER,
}

var start_item_name: Dictionary = {
	1: "아이템 없음",
	2: "버섯가죽 가방",
	3: "벼농사꾼",
	4: "양배추 요정",
	5: "포도 도둑",
	6: "호박 대장",
	7: "콩 박사",
	8: "달리기 선수",
	9: "도박꾼",
	10: "무소유",
	11: "베테랑 농부",
	12: "오버파머",
}

## 준비 화면 가운데 아래 패널에 보이는 효과 글. 실제 효과는 apply_start_item() (3~12번은 아직 효과 없음, 기획 확인 후)
var start_item_effect: Dictionary = {
	1: "효과 없음",
	2: "모든 모종 +1",
	3: "쌀 씨앗 +3, 쌀 가격 +20% / 양배추·포도 씨앗 0개",
	4: "양배추 성장시간 -30% / 호박·쌀 씨앗 0개",
	5: "포도 씨앗 +4 / 포도 가격 -20%",
	6: "호박 씨앗 +1, 호박 가격 +50% / 다른 작물 성장시간 +15%",
	7: "콩 추가 수확 +1, 콩 씨앗 +2 / 이동속도 -50",
	8: "이동속도 +150, 드랍 거리 +100 / 모든 작물 가격 -10%",
	9: "아이템 보상 희귀도 Lv +3 / 새로고침 0회",
	10: "아이템 5개 이하인 동안 모든 가격 +60%",
	11: "모든 작물 씨앗 +1 / 목표 금액 +20%",
	12: "보상 선택지 +1 / 시작 씨앗 모두 1개",
}

## 해금 조건 글 (잠긴 것만). 여기 없는 번호는 처음부터 열림
var start_item_unlock_text: Dictionary = {
	3: "한 판에 쌀 60개 수확",
	4: "한 판에 양배추 80개 수확",
	5: "한 판에 포도 100개 수확",
	6: "한 판에 호박 25개 수확",
	7: "한 판에 콩 150개 수확",
	8: "이동속도 700 이상 달성",
	9: "유니크 아이템 1개 획득",
	10: "아이템 5개 이하로 7일차 도달",
	11: "15일차 클리어",
	12: "무한 모드 25일차 도달",
}
## 해금된 시작 아이템 번호 (user://save.cfg). 해금 판정은 F5 확정 후 unlock_start_item() 으로
var unlocked_start_items: Array = []

func is_start_item_unlocked(id: int) -> bool:
	return not start_item_unlock_text.has(id) or unlocked_start_items.has(id)

func unlock_start_item(id: int) -> void:
	if not unlocked_start_items.has(id):
		unlocked_start_items.append(id)
		save_progress()

var start_item = 1
signal start_item_change_signal
func start_item_change():

	start_item_change_signal.emit()

# 1 버튼 누름 
# 2 신호를 받고 현재 착용 넘버를 바꿈
# 3 캐릭터에서 스킨 변경


## ================= 크리스탈 스킬 트리 (docs/design/skill_tree.md) =================
## 예산형: 보유 크리스탈은 줄지 않고, 판마다 전부를 예산으로 특성을 찍는다
## 특성은 확정할 때만 효과가 생기고, 판이 새로 시작되면(reset_for_new_game) 처음부터
var skills: Array = []                 # 이번 판에 확정한 특성 id (SkillList.NODES)
var _mastery_applied: Dictionary = {}  # 방향 번호 -> 지금 적용된 숙련 % (다시 계산할 때 되돌리려고)
var reroll_bonus: int = 0              # 보상 새로고침 추가 횟수
var skill_harvest_count: int = 0       # 럭키 세븐용 수확 횟수
var skill_rain_left: float = 0.0       # 단비 남은 초
var skill_freeze_left: float = 0.0     # 시간 멈춰! 남은 초
var skill_rice_boost_left: float = 0.0 # 밥심 남은 초
var skill_rain_day: int = 0            # 단비를 쓴 날 (하루 1번)
var skill_freeze_day: int = 0          # 시간 멈춰!를 쓴 날
var clock_hour: int = 8                # 지금 게임 시각 (canvas_modulate.gd 가 넣어줌)
var clock_minute: int = 0
var _crystal_awarded := false
signal skills_changed
signal skill_toast(text: String)       # 화면 위쪽 짧은 알림 (GlobalCanvas 가 띄움)

const SKILL_CROPS := ["rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]
const SKILL_REGROW := ["grape", "corn", "bean", "tomato"]
const MORNING_END_HOUR := 10   # 아침 = 8시 ~ 10시
const DUSK_START_HOUR := 16    # 해질녘 = 16시 ~ 18시

func has_skill(id: String) -> bool:
	return skills.has(id)

func skill_cost_sum(list: Array) -> int:
	var n := 0
	for id in list:
		n += SkillList.cost_of(id)
	return n

## 이 목록에서 쓰고 있는 방향 번호들
func skill_dirs(list: Array) -> Array:
	var out: Array = []
	for id in list:
		var d: int = SkillList.get_data(id)["dir"]
		if not out.has(d):
			out.append(d)
	return out

## 한 방향 숙련 % (그 방향에 찍은 칸 수로)
func skill_mastery(dir: int, list: Array = skills) -> int:
	var n := 0
	for id in list:
		if SkillList.get_data(id)["dir"] == dir:
			n += 1
	return SkillList.MASTERY[mini(n, 5)]

## 행운: 확률로 터지는 효과 전부에 곱하는 값
func luck_mult() -> float:
	var m := 1.0 + skill_mastery(3) / 100.0
	if has_skill("l5a"):
		m *= 2.0
	return m

## 특성 확률 굴리기 (pct = %, 행운 배율 적용)
func skill_roll(pct: float) -> bool:
	return randf() * 100.0 < pct * luck_mult()

func is_morning() -> bool:
	return clock_hour < MORNING_END_HOUR

func is_dusk() -> bool:
	return clock_hour >= DUSK_START_HOUR

## 지금 모든 작물에 걸리는 성장 배율 (해질녘 스퍼트, 단비)
func skill_grow_mult() -> float:
	var m := 1.0
	if has_skill("g4a") and is_dusk():
		m *= 2.0
	if skill_rain_left > 0.0:
		m *= 4.0
	return m

## 확정: 새로 찍은 칸들을 이번 판 특성에 넣고 효과 적용 (되돌릴 수 없음)
func confirm_skills(new_ids: Array) -> void:
	for id in new_ids:
		if skills.has(id):
			continue
		skills.append(id)
		apply_skill(id)
	_refresh_mastery()
	stat_refresh()
	notify_field_changed()
	skills_changed.emit()

## 특성 숫자 효과 (아이템 apply_item 과 같은 방식). 나머지 특성은 has_skill 로 그때그때 확인
func apply_skill(id: String) -> void:
	match id:
		"g1": # 새싹 — 전체 성장시간 가속 +5%
			for c in SKILL_CROPS:
				_time_pct(c, -5)
		"g2a": # 지지대 — 다시 열리는 속도 +15%
			for c in SKILL_REGROW:
				_pct_apply("bgt_mult_" + c, -15)
		"g4c": # 느긋한 농부 — 쌀·밀·호박 +25%
			for c in ["rice", "wheat", "pumpkin"]:
				_pct_apply("gt_mult_" + c, -25)
		"h1": # 풍년 기원 — 추가 수확 확률 +5%
			for c in SKILL_CROPS:
				set("da_chance_" + c, get("da_chance_" + c) + 5)
		"h3": # 넉넉한 손 — 추가 수확 +1
			da_add_all += 1
		"t1": # 흥정 — 가격 +5%
			_pct_apply("fa_mult_all_plants", 5)
		"t2a": # 단골 가게 — 기본 가격 +1
			for c in SKILL_CROPS:
				set("fa_increase_" + c, get("fa_increase_" + c) + 1)
		"t2b": # 명품 농산물 — 쌀·호박 +20%
			for c in ["rice", "pumpkin"]:
				_pct_apply("fa_mult_" + c, 20)
		"f1": # 가벼운 발 — 이동속도 +30
			additional_move_speed += 30
		"f3": # 넉넉한 주머니 — 모든 모종 +2
			for c in SKILL_CROPS:
				set("sa_add_" + c, get("sa_add_" + c) + 2)
				set("sa_total_" + c, get("sa_total_" + c) + 2)
		"l1": # 네잎클로버 — 새로고침 +1
			reroll_bonus += 1
		"l2a": # 반짝이는 눈 — 희귀도 Lv +1
			reward_level += 1
		"l4a": # 황금 손 — 희귀도 Lv +2
			reward_level += 2

## 숙련 보너스 다시 계산 (성장·풍작·장사·농부는 스탯에 넣고, 행운·밭은 쓰는 곳에서 skill_mastery 로 계산)
func _refresh_mastery() -> void:
	for dir in [0, 1, 2, 5]:
		var old: int = _mastery_applied.get(dir, 0)
		var now: int = skill_mastery(dir)
		if old == now:
			continue
		match dir:
			0:
				for c in SKILL_CROPS:
					_time_pct_remove(c, -old)
					_time_pct(c, -now)
			1:
				for c in SKILL_CROPS:
					set("da_chance_" + c, get("da_chance_" + c) + now - old)
			2:
				_pct_remove("fa_mult_all_plants", old)
				_pct_apply("fa_mult_all_plants", now)
			5:
				_pct_remove("move_mult", old)
				_pct_apply("move_mult", now)
		_mastery_applied[dir] = now

## 판이 끝날 때(게임 오버·올 클리어) 도달한 일차만큼 크리스탈을 준다. 한 판에 한 번만
func award_crystals() -> int:
	if _crystal_awarded:
		return 0
	_crystal_awarded = true
	var n: int = current_round
	crystal += n
	save_progress()
	skill_toast.emit("크리스탈 +%d  (보유 %d)" % [n, crystal])
	return n

## 저금통·복리: 목표를 내고 남은 골드에 이자. 받은 골드를 돌려줌
func skill_night_interest() -> int:
	if not has_skill("t3"):
		return 0
	var rate := 0.10 if has_skill("t5b") else 0.05
	var cap := 0.40 if has_skill("t5b") else 0.15
	var n := int(minf(maxf(current_gold, 0) * rate, get_clear_requirement(current_round) * cap))
	if n > 0:
		add_gold(n)
		skill_toast.emit("저금통 이자 +%s G" % format_with_commas(n))
	return n

## 행운의 동전: 앞면 +20% / 뒷면 -10% (남은 골드 기준). 앞면 확률 50% × 행운 (최대 75%)
func skill_coin_flip() -> int:
	var heads := randf() * 100.0 < minf(50.0 * luck_mult(), 75.0)
	var n := int(maxf(current_gold, 0) * (0.2 if heads else 0.1))
	if heads:
		add_gold(n)
		return n
	spend_gold(n)
	return -n

