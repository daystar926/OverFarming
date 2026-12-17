extends Control
## 크리스탈 스킬 트리 창 (기획: docs/design/skill_tree.md, 칸 데이터: resource/skill/skill_list.gd)
## 일시정지 메뉴의 "특성" 버튼으로 연다
## - 찍기: 앞 단계를 찍었고, 같은 단계에서 아직 안 골랐고, 방향 2개 이내, 크리스탈이 남으면
## - 확정 전엔 자유롭게 빼기 (크리스탈 전부 돌아옴). 확정하면 고정, 반환 없음
## - 확정 안 하고 닫으면 이번에 찍은 칸은 전부 취소
## 조작: 좌클릭·A 찍기 / 우클릭·Shift·패드 X 빼기 / Esc·B 닫기

signal closed

const PANEL := preload("res://Assets/images/UI/panel 5.png")
const SLOT := preload("res://Assets/images/UI/slot slot.png")
const SEL := preload("res://Assets/images/UI/selected effect.png")
const CRY := preload("res://Assets/images/UI/crystal.png")
const BTN_GRAY := preload("res://Assets/images/UI/button gray 45x13 normal.png")
const START_ICON := preload("res://Assets/images/item icons/1004.png")
const GOLD := Color(0.96, 0.71, 0.11)
const PEND := Color(0.36, 0.62, 0.95)
const C := Vector2(680, 568)             # 트리 가운데 (화면 좌표)
const R := [0, 100, 185, 262, 342, 420]  # 단계별 반지름
const TIER_OFF := {1: [0.0], 2: [-14.0, 14.0], 3: [0.0], 4: [-17.0, 0.0, 17.0], 5: [-9.0, 9.0]}

var pending: Array = []  # 이번에 찍은 칸 (확정 전)
var selected := ""       # 고른 칸 id ("" = 가운데 시작)

var _dim: ColorRect
var _frame: Control
var _tree_layer: Control
var _buttons := {}  # id -> TextureButton
var _closing := false

# 오른쪽 창
var _cry_label: Label
var _warn_label: Label
var _mastery_label: Label
var _dirs_label: Label
var _detail_icon: TextureRect
var _detail_star: Label
var _meta_label: Label
var _name_label: Label
var _desc_label: Label
var _block_label: Label
var _cost_icon: TextureRect
var _cost_label: Label
var _pick_btn: TextureButton
var _undo_btn: TextureButton
var _ok_btn: TextureButton
var _close_btn: TextureButton

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 30  # 일시정지 창(z 5)·작물 슬롯보다 위
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.8)
	_dim.size = Vector2(1920, 1080)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_frame = Control.new()
	_frame.size = Vector2(1920, 1080)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	_np(_frame, Vector2(80, 40), Vector2(1200, 1000))
	# 제목: 왼쪽 위 (가운데 두면 트리 맨 위 칸과 겹침). 주황 부분에서 글자 크기 절반 띄움
	_lab(_frame, "스킬 트리", Vector2(80 + UIFactory.text_pad(56), 90), Vector2(400, 70), 56, true, false)
	_dirs_label = _lab(_frame, "", Vector2(960, 92), Vector2(270, 44), 28, false, false)
	_tree_layer = Control.new()
	_tree_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_tree_layer)
	_build_right()
	var help := _lab(_frame, _help_text(), Vector2(0, 1044), Vector2(1920, 36), 24)
	Settings.input_device_changed.connect(func(_pad): help.text = _help_text())

	_rebuild()
	UIFactory.popup_in(self, _frame, _dim)
	(func(): _focus_selected()).call_deferred()

## 아래 도움말: 패드/키보드에 맞춰
func _help_text() -> String:
	var keys := "A 찍기    X 빼기    B 닫기" if Settings.using_pad else "좌클릭 찍기    우클릭·Shift 빼기    Esc 닫기"
	return "금색 V 확정(못 바꿈)    파랑 + 이번에 찍음    " + keys

# ---------------------------------------------------------------- 규칙

func _all() -> Array:
	return Global.skills + pending

func _budget_left() -> int:
	return Global.crystal - Global.skill_cost_sum(_all())

func _has_tier(dir: int, tier: int) -> bool:
	for id in _all():
		var n: Dictionary = SkillList.get_data(id)
		if n["dir"] == dir and n["tier"] == tier:
			return true
	return false

## 3 확정, 2 이번에 찍음, 1 찍을 수 있음, 0 앞 단계 필요, -1 택1에서 다른 칸 고름, -2 방향 한도
func _state(id: String) -> int:
	if Global.has_skill(id):
		return 3
	if pending.has(id):
		return 2
	var d: Dictionary = SkillList.get_data(id)
	var dirs: Array = Global.skill_dirs(_all())
	if not dirs.has(d["dir"]) and dirs.size() >= SkillList.MAX_DIRS:
		return -2
	for n in SkillList.group_of(d["dir"], d["tier"]):
		if n["id"] != id and _all().has(n["id"]):
			return -1
	if d["tier"] > 1 and not _has_tier(d["dir"], d["tier"] - 1):
		return 0
	return 1

func _can_pick(id: String) -> bool:
	return id != "" and _state(id) == 1 and _budget_left() >= SkillList.cost_of(id)

func pick(id: String) -> void:
	if not _can_pick(id):
		if id != "" and _state(id) == 1:
			_shake(_cost_label)  # 크리스탈 부족
		return
	pending.append(id)
	AudioManager.play_sfx("button")
	_rebuild()

## 이번에 찍은 칸 빼기. 같은 방향 더 깊은 칸(이번에 찍은 것)도 같이 빠짐
func unpick(id: String) -> void:
	if not pending.has(id):
		if Global.has_skill(id):
			_shake(_block_label)
		return
	var d: Dictionary = SkillList.get_data(id)
	for other in pending.duplicate():
		var o: Dictionary = SkillList.get_data(other)
		if o["dir"] == d["dir"] and o["tier"] >= d["tier"]:
			pending.erase(other)
	AudioManager.play_sfx("button")
	_rebuild()

func confirm() -> void:
	if pending.is_empty():
		return
	Global.confirm_skills(pending)
	Global.skill_toast.emit("특성 확정! (%d칸)" % pending.size())
	pending.clear()
	AudioManager.play_sfx("highlight")
	_rebuild()

func close() -> void:
	if _closing:
		return
	_closing = true
	if not pending.is_empty():
		Global.skill_toast.emit("확정 안 한 특성은 취소됐어요")
	pending.clear()
	UIFactory.popup_out(self, _frame, _dim, func():
		closed.emit()
		queue_free())

func _input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed("escape") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("skill"):
		unpick(selected)
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- 그리기

func _pos_of(dir: int, tier: int, slot: int) -> Vector2:
	var ang: float = SkillList.DIRS[dir]["angle"] + TIER_OFF[tier][slot]
	return C + Vector2.from_angle(deg_to_rad(ang)) * R[tier]

func _rebuild() -> void:
	var had_focus := false
	var f := get_viewport().gui_get_focus_owner()
	if f and _tree_layer.is_ancestor_of(f):
		had_focus = true
	for c in _tree_layer.get_children():
		c.queue_free()
	_buttons.clear()

	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree_layer.add_child(lines)
	for dir in SkillList.DIRS.size():
		_draw_dir_lines(lines, dir)

	_node(C, START_ICON, "", 0, 3, true)
	_lab(_tree_layer, "시작", C + Vector2(-50, 36), Vector2(100, 30), 22, false)
	for dir in SkillList.DIRS.size():
		var info: Dictionary = SkillList.DIRS[dir]
		var hdr := Control.new()
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree_layer.add_child(hdr)
		var it: Texture2D = load(info["icon"])
		var dv := Vector2.from_angle(deg_to_rad(info["angle"]))
		var lp := C + dv * 495.0
		if absf(info["angle"]) > 1 and absf(info["angle"]) < 179:
			lp = C + dv * 430.0 + Vector2(signf(dv.x) * 160.0, 0)
		_tex(hdr, it, lp + Vector2(-58, -20), 36.0 / it.get_width())
		_lab(hdr, info["name"], lp + Vector2(-20, -26), Vector2(90, 52), 32, true, false)
		var dirs: Array = Global.skill_dirs(_all())
		if not dirs.has(dir) and dirs.size() >= SkillList.MAX_DIRS:
			hdr.modulate = Color(0.45, 0.45, 0.5)
	for n in SkillList.NODES:
		_node(_pos_of(n["dir"], n["tier"], n["slot"]), load(n["icon"]), n["id"],
			SkillList.cost_of(n["id"]), _state(n["id"]), n["tier"] == 5)

	_refresh_right()
	if had_focus:
		(func(): _focus_selected()).call_deferred()

func _draw_dir_lines(lines: Control, dir: int) -> void:
	var st := func(tier: int, slot: int) -> int:
		var g: Array = SkillList.group_of(dir, tier)
		return _state(g[slot]["id"]) if slot < g.size() else 0
	var p1 := _pos_of(dir, 1, 0)
	var p3 := _pos_of(dir, 3, 0)
	var hub := _pos_of(dir, 4, 1)
	_seg(lines, C, p1, st.call(1, 0))
	for k in 2:
		var p2 := _pos_of(dir, 2, k)
		var s2: int = st.call(2, k)
		_seg(lines, p1, p2, s2)
		_seg(lines, p2, p3, st.call(3, 0) if s2 >= 2 else 0)
	var on4 := false
	for k in 3:
		var s4: int = st.call(4, k)
		_seg(lines, p3, _pos_of(dir, 4, k), s4)
		if s4 >= 2:
			on4 = true
	# 4단계 → 5단계: 4단계 셋을 잇는 호 + 가운데에서 5단계 둘로
	_seg(lines, _pos_of(dir, 4, 0), hub, 2 if st.call(4, 0) >= 2 else 0, 5.0)
	_seg(lines, _pos_of(dir, 4, 2), hub, 2 if st.call(4, 2) >= 2 else 0, 5.0)
	for k in 2:
		var s5: int = st.call(5, k)
		_seg(lines, hub, _pos_of(dir, 5, k), s5 if on4 else 0)

func _seg(parent: Control, a: Vector2, b: Vector2, s: int, w := 7.0) -> void:
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.color = GOLD if s == 3 else (PEND if s == 2 else Color(UIFactory.COLOR_DARK, 0.55))
	c.size = Vector2(a.distance_to(b), w)
	c.position = a - Vector2(0, w / 2)
	c.pivot_offset = Vector2(0, w / 2)
	c.rotation = (b - a).angle()
	parent.add_child(c)

## 칸 하나 (state: 3 확정, 2 이번에 찍음, 1 찍을 수 있음, 0 잠김, -1 택1에서 안 고름, -2 방향 한도)
func _node(center: Vector2, icon: Texture2D, id: String, cost: int, state: int, big: bool) -> void:
	var sz := 66.0 if big else 58.0
	var b := TextureButton.new()
	b.texture_normal = SLOT
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.size = Vector2(sz, sz)
	b.position = center - b.size / 2
	b.focus_mode = Control.FOCUS_ALL
	_tree_layer.add_child(b)
	_buttons[id] = b
	var ic := _tex(b, icon, Vector2(7, 7), (sz - 14) / icon.get_width())
	if state == 1:
		ic.modulate = Color(1, 1, 1, 0.55)
	if big:
		var s := _lab(b, "★", Vector2(sz - 30, -16), Vector2(32, 32), 26)
		s.label_settings.font_color = GOLD
	if id != "":
		if state < 2:
			_tex(b, CRY, Vector2(sz - 22, sz - 14), 1.8)
			_lab(b, str(cost), Vector2(sz - 10, sz - 22), Vector2(30, 26), 18, true, false)
		else:
			var m := _lab(b, "V" if state == 3 else "+", Vector2(sz - 18, sz - 24), Vector2(26, 26), 20)
			m.label_settings.font_color = GOLD if state == 3 else PEND
	if state == 0:
		b.modulate = Color(0.55, 0.55, 0.6)
	elif state <= -1:
		b.modulate = Color(0.32, 0.32, 0.36)
	if id == selected:
		var sel := _tex(b, SEL, Vector2(-3, -3), (sz + 6) / SEL.get_width())
		sel.z_index = 1
	b.pressed.connect(func():
		selected = id
		if _can_pick(id):
			pick(id)
		else:
			_rebuild_keep())
	b.focus_entered.connect(func():
		if selected != id:
			selected = id
			_rebuild_keep())
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			selected = id
			unpick(id)
			_rebuild_keep())

## 고른 칸 표시만 다시 (포커스 유지)
func _rebuild_keep() -> void:
	_rebuild()
	(func(): _focus_selected()).call_deferred()

func _focus_selected() -> void:
	if _closing:
		return
	var b: TextureButton = _buttons.get(selected)
	if b and is_instance_valid(b) and not b.is_queued_for_deletion():
		b.grab_focus()

# ---------------------------------------------------------------- 오른쪽 창

func _build_right() -> void:
	_np(_frame, Vector2(1320, 40), Vector2(520, 1000))
	_lab(_frame, "남은 크리스탈", Vector2(1320, 80), Vector2(520, 52), 38)
	_tex(_frame, CRY, Vector2(1420, 128), 6.5)
	_cry_label = _lab(_frame, "", Vector2(1486, 120), Vector2(320, 76), 60, true, false)
	_warn_label = _lab(_frame, "확정 안 하고 닫으면 파란 칸은 취소돼요", Vector2(1340, 194), Vector2(480, 32), 21, false)
	_warn_label.label_settings.font_color = Color(0.16, 0.36, 0.7)
	_mastery_label = _lab(_frame, "", Vector2(1340, 226), Vector2(480, 66), 21, false)
	_mastery_label.label_settings.font_color = Color(0.55, 0.38, 0.02)
	var sep := ColorRect.new()
	sep.color = Color(UIFactory.COLOR_DARK, 0.35)
	sep.position = Vector2(1360, 294)
	sep.size = Vector2(440, 6)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(sep)
	_tex(_frame, SLOT, Vector2(1520, 312), 8.0)
	_detail_icon = _tex(_frame, START_ICON, Vector2(1532, 324), 96.0 / 18.0)
	_detail_star = _lab(_frame, "★", Vector2(1606, 294), Vector2(60, 60), 46)
	_detail_star.label_settings.font_color = GOLD
	_meta_label = _lab(_frame, "", Vector2(1320, 438), Vector2(520, 36), 24, false)
	_name_label = _lab(_frame, "", Vector2(1320, 470), Vector2(520, 62), 46)
	_desc_label = _lab(_frame, "", Vector2(1340, 534), Vector2(480, 106), 25, false)
	_block_label = _lab(_frame, "", Vector2(1340, 640), Vector2(480, 32), 21, false)
	_cost_icon = _tex(_frame, CRY, Vector2(1526, 680), 4.5)
	_cost_label = _lab(_frame, "", Vector2(1566, 672), Vector2(90, 46), 38, false, false)

	_pick_btn = UIFactory.button("찍기", Vector2(196, 80), 40)
	_pick_btn.position = Vector2(1380, 734)
	_pick_btn.pressed.connect(func(): pick(selected))
	_undo_btn = UIFactory.button("빼기", Vector2(196, 80), 40)
	_undo_btn.position = Vector2(1584, 734)
	_undo_btn.texture_normal = BTN_GRAY
	_undo_btn.pressed.connect(func(): unpick(selected))
	_ok_btn = UIFactory.button("확정", Vector2(400, 92), 46)
	_ok_btn.position = Vector2(1380, 826)
	_ok_btn.pressed.connect(confirm)
	_close_btn = UIFactory.button("닫기", Vector2(400, 80), 40)
	_close_btn.position = Vector2(1380, 930)
	_close_btn.texture_normal = BTN_GRAY
	_close_btn.pressed.connect(close)
	for b in [_pick_btn, _undo_btn, _ok_btn, _close_btn]:
		b.focus_mode = Control.FOCUS_ALL
		_frame.add_child(b)

func _refresh_right() -> void:
	_cry_label.text = "%d / %d" % [_budget_left(), Global.crystal]
	_warn_label.visible = not pending.is_empty()
	var dirs: Array = Global.skill_dirs(_all())
	_dirs_label.text = "고른 방향 %d / %d" % [dirs.size(), SkillList.MAX_DIRS]
	var lines: Array = []
	for d in dirs:
		var m: int = Global.skill_mastery(d, _all())
		var info: Dictionary = SkillList.DIRS[d]
		var n := 0
		for id in _all():
			if SkillList.get_data(id)["dir"] == d:
				n += 1
		var val: String = info["mastery"] % (["%.2f" % (1.0 + m / 100.0)] if d == 3 else [m])
		lines.append("%s 숙련 %d칸: %s" % [info["name"], n, val])
	_mastery_label.text = "\n".join(lines) if not lines.is_empty() else "한 방향으로 깊게 찍을수록 숙련 보너스\n(1칸 1% → 5칸 15%)"
	UIFactory.fit_label(_mastery_label)

	if selected == "":
		_detail_icon.texture = START_ICON
		_detail_star.visible = false
		_meta_label.text = "가운데"
		_name_label.text = "시작"
		_desc_label.text = "가운데에서 바깥으로 찍어 나가요\n한 판에 2방향까지"
		_block_label.text = ""
		_cost_icon.visible = false
		_cost_label.text = ""
		_set_btn(_pick_btn, false)
		_set_btn(_undo_btn, false)
	else:
		var n: Dictionary = SkillList.get_data(selected)
		var st := _state(selected)
		var tex: Texture2D = load(n["icon"])
		_detail_icon.texture = tex
		_detail_icon.scale = Vector2.ONE * (96.0 / tex.get_width())
		_detail_star.visible = n["tier"] == 5
		_meta_label.text = "%s %d단계%s · [%s]" % [SkillList.DIRS[n["dir"]]["name"], n["tier"], " · 궁극" if n["tier"] == 5 else "", n["kind"]]
		_name_label.text = n["name"]
		_desc_label.text = Settings.ctl(n["desc"])
		var group: Array = SkillList.group_of(n["dir"], n["tier"])
		var block := ""
		var color := Color(0.62, 0.2, 0.2)
		match st:
			3:
				block = "확정함 (못 바꿈)"
				color = Color(0.55, 0.38, 0.02)
			2:
				block = "이번에 찍음 (확정 전엔 뺄 수 있음)"
				color = Color(0.16, 0.36, 0.7)
			1:
				if _budget_left() < SkillList.cost_of(selected):
					block = "크리스탈이 모자라요"
				elif group.size() > 1:
					var names: Array = []
					for g in group:
						names.append(g["name"])
					block = "%s 중 하나: %s" % ["둘" if group.size() == 2 else "셋", " / ".join(names)]
			0:
				block = "앞 단계를 먼저 찍어야 해요"
			-1:
				block = "같은 단계에서 다른 칸을 골랐어요"
			-2:
				block = "한 판에 %d방향까지만" % SkillList.MAX_DIRS
		_block_label.text = block
		_block_label.label_settings.font_color = color
		UIFactory.fit_label(_block_label)
		UIFactory.fit_label(_desc_label)
		UIFactory.fit_label(_name_label)
		_cost_icon.visible = true
		_cost_label.text = str(SkillList.cost_of(selected))
		_set_btn(_pick_btn, _can_pick(selected))
		_set_btn(_undo_btn, pending.has(selected))
	_set_btn(_ok_btn, not pending.is_empty())

func _set_btn(b: TextureButton, on: bool) -> void:
	b.disabled = not on
	b.modulate = Color.WHITE if on else Color(0.6, 0.6, 0.65)

func _shake(n: Control) -> void:
	var x := n.position.x
	var t := create_tween().set_ignore_time_scale(true)
	for dx in [-12, 12, -8, 8, 0]:
		t.tween_property(n, "position:x", x + dx, 0.05)

# ---------------------------------------------------------------- 만들기 도우미

## panel 5 (작게 만들고 ×8, 여백 4)
func _np(parent: Node, pos: Vector2, px: Vector2) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = PANEL
	n.patch_margin_left = 4
	n.patch_margin_top = 4
	n.patch_margin_right = 4
	n.patch_margin_bottom = 4
	n.position = pos
	n.size = px / 8.0
	n.scale = Vector2(8, 8)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	return n

func _tex(parent: Node, t: Texture2D, pos: Vector2, sc: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.position = pos
	r.scale = Vector2(sc, sc)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

func _lab(parent: Node, text: String, pos: Vector2, size_: Vector2, fs: int, white := true, center := true) -> Label:
	var l: Label = UIFactory.label(text, fs, UIFactory.COLOR_TEXT if white else UIFactory.COLOR_DARK, (fs / 3 + 4) if white else 0)
	l.position = pos
	l.size = size_
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l
