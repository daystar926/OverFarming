extends Node2D
## 튜토리얼 복도: 준비 화면(난이도 고른 뒤) → 여기 → 게임 화면
## 탁자 위 책(안내판)에 다가가면 화면 아래에 설명 창이 뜬다.
## 안내가 필요 없으면 그냥 오른쪽 끝 계단까지 걸어가면 끝 (= 건너뛰기)
## 장면: scene/major scene/tutorial_hall.tscn. 타일·탁자·책·계단·일시정지 메뉴는 준비 화면 것을 그대로 복사해 씀
## 안내판 수를 바꾸려면 장면의 stations 밑 station 노드와 아래 STEPS 를 같이 늘리거나 줄이면 됨

const STEPS := [
	{"title": "이동", "text": "W A S D / 왼쪽 스틱으로 걸어요.\n안내가 필요 없으면 그냥 오른쪽 끝 계단까지 가면 바로 농장이에요!"},
	{"title": "심기", "text": "우클릭 / R2: 캐릭터가 서 있는 칸에 작물을 심어요.\n작물 고르기: 숫자 키 · 마우스 휠 / L1 · R1"},
	{"title": "수확", "text": "다 자란 작물은 살짝 밝아져요. 좌클릭 / L2 로 수확!\n떨어진 수확물을 주워야 골드가 들어와요."},
	{"title": "씨앗", "text": "작물 칸의 숫자 = 남은 씨앗. 그만큼 동시에 심을 수 있어요.\n수확하거나 뽑으면(Q / Y) 씨앗이 돌아와요."},
	{"title": "하루", "text": "아침 8시 ~ 저녁 6시가 하루. 밤에 그날 목표 골드를 확인해요.\n넘으면 목표만큼 내고 다음 날로, 못 넘으면 게임 오버!"},
	{"title": "보상", "text": "목표를 넘기면 아이템 카드 3장 중 1장을 골라요.\n남은 골드로 시너지 봉투를 사서 밭 배치 보너스도 얻어요."},
	{"title": "특성", "text": "Tab / Back: 아이템 · 시너지 · 특성 · 스탯 · 도감\nEsc 메뉴 > 특성: 크리스탈로 특성을 찍어요. 기술은 Shift / X"},
]

const TILE := 128.0              # 타일 한 칸 (16픽셀 × 8배)
const INFO_SHOW_Y := 864.0       # 설명 창이 올라온 위치 (높이 200, 화면 아래 여백 16. 복도 바닥을 덜 가리게)
const INFO_HIDE_Y := 1112.0      # 화면 밖
const STATION_AREA := Vector2(640, 640)   # 안내판 감지 범위: 가로 5칸, 세로는 복도 바닥 전체 (가운데로 걸어도 뜨게)
const FLOOR_MID_Y := 640.0                # 복도 바닥(3~6줄) 가운데

@onready var stations: Node2D = $"playerble map/stations"
@onready var stairs: Area2D = $"playerble map/stairs"
@onready var player: Node2D = $"playerble map/Main Character"
@onready var tilemap: TileMapLayer = $tilemap/TileMapLayer
@onready var info: Control = $CanvasLayer/info
@onready var info_title: Label = $CanvasLayer/info/title
@onready var info_body: Label = $CanvasLayer/info/body

var _outlines: Array = []
var _near: Array = []      # 지금 가까이 있는 안내판 번호들 (겹칠 때 마지막 것)
var _info_tween: Tween
var _leaving := false

func _ready() -> void:
	AudioManager.play_bgm("lobby")
	for i in stations.get_child_count():
		var book: Area2D = stations.get_child(i).get_node("book")
		book.get_node("book label").text = "%d. %s" % [i + 1, STEPS[i]["title"]]
		book.area_entered.connect(_on_station.bind(i, true))
		book.area_exited.connect(_on_station.bind(i, false))
		var cs: CollisionShape2D = book.get_node("CollisionShape2D")
		var shape := RectangleShape2D.new()
		shape.size = STATION_AREA
		cs.shape = shape
		cs.global_position = Vector2(book.global_position.x + 48, FLOOR_MID_Y)
		_outlines.append(OutlineHighlight.attach(book.get_node("book sprite")))
	stairs.area_entered.connect(_on_stairs)
	# 출구 범위: 계단 그림 둘레만이 아니라 복도 오른쪽 끝 세로 전체 (오른쪽으로 쭉 걷기만 해도 도착)
	var exit_cs: CollisionShape2D = stairs.get_node("CollisionShape2D")
	var exit_shape := RectangleShape2D.new()
	exit_shape.size = Vector2(3 * TILE, STATION_AREA.y)
	exit_cs.shape = exit_shape
	exit_cs.global_position = Vector2(_right_tile() * TILE - 1.5 * TILE, FLOOR_MID_Y)
	OutlineHighlight.attach(stairs.get_node("stairs")).set_on(true)
	stairs.get_node("game start panel").modulate.a = 1.0
	stairs.get_node("game start label").modulate.a = 1.0
	info.position.y = INFO_HIDE_Y
	_setup_camera()
	# 준비 화면 난이도 창이 캐릭터를 멈춰 둔 채로 넘어오므로 다시 움직이게
	Global.time_start()

## 카메라가 복도 밖(검은 곳)을 덜 보이게: 가로는 복도 끝까지, 세로는 복도 가운데
func _setup_camera() -> void:
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam == null:
		return
	var view_h := 1080.0 / cam.zoom.y
	var mid := 4.0 * TILE   # 위 테두리(0줄) ~ 아래 테두리(7줄) 가운데
	cam.limit_left = 0
	cam.limit_right = int((_right_tile() + 1) * TILE)
	cam.limit_top = int(mid - view_h / 2.0)
	cam.limit_bottom = int(mid + view_h / 2.0)

## 복도 오른쪽 테두리 칸 x (위 테두리 오른쪽 모서리 타일 5,11 위치)
func _right_tile() -> int:
	for c in tilemap.get_used_cells():
		if c.y == 0 and tilemap.get_cell_atlas_coords(c) == Vector2i(5, 11):
			return c.x
	return tilemap.get_used_rect().end.x - 1

func _on_station(area: Area2D, i: int, on: bool) -> void:
	if not area.is_in_group("player"):
		return
	var book: Area2D = stations.get_child(i).get_node("book")
	var sprite: AnimatedSprite2D = book.get_node("book sprite")
	_outlines[i].set_on(on)
	_fade(book.get_node("book panel"), on)
	_fade(book.get_node("book label"), on)
	if on:
		_near.erase(i)
		_near.append(i)
		sprite.play("open")
		AudioManager.play_sfx("card hover")
	else:
		_near.erase(i)
		sprite.play("close")
	_show_info(_near.back() if not _near.is_empty() else -1)

func _fade(node: CanvasItem, on: bool) -> void:
	var t := create_tween()
	t.tween_property(node, "modulate:a", 1.0 if on else 0.0, 0.3).set_trans(Tween.TRANS_QUAD)

## 설명 창: 안내판 가까이 가면 아래에서 올라오고, 멀어지면 내려감
func _show_info(i: int) -> void:
	if _info_tween:
		_info_tween.kill()
	_info_tween = create_tween()
	if i < 0:
		_info_tween.tween_property(info, "position:y", INFO_HIDE_Y, 0.3)\
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
		return
	info_title.text = "%d / %d  %s" % [i + 1, STEPS.size(), STEPS[i]["title"]]
	info_body.text = STEPS[i]["text"]
	UIFactory.fit_label(info_body, 20)
	_info_tween.tween_property(info, "position:y", INFO_SHOW_Y, 0.35)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)

## 끝 계단: 밟으면 게임 시작 (안내를 안 읽고 와도 됨)
func _on_stairs(area: Area2D) -> void:
	if _leaving or not area.is_in_group("player"):
		return
	_leaving = true
	Global.time_stop()
	GlobalCanvas.white_transition("res://scene/major scene/main_game.tscn")
