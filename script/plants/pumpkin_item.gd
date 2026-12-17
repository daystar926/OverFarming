extends Area2D

var price_mult: float = 1.0  # 자리 시너지 가격 배율 (작물이 넣어줌)


var spawn_position: Vector2

var incr_redu_ratio

func _ready() -> void:
	if randi_range(1, 2) == 1:
		$AnimatedSprite2D.flip_h = true
	spawn_position_setting()
	start_tween()


func pumpkin_level_set(level: int):
	match level:
		4:
			incr_redu_ratio = 0.35
			$AnimatedSprite2D.play("1")
		5:
			incr_redu_ratio = 0.6
			$AnimatedSprite2D.play("2")
		6:
			incr_redu_ratio = 1
			$AnimatedSprite2D.play("3")
		7:
			incr_redu_ratio = 1.3
			$AnimatedSprite2D.play("4")

func spawn_position_setting():
	self.position = spawn_position

func _process(delta: float) -> void:
	pass
	
func hovering_tween():
	var current_pst = self.position
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(self, "position", current_pst + Vector2(0, 15), 0.6)
	tween.tween_interval(0.2)
	tween.tween_property(self, "position", current_pst, 0.6)
	tween.tween_interval(0.2)
	

func start_tween():
	var tween = Global.create_spawn_tween(self, 0.5, 0.7)
	tween.tween_callback(func(): $CollisionShape2D.disabled = false)
	tween.tween_callback(func(): hovering_tween())

var is_collected = false
func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player"):
		return
	if is_collected:
		return
	is_collected = true
	money_get_anim(int(round(Global.fa_total_pumpkin * price_mult)))
	Global.stat_refresh()
	Global.total_plants += 1
	$CollisionShape2D.set_deferred("disabled", true)  # 물리 콜백 중이라 지연
	set_process(false)
	
	var tween = Global.create_collect_tween($AnimatedSprite2D)
	tween.tween_callback(func():
		Global.add_gold(Global.fa_total_pumpkin * price_mult * incr_redu_ratio, "pumpkin")
	)
	tween.tween_interval(1)
	tween.tween_callback(func(): queue_free())

func money_get_anim(money):
	$Label.visible = true
	$Label.text = "+ " + str(Global.format_num_custom(money * incr_redu_ratio)) + " G"
	var target_y = $Label.position.y - 80
	var tween = create_tween()
	var alpha_tween = create_tween()
	tween.tween_property($Label, "position:y", target_y, 1)\
		.set_ease(Tween.EASE_IN)\
		.set_trans(Tween.TRANS_CUBIC)
	alpha_tween.tween_property($Label, "modulate", Color(1,1,1,0), 0.5).set_delay(0.5)



func _on_area_2d_area_entered(area: Area2D) -> void:
	if not area.is_in_group("fall area"):
		return
	var tween = create_tween()
	tween.tween_property($AnimatedSprite2D, "scale", Vector2(0,0), 7)\
		.set_ease(Tween.EASE_OUT)\
		.set_trans(Tween.TRANS_QUART)
	tween.tween_callback(func(): queue_free())
	
	
