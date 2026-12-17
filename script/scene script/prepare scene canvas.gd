extends CanvasLayer
@onready var pause_con: Control = $"pause con"
@onready var qause_color_mat: ColorRect = $"pause con/qause color mat"
@onready var continue_button: TextureButton = $"pause con/NinePatchRect/continue button"
@onready var option_button: TextureButton = $"pause con/NinePatchRect/option button"
@onready var quit_button: TextureButton = $"pause con/NinePatchRect/quit button"

var is_qaused = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# 일시정지 중에도 ESC·버튼이 먹도록 (캐릭터는 멈춤)
	process_mode = Node.PROCESS_MODE_ALWAYS


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _unhandled_key_input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("escape"):
		if is_qaused:
			_on_continue_button_pressed()
		else:
			_on_back_button_pressed()
		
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
		continue_button.disabled = false
		option_button.disabled = false
		quit_button.disabled = false
	)


func pause_panel_hide():

	var tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(pause_con, "position", Vector2(0, 1080), 0.3)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(qause_color_mat, "color", Color(0,0,0, 0), 0.3)

## 씬 안의 모든 버튼 포커스를 해제해 키 입력 오염을 막는 함수
func disable_button_focus(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton:
			child.focus_mode = Control.FOCUS_NONE
		disable_button_focus(child)

func _on_back_button_pressed() -> void:
	is_qaused = true
	pause_panel_show()
	disable_button_focus(self)
	Global.set_game_paused("menu", true)


func _on_continue_button_pressed() -> void:
	continue_button.focus_mode = Control.FOCUS_NONE
	option_button.focus_mode = Control.FOCUS_NONE
	quit_button.focus_mode = Control.FOCUS_NONE
	continue_button.disabled = true
	option_button.disabled = true
	quit_button.disabled = true
	pause_panel_hide()
	disable_button_focus(self)
	Global.set_game_paused("menu", false)
	is_qaused = false

## 설정 창 (게임 화면 일시정지 메뉴와 같은 것)
var settings_panel: Control = null
func _on_option_button_pressed() -> void:
	if settings_panel:
		return
	settings_panel = preload("res://scene/settings_panel.tscn").instantiate()
	settings_panel.closed.connect(func(): settings_panel = null)
	add_child(settings_panel)


func _on_quit_button_pressed() -> void:
	GlobalCanvas.white_transition("res://scene/major scene/main lobby.tscn")
