# 오버파밍! — Claude 작업 안내

Godot 4.7 (GDScript, Forward Plus) 2D 농사 로그라이트. 작업 브랜치는 `ai`.
할 일 목록과 기획 결정은 [docs/ROADMAP.md](docs/ROADMAP.md)에 있다. 작업을 시작하기 전에 읽고, 끝나면 체크박스를 갱신한다.

## 규칙
- 기존 게임 요소를 사용자 허락 없이 삭제하지 않는다. 디버그 요소도 삭제 대신 숨긴다.
- 나중에 고치기 어려운 구조(새 프레임워크, 플러그인, C#, 복잡한 상속 계층)를 넣지 않는다. 기존 `Global` + `.tres` 리소스 패턴을 따른다.
- 에셋이 없으면 `Assets/Placeholder/` 또는 `Assets/images/item icons/ex tool 2.png`를 임시로 쓰고 ROADMAP의 "임시 에셋 목록"에 적는다.
- ROADMAP에서 🙋 표시된 항목은 구현 전에 사용자에게 기획을 확인받는다.
- **기획 확인 없이 바로 작업하지 않는다.** 새 기능은 기획 초안을 쓰고 사용자 확인(✅)을 받은 뒤 구현. 버그 수정과 ✅ 항목만 바로 작업.
- 시너지(F4)는 사용자가 구상한 안이 있으므로 혼자 기획하지 않는다.
- UI(패널·버튼)는 새로 그리지 말고 기존 에셋을 쓴다. `Assets/images/UI/` 의 `panel 5.png`(NinePatchRect, 작게 만들고 scale 8, 여백 4), `button 45x13 *.png`(TextureButton + `script/buttons_tween_3.gd`), `arrow.png`. 일시정지 메뉴(`main_game.tscn`의 `pause con`)와 `scene/settings_panel.tscn` 참고
- 폰트는 갈무리(`Assets/fonts/Galmuri/Galmuri11-Bold.ttf`). 글자색 F9FAF0, 외곽선 23213D
- 주석과 UI 문구는 한국어.

## 구조
- `script/global.gd` (자동 로드 `Global`): 모든 스탯·골드·라운드·아이템 효과. 작물 약어: `gt` 수확시간, `bgt` 성장시간, `fa` 가격, `sa` 모종 수, `da` 추가 수확
- 골드를 바꿀 때는 `Global.add_gold()` / `Global.spend_gold()`만 쓴다 (UI 갱신 신호 `gold_changed`)
- 아이템: `resource/item/<희귀도>/*.tres` + `resource/item/item_list.gd`(`ItemRegistry.ALL`)에 등록 + `Global.apply_item`의 `match`에 효과 (해제 `_remove_*_item`도 같이)
  - % 효과는 `_pct_apply`(배율에 곱함). 성장시간은 `_time_pct` / `_time_sec` (포도·옥수수·콩·토마토는 다시 자라는 시간까지)
  - 수치 기준은 `docs/design/item_balance.md`, 확인은 `python3 tools/balance_sim.py` (`--items`: 아이템별 작물 수입 배수)
- 장면 흐름: `main lobby.tscn` → `game_prepare_scene.tscn` → `main_game.tscn` (밤마다 `round_check_scene` → `reward_scene`)
- 인게임 UI: `scene/major scene/ui_layer.gd`, 밭: `scene/major scene/field.gd`, 캐릭터: `script/scene script/main_character.gd`
- 입력은 프로젝트 설정 입력 맵의 액션을 쓴다: `plant`(우클릭/R2), `harvest`(좌클릭/L2/Space), `remove_plant`(Q/Y), `skill`(Shift/패드 X, 스킬 트리 액티브), `slot_prev`/`slot_next`(L1/R1), `tab`, `escape`, `SPACEBAR`

## 검증
Godot 실행 파일: `/Applications/Godot.app/Contents/MacOS/Godot` (macOS에는 `timeout` 명령이 없다)

```bash
G=/Applications/Godot.app/Contents/MacOS/Godot
$G --headless --import
$G --headless --quit-after 300 "res://scene/major scene/main_game.tscn" 2>&1 | grep -E "^(ERROR|SCRIPT ERROR)"
```

동작 테스트는 `extends SceneTree` 임시 스크립트를 프로젝트 안 임시 폴더에 만들어 `$G --headless -s res://<폴더>/t.gd`로 돌린 뒤 폴더를 지운다. `Input.action_press("plant")` 등으로 입력을 흉내 낼 수 있다. 종료 시 "resources still in use" 오류 1~2건은 원래 있던 것으로 무시해도 된다.
