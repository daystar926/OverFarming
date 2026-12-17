class_name UIFactory
extends RefCounted
## 기존 UI 에셋으로 라벨/버튼을 만드는 공용 함수 모음 (설정 창, 난이도 창 등에서 사용)

const BTN_NORMAL := preload("res://Assets/images/UI/button 45x13 normal.png")
const BTN_PRESSED := preload("res://Assets/images/UI/button 45x13 pressed.png")
const BTN_HOVER := preload("res://Assets/images/UI/button 45x13 hover.png")
const ARROW := preload("res://Assets/images/UI/arrow.png")
const FONT := preload("res://Assets/fonts/Galmuri/Galmuri11-Bold.ttf")
const BUTTON_TWEEN := preload("res://script/buttons_tween_3.gd")

const COLOR_TEXT := Color(0.9764706, 0.98039216, 0.9411765, 1)
const COLOR_OUTLINE := Color(0.13725491, 0.12941177, 0.23921569, 1)
const COLOR_DARK := Color(0.13725491, 0.12941177, 0.23921569, 1)

static func label(text: String, size: int, color: Color = COLOR_TEXT, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = FONT
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = COLOR_OUTLINE
	l.label_settings = ls
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

## button 45x13 텍스처 버튼 + 기존 눌림 연출(buttons_tween_3)
static func button(text: String, size: Vector2, font_size: int) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = BTN_NORMAL
	b.texture_pressed = BTN_PRESSED
	b.texture_hover = BTN_HOVER
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.custom_minimum_size = size
	b.pivot_offset = size / 2
	b.focus_mode = Control.FOCUS_NONE
	_add_tween(b)
	var l := label(text, font_size, COLOR_TEXT, 16)
	l.name = "Label"
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = 5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b

static func arrow(flip: bool) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = ARROW
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(64, 64)
	b.pivot_offset = Vector2(32, 32)
	b.flip_h = flip
	b.focus_mode = Control.FOCUS_NONE
	_add_tween(b)
	return b

static func _add_tween(b: TextureButton) -> void:
	b.set_script(BUTTON_TWEEN)
	b.mouse_entered.connect(Callable(b, "_on_mouse_entered"))
	b.mouse_exited.connect(Callable(b, "_on_mouse_exited"))
	b.pressed.connect(Callable(b, "_on_pressed"))

# ---------------- 창 열기/닫기 연출 (보상 화면 시너지 봉투와 같은 패턴) ----------------
## 배경 0→0.8 페이드 + 창 scale 0→1 (EASE_OUT, TRANS_QUART)
static func popup_in(owner: Node, frame: Control, dim: ColorRect) -> void:
	frame.pivot_offset = frame.size / 2
	frame.scale = Vector2.ZERO
	dim.color.a = 0.0
	var t := owner.create_tween().set_ignore_time_scale(true)
	t.tween_property(dim, "color:a", 0.8, 0.3)
	t.parallel().tween_property(frame, "scale", Vector2.ONE, 0.4)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART).set_delay(0.1)

## 창 scale →0 (EASE_IN, TRANS_QUART) 뒤 배경 페이드, 끝나면 done 호출
static func popup_out(owner: Node, frame: Control, dim: ColorRect, done: Callable) -> void:
	var t := owner.create_tween().set_ignore_time_scale(true)
	t.tween_property(frame, "scale", Vector2.ZERO, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	t.tween_property(dim, "color:a", 0.0, 0.2)
	t.tween_callback(done)

## 위에서 내려오기 (게임 화면 Tab 창과 같은 움직임: 화면 위 밖 → 제자리, 0.5초 QUART)
static func drop_in(owner: Node, frame: Control, dim: ColorRect) -> void:
	var y := frame.position.y
	frame.set_meta("drop_y", y)
	frame.position.y = -frame.size.y - 40.0
	dim.color.a = 0.0
	var t := owner.create_tween().set_ignore_time_scale(true)
	t.tween_property(dim, "color:a", 0.8, 0.3)
	t.parallel().tween_property(frame, "position:y", y, 0.5)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)

## 위로 올라가며 닫기, 끝나면 done 호출
static func drop_out(owner: Node, frame: Control, dim: ColorRect, done: Callable) -> void:
	var t := owner.create_tween().set_ignore_time_scale(true)
	t.tween_property(frame, "position:y", -frame.size.y - 40.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	t.parallel().tween_property(dim, "color:a", 0.0, 0.3).set_delay(0.1)
	t.tween_callback(done)

# ---------------- 글 상자 여백 ----------------
## 규칙: 패널 테두리(흰 선 포함) 안쪽 주황 부분에서 글자까지 사방으로 글자 크기의 절반 이상 띄운다
## panel 5 기준 테두리 3픽셀 × 8 = 24px → 여백 = 24 + 글자 크기 / 2 (text_pad)
const PANEL_BORDER_PX := 24.0
static var _border_cache := {}

## 테두리 안쪽 여백까지 합친 글 여백 (panel 5 처럼 테두리 3픽셀 × 8배 패널)
static func text_pad(font_size: int) -> float:
	return PANEL_BORDER_PX + ceilf(font_size / 2.0)

## 패널 그림의 테두리 두께 (원본 픽셀) [왼, 위, 오, 아래]: 가운데 색(주황)이 나올 때까지 셈
static func panel_border(tex: Texture2D) -> Array:
	# 키는 경로 글자 (텍스처를 붙잡아 두면 종료 때 남은 리소스 경고가 남)
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _border_cache.has(key):
		return _border_cache[key]
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var inner := img.get_pixel(w / 2, h / 2)
	var out := [0, 0, 0, 0]
	var dirs := [[Vector2i(0, h / 2), Vector2i(1, 0)], [Vector2i(w / 2, 0), Vector2i(0, 1)],
		[Vector2i(w - 1, h / 2), Vector2i(-1, 0)], [Vector2i(w / 2, h - 1), Vector2i(0, -1)]]
	for i in 4:
		var p: Vector2i = dirs[i][0]
		while p.x >= 0 and p.y >= 0 and p.x < w and p.y < h and not img.get_pixelv(p).is_equal_approx(inner):
			out[i] += 1
			p += dirs[i][1]
	_border_cache[key] = out
	return out

## 라벨 글이 차지하는 크기 (가장 긴 줄 너비, 줄 수 × 줄 높이 + 줄간격, 외곽선 포함)
static func text_size(l: Label) -> Vector2:
	var ls := l.label_settings
	var fs := ls.font_size
	var lines := l.text.split("\n")
	var w := 0.0
	for line in lines:
		w = maxf(w, ls.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var h := lines.size() * ls.font.get_height(fs) + (lines.size() - 1) * ls.line_spacing
	return Vector2(w + ls.outline_size, h + ls.outline_size)

## 라벨 둘레에 NinePatch 패널 크기를 맞춤 (주황 부분 기준 사방 글자 크기 절반 여유).
## 패널은 원본 픽셀 단위로 커지고(NinePatch 가 안 깨짐), 주황 부분 가운데가 라벨 가운데에 옴.
## 라벨과 패널은 같은 부모 아래 형제여야 함. 라벨은 가운데 정렬. min_px: 패널 최소 크기 (원본 픽셀)
static func fit_panel(panel: NinePatchRect, l: Label, min_px := Vector2.ZERO) -> void:
	var k := panel.scale
	var bd := panel_border(panel.texture)
	var pad := ceilf(l.label_settings.font_size / 2.0)
	var need := text_size(l) + Vector2(pad, pad) * 2
	var px := Vector2(ceilf(need.x / k.x) + bd[0] + bd[2], ceilf(need.y / k.y) + bd[1] + bd[3]).max(min_px)
	var center := l.position + l.size / 2.0
	panel.size = px
	var inner_center := Vector2(bd[0] + (px.x - bd[0] - bd[2]) / 2.0, bd[1] + (px.y - bd[1] - bd[3]) / 2.0) * k
	panel.position = (center - inner_center).round()

# ---------------- 글자 넘침 방지 ----------------
## 글이 라벨 칸을 넘치면 글자 크기를 줄여 맞춘다 (줄바꿈은 그대로, 넘치지 않으면 원래 크기).
## 라벨 설정은 처음 한 번 복제해서 다른 카드에 영향이 없게 한다.
static func fit_label(l: Label, min_size: int = 10) -> void:
	if l.label_settings == null or l.label_settings.font == null:
		return
	if not l.has_meta("base_font_size"):
		l.label_settings = l.label_settings.duplicate()
		l.set_meta("base_font_size", l.label_settings.font_size)
	var ls := l.label_settings
	var base: int = l.get_meta("base_font_size")
	var lines := l.text.split("\n")
	var font_size := base
	while font_size > min_size:
		var widest := 0.0
		for line in lines:
			widest = maxf(widest, ls.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + ls.outline_size)
		var tall := lines.size() * ls.font.get_height(font_size) + (lines.size() - 1) * ls.line_spacing
		if widest <= l.size.x - 4 and tall <= l.size.y + 2:
			break
		font_size -= 1
	ls.font_size = font_size

## 띄어쓰기 기준 줄바꿈. 기본 자동 줄바꿈은 한글을 글자 사이에서도 끊어서("다\n시") 직접 나눈다.
## 한 단어가 너무 길면 그 단어만 글자 단위로 끊음. 원래 있던 줄바꿈은 그대로 둔다
static func wrap_words(text: String, font_size: int, width: float, outline: int = 0) -> String:
	var out: PackedStringArray = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var trial := word if line == "" else line + " " + word
			if _text_w(trial, font_size, outline) <= width:
				line = trial
				continue
			if line != "":
				out.append(line)
			line = ""
			# 단어 하나가 줄보다 길면 글자 단위로
			for ch in word:
				if line != "" and _text_w(line + ch, font_size, outline) > width:
					out.append(line)
					line = ""
				line += ch
		out.append(line)
	return "\n".join(out)

static func _text_w(s: String, font_size: int, outline: int) -> float:
	return FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + outline
