# Underground (지층)

지층 세계를 파고 내려가는 인디풍 핵앤슬래시 RPG — 전투 PoC

- 엔진: Godot 4.7 (GDScript, Compatibility 렌더러)
- 플랫폼: 모바일 가로 화면, 2D 쿼터뷰

## 조작
- 폰: 왼쪽 화면 터치 = 조이스틱 / 오른쪽 버튼 = 공격(꾹 누르면 연속), 회피, 회전 드릴
- PC: WASD 이동 · J 공격 · K 회피 · L 회전 드릴

## 폴더 구조
- `scenes/main.tscn` — 시작 화면(장면)
- `scripts/main.gd` — 게임 전체 진행 (웨이브, 화면 흔들림, 히트스톱)
- `scripts/player.gd` — 굴착꾼 (이동, 3단 콤보, 회피, 스킬)
- `scripts/mole.gd` — 새끼 두더지 몬스터
- `scripts/joystick.gd`, `scripts/action_button.gd`, `scripts/hud.gd` — 화면 조작과 UI
- `tests/` — 자동 플레이 테스트 (게임 빌드에는 포함 안 됨)

폰트: 갈무리(Galmuri) by Lee Minseo, SIL Open Font License 1.1
