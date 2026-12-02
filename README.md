# Underground (지층)

지층 세계를 파고 내려가는 인디풍 핵앤슬래시 RPG — 전투 PoC

- 엔진: Godot 4.7 (GDScript, Compatibility 렌더러)
- 플랫폼: 모바일 가로 화면, 2D 쿼터뷰

플레이: https://donkeyju.github.io/underground/

## 조작
- 폰: 왼쪽 화면 터치 = 조이스틱 / 오른쪽 버튼 = 공격·대화(꾹 누르면 연속), 회피, 회전 드릴, 회복 / 오른쪽 위 = 가방
- PC: WASD 이동 · J 공격/대화 · K 회피 · L 회전 드릴 · H 회복 · I 가방

## PoC 2차 내용
- 1층 맵 4개(따로 불러옴): 지표 마을 → 폐허 들판 → 녹슨 땅굴 → 여왕의 둥지, 출구로 이동
- 몬스터 3종(새끼 두더지, 부품 도둑쥐, 녹슨 경비봇) + 보스(고철 두더지 여왕, 2페이즈)
- 드롭(톱니·고철·핵 부품·버섯 통조림·장비), 밟아서 줍기(장비·핵은 이름표), 리스폰
- 가방, 장비 4칸(등급 3단계), 작업대 강화, 고물상, 속성 상성(화염·전기·과부하)
- 자동 저장 (브라우저 저장소)

## 폴더 구조
- `scenes/main.tscn` — 시작 화면(장면)
- `scripts/data.gd` — **데이터 표** (아이템, 장비, 몬스터, 드롭률, 강화 비용) ← 숫자 조정은 여기서
- `scripts/game_state.gd` — 가진 것(톱니, 가방, 장비), 능력치 계산, 저장
- `scripts/main.gd` — 게임 전체 진행 (맵·몬스터 배치, 드롭, 리스폰, 손맛 효과)
- `scripts/maps.gd` — **맵 데이터 표** (마을·폐허 들판·녹슨 땅굴·여왕의 둥지: 크기, 길, 출구, 건물·지형물, 몬스터 굴)
- `scripts/map_view.gd` — 바닥·길·출구 그리기 / `scripts/prop.gd` — 건물·지형물(충돌 포함)
- `scripts/equip_doll.gd`, `scripts/item_icon.gd` — 사람 모양 장비창, 아이템 아이콘
- `scripts/player.gd` — 굴착꾼 (이동, 3단 콤보, 회피, 스킬, 속성 효과)
- `scripts/enemy.gd` — 몬스터 공통 (맞기, 상성, 화상, 추적) / `mole.gd`, `rat.gd`, `bot.gd`, `queen.gd` — 몬스터별 행동
- `scripts/pickup.gd`, `scripts/projectile.gd`, `scripts/npc.gd` — 떨어진 아이템, 여왕의 고철탄, 마을 사람
- `scripts/ui_panels.gd` — 가방·작업대·고물상·촌장·클리어 화면
- `scripts/joystick.gd`, `scripts/action_button.gd`, `scripts/hud.gd` — 화면 조작과 UI
- `tests/` — 자동 플레이 테스트 (게임 빌드에는 포함 안 됨)

폰트: 갈무리(Galmuri) by Lee Minseo, SIL Open Font License 1.1

## 소리
- 효과음 일부: Kenney "RPG Audio" (CC0, www.kenney.nl) — `assets/sfx/kenney`
- 나머지 효과음·환경음·보스 북소리: `tools/make_sfx.py`로 직접 합성 — `assets/sfx/synth`
