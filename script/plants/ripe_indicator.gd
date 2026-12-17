class_name RipeIndicator
extends Node
## 다 자란(수확할 수 있는) 작물 표시. field.gd 가 작물을 심을 때 붙인다
## 수확 가능 = 작물의 수확 판정이 켜짐 (CropSkill.is_ripe). 다시 열리는 작물은 열매가 다시 익을 때마다 또 켜짐
## 방식은 mode 하나 (새 그림·새 소리 없이 기존 것만 씀). 풀잎 튀기로 고정 (2026-12-17 사용자 결정, 설정에서 못 바꿈)
## 다른 방식은 비교용으로 코드만 남겨 둠

enum Mode {
	NONE,        ## 표시 없음
	SOUND,       ## 8-1 다 자란 순간 효과음
	LEAVES,      ## 8-2 다 자란 순간 풀잎이 샥 튀어 오름
	BLINK_ONCE,  ## 8-3 다 자란 순간에만 두 번 깜빡
	BLINK_LOOP,  ## 8-4 다 자란 동안 주기적으로 깜빡
	BRIGHT,      ## 8-5 다 자란 동안 살짝 밝게
}
static var mode: int = Mode.LEAVES

const BRIGHT_TINT := Color(1.3, 1.3, 1.3)    # 8-5 밝기
const BLINK_TINT := Color(2.2, 2.2, 2.2)     # 8-3, 8-4 깜빡일 때 밝기
const BLINK_EVERY := 1.6                     # 8-4 깜빡이는 간격(초)
const SOUND_KEY := "card hover"              # 8-1 효과음 (기존 효과음)
const SOUND_GAP := 0.12                      # 8-1 여러 작물이 한꺼번에 익을 때 소리 겹침 방지
const LEAF_COLORS := [Color("b6e36a"), Color("8fd16a"), Color("f9faf0")]  # 8-2 풀잎 색 (밝은 초록 + 흰 반짝임, 작물 초록과 안 겹치게)

static var _last_sound_ms := 0

var plant: Node2D
var sprite: CanvasItem
var _ripe := false
var _mode := -1
var _tween: Tween

func _ready() -> void:
	plant = get_parent()
	sprite = plant.get_node_or_null("AnimatedSprite2D")

func _process(_delta: float) -> void:
	var r := CropSkill.is_ripe(plant)
	if r != _ripe:
		_ripe = r
		_on_ripe_changed(r)
	elif _mode != mode and (mode == Mode.BLINK_LOOP or mode == Mode.BRIGHT or _mode == Mode.BLINK_LOOP or _mode == Mode.BRIGHT):
		# 설정에서 방식을 바꾸면 계속 보이는 표시(깜빡·밝게)는 바로 바꿔 줌
		_on_ripe_changed(_ripe)
	_mode = mode

func _on_ripe_changed(r: bool) -> void:
	if _tween:
		_tween.kill()
	# self_modulate 만 씀 (modulate 는 자라는 연출·시너지 색이 씀)
	sprite.self_modulate = Color.WHITE
	if not r:
		return
	match mode:
		Mode.SOUND:
			var now := Time.get_ticks_msec()
			if now - _last_sound_ms > SOUND_GAP * 1000.0:
				_last_sound_ms = now
				AudioManager.play_sfx(SOUND_KEY, 0.15)
		Mode.LEAVES:
			_leaves()
		Mode.BLINK_ONCE:
			_tween = create_tween()
			for i in 2:
				_tween.tween_property(sprite, "self_modulate", BLINK_TINT, 0.08)
				_tween.tween_property(sprite, "self_modulate", Color.WHITE, 0.16)
		Mode.BLINK_LOOP:
			_tween = create_tween().set_loops()
			_tween.tween_property(sprite, "self_modulate", BLINK_TINT, 0.1)
			_tween.tween_property(sprite, "self_modulate", Color.WHITE, 0.25)
			_tween.tween_interval(BLINK_EVERY)
		Mode.BRIGHT:
			_tween = create_tween()
			_tween.tween_property(sprite, "self_modulate", BRIGHT_TINT, 0.2)

## 풀잎 조각: 원본 그림 2×2픽셀(16px) 네모가 위로 튀었다가 떨어짐
func _leaves() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.6
	p.explosiveness = 0.95
	p.position = Vector2(0, -12)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(40, 8)
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 380.0
	p.initial_velocity_max = 600.0
	p.gravity = Vector2(0, 1600)
	p.damping_min = 60.0
	p.damping_max = 120.0
	p.scale_amount_min = 16.0  # 원본 그림 2×2 픽셀 (8배 기준)
	p.scale_amount_max = 16.0
	var g := Gradient.new()
	g.colors = PackedColorArray(LEAF_COLORS)
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_initial_ramp = g
	p.texture = _pixel()
	p.z_index = 1
	plant.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

## 1×1 흰 점 (파일 없이 코드로 만든 텍스처, 입자 하나 = 이 점 × 16배)
static var _px: Texture2D
static func _pixel() -> Texture2D:
	if _px == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_px = ImageTexture.create_from_image(img)
	return _px
