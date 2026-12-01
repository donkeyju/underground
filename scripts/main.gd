extends Node2D
## 게임 전체를 조립하고 진행을 관리하는 '감독' 스크립트예요.
## - 맵, 마을 사람, 플레이어, 몬스터 굴, 보스, 화면 UI를 만들어 배치하고
## - 몬스터가 죽으면 아이템을 떨어뜨리고, 시간이 지나면 다시 태어나게 하고
## - 화면 흔들림, 타격 멈춤(히트스톱) 같은 손맛 효과를 담당해요.

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const WorldMap = preload("res://scripts/world_map.gd")
const Player = preload("res://scripts/player.gd")
const Npc = preload("res://scripts/npc.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Joystick = preload("res://scripts/joystick.gd")
const ActionButton = preload("res://scripts/action_button.gd")
const Hud = preload("res://scripts/hud.gd")
const UiPanels = preload("res://scripts/ui_panels.gd")
const DamageNumber = preload("res://scripts/damage_number.gd")

const MONSTER_SCRIPTS := {
	"mole": preload("res://scripts/mole.gd"),
	"rat": preload("res://scripts/rat.gd"),
	"bot": preload("res://scripts/bot.gd"),
	"queen": preload("res://scripts/queen.gd"),
}

const BOUNDS := WorldMap.BOUNDS
const NEST_RECT := Rect2(900, -420, 550, 840)

var state                 # 가진 것들 (game_state.gd)
var world: Node2D         # 캐릭터들이 들어가는 곳 (y 좌표 순서로 앞뒤가 정해짐)
var fx_layer: Node2D      # 효과(데미지 숫자, 흙먼지)
var camera: Camera2D
var player
var hud
var ui                    # 가방·작업대·고물상 화면
var joystick
var buttons := {}
var npcs: Array = []
var nearby_npc = null
var queen = null

var _spawns: Array = []   # 몬스터 굴별 상태
var _zone_id := ""
var _shake_strength := 0.0
var _save_dirty := false
var _save_timer := 0.0


func _ready() -> void:
	_setup_keyboard()

	# 0) 가진 것 불러오기 (저장된 게 있으면 이어서)
	state = GameState.new()
	state.load_save()
	state.changed.connect(func(): _save_dirty = true)

	# 1) 맵
	add_child(WorldMap.new())

	# 2) 캐릭터 층 (y_sort: 화면 아래쪽에 있는 게 앞에 그려짐)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	fx_layer = Node2D.new()
	fx_layer.z_index = 50
	add_child(fx_layer)

	# 3) 마을 사람
	for n in WorldMap.NPCS:
		var npc := Npc.new()
		npc.npc_id = n["id"]
		npc.npc_name = n["name"]
		npc.position = n["pos"]
		world.add_child(npc)
		npcs.append(npc)

	# 4) 플레이어
	player = Player.new()
	player.main = self
	player.arena = BOUNDS
	player.position = WorldMap.PLAYER_START
	world.add_child(player)

	# 5) 카메라
	camera = Camera2D.new()
	camera.zoom = Vector2(1.3, 1.3)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_left = int(BOUNDS.position.x)
	camera.limit_top = int(BOUNDS.position.y)
	camera.limit_right = int(BOUNDS.end.x)
	camera.limit_bottom = int(BOUNDS.end.y)
	add_child(camera)
	camera.position = player.position
	camera.reset_smoothing()

	# 6) 몬스터 굴과 보스
	for sp in WorldMap.SPAWN_POINTS:
		var entry := {"def": sp, "alive": [], "respawn_at": []}
		_spawns.append(entry)
		for i in sp["count"]:
			_spawn_monster(entry)
	_spawn_queen()

	# 7) 화면 UI
	_build_ui()


func _setup_keyboard() -> void:
	# PC에서 테스트할 때 쓰는 키보드 조작
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"attack": [KEY_J, KEY_SPACE],
		"dodge": [KEY_K, KEY_SHIFT],
		"skill": [KEY_L],
		"potion": [KEY_H, KEY_Q],
		"bag": [KEY_I, KEY_B, KEY_TAB],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	joystick = Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(joystick)
	player.joystick = joystick

	# 오른쪽 아래 버튼들 (화면 오른쪽 아래 모서리 기준 위치)
	var b = _make_button(root, "공격", 34.0, Vector2(-62, -62), Color(0.85, 0.45, 0.2), Vector2(1, 1))
	b.held_changed.connect(func(h): player.attack_held = h)
	b.pressed.connect(func(): player.queue_attack())
	buttons["attack"] = b

	b = _make_button(root, "회피", 22.0, Vector2(-138, -40), Color(0.3, 0.6, 0.85), Vector2(1, 1))
	b.pressed.connect(func(): player.try_dodge())
	b.cooldown_source = func(): return player.dodge_cooldown_ratio()
	buttons["dodge"] = b

	b = _make_button(root, "회전\n드릴", 22.0, Vector2(-92, -138), Color(0.75, 0.6, 0.2), Vector2(1, 1))
	b.pressed.connect(func(): player.try_skill())
	b.cooldown_source = func(): return player.skill_cooldown_ratio()
	buttons["skill"] = b

	b = _make_button(root, "회복", 18.0, Vector2(-158, -108), Color(0.75, 0.3, 0.35), Vector2(1, 1))
	b.pressed.connect(func(): player.try_potion())
	buttons["potion"] = b

	# 오른쪽 위 가방 버튼
	b = _make_button(root, "가방", 17.0, Vector2(-26, 44), Color(0.45, 0.35, 0.25), Vector2(1, 0))
	b.pressed.connect(func(): _open_ui("bag"))
	buttons["bag"] = b

	hud = Hud.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.main = self
	root.add_child(hud)

	# 가방·작업대 화면은 게임이 멈춰도 움직여야 해서 따로 층을 만들어요
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	ui = UiPanels.new()
	ui.main = self
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(ui)


## corner: (1,1) = 오른쪽 아래, (1,0) = 오른쪽 위
func _make_button(parent: Control, text: String, radius: float, offset: Vector2, color: Color, corner: Vector2):
	var btn := ActionButton.new()
	btn.label_text = text
	btn.radius = radius
	btn.base_color = color
	btn.anchor_left = corner.x
	btn.anchor_right = corner.x
	btn.anchor_top = corner.y
	btn.anchor_bottom = corner.y
	btn.offset_left = offset.x - radius
	btn.offset_right = offset.x + radius
	btn.offset_top = offset.y - radius
	btn.offset_bottom = offset.y + radius
	parent.add_child(btn)
	return btn


func _process(delta: float) -> void:
	camera.position = player.position
	if _shake_strength > 0.1:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_strength
		_shake_strength = lerpf(_shake_strength, 0.0, 12.0 * delta)
	else:
		camera.offset = Vector2.ZERO

	_update_nearby_npc()
	_update_zone()
	_update_respawns()
	buttons["potion"].set_label("회복\n%d" % state.items["potion"])

	if Input.is_action_just_pressed("bag"):
		_open_ui("bag")

	# 자동 저장 (바뀐 게 있으면 2초마다)
	_save_timer += delta
	if _save_dirty and _save_timer > 2.0:
		_save_timer = 0.0
		_save_dirty = false
		state.save()


func _update_nearby_npc() -> void:
	nearby_npc = null
	for npc in npcs:
		npc.near = player.hp > 0 and npc.position.distance_to(player.position) < npc.TALK_RANGE
		if npc.near:
			nearby_npc = npc
	buttons["attack"].set_label("대화" if nearby_npc else "공격")


func _update_zone() -> void:
	var z: Dictionary = WorldMap.zone_at(player.position.x)
	if z["id"] != _zone_id:
		_zone_id = z["id"]
		hud.show_message(z["name"])
		if _zone_id == "village":
			_save_dirty = true
			# 여왕을 쓰러뜨렸으면, 마을에 돌아왔을 때 둥지에 다시 나타나요 (보스 파밍)
			if queen == null:
				_spawn_queen()


func is_safe_zone(pos: Vector2) -> bool:
	return WorldMap.zone_at(pos.x)["id"] == "village"


# ───────── 몬스터 ─────────

func _spawn_monster(entry: Dictionary) -> void:
	var sp: Dictionary = entry["def"]
	var m = MONSTER_SCRIPTS[sp["kind"]].new()
	m.kind = sp["kind"]
	m.main = self
	m.player = player
	m.bounds = BOUNDS
	m.position = sp["pos"] + Vector2(randf_range(-20, 20), randf_range(-12, 12))
	m.home = sp["pos"]
	m.spawn_point = entry
	world.add_child(m)
	entry["alive"].append(m)


func _update_respawns() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for entry in _spawns:
		var due: Array = entry["respawn_at"]
		if due.is_empty() or now < due[0]:
			continue
		# 플레이어 바로 옆에서는 안 나오게
		if player.position.distance_to(entry["def"]["pos"]) < 180.0:
			continue
		due.pop_front()
		_spawn_monster(entry)


func _spawn_queen() -> void:
	queen = MONSTER_SCRIPTS["queen"].new()
	queen.kind = "queen"
	queen.main = self
	queen.player = player
	queen.bounds = BOUNDS
	queen.nest_rect = NEST_RECT
	queen.position = WorldMap.NEST_CENTER
	queen.home = WorldMap.NEST_CENTER
	world.add_child(queen)


## 여왕이 부르는 새끼 두더지
func spawn_minion(pos: Vector2) -> void:
	var m = MONSTER_SCRIPTS["mole"].new()
	m.kind = "mole"
	m.main = self
	m.player = player
	m.bounds = BOUNDS
	m.position = pos.clamp(NEST_RECT.position + Vector2(30, 30), NEST_RECT.end - Vector2(30, 30))
	m.home = m.position
	m.aggro = true
	m.add_to_group("minions")
	world.add_child(m)


func on_enemy_killed(e) -> void:
	if e.spawn_point != null:
		e.spawn_point["alive"].erase(e)
		e.spawn_point["respawn_at"].append(Time.get_ticks_msec() / 1000.0 + Data.RESPAWN_TIME)
	if e.kind != "queen":
		_drop_loot(e.kind, e.position, e.stolen_gears, e.is_in_group("minions"))


func _drop_loot(kind: String, pos: Vector2, extra_gears := 0, minion := false) -> void:
	var t: Dictionary = Data.DROPS[kind]
	var gears := randi_range(t["gears"][0], t["gears"][1]) + extra_gears
	if minion:
		gears = gears / 2
	# 톱니는 몇 덩어리로 나눠서 뿌려요 (주울 때 기분 좋게)
	var chunks := clampi(gears / 5, 1, 6)
	for i in chunks:
		_spawn_pickup(pos, "gears", gears / chunks + (gears % chunks if i == 0 else 0))
	var sc: Array = t["scrap"]
	if randf() < sc[0]:
		_spawn_pickup(pos, "item", randi_range(sc[1], sc[2]), "scrap")
	if randf() < t["potion"]:
		_spawn_pickup(pos, "item", 1, "potion")
	if not minion and randf() < t["equip"]:
		_spawn_pickup(pos, "equip", 1, "", state.roll_equipment(kind))
	if not minion and randf() < t["core"]:
		_spawn_pickup(pos, "item", 1, ["core_fire", "core_elec"].pick_random())


func _spawn_pickup(pos: Vector2, kind: String, amount: int, item_id := "", equip := {}) -> void:
	var p := Pickup.new()
	p.main = self
	p.player = player
	p.kind = kind
	p.amount = amount
	p.item_id = item_id
	p.equip = equip
	p.position = pos
	world.add_child(p)


## 아이템을 주웠을 때 (pickup.gd가 불러요)
func collect(p) -> void:
	match p.kind:
		"gears":
			state.add_gears(p.amount)
			spawn_text(player.position + Vector2(0, -30), "+%d 톱니" % p.amount, Color("e0c050"))
		"item":
			state.add_item(p.item_id, p.amount)
			var info: Dictionary = Data.ITEMS[p.item_id]
			var txt: String = "+%s" % info["name"] if p.amount == 1 else "+%s %d" % [info["name"], p.amount]
			spawn_text(player.position + Vector2(0, -40), txt, info["color"])
		"equip":
			var nm: String = GameState.equip_name(p.equip)
			var col: Color = Data.GRADES[p.equip["grade"]]["color"]
			if state.add_equipment(p.equip):
				spawn_text(player.position + Vector2(0, -50), "+" + nm, col)
			else:
				spawn_text(player.position + Vector2(0, -50), "가방이 가득! %s 자동 판매" % nm, col)


# ───────── 보스 ─────────

func on_boss_start(q) -> void:
	hud.boss = q
	hud.show_message("고철 두더지 여왕이 깨어났다!", 2.0)


func on_boss_reset() -> void:
	hud.boss = null


func on_queen_defeated(q) -> void:
	hud.boss = null
	var pos: Vector2 = q.position
	queen = null
	_drop_loot("queen", pos)
	var first_time: bool = not state.queen_defeated
	state.queen_defeated = true
	state.save()
	if first_time:
		await get_tree().create_timer(1.5).timeout
		_open_ui("clear")
	else:
		hud.show_message("여왕을 다시 쓰러뜨렸다!")


# ───────── 플레이어 ─────────

func on_player_died() -> void:
	hud.show_message("쓰러졌다...", 2.0)
	await get_tree().create_timer(2.0).timeout
	player.respawn(WorldMap.PLAYER_START)
	camera.position = player.position
	camera.reset_smoothing()
	hud.show_message("마을에서 다시 일어났다", 1.6)


func interact() -> void:
	if nearby_npc:
		_open_ui(nearby_npc.npc_id)


func _open_ui(which: String) -> void:
	if ui.is_open():
		return
	# 화면이 열리면 눌려 있던 버튼·조이스틱을 모두 풀어줘요 (닫았을 때 혼자 움직이지 않게)
	player.attack_held = false
	for k in buttons:
		buttons[k].reset()
	joystick.reset()
	ui.open(which)


# ───────── 손맛 효과 ─────────

func shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


## 히트스톱: 때린 순간 아주 잠깐 게임을 거의 멈춰서 '묵직하게 맞은' 느낌을 줘요.
func hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func spawn_damage_number(pos: Vector2, amount: int, strong: bool, color := Color.WHITE) -> void:
	var d := DamageNumber.new()
	d.position = pos + Vector2(randf_range(-6, 6), -22)
	d.setup(str(amount), strong, color)
	fx_layer.add_child(d)


func spawn_text(pos: Vector2, text: String, color: Color) -> void:
	var d := DamageNumber.new()
	d.position = pos
	d.slow = true
	d.setup(text, false, color)
	fx_layer.add_child(d)


func spawn_burst(pos: Vector2, color: Color, amount: int, speed: float) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.45
	p.spread = 180.0
	p.direction = Vector2.UP
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = color
	p.emitting = true
	fx_layer.add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## 전기 연쇄: 지그재그 번개 선
func spawn_lightning(a: Vector2, b: Vector2) -> void:
	var line := Line2D.new()
	line.width = 2.0
	line.default_color = Color("fff27a")
	var pts := PackedVector2Array([a])
	for i in range(1, 5):
		var p := a.lerp(b, i / 5.0)
		pts.append(p + Vector2(randf_range(-5, 5), randf_range(-5, 5)))
	pts.append(b)
	line.points = pts
	fx_layer.add_child(line)
	var tw := create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.18)
	tw.tween_callback(line.queue_free)


## 과부하 폭발: 커지면서 사라지는 원
func spawn_explosion(center: Vector2, radius: float) -> void:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.55))
	poly.polygon = pts
	poly.color = Color(1, 0.65, 0.2, 0.7)
	poly.position = center
	poly.scale = Vector2(0.3, 0.3)
	fx_layer.add_child(poly)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(poly, "scale", Vector2.ONE, 0.18)
	tw.tween_property(poly, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(poly.queue_free)
	spawn_burst(center, Color("ffd040"), 18, 200.0)
	spawn_burst(center, Color("ff6a20"), 14, 150.0)
