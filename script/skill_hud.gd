extends Control
## 스킬 트리 액티브 기술(단비, 시간 멈춰!) 표시와 사용 (Shift / 패드 X = 입력 액션 "skill")
## 특성 타이머(단비·시간 멈춰!·밥심)도 여기서 줄인다. ui_layer.gd 가 만들어 붙임

const PANEL := preload("res://Assets/images/UI/panel 5.png")
const ACTIVES := ["g5a", "f5b"]  # 단비, 시간 멈춰!

var _box: NinePatchRect
var _labels := {}  # id -> Label
var _time_running := true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Global.skills_changed.connect(_build)
	Global.time_stop_signal.connect(func(): _time_running = false)
	Global.time_start_signal.connect(func(): _time_running = true)
	_build()

func _build() -> void:
	if _box:
		_box.queue_free()
		_box = null
	_labels.clear()
	var ids: Array = []
	for id in ACTIVES:
		if Global.has_skill(id):
			ids.append(id)
	if ids.is_empty():
		return
	# panel 5 는 작게 만들고 ×8 (여백 4)
	# 여백: 테두리 안쪽 주황 부분에서 글자 크기 절반 (UIFactory.text_pad), 줄 높이 48, 줄 사이 10
	var pad := ceilf(UIFactory.text_pad(26) / 8.0) * 8.0
	var w := 560.0
	var h := pad * 2 + 48.0 * ids.size() + 10.0 * (ids.size() - 1)
	_box = NinePatchRect.new()
	_box.texture = PANEL
	_box.patch_margin_left = 4
	_box.patch_margin_top = 4
	_box.patch_margin_right = 4
	_box.patch_margin_bottom = 4
	_box.size = Vector2(w, h) / 8.0
	_box.scale = Vector2(8, 8)
	_box.position = Vector2(1920 - w - 24, 1080 - h - 150)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	for i in ids.size():
		var id: String = ids[i]
		var row := Control.new()
		row.scale = Vector2.ONE / 8.0  # 상자 안은 ×8 이라 되돌림
		row.position = Vector2(pad, pad + 58 * i) / 8.0
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(row)
		var icon_tex: Texture2D = load(SkillList.get_data(id)["icon"])
		var icon := TextureRect.new()
		icon.texture = icon_tex
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.scale = Vector2.ONE * (48.0 / icon_tex.get_width())
		row.add_child(icon)
		var l := UIFactory.label("", 26, UIFactory.COLOR_DARK, 0)
		l.position = Vector2(60, 0)
		l.size = Vector2(w - pad * 2 - 60, 48)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		_labels[id] = l
	_refresh()

func _process(delta: float) -> void:
	if Global.is_game_paused():  # UI 라서 멈춤 중에도 돌지만, 기술 시간은 멈춤
		_refresh()
		return
	Global.skill_rain_left = maxf(Global.skill_rain_left - delta, 0.0)
	Global.skill_freeze_left = maxf(Global.skill_freeze_left - delta, 0.0)
	Global.skill_rice_boost_left = maxf(Global.skill_rice_boost_left - delta, 0.0)
	_refresh()

func _refresh() -> void:
	for id in _labels:
		var name_: String = SkillList.get_data(id)["name"]
		var left: float = Global.skill_rain_left if id == "g5a" else Global.skill_freeze_left
		var day: int = Global.skill_rain_day if id == "g5a" else Global.skill_freeze_day
		var state := ""
		if left > 0.0:
			state = "%s  %d초" % [name_, ceili(left)]
		elif day == Global.current_round:
			state = "%s  내일 다시" % name_
		else:
			state = "[%s]  %s" % [Settings.key("skill"), name_]  # 패드/키보드에 맞춰
		_labels[id].text = state

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skill"):
		use_skill()

## 액티브 기술 쓰기 (둘 다 찍었으면 한 번에 둘 다). 하루 1번
func use_skill() -> void:
	if not _time_running or Global.is_game_paused():
		return
	var used := false
	if Global.has_skill("g5a") and Global.skill_rain_day != Global.current_round:
		Global.skill_rain_day = Global.current_round
		Global.skill_rain_left = 10.0
		Global.skill_toast.emit("단비! 10초 동안 작물 4배 빨리 자람")
		used = true
	if Global.has_skill("f5b") and Global.skill_freeze_day != Global.current_round:
		Global.skill_freeze_day = Global.current_round
		Global.skill_freeze_left = 10.0
		Global.skill_toast.emit("시간 멈춰! 10초 동안 시계가 멈춤")
		used = true
	if used:
		AudioManager.play_sfx("highlight")
		get_viewport().set_input_as_handled()
