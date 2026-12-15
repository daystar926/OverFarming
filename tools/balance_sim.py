# 오버파밍 경제 시뮬레이터 (게임에 포함되지 않는 개발 도구, tools/ 는 .gdignore 로 Godot 가 무시)
#
# 사용법
#   python3 tools/balance_sim.py              # 난이도별 목표표 생존율 + 아이템 선택률
#   python3 tools/balance_sim.py --fit        # 수입 곡선으로 난이도별 목표표 새로 계산
#
# global.gd 의 아이템 효과(_apply_*_item)를 그대로 읽어서, 하루에 보상 3개 중
# "수입이 가장 많이 오르는 것"을 고르는 플레이어를 흉내 낸다.
# 가정: 하루 120초(1배속), 효율 70%, 밭 80칸, 작물은 밤에도 남아 다음 날 이어 자람.
# 반영 안 됨: 시너지(자리), 스킬 트리, 이동속도·드랍 거리, 새로고침, 시너지 구매에 쓰는 골드.
import re, random, statistics, math, sys, os, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = open(os.path.join(ROOT, "script", "global.gd"), encoding="utf-8").read()

CROPS = ["rice", "wheat", "cabbage", "grape", "onion", "corn", "bean", "pumpkin", "tomato"]
GT = dict(rice=90, wheat=60, cabbage=30, grape=30, onion=50, corn=50, bean=30, pumpkin=90, tomato=40)
BGT = dict(grape=30, corn=50, bean=20, tomato=40)
FA = dict(rice=10, wheat=7, cabbage=3, grape=4, onion=7, corn=5, bean=2, tomato=4, pumpkin=16)
DAY_SECONDS, EFF, FIELD = 120, 0.7, 80


def parse_effects():
    effects = {}
    for fn in ["_apply_common_item", "_apply_rare_item", "_apply_epic_item", "_apply_unique_item"]:
        i = SRC.index("func " + fn)
        j = SRC.index("\nfunc ", i + 10)
        cur = None
        for line in SRC[i:j].split("\n"):
            m = re.match(r"\s*(\d{4}):", line)
            if m:
                cur = int(m.group(1)); effects[cur] = []; continue
            if cur is None:
                continue
            m = re.match(r'\s*_pct_apply\("(\w+)",\s*(-?\d+)\)', line)
            if m:
                effects[cur].append(("mul", m.group(1), 1 + int(m.group(2)) / 100)); continue
            m = re.match(r"\s*(\w+)\s*([+-])=\s*(\d+)", line)
            if m:
                effects[cur].append(("add", m.group(1), (1 if m.group(2) == "+" else -1) * int(m.group(3)))); continue
            m = re.match(r"\s*(sa_total_\w+) = maxi\(\1 - (\d+), 0\)", line)
            if m:
                effects[cur].append(("add", m.group(1), -int(m.group(2))))
    return effects


EFFECTS = parse_effects()
POOL = {r: sorted(i for i in EFFECTS if i // 1000 == r) for r in (1, 2, 3, 4)}
W1 = {1: 90, 2: 8, 3: 1.5, 4: .5}
W12 = {1: 24, 2: 49.25, 3: 18, 4: 8.75}


def weights(lv):  # reward_scene.gd 의 RARITY_WEIGHTS 1~12 를 선형 근사
    a = (max(1, min(lv, 12)) - 1) / 11
    return {r: W1[r] + (W12[r] - W1[r]) * a for r in W1}


def new_state(lv0):
    v = collections.defaultdict(float)
    v["reward_level"] = lv0
    return v


def g(v, k, default=0.0):
    return v[k] if k in v else default


def income(v):
    per = []
    for c in CROPS:
        gt = max((GT[c] + g(v, "gt_increase_" + c) - g(v, "gt_reduce_" + c)) * g(v, "gt_mult_" + c, 1), 0.5)
        cyc = gt
        if c in BGT:
            cyc = max((BGT[c] + g(v, "bgt_increase_" + c) - g(v, "bgt_reduce_" + c)) * g(v, "bgt_mult_" + c, 1), 0.5)
        fa = max((FA[c] + g(v, "fa_increase_" + c) - g(v, "fa_reduce_" + c)) * g(v, "fa_mult_" + c, 1) * g(v, "fa_mult_all_plants", 1), 0)
        da = 1 + g(v, "da_increase_" + c) + g(v, "da_add_all") + min(g(v, "da_chance_" + c), 100) / 100
        seeds = max(2 + g(v, "sa_total_" + c), 0)
        per.append((DAY_SECONDS / cyc * fa * da, seeds))
    per.sort(reverse=True)
    cap, total = FIELD, 0
    for val, n in per:
        n = min(n, cap); total += n * val; cap -= n
    return total * EFF


def apply(v, iid):
    v = collections.defaultdict(float, v)
    for kind, k, x in EFFECTS[iid]:
        if kind == "mul":
            v[k] = g(v, k, 1) * max(x, 0.05)
        else:
            v[k] += x
    return v


def run(goals, days, lv0=1, stats=None):
    v = new_state(lv0); gold = 0; rec = []
    for d in range(1, days + 1):
        inc = income(v); gold += inc
        ok = gold >= goals.get(d, 0)
        rec.append((inc, ok))
        if not ok:
            break
        gold -= goals.get(d, 0)
        cands = []
        for _ in range(3):
            w = weights(int(g(v, "reward_level", lv0)))
            r = random.choices(list(w), list(w.values()))[0]
            cands.append(random.choice(POOL[r]))
        best = max(cands, key=lambda i: income(apply(v, i)))
        if stats is not None:
            for i in cands: stats["offered"][i] += 1
            stats["picked"][best] += 1
        v = apply(v, best)
    return rec


def nice(x):
    if x < 100: return int(round(x / 5) * 5)
    p = 10 ** (int(math.log10(x)) - 1)
    return int(round(x / p) * p)


def median_curve(days, lv0=1, n=2000, seed=1):
    random.seed(seed)
    runs = [run({}, days, lv0) for _ in range(n)]
    return [statistics.median(r[d][0] for r in runs) for d in range(days)]


def fit_table(curve, days, r0, r1):
    return {d: nice(curve[d - 1] * (r0 + (r1 - r0) * (d - 1) / max(days - 1, 1))) for d in range(1, days + 1)}


def report(goals, days, label, lv0=1, n=2000):
    random.seed(7)
    runs = [run(goals, days, lv0) for _ in range(n)]
    print(f"\n== {label}")
    print("일차 |             목표 |      수입 중앙값 | 생존율")
    for d in range(1, days + 1):
        incs = sorted(r[d - 1][0] for r in runs if len(r) >= d)
        if not incs: break
        alive = sum(1 for r in runs if len(r) >= d and r[d - 1][1]) / n
        print(f"{d:>4} | {goals[d]:>16,} | {statistics.median(incs):>16,.0f} | {alive:5.0%}")


# 난이도별 목표 비율 (수입 중앙값 대비, 첫날 → 마지막 날)
MODES = {"이지": (15, 0.60, 1.05), "하드": (30, 0.70, 1.10), "도전": (45, 0.80, 1.15)}

if __name__ == "__main__":
    print("아이템", len(EFFECTS), "개 읽음")
    curve = median_curve(45)
    print("수입 중앙값 곡선:", [nice(x) for x in curve])
    for name, (days, r0, r1) in MODES.items():
        t = fit_table(curve, days, r0, r1)
        print(f"\n{name} 목표표:", list(t.values()))
        report(t, days, f"{name} ({days}일)")
    stats = {"offered": collections.Counter(), "picked": collections.Counter()}
    random.seed(3)
    for _ in range(3000): run({}, 15, 1, stats)
    print("\n아이템 선택률 (보상 3개 중에 나왔을 때 고른 비율):")
    for i in sorted(EFFECTS):
        if stats["offered"][i]:
            print(f"  {i}: {stats['picked'][i] / stats['offered'][i]:4.0%}")
