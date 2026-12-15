extends Control
@onready var slots: Control = $"../UI layer/slots"
@onready var main_game: Control = $".."
@onready var grid: GridContainer = $GridContainer
@onready var actual_field: Node = $"../actual field"

var plants_list: Dictionary = {
	1: preload("res://scene/plants/rice.tscn"),
	2: preload("res://scene/plants/wheat.tscn"),
	3: preload("res://scene/plants/cabbage.tscn"),
	4: preload("res://scene/plants/grape.tscn"),
	5: preload("res://scene/plants/onion.tscn"),
	6: preload("res://scene/plants/corn.tscn"),
	7: preload("res://scene/plants/bean.tscn"),
	8: preload("res://scene/plants/pumpkin.tscn"),
	9: preload("res://scene/plants/tomato.tscn")
}

func _ready() -> void:
	Global.field_changed.connect(refresh_synergy)
	for field in grid.get_children():
		for child in field.get_children():
			if child is Area2D:
				child.area_entered.connect(_on_field_area_entered.bind(field))

func _on_field_area_entered(area: Area2D, field: Control) -> void:
	var crop_id: int = slots.current_selected
	var raw_index: int = int(field.name.substr(6))
	var grid_pos := Vector2i((raw_index - 1) % 8, (raw_index - 1) / 8)

	# 이미 심어진 칸이면 무시
	if Global.is_occupied(grid_pos):
		return
	# 남은 모종 없으면 무시
	if Global.get_sa(crop_id) <= 0:
		return
	
	AudioManager.play_sfx("plant")
	Global.use_sa(crop_id, 1)
	print(Global.get_sa(crop_id))

	var pixel_pos := Vector2(grid_pos.x * 128 + 64, grid_pos.y * 128 + 64 + 5)
	var plant = plants_check()
	plant.position = pixel_pos
	plant.set("crop_id", crop_id)
	plant.set("grid_pos", grid_pos)
	# 물리 콜백 도중이므로 지연 추가 (즉시 추가 시 "flushing queries" 오류)
	actual_field.add_child.call_deferred(plant)

	print(grid_pos)
	Global.set_occupied(grid_pos, plant)

func plants_check():
	var plants_num = slots.current_selected
	var plants_instance = plants_list[plants_num].instantiate()
	return plants_instance


## 자리 시너지 다시 계산해서 각 작물에 넣어줌 (심기/수확/회수/시너지 구매 때 Global.field_changed 로 호출)
const SYNERGY_TINT := Color(1.18, 1.12, 0.82)  # 시너지가 켜진 작물은 살짝 노랗게 (임시 표시)
func refresh_synergy() -> void:
	var crops := {}
	for pos in Global.occupied_fields:
		var plant = Global.occupied_fields[pos]
		if is_instance_valid(plant):
			crops[pos] = plant.crop_id
	var result := Synergy.compute(crops, Global.synergy_levels)
	for pos in result:
		var plant = Global.occupied_fields[pos]
		plant.syn = result[pos]
		plant.modulate = SYNERGY_TINT if Synergy.is_active(result[pos]) else Color.WHITE
