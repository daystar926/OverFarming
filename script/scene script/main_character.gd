extends CharacterBody2D
@onready var camera_2d: Camera2D = $Camera2D

@export var speed: float = Global.total_move_speed

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var field_collision: CollisionShape2D = $"field collision area2d/get collision"
@onready var yield_collision: CollisionShape2D = $"yield collision/CollisionShape2D"
@onready var remove_collision: CollisionShape2D = $"remove plant/CollisionShape2D"

var last_direction: String = "down"
const LOCKED_TINT := Color(0.45, 0.45, 0.5)  # 잠긴 시작 아이템(캐릭터) 미리보기 색

func _ready() -> void:
	Global.stat_refresh()
	update_stat()
	skin_change()
	Global.all_stat_refresh.connect(update_stat)
	Global.time_stop_signal.connect(character_stop)
	Global.time_start_signal.connect(character_start)
	Global.cry_signal.connect(character_cry)
	Global.skin_change_signal.connect(skin_change_mode)
	Global.skin_change_finishignal.connect(skin_change_mode_exit)
	Global.start_item_change_signal.connect(skin_change)
	_setup_two_hands()
	
	
var is_movable = true

func zoom_for_ch():
	var tween = create_tween()
	tween.tween_property(camera_2d, "zoom", Vector2(3, 3), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(camera_2d, "position", Vector2(0, -30), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_callback(func(): animated_sprite.play("sleeping"))
	tween.tween_interval(2)
	tween.tween_property(camera_2d, "zoom", Vector2(0.9, 0.9), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(camera_2d, "position", Vector2(0, 0), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	await tween.finished
	
func character_stop():
	is_movable = false

	animated_sprite.play("idle")
	
func character_start():
	is_movable = true

func character_cry():
	animated_sprite.play("crying")

func _process(delta: float) -> void:
	if is_movable:
		# 조작: 심기 = 우클릭 / R2, 수확·상호작용 = 좌클릭 / L2 / Space, 회수 = Q / Y (Shift / 패드 X 는 스킬 트리 액티브 기술 `skill`)
		# 마우스는 화면 어디를 클릭하든 캐릭터 위치에서 작물과 상호작용한다 (키 매핑은 프로젝트 설정 > 입력 맵)
		var plant_on := _action_held("plant", MOUSE_BUTTON_RIGHT)
		# 농부의 감(스킬 트리): 누르지 않아도 다 자란 작물 옆을 지나가면 수확
		var harvest_on := _action_held("harvest", MOUSE_BUTTON_LEFT) or Global.has_skill("f4c")
		field_collision.disabled = not plant_on
		yield_collision.disabled = not harvest_on
		remove_collision.disabled = not Input.is_action_pressed("remove_plant")
		# 두 손 농사(스킬 트리): 바라보는 쪽 옆 칸까지 한 번에
		var two := Global.has_skill("f4a")
		var off := _facing() * 128.0
		extra_field.position = field_collision.position + off
		extra_yield.position = yield_collision.position + off
		extra_field.disabled = not (two and plant_on)
		extra_yield.disabled = not (two and harvest_on)

## ---------- 스킬 트리 캐릭터 특성 ----------
var extra_field: CollisionShape2D  # 두 손 농사용 두 번째 심기 판정
var extra_yield: CollisionShape2D  # 두 손 농사용 두 번째 수확 판정
var facing := Vector2.DOWN
var run_dir := Vector2.ZERO
var run_time := 0.0

func _setup_two_hands() -> void:
	extra_field = field_collision.duplicate()
	extra_field.disabled = true
	field_collision.get_parent().add_child(extra_field)
	extra_yield = yield_collision.duplicate()
	extra_yield.disabled = true
	yield_collision.get_parent().add_child(extra_yield)

func _facing() -> Vector2:
	return facing

## 밥심·질주 이동속도 배율
func _skill_speed_mult(delta: float, v: Vector2) -> float:
	var m := 1.0
	if Global.skill_rice_boost_left > 0.0:  # 밥심
		m *= 1.5
	if Global.has_skill("f4b"):  # 질주: 같은 방향으로 2초 넘게
		if v != Vector2.ZERO and v.is_equal_approx(run_dir):
			run_time += delta
		else:
			run_time = 0.0
			run_dir = v
		if run_time >= 2.0:
			m *= 1.5
	return m

## 액션이 눌려 있는지 확인. 단, 마우스로 UI 버튼(작물 슬롯 등)을 누르는 중이면 작물 상호작용으로 치지 않는다.
func _action_held(action: StringName, mouse_button: MouseButton) -> bool:
	if not Input.is_action_pressed(action):
		return false
	if Input.is_mouse_button_pressed(mouse_button) and _is_mouse_on_button():
		return false
	return true

func _is_mouse_on_button() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return hovered is BaseButton

func update_stat():
	speed = Global.total_move_speed
	# 긴 팔(스킬 트리): 줍는 범위 +50%
	$"item get collision/item get collision".scale = Vector2.ONE * (1.5 if Global.has_skill("f2b") else 1.0)
	print(speed)
	
func _physics_process(delta: float) -> void:
	if is_movable:
		var input_vector := Vector2.ZERO

		input_vector.x = Input.get_axis("ui_left", "ui_right")
		input_vector.y = Input.get_axis("ui_up", "ui_down")
		input_vector = input_vector.normalized()

		if input_vector != Vector2.ZERO:
			# 바라보는 방향 (상하좌우 중 하나, 두 손 농사용)
			facing = Vector2(signf(input_vector.x), 0) if absf(input_vector.x) >= absf(input_vector.y) else Vector2(0, signf(input_vector.y))
		# 이동 느낌·발 효과 (script/move_feel.gd). 기본: 부드럽게 + 먼지·발자국
		# 배속 버튼 2배면 이동도 2배 (Global.game_speed). 걷는 애니메이션도 같이 빨라짐
		var spd: float = speed * Global.game_speed
		velocity = MoveFeel.velocity(self, input_vector * spd * _skill_speed_mult(delta, input_vector), spd, delta)
		animated_sprite.speed_scale = Global.game_speed
		move_and_slide()
		MoveFeel.after_move(self, delta)

		update_animation(input_vector)



func update_animation(input_vector: Vector2) -> void:
	if input_vector == Vector2.ZERO:
		animated_sprite.play("idle")
		return

	if input_vector.x != 0:
		animated_sprite.play("walk right")
		animated_sprite.flip_h = input_vector.x < 0
	else:
		if input_vector.y < 0:
			animated_sprite.play("walk up")
		else:
			animated_sprite.play("walk down")
		animated_sprite.flip_h = false

func skin_change_mode():
	is_movable = false
	animated_sprite.play("idle")
	var tween = create_tween()
	tween.tween_property(camera_2d, "zoom", Vector2(3, 3), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(camera_2d, "position", Vector2(0, -30), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
		
func skin_change_mode_exit():
	is_movable = true
	animated_sprite.play("idle")
	var tween = create_tween()
	tween.tween_property(camera_2d, "zoom", Vector2(0.9, 0.9), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(camera_2d, "position", Vector2(0, -30), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)

func skin_change():
	var path = Global.start_item_list[Global.start_item]
	animated_sprite.sprite_frames = load(path)
	animated_sprite.play("idle")
	# 잠긴 캐릭터를 구경할 때는 살짝 어둡게 (self_modulate: 다른 연출의 modulate 와 안 겹치게)
	animated_sprite.self_modulate = Color.WHITE if Global.is_start_item_unlocked(Global.start_item) else LOCKED_TINT
