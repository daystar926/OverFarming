extends Node2D
## 허수아비 일꾼 (스킬 트리 농부 5단, docs/design/skill_tree.md)
## 밭을 지그재그로 천천히 돌며, 지나가는 칸의 다 자란 작물을 수확한다 (작물은 "player" 그룹 영역이 닿으면 수확됨)
## 그림은 임시 에셋 (Assets/images/item icons/ex tool 2.png)

var cols := 8
var rows := 5
const STEP_TIME := 0.9  # 한 칸 가는 시간 (초)

var _path: Array = []
var _index := 0
var _moving := true
var _tween: Tween

func _ready() -> void:
	z_index = 15
	# 지그재그 길: 0줄 왼→오, 1줄 오→왼 ...
	for y in rows:
		for i in cols:
			var x: int = i if y % 2 == 0 else cols - 1 - i
			_path.append(Vector2i(x, y))
	position = _cell_pos(_path[0])

	var spr := Sprite2D.new()
	spr.texture = preload("res://Assets/images/item icons/ex tool 2.png")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2.ONE * (96.0 / spr.texture.get_width())
	spr.position = Vector2(0, -30)
	add_child(spr)
	var bob := create_tween().set_loops()
	bob.tween_property(spr, "rotation", 0.12, 0.45)
	bob.tween_property(spr, "rotation", -0.12, 0.45)

	# 수확 영역: 캐릭터 "yield collision" 과 같은 층(8)
	var area := Area2D.new()
	area.add_to_group("player")
	area.collision_layer = 8
	area.collision_mask = 8
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60, 60)
	shape.shape = rect
	area.add_child(shape)
	add_child(area)

	Global.time_stop_signal.connect(func(): _moving = false)
	Global.time_start_signal.connect(func():
		_moving = true
		_next())
	_next()

func _cell_pos(c: Vector2i) -> Vector2:
	return Vector2(c.x * 128 + 64, c.y * 128 + 64)

func _next() -> void:
	if not _moving or (_tween and _tween.is_running()):
		return
	_index = (_index + 1) % _path.size()
	_tween = create_tween()
	_tween.tween_property(self, "position", _cell_pos(_path[_index]), STEP_TIME)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_step_done)

func _step_done() -> void:
	_tween = null
	_next()
