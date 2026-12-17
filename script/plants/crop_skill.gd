class_name CropSkill
## 스킬 트리 특성이 작물에 주는 효과 (docs/design/skill_tree.md). 작물 스크립트 9개가 같이 쓴다
## - speed(): 성장 배율 (해질녘 스퍼트, 단비, 아침 이슬)
## - drops(): 수확물 떨어뜨리기 (원래 _harvest 의 for 문). 팝콘·김치·거대 호박·황금 작물·금화·럭키 세븐
## - after_harvest(): 수확 뒤 효과 (회오리, 호박 마차, 눈물 바람, 토마토 축제, 이모작 등). 밭 기능은 field.gd

const ITEM_SCENES := {
	"rice": preload("res://scene/plants/plants_item/rice_item.tscn"),
	"wheat": preload("res://scene/plants/plants_item/wheat_item.tscn"),
	"cabbage": preload("res://scene/plants/plants_item/cabbage_item.tscn"),
	"grape": preload("res://scene/plants/plants_item/grape_item.tscn"),
	"onion": preload("res://scene/plants/plants_item/onion_item.tscn"),
	"corn": preload("res://scene/plants/plants_item/corn_item.tscn"),
	"bean": preload("res://scene/plants/plants_item/bean_item.tscn"),
	"pumpkin": preload("res://scene/plants/plants_item/pumpkin_item.tscn"),
	"tomato": preload("res://scene/plants/plants_item/tomato_item.tscn"),
}
const COIN_ICON := preload("res://Assets/images/UI icons/coin.png")
# 특별 수확물 모양 (임시: 원래 수확물에 색·크기만 바꿈. 전용 그림이 생기면 "icon" 으로 교체)
const POPCORN := {"tint": Color(1.6, 1.55, 1.25), "scale": 0.7}
const KIMCHI := {"tint": Color(1.5, 0.55, 0.45)}
const GIANT := {"scale": 2.0}
const GOLDEN_TINT := Color(1.7, 1.35, 0.35)
const TEXT_GOLD := Color(1.0, 0.82, 0.2)

## 성장 배율 (작물 _process 에서 delta 에 곱함)
static func speed(plant: Node) -> float:
	return Global.skill_grow_mult() * float(plant.get_meta("skill_speed", 1.0)) * Global.game_speed

## 지금 수확할 수 있나 (수확 판정이 켜져 있나)
static func is_ripe(plant: Node) -> bool:
	var cs: CollisionShape2D = plant.get_node_or_null("Area2D/CollisionShape2D")
	return cs != null and not cs.disabled

## 다 자랐나 (호박은 끝까지 자란 7단계, 다시 열리는 작물은 열매가 다 익었을 때)
static func is_full(plant: Node) -> bool:
	if plant.crop_id == 8:
		return plant.plants_level >= 7
	if "fruit_level" in plant:
		return not plant.is_bgt and plant.fruit_level >= 3
	return plant.plants_level >= 4

## 수확물 떨어뜨리기
static func drops(plant: Node, crop: String) -> void:
	var count: int = Global.da_amount_cul(crop) + Global.synergy_bonus_count(plant.syn)
	var price: float = plant.syn["price"] * float(plant.get_meta("price_scale", 1.0))
	var ripe_t: float = plant.get_meta("ripe_time", 0.0)
	# 완숙: 다 익고 오래 둘수록 비싸짐
	if (crop == "tomato" or crop == "grape") and Global.has_skill("g4b"):
		price *= 1.0 + minf(0.6, floorf(ripe_t / 5.0) * 0.1)
	# 포도주 숙성: 다시 열릴 때마다 +10%
	if crop == "grape" and Global.has_skill("t4b"):
		price *= 1.0 + minf(0.6, 0.1 * int(plant.get_meta("regrow_count", 0)))
	# 럭키 세븐: 7번째 수확마다 ×7
	if Global.has_skill("l4c"):
		Global.skill_harvest_count += 1
		if Global.skill_harvest_count % 7 == 0:
			price *= 7.0
			float_text(plant, "럭키 세븐! ×7", TEXT_GOLD)

	for i in count:
		var p := price
		var look := {}
		var n := 1
		if i == 0:
			if crop == "cabbage" and Global.has_skill("t4a") and Global.is_dusk():
				p *= 4.0
				look = KIMCHI.duplicate()
				float_text(plant, "김치!", Color(1, 0.5, 0.45))
			elif crop == "pumpkin" and Global.has_skill("t4c") and Global.skill_roll(5):
				p *= 10.0
				look = GIANT.duplicate()
				float_text(plant, "거대 호박!", TEXT_GOLD)
		elif crop == "corn" and Global.has_skill("h2a"):
			look = POPCORN.duplicate()
			n = 3
			float_text(plant, "펑!", Color.WHITE)
		if Global.has_skill("t5a") and Global.skill_roll(2):
			p *= 10.0
			look["tint"] = GOLDEN_TINT
			float_text(plant, "황금 작물!", TEXT_GOLD)
		spawn(plant, crop, p, look, n)

	# 잭의 콩나무: 금화 10개 (1개 = 콩 가격 ×5)
	if crop == "bean" and Global.has_skill("l2b") and Global.skill_roll(3):
		spawn(plant, "bean", 5.0, {"icon": COIN_ICON}, 10)
		float_text(plant, "잭의 콩나무!", TEXT_GOLD)

## 수확물 n개 만들기. look: icon(그림 바꾸기) / tint(색) / scale(크기)
static func spawn(plant: Node, crop: String, price_mult: float, look: Dictionary, n: int) -> void:
	# 수확물을 둘 곳: "crop_drop_parent" 그룹 노드(튜토리얼 복도), 없으면 게임 화면의 actual field
	# (예전엔 10번째 자식으로 찾았는데, 해·달 레이어가 끼면서 순서가 밀려 이름으로 찾음)
	var parent: Node = plant.get_tree().get_first_node_in_group("crop_drop_parent")
	if parent == null:
		parent = plant.get_tree().current_scene.get_node_or_null("actual field")
	if parent == null:
		parent = plant.get_tree().current_scene.get_child(9)
	var pos := Vector2(plant.grid_pos.x * 128 + 64, plant.grid_pos.y * 128 + 30)
	for k in n:
		var item: Node = ITEM_SCENES[crop].instantiate()
		item.set("spawn_position", pos)
		item.set("price_mult", price_mult)
		if item.has_method("pumpkin_level_set"):
			item.pumpkin_level_set(plant.plants_level)
		if not look.is_empty():
			_dress(item, look)
		# 수확은 물리 콜백(영역 닿음) 안에서 일어나므로 지연 추가 ("flushing queries" 오류 방지)
		parent.add_child.call_deferred(item)

static func _dress(item: Node, look: Dictionary) -> void:
	var spr: AnimatedSprite2D = item.get_node_or_null("AnimatedSprite2D")
	if spr == null:
		return
	if look.has("icon"):
		var t: Texture2D = look["icon"]
		var s := Sprite2D.new()
		s.texture = t
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * (7.0 / t.get_width())
		spr.add_child(s)
		spr.self_modulate.a = 0.0  # 원래 그림만 숨김 (자식 그림은 보임)
	if look.has("tint"):
		spr.modulate = look["tint"]
	if look.has("scale"):
		spr.scale *= float(look["scale"])

## 수확 뒤 효과. 작물 _harvest 끝(칸을 비우기 전)에 부른다
static func after_harvest(plant: Node, crop: String) -> void:
	PickupFeel.harvest_burst(plant)   # 흙·풀 조각 튀기 (script/pickup_feel.gd)
	var field: Node = plant.get_tree().get_first_node_in_group("farm_field")
	var pos: Vector2i = plant.grid_pos
	plant.set_meta("ripe_time", 0.0)
	match crop:
		"rice":
			if Global.has_skill("f2a"):  # 밥심
				Global.skill_rice_boost_left = 5.0
		"wheat":
			if Global.has_skill("h4a") and field:  # 회오리
				field.harvest_near(pos, 2)
		"onion":
			if Global.has_skill("p2b") and field:  # 눈물 바람
				field.pull_around(pos, 3.0, false)
				float_text(plant, "매워!", Color(0.6, 0.85, 1.0))
		"tomato":
			if Global.has_skill("p4a") and field:  # 토마토 축제
				field.pull_around(pos, 2.0, true)
				float_text(plant, "퍽!", Color(1, 0.45, 0.4))
		"bean":
			if Global.has_skill("h4b") and Global.skill_roll(10):  # 콩 심은 데 콩 난다
				Global.add_sa(7, 1)
				float_text(plant, "콩 모종 +1", Color(0.7, 1, 0.6))
		"pumpkin":
			if Global.has_skill("h5b") and field:  # 호박 마차
				field.pumpkin_cart(pos.y)
		"grape":
			plant.set_meta("regrow_count", int(plant.get_meta("regrow_count", 0)) + 1)
			if Global.has_skill("p2a") and field and Global.skill_roll(15):  # 넝쿨손
				field.grow_vine(pos)
	# 이모작: 한 번 수확하면 사라지는 작물만
	if not Global.SKILL_REGROW.has(crop) and field and Global.has_skill("h4c") \
			and not plant.get_meta("keep", false) and Global.skill_roll(20):
		field.auto_plant(pos, plant.crop_id)
		float_text(plant, "이모작!", Color(0.7, 1, 0.6))

## 수확시간 당기기 (눈물 바람, 토마토 축제)
static func pull(plant: Node, sec: float) -> void:
	if is_ripe(plant):
		return
	if "is_bgt" in plant and not plant.is_bgt:
		plant.current_bgt -= sec
	else:
		plant.base_grow_time -= sec
	if plant.has_method("plants_grow_tween"):
		plant.plants_grow_tween()

## 작물 위에 잠깐 떠오르는 글씨
static func float_text(plant: Node, text: String, color: Color) -> void:
	var parent: Node = plant.get_parent()
	if parent == null:
		return
	var l := UIFactory.label(text, 34, color, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(320, 50)
	l.position = plant.position + Vector2(-160, -150 - 32)  # 32 = field.gd SORT_OFFSET (y 정렬 기준점을 밑동으로 내린 만큼)
	l.z_as_relative = false
	l.z_index = 50
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 60, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	t.tween_callback(l.queue_free)
