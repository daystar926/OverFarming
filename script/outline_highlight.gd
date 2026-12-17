class_name OutlineHighlight
extends Node2D
## 상호작용할 수 있는 물건 둘레에 1픽셀(원본 그림 기준) 테두리.
## 새 그림 없이: 같은 그림을 한 색으로 칠해서 상하좌우로 1칸씩 밀어 원본 뒤에 깐다 (애니메이션 프레임도 따라감)
## 쓰는 법: var o := OutlineHighlight.attach($스프라이트)  →  o.set_on(true / false)

const SHADER_CODE := """shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	COLOR = vec4(tint.rgb, tint.a * texture(TEXTURE, UV).a);
}
"""
## 켜져 있는 동안 은은하게 깜빡이는 정도 (가장 옅을 때 불투명도)
const PULSE_MIN := 0.55
const PULSE_TIME := 0.5

static var _shader: Shader

var _src: CanvasItem
var _copies: Array = []
var _tween: Tween
var _on := false

## sprite: AnimatedSprite2D 또는 Sprite2D. color 기본값은 UI 글자색
static func attach(sprite: CanvasItem, color: Color = Color("F9FAF0")) -> OutlineHighlight:
	var o := OutlineHighlight.new()
	o.name = "outline"
	o._src = sprite
	o.show_behind_parent = true
	o.modulate.a = 0.0
	sprite.add_child(o)
	o._build(color)
	return o

func _build(color: Color) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("tint", color)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var c: Node2D
		if _src is AnimatedSprite2D:
			var a := AnimatedSprite2D.new()
			a.sprite_frames = _src.sprite_frames
			a.centered = _src.centered
			a.offset = _src.offset
			c = a
		else:
			var s := Sprite2D.new()
			s.texture = _src.texture
			s.centered = _src.centered
			s.offset = _src.offset
			s.region_enabled = _src.region_enabled
			s.region_rect = _src.region_rect
			s.hframes = _src.hframes
			s.vframes = _src.vframes
			c = s
		c.position = d  # 부모(스프라이트) 좌표라서 1 = 원본 그림 1픽셀
		c.material = mat
		add_child(c)
		_copies.append(c)
	if _src is AnimatedSprite2D:
		_src.frame_changed.connect(_sync)
		_src.animation_changed.connect(_sync)
	_sync()

func _sync() -> void:
	for c in _copies:
		if _src is AnimatedSprite2D:
			if c.animation != _src.animation:
				c.animation = _src.animation
			c.frame = _src.frame
		else:
			c.frame = _src.frame
		c.flip_h = _src.flip_h
		c.flip_v = _src.flip_v

func set_on(on: bool) -> void:
	if on == _on:
		return
	_on = on
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if on:
		_tween.tween_property(self, "modulate:a", 1.0, 0.15)
		_tween.tween_callback(_pulse)
	else:
		_tween.tween_property(self, "modulate:a", 0.0, 0.15)

func _pulse() -> void:
	_tween = create_tween().set_loops()
	_tween.tween_property(self, "modulate:a", PULSE_MIN, PULSE_TIME).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "modulate:a", 1.0, PULSE_TIME).set_trans(Tween.TRANS_SINE)
