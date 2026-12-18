class_name PickupFeel
extends RefCounted
## 수확·줍기 손맛 (17번). 새 그림·새 소리 없이 기존 것만 씀
## - 수확: 흙·풀 조각이 튐 (CropSkill.after_harvest 가 부름)
## - 줍기: 연속으로 주우면 소리가 점점 높아짐 (콤보), "+N G" 글자가 톡 커졌다 줄며 올라감,
##         동전이 화면 왼쪽 아래 골드 칸으로 날아가고, 도착하면 동전·골드 글자가 통통
## - 골드 숫자는 한 번에 안 바뀌고 빠르게 올라감 (ui_layer.gd gold_changed)
## - 라운드 끝: 밭에 남은 수확물이 캐릭터에게 촤라락 빨려 들어감 (vacuum, ui_layer.gd round_check 가 부름)
## on = false 로 끄면 원래대로 (비교 캡처용)

static var on := true

const COMBO_GAP_MS := 700        # 이 시간 안에 또 주우면 콤보
const COMBO_MAX := 10
const COMBO_PITCH_STEP := 0.06   # 콤보 하나마다 소리 높이 (10콤보 = 1.6배)
const COIN_FLY_SEC := 0.45
const BIG_GOLD := 100            # 이 이상이면 "+N G" 글자를 금색으로
const GOLD_COLOR := Color("ffd75e")
const SOIL_COLORS := [Color("8a5a3c"), Color("b6e36a"), Color("6b4430")]  # 흙·풀 (밭 그림 색)

const VACUUM_GAP := 0.03         # 수확물끼리 출발 간격 (가까운 것부터)
const VACUUM_GAP_TOTAL := 0.9    # 출발 간격 합의 최대 (많으면 간격을 좁힘)
const VACUUM_FLY_MIN := 0.35     # 날아가는 시간 (멀수록 길게)
const VACUUM_FLY_MAX := 0.6
const VACUUM_SWIRL := 0.35       # 휘는 정도 (거리 대비 옆으로 벌어짐)

static var _combo := 0
static var _last_ms := -100000

## 줍는 소리 높이. 연속으로 주우면 올라감
static func next_pitch() -> float:
	if not on:
		return 1.0 + randf_range(-0.15, 0.15)
	var now := Time.get_ticks_msec()
	_combo = mini(_combo + 1, COMBO_MAX) if now - _last_ms < COMBO_GAP_MS else 0
	_last_ms = now
	return 1.0 + _combo * COMBO_PITCH_STEP + randf_range(-0.02, 0.02)

## 수확물을 주웠을 때 (각 *_item.gd 의 money_get_anim 이 부름)
static func money_label(label: Label, money: int) -> void:
	label.visible = true
	label.text = "+ " + str(Global.format_num_custom(money)) + " G"
	var target_y := label.position.y - 80
	var tween := label.create_tween()
	var alpha_tween := label.create_tween()
	if on:
		label.pivot_offset = label.size / 2
		if money >= BIG_GOLD:
			label.self_modulate = GOLD_COLOR
		label.scale = Vector2(1.6, 1.6)
		alpha_tween.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_fly_coin(label.get_parent())
	tween.tween_property(label, "position:y", target_y, 1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	alpha_tween.parallel().tween_property(label, "modulate", Color(1, 1, 1, 0), 0.5).set_delay(0.5)

## 동전 하나가 주운 자리에서 골드 칸 동전으로 휘어 날아감
static func _fly_coin(item: Node) -> void:
	var hud_coin := item.get_tree().get_first_node_in_group("hud_coin") as AnimatedSprite2D
	if hud_coin == null or not (item is CanvasItem):
		return
	var layer := hud_coin.get_parent()
	var from: Vector2 = (item as CanvasItem).get_global_transform_with_canvas().origin
	var to: Vector2 = hud_coin.global_position
	var coin := Sprite2D.new()
	coin.texture = hud_coin.sprite_frames.get_frame_texture(hud_coin.animation, 0)
	coin.scale = hud_coin.scale
	coin.position = from
	layer.add_child(coin)
	# 위로 살짝 솟았다가 골드 칸으로 (2차 베지어)
	var mid := Vector2(lerpf(from.x, to.x, 0.3), minf(from.y, to.y) - 160)
	var tween := coin.create_tween()
	tween.tween_method(func(t: float):
		coin.position = from.lerp(mid, t).lerp(mid.lerp(to, t), t)
	, 0.0, 1.0, COIN_FLY_SEC).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func():
		coin.queue_free()
		_bump(hud_coin)
	)

## 골드 칸 동전 통통
static func _bump(node: Node2D) -> void:
	if node.has_meta("bump_tween"):
		var old: Tween = node.get_meta("bump_tween")
		if old and old.is_valid():
			old.kill()
	node.scale = Vector2(8, 8)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(10, 10), 0.05)
	tw.tween_property(node, "scale", Vector2(8, 8), 0.1)
	node.set_meta("bump_tween", tw)

## 수확할 때 흙·풀 조각이 튐 (작물은 바로 사라지므로 부모에 붙임)
static func harvest_burst(plant: Node2D) -> void:
	if not on or plant.get_parent() == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 10
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.position = plant.get_parent().to_local(plant.global_position + Vector2(0, -16))
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(32, 8)
	p.direction = Vector2.UP
	p.spread = 60.0
	p.initial_velocity_min = 300.0
	p.initial_velocity_max = 520.0
	p.gravity = Vector2(0, 1800)
	p.scale_amount_min = 16.0   # 원본 그림 2×2 픽셀 (8배 기준)
	p.scale_amount_max = 16.0
	var g := Gradient.new()
	g.colors = PackedColorArray(SOIL_COLORS)
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_initial_ramp = g
	p.texture = RipeIndicator._pixel()
	p.z_index = 1
	plant.get_parent().add_child.call_deferred(p)
	p.ready.connect(func(): p.emitting = true)
	p.finished.connect(p.queue_free)

## 라운드 끝: 바닥에 남은 수확물을 모두 캐릭터에게 빨아들임. 다 먹을 때까지 걸리는 시간(초)을 돌려줌
## 도착하면 원래 줍기(_on_area_entered)를 그대로 불러서 골드·소리·"+N G"·동전 날아가기가 같음
static func vacuum(tree: SceneTree) -> float:
	var catcher: Area2D = null   # 수확물을 줍는 캐릭터 영역
	for n in tree.get_nodes_in_group("player"):
		if n is Area2D and n.name == "item get collision":
			catcher = n
			break
	if catcher == null:
		return 0.0
	var body := catcher.get_parent() as Node2D
	var items: Array = []
	for n in tree.get_nodes_in_group("dropped item"):
		if n is Area2D and n.has_method("_on_area_entered") and not n.get("is_collected"):
			items.append(n)
	if items.is_empty():
		return 0.0
	# 가까운 것부터 차례로
	var center := body.global_position
	items.sort_custom(func(a, b): return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	var gap := minf(VACUUM_GAP, VACUUM_GAP_TOTAL / items.size())
	var longest := 0.0
	for i in items.size():
		var item: Area2D = items[i]
		for key in ["spawn_tween", "hover_tween"]:   # 퍼지기·둥실둥실 트윈이 위치를 덮어쓰지 않게
			var tw = item.get_meta(key) if item.has_meta(key) else null
			if tw is Tween and tw.is_valid():
				tw.kill()
		item.set_deferred("monitoring", false)   # 날아가는 길에 다른 것과 닿아 따로 줍히지 않게
		var fall_check := item.get_node_or_null("Area2D")   # 밭 밖으로 떨어짐 판정도 끔
		if fall_check:
			fall_check.set_deferred("monitoring", false)
		var from := item.global_position
		var dist := from.distance_to(center)
		var fly := lerpf(VACUUM_FLY_MIN, VACUUM_FLY_MAX, clampf(dist / 1500.0, 0.0, 1.0))
		# 옆으로 살짝 휘며 빨려옴 (좌우 무작위)
		var dir := (center - from).normalized() if dist > 1.0 else Vector2.UP
		var side := Vector2(-dir.y, dir.x) * dist * VACUUM_SWIRL * (1.0 if randf() < 0.5 else -1.0)
		var ctrl := from.lerp(center, 0.35) + side
		var delay := gap * i
		longest = maxf(longest, delay + fly)
		var tween := item.create_tween()
		tween.tween_interval(delay)
		tween.tween_method(func(t: float):
			var to: Vector2 = catcher.global_position + Vector2(0, -50)   # 캐릭터 몸 가운데
			item.global_position = from.lerp(ctrl, t).lerp(ctrl.lerp(to, t), t)
		, 0.0, 1.0, fly).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func():
			if is_instance_valid(catcher) and not item.get("is_collected"):
				item._on_area_entered(catcher)
		)
	# 마지막 것이 골드를 주기까지 (줍기 연출 0.18초 뒤 지급)
	return longest + 0.25
