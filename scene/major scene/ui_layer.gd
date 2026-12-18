extends CanvasLayer
@onready var setting_ui: Control = $"setting UI"
@onready var gold_label: Label = $"UI/gold panel/yield"
@onready var pause_con: Control = $"pause con"
@onready var continue_button: TextureButton = $"pause con/NinePatchRect/continue button"
@onready var option_button: TextureButton = $"pause con/NinePatchRect/option button"
@onready var quit_button: TextureButton = $"pause con/NinePatchRect/quit button"
@onready var skill_button: TextureButton = $"pause con/NinePatchRect/skill button"
@onready var goal_gold: Label = $"UI/gold panel/goal gold"
@onready var day_label: RichTextLabel = $"round ui/day label"
@onready var main_character: CharacterBody2D = $"../actual field/Main Character"
@onready var debug_label: Label = $"debug con/debug label"
@onready var time_modulate: CanvasModulate = $"../CanvasModulate"
@onready var current_gold: Label = $Control/yield

@onready var speed_button: TextureButton = $"setting UI/HBoxContainer/speed button"
# (미사용, 노드 없음) @onready var time_image: TextureRect = $"UI/clork/time image"
@onready var qause_color_mat: ColorRect = $"pause con/qause color mat"
@onready var coin_anim: AnimatedSprite2D = $"Control/coin anim"
@onready var debug_label_2: Label = $"Control/debug label2"
@onready var day_label2: Label = $"../labels/day"
@onready var goal_gold_label: Label = $"../labels/goal gold"

var time_controlable = true
# Called when the node enters the scene tree for the first time.

func _ready() -> void:
	# 월드가 멈춰도(Global.set_game_paused) UI 는 계속 돌아야 함
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.reset_for_new_game()
	Global.gold_changed.connect(gold_changed)
	gold_changed()
	time_modulate.time_tick.connect(set_daytime)
	# 먼 배경 하늘의 해·달 (script/sun_moon.gd)
	var sky := get_node_or_null("../Parallax2D") as Parallax2D
	if sky:
		SunMoon.attach(sky, time_modulate)
	time_modulate.night_time.connect(round_check)
	Global.ui_hide_signal.connect(ui_hide)
	Global.ui_show_signal.connect(ui_show)
	onready_text_anim()
	
	coin_anim.play("default")
	coin_anim.add_to_group("hud_coin")   # 주운 동전이 날아올 곳 (script/pickup_feel.gd)
	_gold_shown = Global.current_gold
	current_gold.text = str(Global.format_num_custom(Global.current_gold)) + " G"
	# 스킬 트리 액티브 기술 표시 (단비, 시간 멈춰!)
	add_child(preload("res://script/skill_hud.gd").new())
	# Tab 창 탭 (아이템/시너지/특성/스탯/도감)
	detail_tabs = preload("res://script/detail_tabs.gd").new()
	detail_tabs.name = "detail tabs"
	add_child(detail_tabs)
	detail_tabs.setup(self)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	debug_label.text = "이속: " + str(Global.total_move_speed)

## 씬 안의 모든 버튼 포커스를 해제해 키 입력 오염을 막는 함수
func disable_button_focus(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton:
			child.focus_mode = Control.FOCUS_NONE
		disable_button_focus(child)

func round_check():
	current_time_scale = 1
	engine_speed_setting()
	AudioManager.play_sfx("day over")
	time_modulate.fast_forward_to(Global.current_round, 23, 0)
	
	Global.time_stop()
	# 밭에 남은 수확물이 캐릭터에게 빨려 들어감 (script/pickup_feel.gd). 다 먹을 때까지 기다린 뒤 목표 체크
	var vacuum_sec := PickupFeel.vacuum(get_tree())
	if vacuum_sec > 0.0:
		await get_tree().create_timer(vacuum_sec).timeout
	# 막 주운 수확물의 골드(줍기 연출 0.2초 뒤 지급)가 목표 체크에서 빠지지 않도록 잠깐 기다린다
	await get_tree().create_timer(0.3).timeout
	Global.round_clear_check()
	Global.ui_hide()
	gold_changed()
	time_controlable = false
	var rcs = preload("res://scene/round_check_scene.tscn").instantiate()
	add_child(rcs)
	rcs.rcs_exit.connect(next_day_start)
	

func next_day_start():
	time_modulate.go_to_next_morning()
	await $"../actual field/Main Character".zoom_for_ch()
	# 다음 라운드 애니메이션 나온 뒤에 아래 실행
	morning_text_anim()
	Global.ui_show()
	Global.time_start()
	gold_changed()
	time_controlable = true

func onready_text_anim():
	day_label.text = "[wave amp=150 freq=10 connected=1]DAY " + str(Global.current_round)
	var tween = create_tween()
	tween.tween_property(day_label, "position", Vector2(551, 80), 0.35)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)\
		.set_delay(1)
	tween.tween_interval(1.5)
	tween.tween_property(day_label, "position", Vector2(551, -550), 0.35)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_BACK)

func morning_text_anim():
	day_label.text = "[wave amp=150 freq=10 connected=1]DAY " + str(Global.current_round)
	var tween = create_tween()
	tween.tween_property(day_label, "position", Vector2(551, 80), 0.35)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.tween_interval(1.5)
	tween.tween_property(day_label, "position", Vector2(551, -550), 0.35)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_BACK)



func set_daytime(day, hour, minute):
	
	if hour == 12:
		debug_label_2.text = "오후 12시 " + str(minute) + "분"
	elif hour > 12:
		debug_label_2.text = "오후 " + str(hour - 12) + "시 " + str(minute) + "분"
	else:
		debug_label_2.text = "오전 " + str(hour) + "시 " + str(minute) + "분"
	
	
	
	
var _gold_shown := 0.0
var _gold_tween: Tween
func gold_changed():
	# 골드가 늘면 숫자가 빠르게 올라감 (script/pickup_feel.gd). 줄면 바로
	if _gold_tween and _gold_tween.is_valid():
		_gold_tween.kill()
	if PickupFeel.on and is_node_ready() and Global.current_gold > _gold_shown:
		_gold_tween = create_tween()
		_gold_tween.tween_method(_show_gold, _gold_shown, float(Global.current_gold), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		_show_gold(Global.current_gold)
	goal_gold.text = str(Global.format_num_custom(Global.get_clear_requirement(Global.current_round))) + " G"
	Global.tween_ddiyong(gold_label)
	day_label2.text = "DAY %d / %d" % [Global.current_round, Global.get_max_round()]
	goal_gold_label.text = "목표 금액: " + str(Global.format_num_custom(Global.get_clear_requirement(Global.current_round))) + " G"
	
func _show_gold(v: float) -> void:
	_gold_shown = v
	current_gold.text = str(Global.format_num_custom(int(round(v)))) + " G"

func _on_button_pressed() -> void:
	Global.additional_move_speed += 30
	Global.stat_refresh()

var is_qaused = false
var current_time_scale = 1
var is_detail_opened = false
func _input(event: InputEvent) -> void:
	if not time_controlable:
		return
	if event.is_action_pressed("tab"):
		if not is_qaused:
			if is_detail_opened:
				_on_detail_panel_close_button_pressed()
				get_viewport().set_input_as_handled()
			else:
				detail_panel_open()
				get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if time_controlable:
		# 배속 키: > 는 멈춤 → 1배 → 2배, < 는 거꾸로. 일시정지 메뉴·Tab 창이 열려 있으면 안 바뀜
		if Input.is_action_just_pressed("speed_up"):
			if is_qaused or is_detail_opened or current_time_scale >= MAX_TIME_SCALE:
				return
			current_time_scale += 1
			engine_speed_setting()
		elif Input.is_action_just_pressed("speed_down"):
			if is_qaused or is_detail_opened or current_time_scale <= 0:
				return
			current_time_scale -= 1
			engine_speed_setting()
		elif Input.is_action_just_pressed("escape"):
			if not is_detail_opened:
				if is_qaused:
					_on_continue_button_pressed()
				else:
					_on_back_button_pressed()
			if is_detail_opened:
				
				_on_detail_panel_close_button_pressed()
				get_viewport().set_input_as_handled()


## 배속: 0 = 멈춤, 1 = 1배, 2 = 2배 (최대 2배). 버튼 하나로 1배 → 2배 → 멈춤 → 1배 순서로 바뀜
## 멈춤은 Engine.time_scale 을 0으로 만들지 않고 Global.set_game_paused("speed") 로 월드만 멈춘다
## 2배는 엔진 배속이 아니라 Global.game_speed (작물 성장·이동·수확물 퍼짐·하루 시계만 빨라지고 이펙트는 그대로)
const MAX_TIME_SCALE := 2
const SPEED_ICONS := {
	0: preload("res://Assets/images/UI/icon pause.png"),
	1: preload("res://Assets/images/UI/icon time scale 1.png"),
	2: preload("res://Assets/images/UI/icon time scale 2.png"),
}
func engine_speed_setting(): # 시간 배속 감속 잠금은 클리어씬 소환함수, next_day_start() 함수에서 처리
	current_time_scale = clampi(current_time_scale, 0, MAX_TIME_SCALE)
	Engine.time_scale = 1.0
	Global.game_speed = maxf(current_time_scale, 1)
	Global.set_game_paused("speed", current_time_scale == 0)
	var icon: Texture2D = SPEED_ICONS[current_time_scale]
	speed_button.texture_normal = icon
	speed_button.texture_pressed = icon
	speed_button.texture_hover = icon


func _on_button_2_pressed() -> void:
	time_modulate.go_to_next_morning()
	Global.time_start()

@onready var slots: Control = $slots
@onready var ui: Control = $UI

func ui_hide():
	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(slots, "position", Vector2(0, 250), 0.6)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(ui, "position", Vector2(-550, 0), 0.6)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_BACK)


func ui_show():
	gold_label.text = str(Global.format_num_custom(Global.current_gold)) + " G"
	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(slots, "position", Vector2(0, 0), 0.6)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(ui, "position", Vector2(0, 0), 0.6)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_BACK)


func pause_panel_show():
	
	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(pause_con, "position", Vector2(0, 0), 0.3)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(qause_color_mat, "color", Color(0,0,0, 0.3), 0.3)
	tween.tween_callback(func():
		continue_button.focus_mode = Control.FOCUS_ALL
		option_button.focus_mode = Control.FOCUS_ALL
		quit_button.focus_mode = Control.FOCUS_ALL
		skill_button.focus_mode = Control.FOCUS_ALL
		continue_button.disabled = false
		option_button.disabled = false
		quit_button.disabled = false
		skill_button.disabled = false
	)


func pause_panel_hide():

	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(pause_con, "position", Vector2(0, 1080), 0.3)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(qause_color_mat, "color", Color(0,0,0, 0), 0.3)
		

func _on_speed_button_pressed() -> void:
	# 1배 → 2배 → 멈춤 → 1배
	match current_time_scale:
		1: current_time_scale = 2
		2: current_time_scale = 0
		_: current_time_scale = 1
	Global.tween_ddiyong(speed_button)
	engine_speed_setting()


func _on_ui_show_area_2d_area_entered(area: Area2D) -> void:
	ui_show()


func _on_ui_show_area_2d_area_exited(area: Area2D) -> void:
	ui_hide()
	

var ex_time_scale

func _on_back_button_pressed() -> void:
	is_qaused = true
	$"pause con/NinePatchRect/retry button/Label".text = "재시도"
	pause_panel_show()
	disable_button_focus(self)
	Global.set_game_paused("menu", true)


func _on_continue_button_pressed() -> void:
	continue_button.focus_mode = Control.FOCUS_NONE
	option_button.focus_mode = Control.FOCUS_NONE
	quit_button.focus_mode = Control.FOCUS_NONE
	skill_button.focus_mode = Control.FOCUS_NONE
	continue_button.disabled = true
	option_button.disabled = true
	quit_button.disabled = true
	skill_button.disabled = true
	pause_panel_hide()
	disable_button_focus(self)
	Global.set_game_paused("menu", false)
	is_qaused = false
	retry_count = false

var settings_panel: Control = null
func _on_option_button_pressed() -> void:
	if settings_panel:
		return
	settings_panel = preload("res://scene/settings_panel.tscn").instantiate()
	settings_panel.closed.connect(func(): settings_panel = null)
	add_child(settings_panel)


## 크리스탈 스킬 트리 (docs/design/skill_tree.md). 판이 시작된 뒤 일시정지 메뉴에서 연다
var skill_tree_panel: Control = null
func _on_skill_button_pressed() -> void:
	if skill_tree_panel:
		return
	skill_tree_panel = preload("res://scene/skill_tree_panel.tscn").instantiate()
	skill_tree_panel.closed.connect(func(): skill_tree_panel = null)
	add_child(skill_tree_panel)


func _on_quit_button_pressed() -> void:
	current_time_scale = 1
	Global.clear_game_pause()
	GlobalCanvas.white_transition("res://scene/major scene/game_prepare_scene.tscn")


var retry_count = false
func _on_retry_button_pressed() -> void:
	if retry_count:
		current_time_scale = 1
		Global.clear_game_pause()
		Global.reset_for_new_game()
		GlobalCanvas.white_transition("res://scene/major scene/main_game.tscn")
	else:
		$"pause con/NinePatchRect/retry button/Label".text = "진짜로?"
		retry_count = true





@onready var detail: Control = $detail
@onready var inventory_button: TextureButton = $"detail/inventory button"
@onready var stat_button: TextureButton = $"detail/stat button"
@onready var guidebook_button: TextureButton = $"detail/guidebook button"
@onready var detail_panel_close_button: TextureButton = $"detail/detail panel close button"
@onready var inven_grid: GridContainer = $"detail/panel/inven con/ScrollContainer/inven grid"
@onready var inven_msg_label: Label = $"detail/panel/inven con/inven msg label"

@onready var detail_buttons: Array = [inventory_button, stat_button, guidebook_button, detail_panel_close_button]
@onready var inven_con: MarginContainer = $"detail/panel/inven con"
@onready var stat_con: MarginContainer = $"detail/panel/stat con"
@onready var guidebook_con: MarginContainer = $"detail/panel/guidebook con"


######################### 인벤 패널 ##########################

var detail_tabs: Node
func detail_panel_open():
	is_detail_opened = true
	detail_tabs.refresh()
	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(detail, "position", Vector2(0,0), 0.5)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_callback(func():button_enable()).set_delay(0.3)
	Global.set_game_paused("detail", true)


func _on_detail_panel_close_button_pressed() -> void:
	is_detail_opened = false
	ItemTooltip.hide_all()
	# 클릭으로 포커스를 받은 칸이 닫힌 뒤에도 정보 창을 붙잡지 않게
	get_viewport().gui_release_focus()
	button_disable()
	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(detail, "position", Vector2(0,-1200), 0.5)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_QUART)
	Global.set_game_paused("detail", false)

func button_enable():
	for buttons in detail_buttons:
		buttons.disabled = false
		
func button_disable():
	for buttons in detail_buttons:
		buttons.disabled = true

const SLOT_SCENE: PackedScene = preload("res://scene/detail_inven_slot.tscn")


func inven_refresh() -> void:
	inven_msg_label.visible = false
	# 즉시 떼어낸 뒤 삭제해야 다음 줄의 add_child와 섞이지 않습니다
	for child in inven_grid.get_children():
		inven_grid.remove_child(child)
		child.queue_free()

	for item in Global.item_inventory:
		var slot = SLOT_SCENE.instantiate()
		inven_grid.add_child(slot)
		slot._set_item_data(item)

	inven_msg_label.visible = Global.item_inventory.is_empty()
	await get_tree().process_frame


## 탭 바꾸기는 detail_tabs.gd 가 맡음 (아이템 0 / 시너지 1 / 특성 2 / 스탯 3 / 도감 4)
func _on_inventory_button_pressed() -> void:
	detail_tabs.select(0)


func _on_stat_button_pressed() -> void:
	detail_tabs.select(3)


func _on_guidebook_button_pressed() -> void:
	detail_tabs.select(4)
