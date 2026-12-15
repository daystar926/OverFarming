class_name SkillList
## 크리스탈 스킬 트리 데이터 (기획: docs/design/skill_tree.md)
## 가운데 "시작"에서 6방향으로 퍼짐. 방향마다 1단(1칸) → 2단(둘 중 하나) → 3단(1칸) → 4단(셋 중 하나) → 5단 ★(둘 중 하나)
## 효과는 Global.apply_skill (숫자 효과) 와 Global.has_skill("id") 로 확인하는 곳들 (작물: script/plants/crop_skill.gd, 밭: field.gd)

const P := "res://Assets/images/plants/"
const I := "res://Assets/images/item icons/"
const COIN := "res://Assets/images/UI icons/coin.png"

## 단계별 비용 (1단 ~ 5단)
const COST := [0, 1, 2, 4, 6, 10]
## 한 방향에 찍은 칸 수별 숙련 보너스 % (0칸 ~ 5칸)
const MASTERY := [0, 1, 3, 6, 10, 15]
## 한 판에 고를 수 있는 방향 수
const MAX_DIRS := 2

## 방향: 이름, 트리 각도(도), 아이콘, 숙련 설명 (%d 자리에 숙련 %)
const DIRS := [
	{"name": "성장", "angle": -120.0, "icon": I + "1013.png", "mastery": "전체 작물 성장시간 가속 +%d%%"},
	{"name": "풍작", "angle": -60.0, "icon": I + "1002.png", "mastery": "전체 작물 추가 수확 확률 +%d%%"},
	{"name": "장사", "angle": 0.0, "icon": COIN, "mastery": "전체 작물 가격 +%d%%"},
	{"name": "행운", "angle": 60.0, "icon": I + "2018.png", "mastery": "확률로 터지는 효과 전부 ×%s"},
	{"name": "밭", "angle": 120.0, "icon": I + "3001.png", "mastery": "시너지가 걸린 칸 가격·속도 +%d%%"},
	{"name": "농부", "angle": 180.0, "icon": I + "2001.png", "mastery": "이동속도 +%d%%"},
]

## 칸: id, 방향(dir), 단계(tier), 같은 단계 안 순서(slot), 이름, 종류, 설명, 아이콘
## 같은 방향·같은 단계의 칸들은 그중 하나만 고를 수 있다 (택1)
const NODES := [
	# ---------------- 🌱 성장 ----------------
	{"id": "g1", "dir": 0, "tier": 1, "slot": 0, "name": "새싹", "kind": "숫자", "icon": I + "1013.png",
		"desc": "전체 작물 성장시간 가속 +5%"},
	{"id": "g2a", "dir": 0, "tier": 2, "slot": 0, "name": "지지대", "kind": "숫자", "icon": P + "grape item.png",
		"desc": "다시 열리는 작물(포도·옥수수·콩·토마토)\n다시 열리는 속도 +15%"},
	{"id": "g2b", "dir": 0, "tier": 2, "slot": 1, "name": "속성 재배", "kind": "작물", "icon": P + "cabbage item.png",
		"desc": "양배추·콩은 심자마자\n절반 자란 상태"},
	{"id": "g3", "dir": 0, "tier": 3, "slot": 0, "name": "아침 이슬", "kind": "시간", "icon": I + "1013.png",
		"desc": "아침(8~10시)에 심은 작물은\n성장시간 가속 +25%"},
	{"id": "g4a", "dir": 0, "tier": 4, "slot": 0, "name": "해질녘 스퍼트", "kind": "시간", "icon": I + "1013.png",
		"desc": "해질녘(16~18시)에는\n모든 작물이 2배 빨리 자람"},
	{"id": "g4b", "dir": 0, "tier": 4, "slot": 1, "name": "완숙", "kind": "작물", "icon": P + "tomato item.png",
		"desc": "토마토·포도는 다 익고 오래 둘수록 비싸짐\n(5초마다 +10%, 최대 +60%)"},
	{"id": "g4c", "dir": 0, "tier": 4, "slot": 2, "name": "느긋한 농부", "kind": "작물", "icon": P + "rice item.png",
		"desc": "오래 걸리는 작물(쌀·밀·호박)\n성장시간 가속 +25%"},
	{"id": "g5a", "dir": 0, "tier": 5, "slot": 0, "name": "단비", "kind": "액티브", "icon": I + "2017.png",
		"desc": "하루 1번 Shift / 패드 X:\n10초 동안 모든 작물 4배 빨리 자람"},
	{"id": "g5b", "dir": 0, "tier": 5, "slot": 1, "name": "사계절", "kind": "규칙", "icon": P + "wheat item.png",
		"desc": "다 자란 작물을 20초 동안 두면\n저절로 수확돼서 떨어짐"},

	# ---------------- 🧺 풍작 ----------------
	{"id": "h1", "dir": 1, "tier": 1, "slot": 0, "name": "풍년 기원", "kind": "숫자", "icon": I + "1002.png",
		"desc": "전체 작물 추가 수확 확률 +5%"},
	{"id": "h2a", "dir": 1, "tier": 2, "slot": 0, "name": "팝콘 파티", "kind": "작물", "icon": P + "corn item.png",
		"desc": "옥수수 추가 수확이 팝콘으로 '펑!'\n팝콘 1개가 3알로 (1알 = 옥수수 가격)"},
	{"id": "h2b", "dir": 1, "tier": 2, "slot": 1, "name": "겹겹이", "kind": "작물", "icon": P + "onion item.png",
		"desc": "양파는 한 칸에서 2번 수확\n(두 번째는 속껍질이라 가격 절반)"},
	{"id": "h3", "dir": 1, "tier": 3, "slot": 0, "name": "넉넉한 손", "kind": "숫자", "icon": I + "1002.png",
		"desc": "전체 작물 추가 수확 +1개"},
	{"id": "h4a", "dir": 1, "tier": 4, "slot": 0, "name": "회오리", "kind": "작물·밭", "icon": P + "wheat item.png",
		"desc": "밀을 수확하면 맞닿은 다 자란 밀도\n줄줄이 같이 수확"},
	{"id": "h4b", "dir": 1, "tier": 4, "slot": 1, "name": "콩 심은 데 콩 난다", "kind": "작물", "icon": P + "bean item.png",
		"desc": "콩 수확 때 10% 확률로\n콩 모종 +1"},
	{"id": "h4c", "dir": 1, "tier": 4, "slot": 2, "name": "이모작", "kind": "밭", "icon": I + "1002.png",
		"desc": "수확한 자리에 20% 확률로\n같은 작물이 저절로 다시 심어짐 (모종 안 씀)"},
	{"id": "h5a", "dir": 1, "tier": 5, "slot": 0, "name": "연쇄 수확", "kind": "규칙", "icon": I + "3001.png",
		"desc": "추가 수확이 나오면 같은 확률로\n한 번 더 굴림 (최대 3번 연달아)"},
	{"id": "h5b", "dir": 1, "tier": 5, "slot": 1, "name": "호박 마차", "kind": "작물·밭", "icon": P + "pumkin item.png",
		"desc": "호박을 수확하면 마차가 굴러가며\n같은 가로줄의 다 자란 작물을 전부 수확"},

	# ---------------- 💰 장사 ----------------
	{"id": "t1", "dir": 2, "tier": 1, "slot": 0, "name": "흥정", "kind": "숫자", "icon": COIN,
		"desc": "전체 작물 가격 +5%"},
	{"id": "t2a", "dir": 2, "tier": 2, "slot": 0, "name": "단골 가게", "kind": "숫자", "icon": COIN,
		"desc": "모든 작물 기본 가격 +1 G\n(싼 작물일수록 큼)"},
	{"id": "t2b", "dir": 2, "tier": 2, "slot": 1, "name": "명품 농산물", "kind": "작물", "icon": P + "pumkin item.png",
		"desc": "비싼 작물(쌀·호박) 가격 +20%"},
	{"id": "t3", "dir": 2, "tier": 3, "slot": 0, "name": "저금통", "kind": "경제", "icon": COIN,
		"desc": "밤마다 목표를 내고 남은 골드의 5%를 이자로\n(최대 그날 목표의 15%)"},
	{"id": "t4a", "dir": 2, "tier": 4, "slot": 0, "name": "김장철", "kind": "작물·시간", "icon": P + "cabbage item.png",
		"desc": "해질녘(16~18시)에 수확한 양배추는\n김치로 바뀜 (가격 ×4)"},
	{"id": "t4b", "dir": 2, "tier": 4, "slot": 1, "name": "포도주 숙성", "kind": "작물", "icon": P + "grape item.png",
		"desc": "같은 포도가 다시 열릴 때마다\n그 포도 가격 +10% (최대 +60%)"},
	{"id": "t4c", "dir": 2, "tier": 4, "slot": 2, "name": "거대 호박", "kind": "작물·도박", "icon": P + "pumkin item.png",
		"desc": "호박 5% 확률로 거대 호박\n(2배 크기, 가격 ×10)"},
	{"id": "t5a", "dir": 2, "tier": 5, "slot": 0, "name": "황금 손길", "kind": "도박", "icon": P + "corn item.png",
		"desc": "모든 작물 2% 확률로\n황금 작물 (가격 ×10)"},
	{"id": "t5b", "dir": 2, "tier": 5, "slot": 1, "name": "복리", "kind": "경제", "icon": COIN,
		"desc": "저금통 이자 10%,\n최대 그날 목표의 40%까지"},

	# ---------------- 🍀 행운 ----------------
	{"id": "l1", "dir": 3, "tier": 1, "slot": 0, "name": "네잎클로버", "kind": "보상", "icon": I + "2018.png",
		"desc": "보상 새로고침 +1"},
	{"id": "l2a", "dir": 3, "tier": 2, "slot": 0, "name": "반짝이는 눈", "kind": "보상", "icon": I + "2018.png",
		"desc": "아이템 보상 희귀도 Lv +1"},
	{"id": "l2b", "dir": 3, "tier": 2, "slot": 1, "name": "잭의 콩나무", "kind": "작물·도박", "icon": P + "bean item.png",
		"desc": "콩 수확 때 3% 확률로 금화 10개\n(1개 = 콩 가격 ×5)"},
	{"id": "l3", "dir": 3, "tier": 3, "slot": 0, "name": "행운의 동전", "kind": "도박", "icon": I + "2018.png",
		"desc": "보상 화면에서 동전 던지기 (안 해도 됨)\n앞면 = 남은 골드 +20%, 뒷면 = -10%"},
	{"id": "l4a", "dir": 3, "tier": 4, "slot": 0, "name": "황금 손", "kind": "보상", "icon": I + "2018.png",
		"desc": "아이템 보상 희귀도 Lv +2"},
	{"id": "l4b", "dir": 3, "tier": 4, "slot": 1, "name": "보물 상자", "kind": "보상", "icon": I + "3002.png",
		"desc": "3일마다 보상 카드가 4장으로"},
	{"id": "l4c", "dir": 3, "tier": 4, "slot": 2, "name": "럭키 세븐", "kind": "도박", "icon": I + "2018.png",
		"desc": "7번째 수확마다 가격 ×7"},
	{"id": "l5a", "dir": 3, "tier": 5, "slot": 0, "name": "대박 농부", "kind": "규칙", "icon": I + "2018.png",
		"desc": "확률로 터지는 효과가 전부 2배"},
	{"id": "l5b", "dir": 3, "tier": 5, "slot": 1, "name": "욕심쟁이", "kind": "보상", "icon": I + "3003.png",
		"desc": "밤마다 아이템을 2개 고름\n대신 새로고침 못 함"},

	# ---------------- 🧩 밭 ----------------
	{"id": "p1", "dir": 4, "tier": 1, "slot": 0, "name": "밭갈이", "kind": "시너지", "icon": I + "3001.png",
		"desc": "시너지가 걸린 칸 작물 가격 +5%"},
	{"id": "p2a", "dir": 4, "tier": 2, "slot": 0, "name": "넝쿨손", "kind": "작물·밭", "icon": P + "grape item.png",
		"desc": "포도가 다시 열릴 때 15% 확률로\n맞닿은 빈 칸에 포도가 저절로 자람"},
	{"id": "p2b", "dir": 4, "tier": 2, "slot": 1, "name": "눈물 바람", "kind": "작물·밭", "icon": P + "onion item.png",
		"desc": "양파를 수확하면 매워서 맞닿은 작물의\n성장시간이 3초 당겨짐"},
	{"id": "p3", "dir": 4, "tier": 3, "slot": 0, "name": "단골 손님", "kind": "시너지", "icon": I + "3001.png",
		"desc": "밤마다 1장 시너지 봉투 1번 무료"},
	{"id": "p4a", "dir": 4, "tier": 4, "slot": 0, "name": "토마토 축제", "kind": "작물·밭", "icon": P + "tomato item.png",
		"desc": "토마토 수확 때 '퍽!' 터져서\n주변 8칸 성장시간 2초 당겨짐"},
	{"id": "p4b", "dir": 4, "tier": 4, "slot": 1, "name": "콩의 은혜", "kind": "작물·밭", "icon": P + "bean item.png",
		"desc": "콩과 맞닿은 작물\n추가 수확 확률 +15%"},
	{"id": "p4c", "dir": 4, "tier": 4, "slot": 2, "name": "봉투 할인", "kind": "경제", "icon": I + "3001.png",
		"desc": "시너지 봉투 가격 -30%"},
	{"id": "p5a", "dir": 4, "tier": 5, "slot": 0, "name": "시너지 대가", "kind": "시너지", "icon": I + "3001.png",
		"desc": "가진 시너지 전부 Lv +1"},
	{"id": "p5b", "dir": 4, "tier": 5, "slot": 1, "name": "겹시너지", "kind": "시너지·규칙", "icon": I + "3001.png",
		"desc": "시너지가 2개 이상 걸린 칸은\n효과를 한 번 더 받음"},

	# ---------------- 👟 농부 ----------------
	{"id": "f1", "dir": 5, "tier": 1, "slot": 0, "name": "가벼운 발", "kind": "캐릭터", "icon": I + "2001.png",
		"desc": "이동속도 +30"},
	{"id": "f2a", "dir": 5, "tier": 2, "slot": 0, "name": "밥심", "kind": "작물·캐릭터", "icon": P + "rice item.png",
		"desc": "쌀을 수확하면\n5초 동안 이동속도 +50%"},
	{"id": "f2b", "dir": 5, "tier": 2, "slot": 1, "name": "긴 팔", "kind": "캐릭터", "icon": I + "2001.png",
		"desc": "떨어진 수확물을 줍는 범위 +50%"},
	{"id": "f3", "dir": 5, "tier": 3, "slot": 0, "name": "넉넉한 주머니", "kind": "숫자", "icon": I + "2001.png",
		"desc": "모든 모종 +2"},
	{"id": "f4a", "dir": 5, "tier": 4, "slot": 0, "name": "두 손 농사", "kind": "캐릭터", "icon": I + "2001.png",
		"desc": "심기·수확이 바라보는 쪽\n옆 칸까지 한 번에 2칸"},
	{"id": "f4b", "dir": 5, "tier": 4, "slot": 1, "name": "질주", "kind": "캐릭터", "icon": I + "2001.png",
		"desc": "같은 방향으로 2초 넘게 달리면\n이동속도 +50%"},
	{"id": "f4c", "dir": 5, "tier": 4, "slot": 2, "name": "농부의 감", "kind": "캐릭터", "icon": I + "2001.png",
		"desc": "다 자란 작물 옆을\n지나가기만 해도 수확됨"},
	{"id": "f5a", "dir": 5, "tier": 5, "slot": 0, "name": "허수아비 일꾼", "kind": "소환", "icon": I + "1007.png",
		"desc": "허수아비가 밭을 천천히 돌며\n다 자란 작물을 수확해 줌"},
	{"id": "f5b", "dir": 5, "tier": 5, "slot": 1, "name": "시간 멈춰!", "kind": "액티브", "icon": I + "2001.png",
		"desc": "하루 1번 Shift / 패드 X:\n10초 동안 시계만 멈춤 (작물은 계속 자람)"},
]

static func get_data(id: String) -> Dictionary:
	for n in NODES:
		if n["id"] == id:
			return n
	return {}

static func cost_of(id: String) -> int:
	return COST[int(get_data(id).get("tier", 0))]

## 이 방향·단계의 칸들 (택1 묶음)
static func group_of(dir: int, tier: int) -> Array:
	var out: Array = []
	for n in NODES:
		if n["dir"] == dir and n["tier"] == tier:
			out.append(n)
	return out
