extends Node
## 게임 설정 (자동 로드 `Settings`)
## 설정 항목은 아래 CATEGORIES 에 한 줄씩 추가하면 설정 화면에 자동으로 나타난다.
##   type "percent" : 0~100%, 10단위 (볼륨 등)
##   type "choice"  : options 중 하나 선택 (값은 0부터의 번호)
##   type "info"    : 값 없이 안내 문구만 (lines)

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
			# 다 자란(수확 가능) 작물 표시 방식. 순서 = RipeIndicator.Mode (끔, 소리, 풀잎, 다 자라면 깜빡, 계속 깜빡, 밝게)
			{"key": "ripe_mark", "label": "수확 가능 표시", "type": "choice",
				"options": ["끔", "소리", "풀잎 튀기", "한 번 깜빡", "계속 깜빡", "살짝 밝게"], "default": 5},
		],
	},
	{
		"name": "조작",
		"items": [
			{"key": "", "label": "키보드 / 마우스", "type": "info", "lines": [
				"이동: W A S D",
				"수확·상호작용: 좌클릭   심기: 우클릭",
				"회수: Q   작물 선택: 숫자 키 / 휠",
				"인벤토리: Tab   배속: < > / 화면 오른쪽 위 버튼",
				"특성 기술: Shift",
			]},
			{"key": "", "label": "게임패드", "type": "info", "lines": [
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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_all()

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
		"ripe_mark":
			RipeIndicator.mode = int(v)
