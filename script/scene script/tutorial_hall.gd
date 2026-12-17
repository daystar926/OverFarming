extends Node2D
## 튜토리얼 복도: 준비 화면(난이도 고른 뒤) → 여기 → 게임 화면
## 탁자 위 책(안내판)에 다가가면 화면 위 설명 창에 설명이 나오고, 책 앞 연습 밭에서 직접 해 볼 수 있다.
## 안내가 필요 없으면 그냥 오른쪽 끝 계단까지 걸어가면 끝 (= 건너뛰기)
## 장면: scene/major scene/tutorial_hall.tscn. 타일·탁자·책·계단·일시정지 메뉴는 준비 화면, 작물 칸 바는 게임 화면 것을 복사해 씀
## 안내판 수를 바꾸려면 장면의 stations 밑 station 노드와 아래 STEPS 를 같이 늘리거나 줄이면 됨
## 여기서 쓴 씨앗·골드·밭은 게임 화면이 시작할 때 Global.reset_for_new_game() 으로 처음 상태가 됨

## 글 속 {move} 같은 자리는 지금 쓰는 장치(패드/키보드) 키 이름으로 바뀜 (Settings.ctl)
## try: 해 볼 것 ("" = 설명만). plot: 책 앞 연습 밭 ("" = 없음)
##   empty = 빈 흙 (직접 심기), ripe = 다 자란 작물 (수확·줍기), grow = 자라는 중인 작물 (뽑기)
const STEPS := [
	{"title": "이동", "try": "move", "plot": "",
		"text": "{move} 로 걸어요.\n안내가 필요 없으면 오른쪽 끝 계단까지 쭉 가면 바로 농장이에요!"},
	{"title": "심기", "try": "plant", "plot": "empty",
		"text": "{slot} 로 아래 작물 칸에서 작물을 골라요.\n흙 위에서 {plant} 를 누르면 심어져요. (복도에선 금방 자라요)"},
	{"title": "수확", "try": "gold", "plot": "ripe",
		"text": "다 자라서 밝아진 작물 위에서 {harvest} 를 누르면 수확!\n떨어진 수확물을 주워야 골드가 들어와요."},
	{"title": "뽑기", "try": "remove", "plot": "grow",
		"text": "{remove} 를 누르면 밟고 있는 작물을 뽑아요. 수확하거나 뽑으면 씨앗이 돌아와요.\n작물 칸의 숫자 = 남은 씨앗. 그만큼 동시에 심을 수 있어요."},
	{"title": "하루", "try": "", "plot": "",
		"text": "아침 8시 ~ 저녁 6시가 하루. 밤에 그날 목표 골드를 확인해요.\n넘으면 목표만큼 내고 다음 날로, 못 넘으면 게임 오버!"},
	{"title": "보상", "try": "", "plot": "",
		"text": "목표를 넘기면 아이템 카드 3장 중 1장을 골라요.\n남은 골드로 시너지 봉투를 사서 밭 배치 보너스도 얻어요."},
	{"title": "특성", "try": "", "plot": "",
		"text": "{inven}: 아이템 · 시너지 · 특성 · 스탯 · 도감\n{menu} 메뉴 > 특성: 크리스탈로 특성을 찍어요. 기술은 {skill}"},
]
const INTRO := {"title": "튜토리얼 복도",
	"text": "책 앞에 서면 설명이 나오고, 앞의 밭에서 직접 해 볼 수 있어요.\n안내가 필요 없으면 오른쪽 끝 계단까지 쭉 걸어가세요 →"}

const PLANTS := {
	1: preload("res://scene/plants/rice.tscn"),
	2: preload("res://scene/plants/wheat.tscn"),
	3: preload("res://scene/plants/cabbage.tscn"),
	4: preload("res://scene/plants/grape.tscn"),
	5: preload("res://scene/plants/onion.tscn"),
	6: preload("res://scene/plants/corn.tscn"),
	7: preload("res://scene/plants/bean.tscn"),
	8: preload("res://scene/plants/pumpkin.tscn"),
	9: preload("res://scene/plants/tomato.tscn"),
}
const CROP_KEYS := ["", "rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]
const PLOT_CROPS := [1, 2, 3, 5]      # 미리 심어 두는 작물 (다시 열리지 않는 것들)
const PLOT_SIZE := Vector2i(4, 2)     # 연습 밭 크기 (칸)
const PLOT_ROW := 4                   # 연습 밭 맨 윗줄 (복도 바닥 4~5줄)
const REFILL_SEC := 2.5               # 수확·뽑기 밭: 빈 칸이 이만큼 지나면 다시 채움
const GROW_SEC := 4.0                 # 직접 심은 작물이 다 자라는 데 걸리는 시간 (복도에서만)
const SORT_OFFSET := 32.0             # field.gd 와 같음 (작물 밑동 기준 y 정렬)
const DROP_DISTANCE_CUT := 150        # 수확물 튀는 거리 줄이기 (복도가 좁아서)

const TILE := 128.0                   # 타일 한 칸 (16픽셀 × 8배)
const STATION_AREA := Vector2(640, 640)   # 안내판 감지 범위: 가로 5칸, 세로는 복도 바닥 전체 (가운데로 걸어도 뜨게)
const FLOOR_MID_Y := 640.0                # 복도 바닥(3~6줄) 가운데
const CAM_TOP := -120                     # 카메라 위 끝: 위 설명 창(~168)과 아래 작물 칸 바(~930) 사이에 책 이름표~바닥이 오게

@onready var stations: Node2D = $"playerble map/stations"
@onready var world: Node2D = $"playerble map"
@onready var stairs: Area2D = $"playerble map/stairs"
@onready var player: Node2D = $"playerble map/Main Character"
@onready var tilemap: TileMapLayer = $tilemap/TileMapLayer
@onready var soil: TileMapLayer = $tilemap/soil
@onready var slots: Control = $CanvasLayer/slots
@onready var info: Control = $CanvasLayer/info
@onready var info_title: Label = $CanvasLayer/info/title
@onready var info_done: Label = $CanvasLayer/info/done
@onready var info_body: Label = $CanvasLayer/info/body
@onready var info_bg: NinePatchRect = $CanvasLayer/info/bg
const INFO_W := 1200.0     # 설명 창 너비
const INFO_GAP := 12.0     # 제목과 설명 사이

var _outlines: Array = []
var _near: Array = []      # 지금 가까이 있는 안내판 번호들 (겹칠 때 마지막 것)
var _shown := -2           # 설명 창에 나온 안내판 (-1 = 처음 안내)
var _done: Dictionary = {} # 해 본 안내판 번호 → true
var _auto: Dictionary = {} # 수확·뽑기 밭 칸 → "ripe" / "grow"
var _empty_t: Dictionary = {}  # 그 칸이 빈 채로 지난 시간
var _start_x := 0.0
var _gold0 := 0
var _leaving := false

func _ready() -> void:
	AudioManager.play_bgm("lobby")
	# 한 번 들어오면 본 것으로 저장 → 다음 판부터는 바로 게임 화면
	Global.set_tutorial_seen(true)
	# 씨앗·스탯을 게임 시작 때와 같게 (게임 화면이 시작할 때 다시 처음 상태로 돌림)
	Global.reset_for_new_game()
	# 수확물이 벽 위나 복도 밖으로 튀지 않게 덜 멀리 (350 → 200)
	Global.drop_item_distance_decrease = DROP_DISTANCE_CUT
	Global.stat_refresh()
	_gold0 = Global.current_gold
	Global.gold_changed.connect(_on_gold_changed)
	_start_x = player.global_position.x
	for i in stations.get_child_count():
		var book: Area2D = stations.get_child(i).get_node("book")
		book.get_node("book label").text = "%d. %s" % [i + 1, STEPS[i]["title"]]
		UIFactory.fit_panel(book.get_node("book panel"), book.get_node("book label"))
		book.area_entered.connect(_on_station.bind(i, true))
		book.area_exited.connect(_on_station.bind(i, false))
		var cs: CollisionShape2D = book.get_node("CollisionShape2D")
		var shape := RectangleShape2D.new()
		shape.size = STATION_AREA
		cs.shape = shape
		cs.global_position = Vector2(book.global_position.x, FLOOR_MID_Y)
		_outlines.append(OutlineHighlight.attach(book.get_node("book sprite")))
		if STEPS[i]["plot"] != "":
			_make_plot(stations.get_child(i), STEPS[i]["plot"])
	stairs.area_entered.connect(_on_stairs)
	# 출구 범위: 계단 그림 둘레만이 아니라 복도 오른쪽 끝 세로 전체 (오른쪽으로 쭉 걷기만 해도 도착)
	var exit_cs: CollisionShape2D = stairs.get_node("CollisionShape2D")
	var exit_shape := RectangleShape2D.new()
	exit_shape.size = Vector2(3 * TILE, STATION_AREA.y)
	exit_cs.shape = exit_shape
	exit_cs.global_position = Vector2(_right_tile() * TILE - 1.5 * TILE, FLOOR_MID_Y)
	OutlineHighlight.attach(stairs.get_node("stairs")).set_on(true)
	UIFactory.fit_panel(stairs.get_node("game start panel"), stairs.get_node("game start label"))
	stairs.get_node("game start panel").modulate.a = 1.0
	stairs.get_node("game start label").modulate.a = 1.0
	_show_info(-1)
	# 패드/키보드를 바꾸면 설명 글도 그 장치 기준으로 다시
	Settings.input_device_changed.connect(func(_pad):
		var i := _shown
		_shown = -2
		_show_info(i))
	_setup_camera()
	# 준비 화면 난이도 창이 캐릭터를 멈춰 둔 채로 넘어오므로 다시 움직이게
	Global.time_start()

## 카메라: 가로는 복도 끝까지, 세로는 고정 (위 설명 창·아래 작물 칸 바 사이에 복도 바닥이 오게)
func _setup_camera() -> void:
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam == null:
		return
	var view_h := 1080.0 / cam.zoom.y
	cam.limit_left = 0
	cam.limit_right = int((_right_tile() + 1) * TILE)
	cam.limit_top = CAM_TOP
	cam.limit_bottom = int(CAM_TOP + view_h)

## 복도 오른쪽 테두리 칸 x (위 테두리 오른쪽 모서리 타일 5,11 위치)
func _right_tile() -> int:
	for c in tilemap.get_used_cells():
		if c.y == 0 and tilemap.get_cell_atlas_coords(c) == Vector2i(5, 11):
			return c.x
	return tilemap.get_used_rect().end.x - 1

# ================= 연습 밭 =================

## 탁자 바로 앞에 흙 4×2칸. 칸마다 게임 밭과 같은 심기 판정(Area2D, 충돌층 4)
func _make_plot(station: Node2D, mode: String) -> void:
	var left := int(round(station.global_position.x / TILE)) - PLOT_SIZE.x / 2
	var n := 0
	for y in PLOT_SIZE.y:
		for x in PLOT_SIZE.x:
			var pos := Vector2i(left + x, PLOT_ROW + y)
			# 게임 밭의 흙 칸 (BGsheet 17,1 ~ 23,1 네 가지 중 하나)
			soil.set_cell(pos, 3, Vector2i(17 + 2 * ((pos.x * 7 + pos.y * 3) % 4), 1))
			var area := Area2D.new()
			area.collision_layer = 4
			area.collision_mask = 4
			area.add_to_group("field")
			area.position = Vector2(pos) * TILE
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(112, 112)
			cs.shape = sh
			cs.position = Vector2(64, 64)
			area.add_child(cs)
			world.add_child(area)
			area.area_entered.connect(_on_plot_entered.bind(pos))
			if mode != "empty":
				_auto[pos] = mode
				_spawn_plant(pos, PLOT_CROPS[n % PLOT_CROPS.size()], mode)
			n += 1

## 심기 (field.gd _on_field_area_entered 와 같은 규칙: 빈 칸 + 씨앗 있음)
func _on_plot_entered(_area: Area2D, pos: Vector2i) -> void:
	var crop_id: int = slots.current_selected
	if Global.is_occupied(pos) or Global.get_sa(crop_id) <= 0:
		return
	AudioManager.play_sfx("plant")
	Global.use_sa(crop_id, 1)
	_spawn_plant(pos, crop_id, "player")
	_mark_done("plant")

## 작물 하나 놓기 (field.gd _spawn_plant 와 같은 위치·정렬)
## mode: player = 직접 심음 (GROW_SEC 만에 다 자람), ripe = 바로 다 자람, grow = 반쯤 자란 채로 멈춤
func _spawn_plant(pos: Vector2i, crop_id: int, mode: String) -> void:
	var plant: Node2D = PLANTS[crop_id].instantiate()
	plant.position = Vector2(pos.x * TILE + 64, pos.y * TILE + 64 + 5) + Vector2(0, SORT_OFFSET)
	for c in plant.get_children():
		if c is Node2D:
			c.position.y -= SORT_OFFSET
	plant.add_child(RipeIndicator.new())
	plant.set("crop_id", crop_id)
	plant.set("grid_pos", pos)
	var gt: float = float(Global.get("gt_total_" + CROP_KEYS[crop_id]))
	match mode:
		"player":
			plant.set_meta("skill_speed", maxf(1.0, gt / GROW_SEC))
		"ripe":
			plant.set_meta("skill_speed", 100000.0)
		"grow":
			plant.set_meta("skill_speed", 0.0)
	# 물리 콜백(영역 닿음) 도중일 수 있으므로 지연 추가
	world.add_child.call_deferred(plant)
	if mode == "grow":
		# _ready 뒤에: 반쯤 자란 모습 (2단계)으로
		(func():
			if is_instance_valid(plant):
				plant.base_grow_time = gt * 0.5).call_deferred()
	Global.set_occupied(pos, plant)

## 수확·뽑기 밭은 비면 조금 뒤 다시 채움 (몇 번이든 해 볼 수 있게)
func _process(delta: float) -> void:
	if not _done.has(0) and absf(player.global_position.x - _start_x) > TILE:
		_mark_done("move")
	for pos in _auto:
		if Global.is_occupied(pos):
			_empty_t.erase(pos)
			continue
		if not _empty_t.has(pos):
			_empty_t[pos] = 0.0
			if _auto[pos] == "grow":
				_mark_done("remove")
		_empty_t[pos] += delta
		if _empty_t[pos] >= REFILL_SEC:
			_empty_t.erase(pos)
			_spawn_plant(pos, PLOT_CROPS[randi() % PLOT_CROPS.size()], _auto[pos])

func _on_gold_changed() -> void:
	if Global.current_gold > _gold0:
		_mark_done("gold")

## 해 보기 성공: 그 안내판에 "성공!" 표시
func _mark_done(kind: String) -> void:
	for i in STEPS.size():
		if STEPS[i]["try"] == kind and not _done.has(i):
			_done[i] = true
			if i != 0:
				AudioManager.play_sfx("highlight")
			if _shown == i:
				_pop_done()

func _pop_done() -> void:
	info_done.modulate.a = 1.0
	info_done.pivot_offset = info_done.size - Vector2(80, 28)
	info_done.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(info_done, "scale", Vector2.ONE, 0.25)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

# ================= 안내판 =================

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

## 설명 창 (화면 위, 늘 보임): 안내판 가까이 가면 그 안내, 아니면 처음 안내
func _show_info(i: int) -> void:
	if i == _shown:
		return
	_shown = i
	var step: Dictionary = INTRO if i < 0 else STEPS[i]
	info_title.text = step["title"] if i < 0 else "%d / %d  %s" % [i + 1, STEPS.size(), step["title"]]
	info_body.text = Settings.ctl(step["text"])
	_layout_info()
	info_done.modulate.a = 1.0 if _done.has(i) else 0.0
	info_done.scale = Vector2.ONE
	# 글이 바뀔 때 살짝 내려왔다 올라옴
	info.position.y = -8.0
	create_tween().tween_property(info, "position:y", 8.0, 0.2)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

## 설명 창 배치: 주황 부분 기준 사방 글자 크기 절반 여유 (UIFactory.text_pad). 설명은 늘 두 줄 높이로 잡아 창 크기가 안 바뀜
func _layout_info() -> void:
	var t_ls := info_title.label_settings
	var b_ls := info_body.label_settings
	var x := UIFactory.text_pad(t_ls.font_size)
	var y := UIFactory.text_pad(t_ls.font_size) + t_ls.outline_size / 2.0
	var th := t_ls.font.get_height(t_ls.font_size)
	info_title.position = Vector2(x, y)
	info_title.size = Vector2(INFO_W - 2 * x, th)
	info_done.position = info_title.position
	info_done.size = info_title.size
	y += th + t_ls.outline_size / 2.0 + INFO_GAP
	info_body.position = Vector2(x, y + b_ls.outline_size / 2.0)
	info_body.size = Vector2(INFO_W - 2 * x, 400)   # 높이는 넉넉히: 너비가 넘칠 때만 글자를 줄임
	UIFactory.fit_label(info_body, 20)
	var lines := maxi(info_body.text.split("\n").size(), 2)
	var bh := lines * b_ls.font.get_height(b_ls.font_size) + (lines - 1) * b_ls.line_spacing
	info_body.size.y = bh
	y += bh + b_ls.outline_size + UIFactory.text_pad(b_ls.font_size)
	info_bg.size = Vector2(INFO_W, ceilf(y / 8.0) * 8.0) / 8.0
	info.size = info_bg.size * 8.0

## 끝 계단: 밟으면 게임 시작 (안내를 안 읽고 와도 됨)
func _on_stairs(area: Area2D) -> void:
	if _leaving or not area.is_in_group("player"):
		return
	_leaving = true
	Global.time_stop()
	GlobalCanvas.white_transition("res://scene/major scene/main_game.tscn")
