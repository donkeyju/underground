extends RefCounted
## 게임 데이터 표 모음이에요.
## 숫자나 이름을 바꾸고 싶으면 코드 대신 이 표만 고치면 돼요.
## (엑셀 표를 코드로 옮겨둔 것이라고 생각하면 돼요)

# ───────── 속성 ─────────
const ATTR_NONE := ""
const ATTR_FIRE := "fire"
const ATTR_ELEC := "elec"

const ATTR_INFO := {
	"fire": {"name": "화염", "color": Color("ff7a2a")},
	"elec": {"name": "전기", "color": Color("ffe14a")},
}
const WEAK_MULT := 1.5     # 약점 속성으로 때리면 1.5배
const RESIST_MULT := 0.6   # 내성 속성으로 때리면 0.6배

# ───────── 재료·소모품 (겹쳐 쌓이는 아이템) ─────────
const ITEMS := {
	"scrap": {"name": "고철", "desc": "강화에 쓰는 기본 재료", "color": Color("9aa0a8")},
	"core_fire": {"name": "화염 핵", "desc": "무기에 끼우면 화염 속성. 맞은 적이 불타요", "color": Color("ff7a2a")},
	"core_elec": {"name": "전기 핵", "desc": "무기에 끼우면 전기 속성. 옆의 적에게 튀어요", "color": Color("ffe14a")},
	"potion": {"name": "버섯 통조림", "desc": "체력을 40 회복해요", "color": Color("d0606a")},
}
const POTION_HEAL := 40
const POTION_PRICE := 25

# ───────── 장비 ─────────
## 장비 칸 4개. stat = 어떤 능력치를 올리는지
const EQUIP_SLOTS := {
	"helmet": {"name": "안전모", "stat": "defense", "stat_name": "방어"},
	"suit": {"name": "작업복", "stat": "max_hp", "stat_name": "최대 체력"},
	"gloves": {"name": "장갑", "stat": "attack_pct", "stat_name": "공격력 %"},
	"boots": {"name": "장화", "stat": "speed_pct", "stat_name": "이동 속도 %"},
}
const EQUIP_SLOT_ORDER := ["helmet", "suit", "gloves", "boots"]

## 등급별 이름과 능력치 범위
const GRADES := [
	{"name": "일반", "color": Color("e8e8e8")},
	{"name": "고급", "color": Color("6fdc6f")},
	{"name": "희귀", "color": Color("5aa8ff")},
]
const EQUIP_NAMES := {
	"helmet": ["낡은 안전모", "튼튼한 안전모", "광부의 안전모"],
	"suit": ["해진 작업복", "덧댄 작업복", "가죽 작업복"],
	"gloves": ["면장갑", "가죽 장갑", "강철 장갑"],
	"boots": ["헌 장화", "고무 장화", "징 박은 장화"],
}
## [최소, 최대] 능력치. 등급(0,1,2) 순서
const EQUIP_STAT_RANGE := {
	"helmet": [[2, 3], [4, 6], [7, 9]],
	"suit": [[10, 15], [18, 26], [30, 40]],
	"gloves": [[4, 6], [8, 12], [14, 18]],
	"boots": [[3, 5], [6, 9], [10, 14]],
}
const EQUIP_MAX_LEVEL := 5
const EQUIP_LEVEL_BONUS := 0.2   # 강화 1단계마다 기본 능력치의 20%씩 증가
const EQUIP_SELL_PRICE := [8, 20, 45]   # 등급별 판매 가격 (강화하면 더 비싸짐)

## 장비 강화 비용: 레벨(현재)별 [고철, 톱니]
static func equip_enhance_cost(level: int) -> Array:
	return [3 * (level + 1), 15 * (level + 1)]

# ───────── 무기 (평생 쓰는 드릴) ─────────
const WEAPON_NAME := "굴착 드릴"
const WEAPON_MAX_LEVEL := 5
const WEAPON_LEVEL_BONUS := 0.25   # 강화 1단계마다 공격력 25% 증가
## 무기 강화 비용: 현재 레벨 → [고철, 톱니]
const WEAPON_ENHANCE_COST := [[5, 20], [10, 40], [16, 70], [24, 110], [34, 160]]

# ───────── 플레이어 기본 능력치 ─────────
const PLAYER_BASE_HP := 100
const PLAYER_BASE_SPEED := 115.0

# ───────── 속성 효과 수치 ─────────
const BURN_DAMAGE := 3          # 화상: 0.5초마다 피해
const BURN_TICKS := 4
const CHAIN_RATIO := 0.5        # 전기 연쇄: 원래 데미지의 50%
const CHAIN_RANGE := 70.0
const OVERLOAD_RADIUS := 44.0   # 과부하 폭발 범위 (3타 마무리 공격 때 발동)
const OVERLOAD_RATIO := 0.8

# ───────── 몬스터 ─────────
## type: 생물형/기계형/유물형, weak/resist: 약점·내성 속성
const MONSTERS := {
	"mole": {"name": "새끼 두더지", "type": "생물형", "hp": 30, "damage": 8, "weak": "fire", "resist": ""},
	"rat": {"name": "부품 도둑쥐", "type": "생물형", "hp": 20, "damage": 4, "weak": "fire", "resist": "elec"},
	"bot": {"name": "녹슨 경비봇", "type": "기계형", "hp": 75, "damage": 14, "weak": "elec", "resist": "fire"},
	"queen": {"name": "고철 두더지 여왕", "type": "기계형", "hp": 1100, "damage": 18, "weak": "elec", "resist": ""},
}

## 드롭 표: 몬스터별로 무엇을 얼마나 떨어뜨리는지
## gears = 톱니 [최소, 최대], scrap = 고철 [확률, 최소, 최대], 나머지는 확률(0~1)
const DROPS := {
	"mole": {"gears": [3, 6], "scrap": [0.7, 1, 2], "potion": 0.06, "equip": 0.12, "core": 0.04},
	"rat": {"gears": [8, 14], "scrap": [0.3, 1, 1], "potion": 0.10, "equip": 0.10, "core": 0.04},
	"bot": {"gears": [6, 10], "scrap": [1.0, 2, 4], "potion": 0.08, "equip": 0.20, "core": 0.12},
	"queen": {"gears": [150, 150], "scrap": [1.0, 20, 20], "potion": 1.0, "equip": 1.0, "core": 0.0},
}
## 장비가 떨어질 때 등급 확률 [일반, 고급, 희귀]
const GRADE_CHANCE := {
	"mole": [0.75, 0.22, 0.03],
	"rat": [0.7, 0.25, 0.05],
	"bot": [0.55, 0.35, 0.10],
	"queen": [0.0, 0.3, 0.7],
}

const RESPAWN_TIME := 25.0   # 몬스터가 다시 나오는 시간(초)
