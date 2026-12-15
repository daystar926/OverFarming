# 오버파밍 경제 시뮬레이터 (게임에 포함되지 않는 개발 도구, tools/ 는 .gdignore 로 Godot 가 무시)
#
# 사용법
#   python3 tools/balance_sim.py          # 난이도별 지금 목표표 생존율 + 수입 중앙값 + 아이템 선택률
#   python3 tools/balance_sim.py --items  # 아이템마다 작물 수입 배수 (그 작물 4포기 기준, 씨앗 +1 = ×1.25)
#   python3 tools/balance_sim.py --fit    # 승인된 공식(수입 중앙값 × 0.6→1.05 / 0.7→1.10 / 0.8→1.15)으로 목표표 다시 계산
#
# global.gd 의 아이템 효과(_apply_*_item)와 DIFFICULTIES(목표표·희귀도 일정),
# reward_scene.gd 의 RARITY_WEIGHTS 를 그대로 읽는다.
# 플레이어는 매일 보상 3개 중 "수입이 가장 많이 오르는 것"을 고른다고 가정.
# 가정: 하루 120초(1배속), 효율 70%, 밭 40칸(8×5), 작물은 밤에도 남아 다음 날 이어 자람, 씨앗은 수확하면 돌아옴.
# 반영 안 됨: 시너지(자리), 스킬 트리, 이동속도·드랍 거리, 새로고침, 시너지 봉투에 쓰는 골드, 다시 심는 수고.
import re, random, statistics, math, sys, os, collections, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = open(os.path.join(ROOT, "script", "global.gd"), encoding="utf-8").read()
RS = open(os.path.join(ROOT, "script", "scene script", "reward_scene.gd"), encoding="utf-8").read()

CROPS = ["rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]
REGROW = ["grape", "corn", "bean", "tomato"]  # 첫 수확 뒤에는 bgt(다시 자라는 시간)로 자람
GT = dict(rice=90, wheat=60, cabbage=30, grape=30, onion=50, corn=50, bean=30, pumpkin=90, tomato=40)
BGT = dict(grape=30, corn=50, bean=20, tomato=40)
FA = dict(rice=10, wheat=7, cabbage=3, grape=4, onion=7, corn=5, bean=2, tomato=4, pumpkin=16)
DAY_SECONDS, EFF, FIELD = 120, 0.7, 40
NAMES_KO = ["이지", "하드", "도전"]


def parse_effects(src=SRC):
    """아이템 ID → [(종류, 변수, 값)]. 종류: mul(배율에 곱함) / add(더함)"""
    effects = {}
    for fn in ["_apply_common_item", "_apply_rare_item", "_apply_epic_item", "_apply_unique_item"]:
        i = src.index("func " + fn)
        j = src.index("\nfunc ", i + 10)
        cur = None
        for line in src[i:j].split("\n"):
            m = re.match(r"\s*(\d{4}):", line)
            if m:
                cur = int(m.group(1)); effects[cur] = []; continue
            if cur is None:
                continue
            e = effects[cur]
            m = re.match(r'\s*_pct_apply\("(\w+)",\s*(-?\d+)\)', line)
            if m:
                e.append(("mul", m.group(1), 1 + int(m.group(2)) / 100)); continue
            m = re.match(r'\s*_time_pct\("(\w+)",\s*(-?\d+)\)', line)
            if m:
                c, x = m.group(1), 1 + int(m.group(2)) / 100
                e.append(("mul", "gt_mult_" + c, x))
                if c in REGROW: e.append(("mul", "bgt_mult_" + c, x))
                continue
            m = re.match(r'\s*_time_sec\("(\w+)",\s*(-?\d+)\)', line)
            if m:
                c, x = m.group(1), int(m.group(2))
                e.append(("add", "gt_reduce_" + c, x))
                if c in REGROW: e.append(("add", "bgt_reduce_" + c, x))
                continue
            m = re.match(r"\s*(\w+)\s*([+-])=\s*(\d+)", line)
            if m:
                e.append(("add", m.group(1), (1 if m.group(2) == "+" else -1) * int(m.group(3)))); continue
            m = re.match(r"\s*(sa_total_\w+) = maxi\(\1 - (\d+), 0\)", line)
            if m:
                e.append(("add", m.group(1), -int(m.group(2))))
    return effects


def parse_difficulties(src=SRC):
    """[(이름, 일수, 희귀도 step, 3성 첫날, 유니크 첫날, 목표표)]"""
    out = []
    for name, m in zip(NAMES_KO, re.finditer(
            r'"rounds": (\d+),[^\n]*\n(?:\s*#[^\n]*\n)?\s*"rarity_step": ([\d.]+), "epic_from": (\d+), "unique_from": (\d+),\s*"goals": \[(.*?)\]',
            src, re.S)):
        out.append((name, int(m.group(1)), float(m.group(2)), int(m.group(3)), int(m.group(4)),
                    [int(x) for x in re.findall(r"\d+", m.group(5))]))
    return out


RW = {int(m.group(1)): {int(k): float(v) for k, v in re.findall(r"(\d): ([\d.]+)", m.group(2))}
      for m in re.finditer(r"\t(\d+): \{(.*?)\},", RS[RS.index("RARITY_WEIGHTS"):RS.index("레어도별")])}
EFFECTS = parse_effects()
DIFFS = parse_difficulties()
POOL = {r: sorted(i for i in EFFECTS if i // 1000 == r) for r in (1, 2, 3, 4)}


def weights(day, diff, bonus):
    """Global.get_reward_level + reward_scene._get_random_rarity 와 같음"""
    _, _, step, epic_from, unique_from, _ = diff
    lv = max(1, min(30, 1 + math.floor((day - 1) * step) + int(bonus)))
    w = dict(RW[lv])
    for r, first in ((3, epic_from), (4, unique_from)):
        if day < first:
            w[2] += w[r]; w[r] = 0
    return w


def g(v, k, default=0.0):
    return v[k] if k in v else default


def crop_income(v, c, seeds):
    cyc = max((GT[c] + g(v, "gt_increase_" + c) - g(v, "gt_reduce_" + c)) * g(v, "gt_mult_" + c, 1), 0.5)
    if c in BGT:
        cyc = max((BGT[c] + g(v, "bgt_increase_" + c) - g(v, "bgt_reduce_" + c)) * g(v, "bgt_mult_" + c, 1), 0.5)
    fa = max((FA[c] + g(v, "fa_increase_" + c) - g(v, "fa_reduce_" + c)) * g(v, "fa_mult_" + c, 1) * g(v, "fa_mult_all_plants", 1), 0)
    da = 1 + g(v, "da_increase_" + c) + g(v, "da_add_all") + min(g(v, "da_chance_" + c), 100) / 100
    return seeds * DAY_SECONDS / cyc * fa * da


def income(v):
    per = sorted(((crop_income(v, c, 1), max(2 + g(v, "sa_total_" + c), 0)) for c in CROPS), reverse=True)
    cap, total = FIELD, 0
    for val, n in per:
        n = min(n, cap); total += n * val; cap -= n
    return total * EFF


def apply(v, iid, effects=None):
    v = collections.defaultdict(float, v)
    for kind, k, x in (effects or EFFECTS)[iid]:
        if kind == "mul":
            v[k] = g(v, k, 1) * max(x, 0.05)
        else:
            v[k] += x
    return v


def run(diff, goals=None, effects=None, stats=None):
    """(버틴 일수, 일차별 수입)"""
    days, goals = diff[1], goals if goals is not None else diff[5]
    v = collections.defaultdict(float); gold = 0; incs = []
    for d in range(1, days + 1):
        inc = income(v); gold += inc; incs.append(inc)
        if gold < goals[d - 1]:
            return d - 1, incs
        gold -= goals[d - 1]
        if d == days:
            return days, incs
        w = weights(d + 1, diff, g(v, "reward_level"))
        cands = [random.choice(POOL[random.choices(list(w), list(w.values()))[0]]) for _ in range(3)]
        best = max(cands, key=lambda i: income(apply(v, i, effects)))
        if stats is not None:
            for i in cands: stats["offered"][i] += 1
            stats["picked"][best] += 1
        v = apply(v, best, effects)


def nice(x):
    if x < 100: return int(round(x / 5) * 5)
    p = 10 ** (int(math.log10(x)) - 1)
    return int(round(x / p) * p)


def median_curve(diff, effects=None, n=1500, seed=21):
    random.seed(seed)
    runs = [run(diff, [0] * diff[1], effects)[1] for _ in range(n)]
    return [statistics.median(r[d] for r in runs) for d in range(diff[1])]


def survival(diff, goals=None, effects=None, n=1500, seed=11):
    """일차별 그날까지 버틴 비율"""
    random.seed(seed)
    res = [run(diff, goals, effects)[0] for _ in range(n)]
    return [sum(1 for r in res if r >= d) / n for d in range(1, diff[1] + 1)]


def marks(diff):
    return sorted(set([5, 10, 15, 20, 30, 40, diff[1]]) & set(range(1, diff[1] + 1)))


def print_items():
    base = collections.defaultdict(float)
    names = {}
    for f in glob.glob(os.path.join(ROOT, "resource", "item", "*", "*.tres")):
        s = open(f, encoding="utf-8").read()
        m, n = re.search(r"item_id = (\d+)", s), re.search(r'item_name = "(.*?)"', s)
        if m and n: names[int(m.group(1))] = n.group(1)
    for i in sorted(EFFECTS):
        v = apply(base, i)
        rs = [(c, crop_income(v, c, max(4 + g(v, "sa_total_" + c), 0)) / crop_income(base, c, 4)) for c in CROPS]
        xs = [r for _, r in rs]
        if max(xs) - min(xs) < 0.01:
            txt = f"전체 ×{xs[0]:.2f}" if abs(xs[0] - 1) > 0.01 else "(수입 변화 없음)"
        else:
            txt = " ".join(f"{c}×{r:.2f}" for c, r in rs if abs(r - 1) > 0.01)
        print(f"  {i} {names.get(i, '?'):<10} {txt}")


if __name__ == "__main__":
    print("아이템", len(EFFECTS), "개 읽음")
    if "--items" in sys.argv:
        print_items(); sys.exit()
    MODES = {"이지": (0.60, 1.05), "하드": (0.70, 1.10), "도전": (0.80, 1.15)}
    for diff in DIFFS:
        name, days = diff[0], diff[1]
        curve = median_curve(diff)
        goals = diff[5]
        if "--fit" in sys.argv:
            r0, r1 = MODES[name]
            goals = [nice(curve[d] * (r0 + (r1 - r0) * d / max(days - 1, 1))) for d in range(days)]
            for d in range(1, days): goals[d] = max(goals[d], goals[d - 1])
            print(f"\n{name} 공식 목표표:", goals)
        s = survival(diff, goals)
        print(f"\n== {name} ({days}일) 그날까지 버틴 비율:", "  ".join(f"{d}일 {s[d - 1]:.0%}" for d in marks(diff)))
        print("   수입 중앙값:", [nice(x) for x in curve])
    stats = {"offered": collections.Counter(), "picked": collections.Counter()}
    random.seed(3)
    easy = DIFFS[0]
    for _ in range(1500): run(easy, [0] * easy[1], None, stats)
    print("\n아이템 선택률 (이지, 보상 3개 중에 나왔을 때 고른 비율):")
    for r in (1, 2, 3, 4):
        xs = sorted(((stats["picked"][i] / stats["offered"][i], i) for i in POOL[r] if stats["offered"][i] >= 20), reverse=True)
        print(f"  {r}성: " + " ".join(f"{i}:{p:.0%}" for p, i in xs))
