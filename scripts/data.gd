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
	# 등불 부품
	"memory": {"name": "기억 조각", "desc": "기억을 먹은 몬스터에게서 나온 청록 가루", "color": Color("6ff0dc")},
	"glass": {"name": "돋보기 유리", "desc": "연의 책상에 남아 있던 것. 등불 갓으로 쓸 수 있다", "color": Color("b8d8e0")},
	"ring": {"name": "청동 고리", "desc": "모리 영감이 건넨 오래된 등불 고리", "color": Color("c89a50")},
	"memory_jar": {"name": "병에 든 기억 결정", "desc": "누군가의 기억이 담긴 결정. 병 속에서 희미하게 빛난다", "color": Color("8af0f0")},
	"wick": {"name": "오래된 심지", "desc": "할머니가 매일 갈아 두던 등불의 심지", "color": Color("f0d8a0")},
	"queen_shard": {"name": "여왕의 결정 파편", "desc": "거대한 기억 결정에서 떨어진 조각", "color": Color("40e8ff")},
	"cart_part": {"name": "광차 부품", "desc": "경비봇에서 떼어 낸 바퀴와 축", "color": Color("c0a070")},
}
const LANTERN_PARTS := ["memory", "glass", "wick", "ring", "queen_shard"]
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

# ───────── 무기 (평생 쓰는 도끼) ─────────
const WEAPON_NAME := "발굴꾼의 도끼"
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
	"ratking": {"name": "늙은 쥐왕", "type": "생물형", "hp": 260, "damage": 11, "weak": "fire", "resist": "elec"},
	"knight": {"name": "망각의 기사", "type": "유물형", "hp": 110, "damage": 12, "weak": "", "resist": ""},
	"crow": {"name": "이름 쪼는 까마귀", "type": "생물형", "hp": 38, "damage": 8, "weak": "fire", "resist": ""},
	"namebird": {"name": "이름 먹는 새", "type": "생물형", "hp": 760, "damage": 16, "weak": "fire", "resist": "elec"},
	"swallower": {"name": "이름을 삼키는 것", "type": "유물형", "hp": 2400, "damage": 18, "weak": "", "resist": ""},
}

## 드롭 표: 몬스터별로 무엇을 얼마나 떨어뜨리는지
## gears = 톱니 [최소, 최대], scrap·memory = [확률, 최소, 최대], 나머지는 확률(0~1)
## memory = 기억 조각, glass = 흐린 유리 갓, shard = 여왕의 결정 파편 (등불 부품)
const DROPS := {
	"mole": {"gears": [3, 6], "scrap": [0.7, 1, 2], "potion": 0.06, "equip": 0.12, "core": 0.04, "memory": [0.45, 1, 1]},
	"rat": {"gears": [8, 14], "scrap": [0.3, 1, 1], "potion": 0.10, "equip": 0.10, "core": 0.04, "memory": [0.45, 1, 2]},
	"bot": {"gears": [6, 10], "scrap": [1.0, 2, 4], "potion": 0.08, "equip": 0.20, "core": 0.12, "memory": [0.25, 1, 1]},
	"crow": {"gears": [4, 8], "scrap": [0.1, 1, 1], "potion": 0.06, "equip": 0.08, "core": 0.04, "memory": [0.6, 1, 2]},
	"namebird": {"gears": [120, 120], "scrap": [1.0, 10, 10], "potion": 1.0, "equip": 1.0, "core": 1.0, "memory": [1.0, 10, 10]},
	"swallower": {"gears": [300, 300], "scrap": [1.0, 30, 30], "potion": 1.0, "equip": 1.0, "core": 1.0, "memory": [1.0, 20, 20]},
	"knight": {"gears": [8, 14], "scrap": [0.5, 1, 2], "potion": 0.2, "equip": 0.3, "core": 0.15, "memory": [0.6, 1, 2]},
	"ratking": {"gears": [60, 90], "scrap": [1.0, 3, 5], "potion": 0.5, "equip": 1.0, "core": 0.5, "memory": [1.0, 4, 7]},
	"queen": {"gears": [150, 150], "scrap": [1.0, 20, 20], "potion": 1.0, "equip": 1.0, "core": 0.0, "memory": [1.0, 8, 8], "shard": 1.0},
}
## 장비가 떨어질 때 등급 확률 [일반, 고급, 희귀]
const GRADE_CHANCE := {
	"mole": [0.75, 0.22, 0.03],
	"rat": [0.7, 0.25, 0.05],
	"bot": [0.55, 0.35, 0.10],
	"ratking": [0.2, 0.5, 0.3],
	"knight": [0.4, 0.45, 0.15],
	"crow": [0.6, 0.35, 0.05],
	"namebird": [0.0, 0.4, 0.6],
	"swallower": [0.0, 0.0, 1.0],
	"queen": [0.0, 0.3, 0.7],
}

const RESPAWN_TIME := 25.0   # 몬스터가 다시 나오는 시간(초)

# ───────── 기억의 등불 ─────────
## 등불은 들고 있는 동안 청록 원 안의 '잊혀서 숨은 것'을 보여줘요.
## radius = 빛 반지름(월드 단위), charge = 한 번에 들 수 있는 시간(초)
## 등불은 도끼 대신 손에 들어요. 들고 있는 동안 빛이 계속 켜져 있고, 그동안은 공격할 수 없어요.
const LANTERN_LEVELS := [
	{},   # 0단계는 없음 (1단계부터 시작)
	{"name": "비추기", "radius": 66.0, "desc": "숨은 길·물건·글씨가 빛 안에서 보인다"},
	{"name": "떨리는 심지", "radius": 92.0, "desc": "빛이 넓어진다. 도끼를 들고 있어도 숨은 것 근처에서 허리의 등불이 떨린다"},
	{"name": "쫓는 빛", "radius": 92.0, "desc": "빛 안의 '기억을 먹는 것'들이 머뭇거린다. 등불을 든 채로 지나갈 수 있다"},
]
const LANTERN_MAX_LEVEL := 3   # 1층에서는 3단계까지
## 다음 단계로 올리는 데 필요한 것: 현재 단계 → {부품: 개수, "gears": 톱니}
const LANTERN_COST := {
	1: {"memory": 15, "glass": 1, "wick": 1, "ring": 1, "gears": 60},   # 북·남·서 세 장의 보상
	2: {"memory": 30, "queen_shard": 1, "gears": 150},
}
const LANTERN_WALK := 0.8       # 등불을 들고 걸을 때 속도 배율
const LANTERN_SLOW := 0.35      # 3단계: 빛 안의 몬스터 이동 속도 배율
