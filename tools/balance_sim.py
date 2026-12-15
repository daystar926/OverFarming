# 오버파밍 경제 시뮬레이터 (게임에 포함되지 않는 개발 도구)
# 사용법: python3 tools/balance_sim.py script/global.gd
# global.gd 의 아이템 효과를 그대로 읽어, 하루 1개 보상(3개 중 수입이 가장 오르는 것)을 고르는 플레이어를 흉내 낸다.
# 가정: 하루 120초(1배속), 효율 70%, 밭 80칸, 시너지/스킬트리/이동속도/드랍거리는 반영 안 됨
import re,random,statistics,sys
src=open(sys.argv[1],encoding='utf-8').read()
CROPS=["rice","wheat","cabbage","grape","onion","corn","bean","pumpkin","tomato"]
GT=dict(rice=90,wheat=60,cabbage=30,grape=30,onion=50,corn=50,bean=30,pumpkin=90,tomato=40)
BGT=dict(grape=30,corn=50,bean=20,tomato=40)
FA=dict(rice=10,wheat=7,cabbage=3,grape=4,onion=7,corn=5,bean=2,tomato=4,pumpkin=16)
effects={}
for fn in ["_apply_common_item","_apply_rare_item","_apply_epic_item","_apply_unique_item"]:
    i=src.index("func "+fn); j=src.index("\nfunc ",i+10); body=src[i:j]; cur=None
    for line in body.split("\n"):
        m=re.match(r"\s*(\d{4}):",line)
        if m: cur=int(m.group(1)); effects[cur]=[]; continue
        m=re.match(r"\s*(\w+)\s*([+-])=\s*(\d+)",line)
        if m and cur: effects[cur].append((m.group(1),(1 if m.group(2)=="+" else -1)*int(m.group(3))))
W={1:{1:90,2:8,3:1.5,4:.5},10:{1:36,2:41.75,3:15,4:7.25}}
def weights(lv):
    lv=max(1,min(lv,12)); a=(lv-1)/11  # 1..12 선형 근사
    return {r:W[1][r]+(({1:24,2:49.25,3:18,4:8.75}[r])-W[1][r])*a for r in W[1]}
POOL={r:[i for i in effects if i//1000==r] for r in (1,2,3,4)}
def stats(v):
    out={}
    for c in CROPS:
        g=lambda k:v.get(k,0)
        gt=max((GT[c]+g("gt_increase_"+c)-g("gt_reduce_"+c))*max(1+(g("gt_increase_percent_"+c)-g("gt_reduce_percent_"+c)-g("gt_reduce_percent_all_plants")+g("gt_increase_percent_all_plants"))/100,0.05),3)
        bgt=None
        if c in BGT: bgt=max((BGT[c]+g("bgt_increase_"+c)-g("bgt_reduce_"+c))*max(1+(g("bgt_increase_percent_"+c)-g("bgt_reduce_percent_"+c))/100,0.05),3)
        fa=max((FA[c]+g("fa_increase_"+c)-g("fa_reduce_"+c))*max(1+(g("fa_increase_percent_"+c)+g("fa_increase_percent_all_plants")-g("fa_reduce_percent_"+c))/100,0),0)
        da=1+g("da_increase_"+c)+g("da_add_all")+min(g("da_chance_"+c),100)/100
        out[c]=(gt,bgt,fa,da,2+g("sa_total_"+c))
    return out
T=120; EFF=0.7; FIELD=80
def income(v):
    st=stats(v); per=[]
    for c,(gt,bgt,fa,da,sa) in st.items():
        h = T/bgt if bgt else T/gt   # 밤에도 작물이 남아 다음 날 이어 자라므로 하루 평균 수확 횟수
        per.append((h*fa*da,sa))
    per.sort(reverse=True); cap=FIELD; tot=0
    for val,sa in per:
        n=min(sa,cap); tot+=n*val; cap-=n
    return tot*EFF
def apply(v,i):
    v=dict(v)
    for k,d in effects[i]: v[k]=v.get(k,0)+d
    return v
def run(goals,days=15,lv0=10):
    v={"reward_level":lv0}; gold=0; rec=[]
    for d in range(1,days+1):
        inc=income(v); gold+=inc; ok=gold>=goals[d]; rec.append((inc,ok))
        if not ok: break
        gold-=goals[d]
        cands=[]
        for _ in range(3):
            w=weights(v.get("reward_level",lv0)); r=random.choices(list(w),list(w.values()))[0]; cands.append(random.choice(POOL[r]))
        v=max((apply(v,i) for i in cands),key=income)
    return rec
OLD={1:50,2:100,3:300,4:800,5:2000,6:6000,7:30000,8:100000,9:500000,10:2000000,11:5000000,12:20000000,13:50000000,14:99999999,15:100000000}
def report(goals,lv0,label,N=3000):
    random.seed(1); runs=[run(goals,lv0=lv0) for _ in range(N)]
    print(f"== {label} (시작 희귀도 Lv{lv0})")
    print("일차 | 목표 | 수입 중앙값 | 수입 하위25% | 그날까지 생존율")
    for d in range(1,16):
        incs=sorted(r[d-1][0] for r in runs if len(r)>=d)
        alive=sum(1 for r in runs if len(r)>=d and r[d-1][1])/N
        if not incs: break
        print(f"{d:>2} | {goals[d]:>11,} | {statistics.median(incs):>12,.0f} | {incs[len(incs)//4]:>12,.0f} | {alive:5.0%}")
if __name__=="__main__":
    print("parsed items",len(effects))
    report(OLD,10,"현재 목표표")
    report(OLD,1,"현재 목표표")
