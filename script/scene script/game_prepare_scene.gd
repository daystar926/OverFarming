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
		# 게임 화면 전에 튜토리얼 복도 (필요 없으면 복도 끝 계단으로 바로)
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


func _on_skin_left_button_pressed() -> void:
	Global.tween_ddiyong($"CanvasLayer/skin change con/skin left button")
	if Global.start_item == Global.start_item_list.size():
		Global.start_item = 1
	else:
		Global.start_item += 1
	skin_name_change()
	Global.start_item_change()

func _on_skin_right_button_pressed() -> void:
	Global.tween_ddiyong($"CanvasLayer/skin change con/skin right button")
	if Global.start_item == 1:
		Global.start_item = 2
	else:
		Global.start_item -= 1
	skin_name_change()
	Global.start_item_change()

func skin_name_change():
	skin_name_label.text = str(Global.start_item_name[Global.start_item])
	skin_effect_label.text = str(Global.start_item_effect.get(Global.start_item, ""))

func _on_skin_apply_button_pressed() -> void:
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
