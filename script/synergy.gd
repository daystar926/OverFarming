class_name Synergy
extends RefCounted
## 자리 시너지: 밭 배치에 따라 작물마다 효과를 계산한다.
## 같은 시너지를 또 사면 레벨이 오르고, 효과는 레벨만큼 거듭 곱해진다 (Lv2 = Lv1 효과를 두 번 곱함).
## 새 시너지 추가: DATA 에 한 줄 + compute() 에 규칙 하나.

enum { RICE = 1, WHEAT, CABBAGE, GRAPE, ONION, CORN, BEAN, PUMPKIN, TOMATO }
const W := 8   # 밭 가로 칸 수
const H := 5   # 밭 세로 칸 수 (밭은 8×5 = 40칸. 예전 10은 잘못된 값이라 단일 경작이 안 터졌음)
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

const DATA := {
	5001: {"name": "이삭 동무", "desc": "쌀과 밀이 붙어 있으면 맞닿은 수만큼 서로 자라는 속도 ×1.08"},
	5002: {"name": "외톨이 양파", "desc": "양파 상하좌우 빈 칸 1개마다 자라는 속도 ×1.10"},
	5003: {"name": "양배추 사총사", "desc": "양배추 4개가 2×2로 모이면 그 양배추 추가 수확 +1"},
	5004: {"name": "포도 덩굴", "desc": "가로로 이어진 포도 줄 길이 1칸마다 그 포도 가격 +6%"},
	5005: {"name": "콩의 선물", "desc": "콩과 맞닿은 다른 작물은 콩 1개마다 자라는 속도 ×1.06"},
	5006: {"name": "세 자매", "desc": "옥수수·콩·호박이 서로 이웃하면 셋 다 추가 수확 확률 +30%"},
	5007: {"name": "옥수수 울타리", "desc": "밭 가장자리 줄의 옥수수 가격 ×1.25"},
	5008: {"name": "혼자 큰 호박", "desc": "주변 8칸이 모두 빈 호박 가격 ×1.8"},
	5009: {"name": "햇볕 토마토", "desc": "바로 위 칸이 빈 토마토는 열매 다시 맺는 속도 ×1.25"},
	5010: {"name": "단일 경작", "desc": "세로 한 줄(5칸)을 같은 작물로 채우면 그 줄 가격 ×1.4"},
	5011: {"name": "무지개 밭", "desc": "가로 한 줄에 작물이 5종 이상이면 그 줄 자라는 속도 ×1.15"},
}

## 카드(item card.tscn)에 보여줄 아이템 리소스. 설명은 DATA 하나만 고치면 됨
static func make_item(id: int) -> ItemResource:
	var it := ItemResource.new()
	it.item_id = id
	it.item_name = DATA[id]["name"]
	it.item_option = _wrap(DATA[id]["desc"], 15)
	var lv := int(Global.synergy_levels.get(id, 0))
	it.discription = "Lv%d → Lv%d (효과 한 번 더 곱해짐)" % [lv, lv + 1] if lv > 0 else "새 시너지"
	it.icon = Global.PLACEHOLDER_ITEM_ICON  # 임시 아이콘
	it.rarity = ItemResource.Rarity.SYNERGY
	return it

static func empty_bonus() -> Dictionary:
	return {"speed": 1.0, "regrow": 1.0, "price": 1.0, "extra": 0, "chance": 0.0, "hits": 0}

## crops: grid_pos(Vector2i) -> crop_id(int), levels: 시너지 id -> 레벨
## 반환: grid_pos -> {"speed", "regrow", "price", "extra", "chance", "hits"(걸린 시너지 수)}
static func compute(crops: Dictionary, levels: Dictionary) -> Dictionary:
	var out := {}
	for pos in crops:
		out[pos] = empty_bonus()
	if levels.is_empty():
		return out
	var lv := func(id: int) -> int: return int(levels.get(id, 0))

	for pos: Vector2i in crops:
		var c: int = crops[pos]
		var b: Dictionary = out[pos]
		# 5001 이삭 동무
		if lv.call(5001) > 0 and (c == RICE or c == WHEAT):
			var other := WHEAT if c == RICE else RICE
			var n1 := _count4(crops, pos, [other])
			b["speed"] *= pow(1.08, n1 * lv.call(5001))
			b["hits"] += 1 if n1 > 0 else 0
		# 5002 외톨이 양파
		if lv.call(5002) > 0 and c == ONION:
			var n2 := _empty4(crops, pos)
			b["speed"] *= pow(1.10, n2 * lv.call(5002))
			b["hits"] += 1 if n2 > 0 else 0
		# 5003 양배추 사총사
		if lv.call(5003) > 0 and c == CABBAGE and _in_cabbage_square(crops, pos):
			b["extra"] += lv.call(5003)
			b["hits"] += 1
		# 5004 포도 덩굴
		if lv.call(5004) > 0 and c == GRAPE:
			var run := _row_run(crops, pos, GRAPE)
			if run >= 2:
				b["price"] *= pow(1.0 + 0.06 * run, lv.call(5004))
				b["hits"] += 1
		# 5005 콩의 선물
		if lv.call(5005) > 0 and c != BEAN:
			var n5 := _count4(crops, pos, [BEAN])
			b["speed"] *= pow(1.06, n5 * lv.call(5005))
			b["hits"] += 1 if n5 > 0 else 0
		# 5006 세 자매
		if lv.call(5006) > 0 and c in [CORN, BEAN, PUMPKIN]:
			var need := [CORN, BEAN, PUMPKIN]
			need.erase(c)
			if _count8(crops, pos, [need[0]]) > 0 and _count8(crops, pos, [need[1]]) > 0:
				b["chance"] += 30.0 * lv.call(5006)
				b["hits"] += 1
		# 5007 옥수수 울타리
		if lv.call(5007) > 0 and c == CORN and (pos.x == 0 or pos.y == 0 or pos.x == W - 1 or pos.y == H - 1):
			b["price"] *= pow(1.25, lv.call(5007))
			b["hits"] += 1
		# 5008 혼자 큰 호박
		if lv.call(5008) > 0 and c == PUMPKIN and _count8(crops, pos, []) == 0:
			b["price"] *= pow(1.8, lv.call(5008))
			b["hits"] += 1
		# 5009 햇볕 토마토
		if lv.call(5009) > 0 and c == TOMATO and not crops.has(pos + Vector2i(0, -1)):
			b["regrow"] *= pow(1.25, lv.call(5009))
			b["hits"] += 1

	# 5010 단일 경작 (세로 줄)
	if lv.call(5010) > 0:
		for x in W:
			var first = crops.get(Vector2i(x, 0))
			var full := first != null
			for y in H:
				if crops.get(Vector2i(x, y)) != first:
					full = false
					break
			if full:
				for y in H:
					out[Vector2i(x, y)]["price"] *= pow(1.4, lv.call(5010))
					out[Vector2i(x, y)]["hits"] += 1
	# 5011 무지개 밭 (가로 줄)
	if lv.call(5011) > 0:
		for y in H:
			var kinds := {}
			for x in W:
				if crops.has(Vector2i(x, y)):
					kinds[crops[Vector2i(x, y)]] = true
			if kinds.size() >= 5:
				for x in W:
					if crops.has(Vector2i(x, y)):
						out[Vector2i(x, y)]["speed"] *= pow(1.15, lv.call(5011))
						out[Vector2i(x, y)]["hits"] += 1
	return out

static func is_active(b: Dictionary) -> bool:
	return b["speed"] > 1.0001 or b["regrow"] > 1.0001 or b["price"] > 1.0001 or b["extra"] > 0 or b["chance"] > 0.0

# ---------------- 칸 세기 ----------------

## 상하좌우 이웃 중 kinds 에 속하는 작물 수
static func _count4(crops: Dictionary, pos: Vector2i, kinds: Array) -> int:
	var n := 0
	for d in DIRS4:
		if crops.has(pos + d) and crops[pos + d] in kinds:
			n += 1
	return n

## 주변 8칸 중 kinds 작물 수 (kinds 가 비어 있으면 아무 작물이나)
static func _count8(crops: Dictionary, pos: Vector2i, kinds: Array) -> int:
	var n := 0
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var p := pos + Vector2i(dx, dy)
			if crops.has(p) and (kinds.is_empty() or crops[p] in kinds):
				n += 1
	return n

## 상하좌우 중 밭 안의 빈 칸 수
static func _empty4(crops: Dictionary, pos: Vector2i) -> int:
	var n := 0
	for d in DIRS4:
		var p: Vector2i = pos + d
		if p.x >= 0 and p.y >= 0 and p.x < W and p.y < H and not crops.has(p):
			n += 1
	return n

static func _in_cabbage_square(crops: Dictionary, pos: Vector2i) -> bool:
	for ox in [-1, 0]:
		for oy in [-1, 0]:
			var all := true
			for dx in [0, 1]:
				for dy in [0, 1]:
					if crops.get(pos + Vector2i(ox + dx, oy + dy)) != CABBAGE:
						all = false
			if all:
				return true
	return false

## pos 가 속한 가로 연속 줄 길이
static func _row_run(crops: Dictionary, pos: Vector2i, kind: int) -> int:
	var n := 1
	var x := pos.x - 1
	while crops.get(Vector2i(x, pos.y)) == kind:
		n += 1
		x -= 1
	x = pos.x + 1
	while crops.get(Vector2i(x, pos.y)) == kind:
		n += 1
		x += 1
	return n

## 카드 글자가 넘치지 않게 띄어쓰기 기준으로 줄바꿈 (한 줄 최대 width 글자)
static func _wrap(text: String, width: int) -> String:
	var lines: PackedStringArray = []
	var line := ""
	for w in text.split(" "):
		if line != "" and line.length() + 1 + w.length() > width:
			lines.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	lines.append(line)
	return "\n".join(lines)
