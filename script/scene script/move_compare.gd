extends Node2D
## 이동 느낌 비교 (기획 확인용 장면, 게임 흐름에는 안 들어감. 에디터에서 이 장면을 열고 F6)
## 1~4: 이동 느낌 / F: 먼지·발자국 (패드: L1·R1 / X)
## 게임 기본값은 script/move_feel.gd 의 DEFAULT_FEEL / DEFAULT_FX

@onready var player: Node2D = $"playerble map/Main Character"
@onready var tilemap: TileMapLayer = $tilemap/TileMapLayer
@onready var feel_labels: Array = [$CanvasLayer/info/feel0, $CanvasLayer/info/feel1, $CanvasLayer/info/feel2, $CanvasLayer/info/feel3]
@onready var fx_label: Label = $CanvasLayer/info/fx

const PICK := Color(1.0, 0.82, 0.2)   # 고른 것: 금색

func _ready() -> void:
	Global.reset_for_new_game()
	Global.stat_refresh()
	for i in 4:
		feel_labels[i].text = "%d  %s" % [i + 1, MoveFeel.FEEL_NAMES[i]]
	_refresh()
	# 카메라 고정: 방 전체가 한 화면에 (캐릭터가 화면 위를 움직이는 게 보이게)
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		var view := Vector2(1920, 1080) / cam.zoom
		var room_w := (_right_tile() + 1) * 128.0
		cam.limit_left = int(room_w / 2.0 - view.x / 2.0)
		cam.limit_right = int(room_w / 2.0 + view.x / 2.0)
		cam.limit_top = -100                        # 위 설명 창 밑으로 벽이 보이게
		cam.limit_bottom = int(-100 + view.y)
	Global.time_start()

## 방 오른쪽 테두리 칸 x
func _right_tile() -> int:
	for c in tilemap.get_used_cells():
		if c.y == 0 and tilemap.get_cell_atlas_coords(c) == Vector2i(5, 11):
			return c.x
	return 15

func _exit_tree() -> void:
	# 여기서 바꾼 게 게임에 남지 않게 기본값으로
	MoveFeel.feel = MoveFeel.DEFAULT_FEEL
	MoveFeel.fx = MoveFeel.DEFAULT_FX

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode >= KEY_1 and e.keycode <= KEY_4:
			MoveFeel.feel = e.keycode - KEY_1
			_refresh()
		elif e.keycode == KEY_F:
			MoveFeel.fx = (MoveFeel.fx + 1) % 4
			_refresh()
	if e.is_action_pressed("slot_next"):
		MoveFeel.feel = (MoveFeel.feel + 1) % 4
		_refresh()
	elif e.is_action_pressed("slot_prev"):
		MoveFeel.feel = (MoveFeel.feel + 3) % 4
		_refresh()
	elif e is InputEventJoypadButton and e.is_action_pressed("skill"):
		MoveFeel.fx = (MoveFeel.fx + 1) % 4
		_refresh()

func _refresh() -> void:
	for i in 4:
		feel_labels[i].modulate = PICK if i == MoveFeel.feel else Color(1, 1, 1, 0.6)
	fx_label.text = "F  발 효과: %s" % MoveFeel.FX_NAMES[MoveFeel.fx]
	fx_label.modulate = PICK if MoveFeel.fx != 0 else Color(1, 1, 1, 0.6)
