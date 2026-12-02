extends RefCounted
## 플레이어의 '가진 것'을 모두 기억하는 곳이에요.
## 톱니(돈), 가방 속 아이템, 장착한 장비, 무기 강화 단계, 무기에 끼운 핵 부품 등.
## 능력치 계산(공격력, 체력 등)과 저장/불러오기도 여기서 해요.

const Data = preload("res://scripts/data.gd")
const SAVE_PATH := "user://save.json"
const DEV_SAVE_PATH := "user://save_dev.json"   # 개발자 모드는 따로 저장 (진짜 진행 기록을 안 건드려요)
var save_path := SAVE_PATH
const BAG_SIZE := 24   # 장비를 담을 수 있는 칸 수

signal changed   # 가진 것이 바뀌면 화면(UI)에 알려주는 신호

var gears := 0                           # 톱니 (돈)
var items := {"scrap": 0, "core_fire": 0, "core_elec": 0, "potion": 3, "memory": 0, "glass": 0, "wick": 0, "queen_shard": 0, "cart_part": 0, "ring": 0, "memory_jar": 0}
var bag: Array = []                      # 가방 속 장비 목록
var equipped := {"helmet": null, "suit": null, "gloves": null, "boots": null}
var weapon_level := 0
var cores := ["", ""]                    # 무기의 핵 부품 칸 2개
var queen_defeated := false
var lantern_level := 1                   # 기억의 등불 단계
## 이야기 진행 표시들 (한 번 일어나면 계속 true)
## crack_seen = 땅굴 균열을 봤음, smith_sealed = 마을 작업대가 봉인됨,
## rat_hole = 쥐굴 입구를 찾음, sunken_door = 가라앉은 집 문을 찾음, house_wick = 가라앉은 집의 심지를 가져감
var flags := {}
var _next_id := 1


# ───────── 장비 만들기 ─────────

func make_equipment(slot: String, grade: int) -> Dictionary:
	var r: Array = Data.EQUIP_STAT_RANGE[slot][grade]
	var eq := {
		"id": _next_id,
		"slot": slot,
		"grade": grade,
		"base": randi_range(r[0], r[1]),
		"level": 0,
	}
	_next_id += 1
	return eq


## 몬스터 종류에 맞춰 무작위 장비 하나를 만들어요
func roll_equipment(monster: String) -> Dictionary:
	var chances: Array = Data.GRADE_CHANCE[monster]
	var roll := randf()
	var grade := 0
	var acc := 0.0
	for i in chances.size():
		acc += chances[i]
		if roll <= acc:
			grade = i
			break
	var slot: String = Data.EQUIP_SLOT_ORDER.pick_random()
	return make_equipment(slot, grade)


static func equip_name(eq: Dictionary) -> String:
	var n: String = Data.EQUIP_NAMES[eq["slot"]][eq["grade"]]
	if eq["level"] > 0:
		n += " +%d" % eq["level"]
	return n


static func equip_stat(eq: Dictionary) -> int:
	return int(round(eq["base"] * (1.0 + Data.EQUIP_LEVEL_BONUS * eq["level"])))


static func equip_sell_price(eq: Dictionary) -> int:
	return Data.EQUIP_SELL_PRICE[eq["grade"]] * (1 + eq["level"])


# ───────── 가방 ─────────

func add_gears(n: int) -> void:
	gears += n
	changed.emit()


func add_item(id: String, n: int) -> void:
	items[id] = items.get(id, 0) + n
	changed.emit()


## 장비를 가방에 넣어요. 가방이 꽉 차면 자동으로 팔아서 톱니로 바꿔요.
func add_equipment(eq: Dictionary) -> bool:
	if bag.size() >= BAG_SIZE:
		gears += equip_sell_price(eq)
		changed.emit()
		return false
	bag.append(eq)
	changed.emit()
	return true


func equip(eq: Dictionary) -> void:
	var slot: String = eq["slot"]
	bag.erase(eq)
	if equipped[slot] != null:
		bag.append(equipped[slot])   # 원래 끼던 건 가방으로
	equipped[slot] = eq
	changed.emit()


func unequip(slot: String) -> void:
	if equipped[slot] == null or bag.size() >= BAG_SIZE:
		return
	bag.append(equipped[slot])
	equipped[slot] = null
	changed.emit()


func sell(eq: Dictionary) -> void:
	if bag.has(eq):
		bag.erase(eq)
		gears += equip_sell_price(eq)
		changed.emit()


func use_potion() -> bool:
	if items["potion"] <= 0:
		return false
	items["potion"] -= 1
	changed.emit()
	return true


func buy_potion() -> bool:
	if gears < Data.POTION_PRICE:
		return false
	gears -= Data.POTION_PRICE
	items["potion"] += 1
	changed.emit()
	return true


# ───────── 핵 부품 ─────────

func insert_core(item_id: String) -> bool:
	if items.get(item_id, 0) <= 0:
		return false
	for i in cores.size():
		if cores[i] == "":
			cores[i] = item_id
			items[item_id] -= 1
			changed.emit()
			return true
	return false


func remove_core(index: int) -> void:
	if cores[index] == "":
		return
	items[cores[index]] += 1
	cores[index] = ""
	changed.emit()


## 지금 무기의 속성: "" / "fire" / "elec" / "overload"(화염+전기)
func weapon_attr() -> String:
	var has_fire := cores.has("core_fire")
	var has_elec := cores.has("core_elec")
	if has_fire and has_elec:
		return "overload"
	if has_fire:
		return "fire"
	if has_elec:
		return "elec"
	return ""


# ───────── 능력치 계산 ─────────

func _equip_total(stat: String) -> int:
	var total := 0
	for slot in equipped:
		var eq = equipped[slot]
		if eq != null and Data.EQUIP_SLOTS[slot]["stat"] == stat:
			total += equip_stat(eq)
	return total


func max_hp() -> int:
	return Data.PLAYER_BASE_HP + _equip_total("max_hp")


func defense() -> int:
	return _equip_total("defense")


func attack_mult() -> float:
	return (1.0 + Data.WEAPON_LEVEL_BONUS * weapon_level) * (1.0 + _equip_total("attack_pct") / 100.0)


func speed_mult() -> float:
	return 1.0 + _equip_total("speed_pct") / 100.0


# ───────── 강화 ─────────

func can_afford(cost: Array) -> bool:
	return items["scrap"] >= cost[0] and gears >= cost[1]


func _pay(cost: Array) -> void:
	items["scrap"] -= cost[0]
	gears -= cost[1]


func weapon_enhance_cost() -> Array:
	if weapon_level >= Data.WEAPON_MAX_LEVEL:
		return []
	return Data.WEAPON_ENHANCE_COST[weapon_level]


func enhance_weapon() -> bool:
	var cost := weapon_enhance_cost()
	if cost.is_empty() or not can_afford(cost):
		return false
	_pay(cost)
	weapon_level += 1
	changed.emit()
	return true


func enhance_equipment(eq: Dictionary) -> bool:
	if eq["level"] >= Data.EQUIP_MAX_LEVEL:
		return false
	var cost := Data.equip_enhance_cost(eq["level"])
	if not can_afford(cost):
		return false
	_pay(cost)
	eq["level"] += 1
	changed.emit()
	return true


# ───────── 기억의 등불 ─────────

func flag(id: String) -> bool:
	return flags.get(id, false)


func set_flag(id: String) -> void:
	if not flags.get(id, false):
		flags[id] = true
		changed.emit()


func lantern_info() -> Dictionary:
	return Data.LANTERN_LEVELS[lantern_level]


## 다음 단계 강화에 필요한 것 (최대면 빈 표)
func lantern_cost() -> Dictionary:
	return Data.LANTERN_COST.get(lantern_level, {})


func can_upgrade_lantern() -> bool:
	var cost := lantern_cost()
	if cost.is_empty():
		return false
	for k in cost:
		var have: int = gears if k == "gears" else items.get(k, 0)
		if have < cost[k]:
			return false
	return true


func upgrade_lantern() -> bool:
	if not can_upgrade_lantern():
		return false
	var cost := lantern_cost()
	for k in cost:
		if k == "gears":
			gears -= cost[k]
		else:
			items[k] -= cost[k]
	lantern_level += 1
	changed.emit()
	return true


# ───────── 저장 / 불러오기 ─────────
## 웹에서는 브라우저 저장소에 저장돼요. 새로고침해도 이어서 할 수 있어요.

## 지금 가진 것 전부를 표 하나로 (저장·개발자 모드 바로가기에 써요)
func to_dict() -> Dictionary:
	return {
		"gears": gears, "items": items, "bag": bag, "equipped": equipped,
		"weapon_level": weapon_level, "cores": cores,
		"queen_defeated": queen_defeated, "next_id": _next_id,
		"lantern_level": lantern_level, "flags": flags,
	}


func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func load_save() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	from_dict(data)
	return true


## 표 하나로부터 가진 것 전부를 되살려요
func from_dict(data: Dictionary) -> void:
	for k in items:
		items[k] = 0
	gears = int(data.get("gears", 0))
	for k in data.get("items", {}):
		items[k] = int(data["items"][k])
	bag = []
	for eq in data.get("bag", []):
		bag.append(_fix_equipment(eq))
	for slot in equipped:
		var eq = data.get("equipped", {}).get(slot)
		equipped[slot] = _fix_equipment(eq) if eq != null else null
	weapon_level = int(data.get("weapon_level", 0))
	var c: Array = data.get("cores", ["", ""])
	cores = [str(c[0]), str(c[1])]
	queen_defeated = bool(data.get("queen_defeated", false))
	_next_id = int(data.get("next_id", 1))
	lantern_level = int(data.get("lantern_level", 1))
	flags = {}
	for k in data.get("flags", {}):
		flags[str(k)] = bool(data["flags"][k])
	changed.emit()


func _fix_equipment(eq: Dictionary) -> Dictionary:
	# JSON으로 저장하면 숫자가 소수로 바뀌어서 정수로 되돌려요
	return {
		"id": int(eq["id"]), "slot": str(eq["slot"]), "grade": int(eq["grade"]),
		"base": int(eq["base"]), "level": int(eq["level"]),
	}


func reset_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
