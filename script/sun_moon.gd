class_name SunMoon
extends Sprite2D
## 먼 배경 하늘에서 해·달이 도는 것 (테라리아처럼). ui_layer.gd 가 게임 화면 하늘(Parallax2D)에 붙임
## 그림: Assets/images/map/sun and moon.png (위 = 해, 아래 = 달). 가운데를 중심으로 돌리면 해와 달이 번갈아 뜸
## 먼 구름 띠(Parallax2D2) 앞, 언덕(Parallax2D3~) 뒤에 그려짐 → 해는 언덕 뒤에서 떠서 성벽 너머로 지나감
## 하늘(Parallax2D)과 같이 움직이도록 같은 스크롤 값을 가진 Parallax2D 를 하나 만들어 그 안에 둠
## 낮(8시~18시)에 해가 왼쪽 언덕 뒤에서 떠서 오른쪽 언덕 뒤로 짐 (가운데 정오쯤엔 높이 떠서 성벽 너머). 밤엔 달이 같은 길로

const TEX := preload("res://Assets/images/map/sun and moon.png")
## 도는 중심 (하늘 레이어 안 좌표). 밭 왼쪽 끝에 서면 아침(8~9시)에, 오른쪽 끝에 서면 저녁(17~18시)에 위 하늘에 보이게 맞춤
const CENTER := Vector2(72, 896)
const DAY_START := 8.0     # 해가 뜨는 시각 (게임 하루 시작)
const DAY_END := 18.0      # 해가 지는 시각 (밤 확인)
const HORIZON := 78.0      # 뜨고 지는 각도 (도). 0 = 맨 위

var clock: CanvasModulate   # 하루 시계 (scene/major scene/canvas_modulate.gd)

static func attach(sky: Parallax2D, day_clock: CanvasModulate) -> SunMoon:
	var layer := Parallax2D.new()
	layer.name = "sun moon layer"
	layer.z_index = sky.z_index
	layer.scroll_scale = sky.scroll_scale
	layer.scroll_offset = sky.scroll_offset
	# 먼 구름 띠 바로 뒤 순서 (있으면), 없으면 하늘 바로 뒤
	var after: Node = sky.get_parent().get_node_or_null("Parallax2D2")
	if after == null:
		after = sky
	after.add_sibling.call_deferred(layer)   # 게임 화면이 자식들을 준비하는 중이라 다음 프레임에 붙임
	var s := SunMoon.new()
	s.name = "sun moon"
	s.texture = TEX
	s.scale = Vector2(8, 8)
	s.position = CENTER
	s.z_index = -1                        # 하늘·구름·언덕 그림과 같은 높이 → 그리는 순서로 앞뒤가 정해짐
	s.clock = day_clock
	layer.add_child(s)
	return s

func _process(_delta: float) -> void:
	if clock == null:
		return
	# 시계의 time 을 그대로 써서 매끄럽게 (분 단위로 끊기지 않게)
	var hour: float = fmod(clock.time, clock.day_length_seconds) / clock.day_length_seconds * 24.0
	var ang: float
	if hour >= DAY_START and hour < DAY_END:
		ang = lerpf(-HORIZON, HORIZON, (hour - DAY_START) / (DAY_END - DAY_START))
	else:
		# 밤: 해는 땅 밑으로 돌고 달이 떠오름 (남은 각도를 밤 시간에 나눔)
		var night_h := hour - DAY_END if hour >= DAY_END else hour + 24.0 - DAY_END
		ang = lerpf(HORIZON, 360.0 - HORIZON, night_h / (24.0 - DAY_END + DAY_START))
	rotation = deg_to_rad(ang)
