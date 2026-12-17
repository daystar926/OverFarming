class_name MoveFeel
extends RefCounted
## 이동 느낌 + 발 효과 (먼지·발자국). 고르기 전 비교용: scene/test/move_compare.tscn
## 게임 기본값: 부드럽게 + 먼지·발자국 (2026-12-17 사용자 결정). 바꾸려면 DEFAULT_* 만 바꾸면 됨
## main_character.gd 의 _physics_process 에서 velocity() 와 after_move() 를 부름

enum Feel {NOW, SMOOTH, SLIDE, BRAKE}
enum Fx {NONE, DUST, STEPS, BOTH}
const FEEL_NAMES := ["지금 (바로 가고 바로 섬)", "부드럽게 (점점 빨라지고 점점 느려짐)", "미끄러짐 (멈출 때 조금 밀림)", "브레이크 (멈추거나 꺾을 때 끽)"]
const FX_NAMES := ["끔", "먼지", "발자국", "먼지 + 발자국"]

const DEFAULT_FEEL := Feel.SMOOTH
const DEFAULT_FX := Fx.BOTH
static var feel: int = DEFAULT_FEEL
static var fx: int = DEFAULT_FX

const STEP_LEN := 64.0                       # 발 한 걸음 거리 (px)
const DUST_COLOR := Color(0.98, 0.97, 0.92)  # 먼지: 거의 흰색 (풀밭·나무 바닥 둘 다 보이게)
const STEP_COLOR := Color(0.0, 0.0, 0.0, 0.28)

## 이번 프레임 속도. target = 입력 × 속도 (원래 이동이 바로 쓰던 값)
static func velocity(body: CharacterBody2D, target: Vector2, speed: float, delta: float) -> Vector2:
	var v := body.velocity
	match feel:
		Feel.SMOOTH:
			# 0.12초 만에 최고 속도, 손 떼면 0.22초 동안 느려짐
			return v.move_toward(target, speed / (0.12 if target != Vector2.ZERO else 0.22) * delta)
		Feel.SLIDE:
			# 출발은 빠르게(0.15초), 멈출 때 0.5초 밀림
			return v.move_toward(target, speed / (0.15 if target != Vector2.ZERO else 0.5) * delta)
		Feel.BRAKE:
			var skid: float = body.get_meta("mf_skid", 0.0)
			if skid > 0.0:
				body.set_meta("mf_skid", skid - delta)
				return v.move_toward(Vector2.ZERO, speed / 0.1 * delta)
			# 빨리 달리다가 손을 떼거나 반대로 꺾으면 0.1초 끽 (몸이 납작 + 먼지)
			if v.length() > speed * 0.7:
				var turn := target != Vector2.ZERO and v.normalized().dot(target.normalized()) < -0.3
				if turn or target == Vector2.ZERO:
					body.set_meta("mf_skid", 0.1)
					_squash(body)
					if fx == Fx.DUST or fx == Fx.BOTH:
						_puff(body, 8, -v.normalized(), 16.0)
					return v.move_toward(Vector2.ZERO, speed / 0.1 * delta)
			if target == Vector2.ZERO:
				return v.move_toward(Vector2.ZERO, speed / 0.1 * delta)
			return target
	return target

## 움직인 뒤: 출발·멈춤 먼지, 걸음마다 먼지·발자국
static func after_move(body: CharacterBody2D, delta: float) -> void:
	if fx == Fx.NONE:
		return
	var dust := fx == Fx.DUST or fx == Fx.BOTH
	var steps := fx == Fx.STEPS or fx == Fx.BOTH
	var spd := body.velocity.length()
	var moving := spd > 40.0
	var was: bool = body.get_meta("mf_moving", false)
	if dust and moving and not was:
		_puff(body, 6, -body.velocity.normalized(), 16.0)   # 출발
	elif dust and not moving and was and feel != Feel.BRAKE:
		_puff(body, 4, Vector2.ZERO, 16.0)                   # 멈춤
	body.set_meta("mf_moving", moving)
	if not moving:
		return
	var dist: float = body.get_meta("mf_dist", 0.0) + spd * delta
	if dist >= STEP_LEN:
		dist -= STEP_LEN
		var n: int = body.get_meta("mf_step", 0) + 1
		body.set_meta("mf_step", n)
		if dust:
			_puff(body, 2, -body.velocity.normalized(), 16.0)
		if steps:
			_footprint(body, n % 2 == 0)
	body.set_meta("mf_dist", dist)

## 먼지 한 번: 발밑에서 작은 네모(1~2 픽셀)가 살짝 떠오르며 사라짐
static func _puff(body: Node2D, amount: int, dir: Vector2, size: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.5
	p.local_coords = false
	p.direction = dir if dir != Vector2.ZERO else Vector2.UP
	p.spread = 70.0 if dir != Vector2.ZERO else 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, -60)
	p.damping_min = 120.0
	p.damping_max = 180.0
	p.scale_amount_min = size
	p.scale_amount_max = size
	var ramp := Gradient.new()
	ramp.set_color(0, Color(DUST_COLOR, 0.85))
	ramp.set_color(1, Color(DUST_COLOR, 0.0))
	p.color_ramp = ramp
	p.position = body.position + Vector2(0, -6)
	body.get_parent().add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

## 발자국: 2×1 픽셀 어두운 자국, 왼발·오른발 번갈아. 1.5초 뒤 사라짐
static func _footprint(body: Node2D, left: bool) -> void:
	var r := ColorRect.new()
	r.color = STEP_COLOR
	r.size = Vector2(16, 8)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := Vector2(body.velocity.y, -body.velocity.x).normalized() * (10.0 if left else -10.0)
	var pos := body.position + side + Vector2(-8, -4)
	r.position = (pos / 8.0).floor() * 8.0    # 8px(= 그림 1픽셀) 격자에 맞춤
	r.z_as_relative = false
	r.z_index = -1                             # 바닥(-1) 바로 위, 작물·캐릭터 아래
	body.get_parent().add_child(r)
	var t := r.create_tween()
	t.tween_interval(0.6)
	t.tween_property(r, "modulate:a", 0.0, 0.9)
	t.tween_callback(r.queue_free)

## 끽: 몸이 잠깐 납작해졌다 돌아옴 (발은 바닥에 붙은 채)
static func _squash(body: Node2D) -> void:
	var spr: Node2D = body.get_node_or_null("AnimatedSprite2D")
	if spr == null:
		return
	if not body.has_meta("mf_spr_y"):
		body.set_meta("mf_spr_y", spr.position.y)
	var y0: float = body.get_meta("mf_spr_y")
	var t := spr.create_tween()
	spr.scale = Vector2(9.6, 6.4)
	spr.position.y = y0 * 0.8
	t.tween_property(spr, "scale", Vector2(8, 8), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(spr, "position:y", y0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
