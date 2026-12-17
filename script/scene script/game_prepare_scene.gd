extends Control
@onready var book_sprite: AnimatedSprite2D = $"playerble map/book/book sprite"
@onready var shelf_sprite: AnimatedSprite2D = $"playerble map/shelf/shelf sprite"
@onready var game_start_label: Label = $"playerble map/stairs/game start label"
@onready var book_label: Label = $"playerble map/book/book label"
@onready var shelf_label: Label = $"playerble map/shelf/shelf label"
@onready var book_panel: NinePatchRect = $"playerble map/book/book panel"
@onready var shelf_panel: NinePatchRect = $"playerble map/shelf/shelf panel"
@onready var game_start_panel: NinePatchRect = $"playerble map/stairs/game start panel"
@onready var tuto_label: Label = $"CanvasLayer/tuto label"
@onready var skin_left_button: TextureButton = $"CanvasLayer/skin change con/skin left button"
@onready var skin_right_button: TextureButton = $"CanvasLayer/skin change con/skin right button"
@onready var skin_name_label: Label = $"CanvasLayer/skin change con/skin name label"

@onready var skin_apply_button: TextureButton = $"CanvasLayer/skin change con/skin apply button"
@onready var skin_effect_panel: Control = $"CanvasLayer/skin change con/skin effect panel"
@onready var skin_effect_label: Label = $"CanvasLayer/skin change con/skin effect panel/skin effect label"

var ui_selected = 0 # 0은 아무것도 아님, 1은 도감, 2는 기본 아이템, 3은 게임 시작

## 가까이 가면 켜지는 상호작용 테두리 (script/outline_highlight.gd)
var book_outline: OutlineHighlight
var shelf_outline: OutlineHighlight
var stairs_outline: OutlineHighlight

func _ready() -> void:
	AudioManager.play_bgm("lobby")
	book_outline = OutlineHighlight.attach(book_sprite)
	shelf_outline = OutlineHighlight.attach(shelf_sprite)
	stairs_outline = OutlineHighlight.attach($"playerble map/stairs/stairs")
	_setup_arrows()
	# 이름표 패널을 글에 맞춤 (주황 부분 기준 글자 크기 절반 여유)
	UIFactory.fit_panel(book_panel, book_label)
	UIFactory.fit_panel(shelf_panel, shelf_label)
	UIFactory.fit_panel(game_start_panel, game_start_label)
	skin_name_change()
	_update_tuto_text()
	Settings.input_device_changed.connect(func(_pad): _update_tuto_text())

## 왼쪽 아래 조작 안내: 패드가 연결됐거나 패드를 쓰면 패드 버튼, 키보드·마우스를 쓰면 키보드 키
const TUTO_KEYBOARD := "이동: W, A, S, D\n작물 심기: 마우스 우클릭\n상호작용/수확: 마우스 좌클릭\n회수: Q\n배속: <, >\n작물 선택: 숫자 키/마우스 스크롤\n인벤토리: Tab"
const TUTO_PAD := "이동: 왼쪽 스틱\n작물 심기: R2\n상호작용/수확: L2\n회수: Y\n작물 선택: L1, R1\n인벤토리: Back"
func _update_tuto_text() -> void:
	tuto_label.text = TUTO_PAD if Settings.using_pad else TUTO_KEYBOARD

# 키보드 Space 와 게임패드 A 모두 받도록 _unhandled_input 사용
func _unhandled_input(event: InputEvent) -> void:
	if difficulty_panel or guidebook_popup:
		return
	if event.is_action_pressed("SPACEBAR"):
		match ui_selected:
			0:
				return
			1:
				open_guidebook()
			2:
				skin_change_mod()
			3:
				open_difficulty_panel()

## 책: 도감만 창으로 (Tab 창 "도감" 탭과 같은 내용)
var guidebook_popup: Control = null
func open_guidebook() -> void:
	Global.time_stop()  # 창이 떠 있는 동안 캐릭터 멈춤
	guidebook_popup = GuidebookPanel.open_popup($CanvasLayer)
	guidebook_popup.closed.connect(func():
		guidebook_popup = null
		Global.time_start())

## 계단: 난이도를 고르고 게임 시작
var difficulty_panel: Control = null
func open_difficulty_panel() -> void:
	Global.time_stop()  # 창이 떠 있는 동안 캐릭터 멈춤
	difficulty_panel = preload("res://scene/difficulty_panel.tscn").instantiate()
	difficulty_panel.closed.connect(func():
		difficulty_panel = null
		Global.time_start())
	difficulty_panel.chosen.connect(func(i: int):
		Global.difficulty = i
		# 처음 한 번만 게임 화면 전에 튜토리얼 복도 (본 뒤로는 바로 게임. 설정 > 조작 > 튜토리얼 켜기 로 다시 봄)
		if Global.tutorial_seen:
			GlobalCanvas.white_transition("res://scene/major scene/main_game.tscn")
		else:
			GlobalCanvas.white_transition("res://scene/major scene/tutorial_hall.tscn"))
	$CanvasLayer.add_child(difficulty_panel)

func skin_change_mod():
	skin_name_change()
	Global.skin_change()
	tuto_label_hide()
	var tween = create_tween()
	tween.tween_property(skin_left_button, "scale", Vector2(1,1) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_right_button, "scale", Vector2(1,1) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_name_label, "scale", Vector2(1,1) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_apply_button, "scale", Vector2(1,1) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_effect_panel, "scale", Vector2(1,1) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_callback(func():
		skin_left_button.disabled = false
		skin_right_button.disabled = false
		).set_delay(0.25)

func skin_change_mod_exit():
	skin_left_button.disabled = true
	skin_right_button.disabled = true
	Global.skin_change()
	tuto_label_hide()
	var tween = create_tween()
	tween.tween_property(skin_left_button, "scale", Vector2(0,0) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_right_button, "scale",Vector2(0,0) , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_name_label, "scale", Vector2(0,0)  , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_apply_button, "scale", Vector2(0,0)  , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(skin_effect_panel, "scale", Vector2(0,0)  , 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)


func tuto_label_hide():
	var tween = create_tween()
	tween.tween_property(tuto_label, "position", Vector2(-500, 687), 0.4)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_QUART)

func tuto_label_show():
	var tween = create_tween()
	tween.tween_property(tuto_label, "position", Vector2(47, 687), 0.4)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)

func title_show_tween(node):
	var tween = create_tween()
	tween.tween_property(node, "modulate", Color(1,1,1,1), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUAD)
	
func title_hide_tween(node):
	var tween = create_tween()
	tween.tween_property(node, "modulate", Color(1,1,1,0), 0.3)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_QUAD)

func ddiyong_tween(node):
	node.scale = Vector2(8, 8)
	var current_scale = Vector2(8, 8)
	var target_scale = Vector2(current_scale.x * 0.8, current_scale.y * 1.4)
	
	var tween = create_tween()
	tween.tween_property(node, "scale", target_scale, 0.05)
	tween.tween_property(node, "scale", current_scale, 0.05)

func _on_book_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player"):
		return
	ddiyong_tween(book_sprite)
	book_sprite.play("open")
	
	title_show_tween(book_label)
	title_show_tween(book_panel)
	book_outline.set_on(true)
	ui_selected = 1
	
func _on_book_area_exited(area: Area2D) -> void:
	if not area.is_in_group("player"):
		return
	book_sprite.play("close")
	ddiyong_tween(book_sprite)
	title_hide_tween(book_label)
	title_hide_tween(book_panel)
	book_outline.set_on(false)
	ui_selected = 0

func _on_shelf_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player"):
		return
	shelf_sprite.play("open")
	ddiyong_tween(shelf_sprite)
	title_show_tween(shelf_label)
	title_show_tween(shelf_panel)
	shelf_outline.set_on(true)
	ui_selected = 2

func _on_shelf_area_exited(area: Area2D) -> void:
	if not area.is_in_group("player"):
		return
	shelf_sprite.play("close")
	ddiyong_tween(shelf_sprite)
	title_hide_tween(shelf_label)
	title_hide_tween(shelf_panel)
	shelf_outline.set_on(false)
	ui_selected = 0
	
func _on_stairs_area_entered(area: Area2D) -> void:
	title_show_tween(game_start_label)
	title_show_tween(game_start_panel)
	stairs_outline.set_on(true)
	ui_selected = 3

func _on_stairs_area_exited(area: Area2D) -> void:
	title_hide_tween(game_start_label)
	title_hide_tween(game_start_panel)
	stairs_outline.set_on(false)
	ui_selected = 0


## 화살표: 잠긴 것도 전부 돌아보며 구경 (1 → 2 → … → 마지막 → 1)
func _on_skin_left_button_pressed() -> void:
	Global.tween_ddiyong($"CanvasLayer/skin change con/skin left button")
	Global.start_item = wrapi(Global.start_item + 1, 1, Global.start_item_list.size() + 1)
	skin_name_change()
	Global.start_item_change()

func _on_skin_right_button_pressed() -> void:
	Global.tween_ddiyong($"CanvasLayer/skin change con/skin right button")
	Global.start_item = wrapi(Global.start_item - 1, 1, Global.start_item_list.size() + 1)
	skin_name_change()
	Global.start_item_change()

## 이름·효과 글 + 잠김 표시. 잠긴 것은 적용 버튼을 끄고 "잠겨있음", 효과 창에 해금 조건 한 줄 더
const LOCKED_BUTTON_TINT := Color(0.6, 0.6, 0.6)
func skin_name_change():
	var id: int = Global.start_item
	var unlocked := Global.is_start_item_unlocked(id)
	skin_name_label.text = str(Global.start_item_name[id])
	var effect := str(Global.start_item_effect.get(id, ""))
	if not unlocked:
		effect += "\n해금: " + str(Global.start_item_unlock_text[id])
	skin_effect_label.text = effect
	_fit_effect_panel()
	skin_apply_button.disabled = not unlocked
	skin_apply_button.modulate = Color.WHITE if unlocked else LOCKED_BUTTON_TINT
	$"CanvasLayer/skin change con/skin apply button/skin apply label".text = "적용" if unlocked else "잠겨있음"

## 효과 창 크기를 글에 맞춤: 패널(panel 5, 8배) 안쪽 주황 부분 기준으로 위아래·양옆에 글자 크기 절반 여유
func _fit_effect_panel() -> void:
	var nine: NinePatchRect = skin_effect_panel.get_node("NinePatchRect")
	var bd := UIFactory.panel_border(nine.texture)
	var pad := ceilf(skin_effect_label.label_settings.font_size / 2.0)
	var need := UIFactory.text_size(skin_effect_label) + Vector2(pad, pad) * 2
	var size_px := Vector2(ceilf(need.x / 8.0) + bd[0] + bd[2], ceilf(need.y / 8.0) + bd[1] + bd[3])
	size_px.x = maxf(size_px.x, 100)
	var panel_size := size_px * 8
	nine.size = size_px
	# 글(전체 칸 가운데)이 주황 부분 가운데에 오게 위아래 테두리 차이만큼 내림
	skin_effect_label.offset_top = (bd[1] - bd[3]) * 4.0
	skin_effect_panel.offset_left = -panel_size.x / 2
	skin_effect_panel.offset_right = panel_size.x / 2
	skin_effect_panel.offset_top = -28 - panel_size.y
	skin_effect_panel.offset_bottom = -28
	skin_effect_panel.pivot_offset = panel_size / 2

func _on_skin_apply_button_pressed() -> void:
	if not Global.is_start_item_unlocked(Global.start_item):
		return
	Global.tween_ddiyong($"CanvasLayer/skin change con/skin apply button")
	skin_change_mod_exit()
	tuto_label_show()
	Global.skin_change_finish()
	


## ---------- 시작 아이템 화살표 움직임 ----------
## 가만히 있을 때: 바깥쪽으로 1픽셀(원본 그림 기준, 24배라 24px)씩 들썩
## 마우스를 올리면: 바깥쪽으로 더 나가고 밝아짐. 크기는 안 바꿈 (픽셀이 깨지지 않게)
const ARROW_PIXEL := 24.0
var _arrow_base := {}
var _arrow_tween := {}

func _setup_arrows() -> void:
	for b in [skin_left_button, skin_right_button]:
		_arrow_base[b] = b.position
		b.mouse_entered.connect(_arrow_hover.bind(b, true))
		b.mouse_exited.connect(_arrow_hover.bind(b, false))
		_arrow_idle(b)

func _arrow_dir(b: Control) -> float:
	return -1.0 if b == skin_left_button else 1.0

func _arrow_new_tween(b: Control) -> Tween:
	if _arrow_tween.has(b) and _arrow_tween[b]:
		_arrow_tween[b].kill()
	var t := b.create_tween()
	_arrow_tween[b] = t
	return t

func _arrow_idle(b: Control) -> void:
	var base: Vector2 = _arrow_base[b]
	var t := _arrow_new_tween(b)
	t.tween_property(b, "modulate", Color.WHITE, 0.1)
	t.tween_property(b, "position:x", base.x, 0.1)
	t.tween_callback(func():
		var loop := _arrow_new_tween(b).set_loops()
		loop.tween_property(b, "position:x", base.x + _arrow_dir(b) * ARROW_PIXEL, 0.4)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		loop.tween_property(b, "position:x", base.x, 0.4)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))

func _arrow_hover(b: Control, on: bool) -> void:
	if not on:
		_arrow_idle(b)
		return
	if b.disabled:
		return
	var base: Vector2 = _arrow_base[b]
	var t := _arrow_new_tween(b)
	t.tween_property(b, "position:x", base.x + _arrow_dir(b) * ARROW_PIXEL * 2.0, 0.15)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(b, "modulate", Color(1.3, 1.3, 1.3), 0.15)
