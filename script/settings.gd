extends Node
## 게임 설정 (자동 로드 `Settings`)
## 설정 항목은 아래 CATEGORIES 에 한 줄씩 추가하면 설정 화면에 자동으로 나타난다.
##   type "percent" : 0~100%, 10단위 (볼륨 등)
##   type "choice"  : options 중 하나 선택 (값은 0부터의 번호)
##   type "info"    : 값 없이 안내 문구만 (lines). device 가 "keyboard"/"pad" 면 그 장치를 쓸 때만 보임
##   type "button"  : 한 번 누르는 버튼 (button = 버튼 글, done = 눌린 뒤 글, action = run_action 에서 할 일). 값 저장 없음

const SAVE_PATH := "user://settings.cfg"

const CATEGORIES: Array = [
	{
		"name": "사운드",
		"items": [
			{"key": "master_volume", "label": "전체 음량", "type": "percent", "default": 80},
			{"key": "bgm_volume", "label": "배경음", "type": "percent", "default": 100},
			{"key": "sfx_volume", "label": "효과음", "type": "percent", "default": 100},
		],
	},
	{
		"name": "화면",
		"items": [
			{"key": "window_mode", "label": "화면 모드", "type": "choice", "options": ["창 모드", "전체 화면"], "default": 0},
			{"key": "vsync", "label": "수직 동기화", "type": "choice", "options": ["끔", "켬"], "default": 1},
		],
	},
	{
		"name": "조작",
		"items": [
			{"key": "", "label": "튜토리얼", "type": "button", "button": "튜토리얼 켜기", "done": "다음 판에 나와요", "action": "tutorial_on"},
			{"key": "", "label": "키보드 / 마우스", "type": "info", "device": "keyboard", "lines": [
				"이동: W A S D",
				"수확·상호작용: 좌클릭   심기: 우클릭",
				"회수: Q   작물 선택: 숫자 키 / 휠",
				"인벤토리: Tab   배속: < > / 화면 오른쪽 위 버튼",
				"특성 기술: Shift",
			]},
			{"key": "", "label": "게임패드", "type": "info", "device": "pad", "lines": [
				"이동: 왼쪽 스틱",
				"수확·상호작용: L2   심기: R2",
				"회수: Y   작물 선택: L1 / R1",
				"인벤토리: Back   일시정지: Start",
				"특성 기술: X   인벤토리 탭 넘기기: L1 / R1",
			]},
		],
	},
]

var values: Dictionary = {}

## ================= 입력 장치: 패드 / 키보드·마우스 =================
## 마지막으로 쓴 장치에 맞춰 안내 문구를 바꾼다 (패드를 꽂거나 패드 버튼 → 패드, 키·마우스 클릭 → 키보드)
## 문구에 {move} 같은 자리를 넣고 Settings.ctl(문구) 로 바꿔 씀. 장치가 바뀌면 input_device_changed 신호
## 이 노드는 늘 돌아서(PROCESS_MODE_ALWAYS) 일시정지 중에도 감지함
const KEY_NAMES := {
	"move": ["W A S D", "왼쪽 스틱"],
	"plant": ["우클릭", "R2"],
	"harvest": ["좌클릭", "L2"],
	"remove": ["Q", "Y"],
	"slot": ["숫자 키 · 마우스 휠", "L1 · R1"],
	"inven": ["Tab", "Back"],
	"menu": ["Esc", "Start"],
	"skill": ["Shift", "X"],
	"interact": ["Space", "A"],
	"back": ["Esc", "B"],
}
var using_pad := false
signal input_device_changed(pad: bool)

## 지금 장치의 키 이름 (KEY_NAMES 의 이름)
func key(name: String) -> String:
	return KEY_NAMES[name][1 if using_pad else 0]

## 문구 속 {이름} 을 지금 장치의 키 이름으로 바꿈
func ctl(text: String) -> String:
	for name in KEY_NAMES:
		text = text.replace("{%s}" % name, key(name))
	return text

func _set_pad(on: bool) -> void:
	if on != using_pad:
		using_pad = on
		input_device_changed.emit(on)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_set_pad(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		_set_pad(true)
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_set_pad(false)
	elif event is InputEventMouseMotion and event.relative.length() > 4.0:
		_set_pad(false)

func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	_set_pad(connected or not Input.get_connected_joypads().is_empty())

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_all()
	using_pad = not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)

func get_item(key: String) -> Dictionary:
	for cat in CATEGORIES:
		for item in cat["items"]:
			if item["key"] == key:
				return item
	return {}

func get_value(key: String):
	return values.get(key, get_item(key).get("default", 0))

func set_value(key: String, value) -> void:
	values[key] = value
	apply(key)
	save_settings()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	var ok := cfg.load(SAVE_PATH) == OK
	for cat in CATEGORIES:
		for item in cat["items"]:
			if item["key"] == "":
				continue
			values[item["key"]] = cfg.get_value("settings", item["key"], item["default"]) if ok else item["default"]

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in values:
		cfg.set_value("settings", key, values[key])
	cfg.save(SAVE_PATH)

func apply_all() -> void:
	for key in values:
		apply(key)

## type "button" 항목을 눌렀을 때 할 일
func run_action(action: String) -> void:
	match action:
		"tutorial_on":
			Global.set_tutorial_seen(false)

## type "button" 항목이 이미 눌린 상태인지 (true 면 버튼을 끄고 done 글을 보여줌)
func action_done(action: String) -> bool:
	match action:
		"tutorial_on":
			return not Global.tutorial_seen
	return false

## 새 설정을 추가하면 여기에 적용 방법을 한 줄 추가
func apply(key: String) -> void:
	var v = get_value(key)
	match key:
		"master_volume":
			AudioManager.set_bus_volume("Master", v / 100.0)
		"bgm_volume":
			AudioManager.set_bus_volume("BGM", v / 100.0)
		"sfx_volume":
			AudioManager.set_bus_volume("SFX", v / 100.0)
		"window_mode":
			if DisplayServer.get_name() == "headless":
				return
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v == 1 else DisplayServer.VSYNC_DISABLED)
