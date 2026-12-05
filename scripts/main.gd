extends Node2D
## 게임 전체를 조립하고 진행을 관리하는 '감독' 스크립트예요.
## - 맵, 마을 사람, 플레이어, 몬스터 굴, 보스, 화면 UI를 만들어 배치하고
## - 몬스터가 죽으면 아이템을 떨어뜨리고, 시간이 지나면 다시 태어나게 하고
## - 화면 흔들림, 타격 멈춤(히트스톱) 같은 손맛 효과를 담당해요.

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const Maps = preload("res://scripts/maps.gd")
const MapView = preload("res://scripts/map_view.gd")
const Prop = preload("res://scripts/prop.gd")
const Player = preload("res://scripts/player.gd")
const Npc = preload("res://scripts/npc.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Joystick = preload("res://scripts/joystick.gd")
const ActionButton = preload("res://scripts/action_button.gd")
const Hud = preload("res://scripts/hud.gd")
const UiPanels = preload("res://scripts/ui_panels.gd")
const DamageNumber = preload("res://scripts/damage_number.gd")
const Special = preload("res://scripts/special.gd")
const LightOverlay = preload("res://scripts/light_overlay.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Story = preload("res://scripts/story.gd")
const Flash = preload("res://scripts/flash.gd")
const Sound = preload("res://scripts/sound.gd")

const MONSTER_SCRIPTS := {
	"mole": preload("res://scripts/mole.gd"),
	"rat": preload("res://scripts/rat.gd"),
	"bot": preload("res://scripts/bot.gd"),
	"queen": preload("res://scripts/queen.gd"),
	"ratking": preload("res://scripts/ratking.gd"),
	"knight": preload("res://scripts/knight.gd"),
	"crow": preload("res://scripts/crow.gd"),
	"namebird": preload("res://scripts/namebird.gd"),
	"swallower": preload("res://scripts/swallower.gd"),
}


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
var map_id := ""             # 지금 있는 맵
var map_data: Dictionary
var bounds := Rect2()        # 지금 맵의 범위
var _map_view: Node2D
var _fade: ColorRect
var _transitioning := false

var _spawns: Array = []   # 몬스터 굴별 상태
var _shake_strength := 0.0

## 화면 크기 기준: 480×270 화면에 주인공(키 48픽셀)이 보이는 것과 같은 비율이 되게 카메라를 확대해요.
## (지금은 그림을 코드로 그려서 카메라 확대로 맞추고, 나중에 픽셀아트 그림으로 바꿀 때
##  내부 해상도 자체를 480×270으로 바꿀 예정이에요. 메뉴·버튼은 읽기 좋게 따로 둬요)
const BASE_ZOOM := 2.15
const LEAD_DIST := 38.0        # 이동 방향으로 카메라를 앞당기는 거리
var _lead := Vector2.ZERO
var _zoom_mult := 1.0          # 연출용 확대 배율 (1 = 평소)
var _focus = null              # 연출 중 카메라가 바라볼 곳 (없으면 null)
var _zoom_tween: Tween
var _save_dirty := false
var _save_timer := 0.0

## 손에 든 것: 도끼 또는 기억의 등불 (바꾸기 버튼으로 교체)
## 등불을 든 동안은 빛이 계속 켜져 있고, 공격은 못 해요 (회피는 가능)
var hand := "axe"
var lantern_up := false          # 지금 등불 빛이 켜져 있는지
var lantern_near_hidden := false # 2단계부터: 숨은 것 근처에서 허리의 등불이 떨림
var cutscene := false            # 이야기 장면 중 (조작 막힘)
var objective := ""              # 화면 왼쪽 위 '지금 목표'
var story                        # 이야기 감독 (story.gd)
var dialogue                     # 대화창 (dialogue.gd)
var flash                        # 회상 컷·장 제목 (flash.gd)
var sound                        # 효과음·환경음 (sound.gd)
var _night_saved := -1.0
var _controls: Array = []        # 장면 중에 숨길 조작 버튼들
var _hidden: Array = []          # 이 맵의 '등불로 찾는 것' [{flag, pos, t}]
var _overlay
var _music: AudioStreamPlayer
var _gate_msg_t := 0.0

# 개발자 모드 (주소 끝에 ?dev 를 붙이면 켜져요)
var dev := false
var dev_god := false       # 무적
var dev_onehit := false    # 한 방 (공격력 20배)
var art_pixel := true      # 그림 시험: true = 픽셀아트, false = 예전 도형 (개발자 모드에서 바꿔 비교)


func _ready() -> void:
	_setup_keyboard()

	# 0) 가진 것 불러오기 (저장된 게 있으면 이어서)
	state = GameState.new()
	dev = _detect_dev()
	if dev:
		state.save_path = GameState.DEV_SAVE_PATH
	state.load_save()
	state.changed.connect(func(): _save_dirty = true)

	# 1) 캐릭터 층 (y_sort: 화면 아래쪽에 있는 게 앞에 그려짐. 건물·바위도 여기에 들어가요)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	# 효과(데미지 숫자·글자·불꽃)는 어둠 막 위에 그려요 → 어두운 곳에서도 잘 보이게
	# (follow_viewport: 카메라를 따라 움직이는 층이라 월드 좌표 그대로 쓸 수 있어요)
	var fx_canvas := CanvasLayer.new()
	fx_canvas.layer = 2
	fx_canvas.follow_viewport_enabled = true
	add_child(fx_canvas)
	fx_layer = Node2D.new()
	fx_canvas.add_child(fx_layer)

	# 2) 플레이어
	player = Player.new()
	player.main = self
	world.add_child(player)

	# 3) 카메라
	camera = Camera2D.new()
	camera.zoom = Vector2(BASE_ZOOM, BASE_ZOOM)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)

	# 4) 화면 UI
	_build_ui()
	story = Story.new()
	story.main = self
	add_child(story)

	# 5) 마을에서 시작 (개발자 모드로 건너뛴 거면 그 맵, 그 자리에서)
	if Engine.has_meta("dev_jump"):
		var j: Dictionary = Engine.get_meta("dev_jump")
		Engine.remove_meta("dev_jump")
		dev_god = j.get("god", false)
		dev_onehit = j.get("onehit", false)
		art_pixel = j.get("pixel", true)
		hand = j.get("hand", "axe")
		story._recapped = true
		load_map(j["map"], Maps.MAPS[j["map"]]["entries"].keys()[0])
		if j.get("pos") != null:
			player.position = Vector2(j["pos"][0], j["pos"][1])
			camera.position = player.position
			camera.reset_smoothing()
	else:
		load_map("village", "start")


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
		"lantern": [KEY_E, KEY_F],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _build_ui() -> void:
	# 어둠·등불 빛 막 (게임 화면 위, 버튼·체력바 아래)
	var light_layer := CanvasLayer.new()
	light_layer.layer = 1
	add_child(light_layer)
	_overlay = LightOverlay.new()
	_overlay.main = self
	light_layer.add_child(_overlay)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -4.0
	add_child(_music)
	sound = Sound.new()
	add_child(sound)

	var layer := CanvasLayer.new()
	layer.layer = 3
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

	b = _make_button(root, "회전\n베기", 22.0, Vector2(-92, -138), Color(0.75, 0.6, 0.2), Vector2(1, 1))
	b.pressed.connect(func(): player.try_skill())
	b.cooldown_source = func(): return player.skill_cooldown_ratio()
	buttons["skill"] = b

	b = _make_button(root, "회복", 18.0, Vector2(-158, -108), Color(0.75, 0.3, 0.35), Vector2(1, 1))
	b.pressed.connect(func(): player.try_potion())
	buttons["potion"] = b

	# 바꾸기: 도끼 ↔ 등불 (버튼 글자 = 바꿔 들 것)
	b = _make_button(root, "등불", 18.0, Vector2(-34, -140), Color(0.16, 0.62, 0.56), Vector2(1, 1))
	b.pressed.connect(toggle_hand)
	buttons["lantern"] = b
	_controls = [joystick] + buttons.values()

	# 오른쪽 위 가방 버튼
	b = _make_button(root, "가방", 17.0, Vector2(-26, 44), Color(0.45, 0.35, 0.25), Vector2(1, 0))
	b.pressed.connect(func(): _open_ui("bag"))
	buttons["bag"] = b
	if dev:
		b = _make_button(root, "DEV", 15.0, Vector2(-26, 96), Color(0.55, 0.2, 0.5), Vector2(1, 0))
		b.pressed.connect(func(): _open_ui("dev"))
		buttons["dev"] = b

	# 대화창 (화면 아래 1/3)
	var dlg_layer := CanvasLayer.new()
	dlg_layer.layer = 9
	add_child(dlg_layer)
	dialogue = Dialogue.new()
	dialogue.main_ref = self
	dlg_layer.add_child(dialogue)
	flash = Flash.new()
	flash.main = self
	dlg_layer.add_child(flash)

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

	# 맵 이동할 때 화면을 까맣게 덮는 막
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)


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
	sound.duck = 1.0 if _music.playing else 0.0
	# 카메라 앞당기기: 움직이는 방향으로 살짝 앞을 보여주고, 멈추면 천천히 가운데로
	var target_lead := Vector2.ZERO
	if player.velocity.length() > 20.0 and player.hp > 0:
		target_lead = player.velocity.normalized() * LEAD_DIST
	_lead = _lead.lerp(target_lead, clampf(2.2 * delta, 0.0, 1.0))
	camera.position = (_focus if _focus != null else player.position + _lead)
	camera.zoom = Vector2.ONE * BASE_ZOOM * _zoom_mult
	if _shake_strength > 0.1:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_strength * 0.6
		_shake_strength = lerpf(_shake_strength, 0.0, 12.0 * delta)
	else:
		camera.offset = Vector2.ZERO

	_update_lantern(delta)
	joystick.visible = not cutscene and not ui.is_open()
	npcs = npcs.filter(func(n): return is_instance_valid(n))
	_update_nearby_npc()
	_check_exits()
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
		if not is_instance_valid(npc):
			continue
		npc.near = npc.talkable and not cutscene and player.hp > 0 and npc.position.distance_to(player.position) < npc.TALK_RANGE
		if npc.near:
			nearby_npc = npc
	buttons["attack"].set_label("대화" if nearby_npc else "공격")


func is_safe_zone(_pos: Vector2) -> bool:
	return map_data.get("safe", false)


# ───────── 기억의 등불 · 헤드램프 ─────────

func lantern_radius() -> float:
	return state.lantern_info()["radius"]


## 헤드램프 길이: 안전모 등급이 좋을수록 멀리 비춰요
func headlamp_length() -> float:
	var h = state.equipped["helmet"]
	return 92.0 + (14.0 * (h["grade"] + 1) if h != null else 0.0)


## 이 위치가 지금 등불 빛 안인지 (쿼터뷰라 위아래로 납작한 원)
func is_lit(pos: Vector2) -> bool:
	if not lantern_up:
		return false
	var d: Vector2 = (pos - player.position) * Vector2(1.0, 1.6)
	return d.length() <= lantern_radius() * 0.9


## 숨은 것이 얼마나 보이는지 (0~1). 한 번 찾으면 계속 1
func reveal_amount(flag_id: String) -> float:
	if flag_id == "" or state.flag(flag_id):
		return 1.0
	for h in _hidden:
		if h["flag"] == flag_id:
			return clampf(h["t"] / 0.6, 0.0, 1.0)
	return 0.0


## 도끼 ↔ 등불 바꿔 들기
func toggle_hand() -> void:
	if cutscene or player.hp <= 0:
		return
	hand = "lantern" if hand == "axe" else "axe"
	sound.play("lantern" if hand == "lantern" else "axe")
	player.attack_held = false
	spawn_burst(player.position + Vector2(0, -16), Color("6ff0dc") if hand == "lantern" else Color("c8c8c8"), 6, 40.0)


func _update_lantern(delta: float) -> void:
	if Input.is_action_just_pressed("lantern"):
		toggle_hand()
	lantern_up = hand == "lantern" and player.hp > 0 and not _transitioning
	buttons["lantern"].set_label("도끼" if hand == "lantern" else "등불")
	buttons["attack"].modulate.a = 0.35 if lantern_up and nearby_npc == null else 1.0

	# 숨은 것 찾기: 빛 안에 0.6초 동안 비추면 드러나요
	lantern_near_hidden = false
	for h in _hidden:
		if state.flag(h["flag"]):
			continue
		if lantern_up and is_lit(h["pos"]):
			h["t"] += delta
			if h["t"] >= 0.6:
				state.set_flag(h["flag"])
				sound.play("reveal")
				spawn_burst(h["pos"] + Vector2(0, -12), Color("6ff0dc"), 12, 60.0)
		else:
			h["t"] = maxf(h["t"] - delta * 0.5, 0.0)
		if state.lantern_level >= 2 and player.position.distance_to(h["pos"]) < 150.0:
			lantern_near_hidden = true
	# 게이트 안내 문구가 너무 자주 뜨지 않게
	_gate_msg_t = maxf(_gate_msg_t - delta, 0.0)


## 오르골 자장가를 틀고, 몇 초 동안 울리는지 돌려줘요
func play_lullaby() -> float:
	_music.stream = Sfx.lullaby()
	_music.play()
	return Sfx.lullaby_length()


# ───────── 맵 ─────────

## 맵을 통째로 바꿔요. 이전 맵의 몬스터·건물·떨어진 아이템은 모두 치우고 새 맵을 만들어요.
func load_map(id: String, entry: String) -> void:
	map_id = id
	map_data = Maps.MAPS[id]
	bounds = Rect2(Vector2.ZERO, map_data["size"])

	# 1) 이전 맵 치우기 (플레이어만 남기고)
	for c in world.get_children():
		if c != player:
			c.queue_free()
	for c in fx_layer.get_children():
		c.queue_free()
	if _map_view:
		_map_view.queue_free()
	npcs.clear()
	_spawns.clear()
	_hidden.clear()
	_music.stop()
	queen = null
	nearby_npc = null
	hud.boss = null

	# 2) 바닥
	_map_view = MapView.new()
	_map_view.data = map_data
	_map_view.map_id = id
	_map_view.pixel = art_pixel
	add_child(_map_view)
	move_child(_map_view, 0)

	# 3) 건물·지형물
	for pd in map_data["props"]:
		var prop := Prop.new()
		prop.t = pd["t"]
		prop.text = pd.get("text", "")
		if pd.has("s"):
			# 크기가 있는 건 바닥 면적의 '아래쪽 가운데'를 기준점으로 (앞뒤 정렬용)
			prop.size = pd["s"]
			prop.position = pd["p"] + Vector2(pd["s"].x / 2.0, pd["s"].y)
		else:
			prop.position = pd["p"]
		world.add_child(prop)

	# 3-1) 특별한 것들 (공방, 균열, 숨은 문, 오르골 …)
	for sd in map_data.get("specials", []):
		var sp := Special.new()
		sp.main = self
		sp.t = sd["t"]
		sp.sid = sd.get("sid", "")
		sp.size = sd.get("s", Vector2.ZERO)
		sp.big = sd.get("big", false)
		sp.position = sd.get("p", Vector2.ZERO)
		if sd.has("hidden"):
			sp.hidden_flag = sd["hidden"]
			_hidden.append({"flag": sd["hidden"], "pos": sp.position + Vector2(0, -4), "t": 0.0})
		world.add_child(sp)

	# 3-2) 어둠과 고정 불빛 (어두운 맵에선 출구 자리도 살짝 밝혀요)
	_overlay.dark = map_data.get("dark", 0.0)
	_overlay.lights = map_data.get("lights", []).duplicate()
	if _overlay.dark > 0.0:
		for ex in map_data["exits"]:
			_overlay.lights.append([ex["rect"].get_center(), 50.0, 0.6])

	# 3-3) 히든맵에서 처음 한 번만 있는 것
	if map_data.has("treasure") and not state.flag("den_treasure"):
		state.set_flag("den_treasure")
		for i in 4:
			_spawn_pickup(map_data["treasure"] + Vector2(randf_range(-20, 20), randf_range(-6, 10)), "gears", 30)
	# 한 번만 놓여 있는 물건 (주우면 표시가 켜져서 다시 안 나와요)
	for it in map_data.get("still_items", []):
		if not state.flag(it["flag"]):
			var pk = _spawn_pickup(it["pos"], "item", it.get("amount", 1), it["item"], {}, true)
			pk.flag = it["flag"]

	# 4) 마을 사람
	for n in map_data["npcs"]:
		add_npc(n["id"], n["name"], n["pos"])

	# 5) 플레이어 위치, 카메라
	player.arena = bounds
	player.position = map_data["entries"][entry]
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(bounds.size.x)
	camera.limit_bottom = int(bounds.size.y)
	camera.position = player.position
	camera.reset_smoothing()

	# 6) 몬스터 굴과 보스
	for sp in map_data["spawns"]:
		var e := {"def": sp, "alive": [], "respawn_at": []}
		_spawns.append(e)
		for i in sp["count"]:
			_spawn_monster(e)
	if map_data.has("boss"):
		var bk: String = map_data.get("boss_kind", "queen")
		if bk == "queen":
			if not (state.queen_defeated and not state.flag("crystal_done")):
				_spawn_queen(map_data["boss"])
		elif not state.flag(map_data.get("boss_flag", "")):
			_spawn_boss(bk, map_data["boss"], map_data["boss_arena"])

	# 7) 밤이었다면 낮으로 (이야기 장면이 다시 밤으로 만들 수 있어요)
	_night_saved = -1.0
	hud.show_message(map_data["name"])
	_save_dirty = true
	sound.set_ambient(id)
	story.on_map_loaded(id)


func _check_exits() -> void:
	if _transitioning or player.hp <= 0:
		return
	for ex in map_data["exits"]:
		if ex.has("flag") and not state.flag(ex["flag"]):
			continue   # 아직 찾지 못한 입구
		if ex["rect"].grow(4).has_point(player.position):
			if ex.has("need_weapon"):
				state.set_flag("crack_seen")
				if state.weapon_level < ex["need_weapon"]:
					# 단단한 균열: 밀려나고 안내만
					player.position.y = ex["rect"].position.y - 10.0
					if _gate_msg_t <= 0.0:
						_gate_msg_t = 3.0
						hud.show_message("단단하다. 지금 무기로는 뚫리지 않는다", 2.2)
					return
			change_map(ex["to"], ex["entry"])
			return


## 화면을 어둡게 → 맵 바꾸기 → 다시 밝게
func change_map(to: String, entry: String) -> void:
	_transitioning = true
	player.attack_held = false
	joystick.reset()
	for k in buttons:
		buttons[k].reset()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.22)
	await tw.finished
	if to in ["archive", "sunken_house"]:
		sound.play("door")
	elif to in ["tunnel", "rat_den", "well_bottom"]:
		sound.play("creak")
	load_map(to, entry)
	player.make_invincible(0.8)
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.25)
	await tw2.finished
	_transitioning = false


# ───────── 몬스터 ─────────

func _spawn_monster(entry: Dictionary) -> void:
	var sp: Dictionary = entry["def"]
	var m = MONSTER_SCRIPTS[sp["kind"]].new()
	m.kind = sp["kind"]
	m.main = self
	m.player = player
	m.bounds = bounds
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


func _spawn_queen(pos: Vector2) -> void:
	queen = MONSTER_SCRIPTS["queen"].new()
	queen.kind = "queen"
	queen.main = self
	queen.player = player
	queen.bounds = bounds
	queen.nest_rect = bounds.grow(-30)
	queen.position = pos
	queen.home = pos
	world.add_child(queen)


## 두더지 여왕·이름 먹는 새가 아닌 보스 (아레나 안에서만 싸워요)
func _spawn_boss(kind: String, pos: Vector2, arena: Rect2) -> void:
	var b = MONSTER_SCRIPTS[kind].new()
	b.kind = kind
	b.main = self
	b.player = player
	b.bounds = bounds
	b.arena_rect = arena
	b.position = pos
	b.home = pos
	world.add_child(b)


## 보스가 부르는 졸개 (기본은 새끼 두더지)
func spawn_minion(pos: Vector2, kind := "mole") -> void:
	var m = MONSTER_SCRIPTS[kind].new()
	m.kind = kind
	m.main = self
	m.player = player
	m.bounds = bounds
	m.position = pos.clamp(bounds.position + Vector2(40, 40), bounds.end - Vector2(40, 40))
	m.home = m.position
	m.aggro = true
	m.add_to_group("minions")
	world.add_child(m)


## 도둑쥐가 훔친 톱니를 들고 굴로 도망쳤을 때 (쥐굴 입구가 드러나요)
func on_rat_escaped(r) -> void:
	if r.spawn_point != null:
		r.spawn_point["alive"].erase(r)
		r.spawn_point["respawn_at"].append(Time.get_ticks_msec() / 1000.0 + Data.RESPAWN_TIME)
	spawn_burst(r.position, Color("8a6a50"), 10, 70.0)
	if not state.flag("rat_hole") and player.position.distance_to(r.position) < 320.0:
		state.set_flag("rat_hole")
		hud.show_message("고철 더미 밑으로 사라졌다", 2.0)
	r.queue_free()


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
	# 톱니는 한 무더기로
	_spawn_pickup(pos, "gears", gears)
	var sc: Array = t["scrap"]
	if randf() < sc[0]:
		_spawn_pickup(pos, "item", randi_range(sc[1], sc[2]), "scrap")
	if randf() < t["potion"]:
		_spawn_pickup(pos, "item", 1, "potion")
	if not minion and randf() < t["equip"]:
		_spawn_pickup(pos, "equip", 1, "", state.roll_equipment(kind))
	if not minion and randf() < t["core"]:
		_spawn_pickup(pos, "item", 1, ["core_fire", "core_elec"].pick_random())
	# 등불 부품
	if t.has("memory"):
		var mm: Array = t["memory"]
		if randf() < mm[0]:
			_spawn_pickup(pos, "item", randi_range(mm[1], mm[2]), "memory")
	# 광차 부품: 철로를 본 뒤, 고치기 전까지 경비봇이 떨어뜨려요
	if kind == "bot" and state.flag("rails_seen") and not state.flag("cart_fixed") and randf() < 0.7:
		_spawn_pickup(pos, "item", 1, "cart_part")
	if not minion and randf() < t.get("glass", 0.0):
		_spawn_pickup(pos, "item", 1, "glass")
	if randf() < t.get("shard", 0.0):
		_spawn_pickup(pos, "item", 1, "queen_shard")


func _spawn_pickup(pos: Vector2, kind: String, amount: int, item_id := "", equip := {}, still := false):
	var p := Pickup.new()
	p.still = still
	p.main = self
	p.player = player
	p.kind = kind
	p.amount = amount
	p.item_id = item_id
	p.equip = equip
	p.position = pos
	world.add_child(p)
	return p


## 아이템을 주웠을 때 (pickup.gd가 불러요)
func collect(p) -> void:
	if p.flag != "":
		state.set_flag(p.flag)
	match p.kind:
		"gears":
			sound.play("coins_big" if p.amount >= 20 else "coins")
			state.add_gears(p.amount)
			spawn_text(player.position + Vector2(0, -30), "+%d 톱니" % p.amount, Color("e0c050"))
		"item":
			sound.play("special" if (p.still or p.item_id in ["glass", "wick", "ring", "queen_shard", "cart_part", "memory_jar"] or p.item_id.begins_with("core")) else "item")
			state.add_item(p.item_id, p.amount)
			var info: Dictionary = Data.ITEMS[p.item_id]
			var txt: String = "+%s" % info["name"] if p.amount == 1 else "+%s %d" % [info["name"], p.amount]
			spawn_text(player.position + Vector2(0, -40), txt, info["color"])
		"equip":
			sound.play("equip")
			var nm: String = GameState.equip_name(p.equip)
			var col: Color = Data.GRADES[p.equip["grade"]]["color"]
			if state.add_equipment(p.equip):
				spawn_text(player.position + Vector2(0, -50), "+" + nm, col)
			else:
				spawn_text(player.position + Vector2(0, -50), "가방이 가득! %s 자동 판매" % nm, col)


# ───────── 보스 ─────────

## 연출용 일시 확대: mult배로 확대했다가 hold초 뒤 원래대로 (focus가 있으면 그곳을 비춤)
func cinematic_zoom(mult: float, hold: float, focus = null) -> void:
	if _zoom_tween:
		_zoom_tween.kill()
	_focus = focus
	_zoom_tween = create_tween()
	_zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_zoom_tween.tween_property(self, "_zoom_mult", mult, 0.35).set_trans(Tween.TRANS_SINE)
	if hold > 0.0:
		_zoom_tween.tween_interval(hold)
		_zoom_tween.tween_callback(func(): _focus = null)
		_zoom_tween.tween_property(self, "_zoom_mult", 1.0, 0.5).set_trans(Tween.TRANS_SINE)


## 대화가 끝나면 원래 화면으로
func end_cinematic() -> void:
	if _zoom_tween:
		_zoom_tween.kill()
	_focus = null
	_zoom_tween = create_tween()
	_zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_zoom_tween.tween_property(self, "_zoom_mult", 1.0, 0.4).set_trans(Tween.TRANS_SINE)


func on_boss_start(q) -> void:
	sound.play("roar")
	sound.boss_music(true)
	cinematic_zoom(1.3, 1.6, q.position + Vector2(0, -20))
	hud.boss = q
	hud.show_message(q.wake_text, 2.0)


func on_boss_reset() -> void:
	hud.boss = null
	sound.boss_music(false)


## 이름 먹는 새·이름을 삼키는 것을 쓰러뜨렸을 때
func on_boss_defeated(b, kind: String) -> void:
	hud.boss = null
	_boss_down_sound()
	var pos: Vector2 = b.position
	_drop_loot(kind, pos)
	if map_data.has("boss_flag"):
		state.set_flag(map_data["boss_flag"])
	state.save()
	story.on_boss_defeated(kind, pos)


func _boss_down_sound() -> void:
	sound.boss_music(false)
	sound.play("kill_big")
	sound.play("boom")


func on_queen_defeated(q) -> void:
	hud.boss = null
	_boss_down_sound()
	var pos: Vector2 = q.position
	queen = null
	_drop_loot("queen", pos)
	var first_time: bool = not state.queen_defeated
	state.queen_defeated = true
	state.save()
	story.on_queen_defeated(pos, first_time)


# ───────── 플레이어 ─────────

func on_player_died() -> void:
	hud.show_message("쓰러졌다...", 2.0)
	await get_tree().create_timer(2.0).timeout
	player.respawn()
	await change_map("village", "start")
	hud.show_message("마을에서 다시 일어났다", 1.6)


func interact() -> void:
	if nearby_npc and not cutscene:
		if story.on_talk(nearby_npc):
			player.attack_held = false
			return
		_open_ui(nearby_npc.npc_id)


# ───────── 개발자 모드 ─────────

func _detect_dev() -> bool:
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("new URLSearchParams(window.location.search).has('dev')", true)
		return r == true
	return "--dev" in OS.get_cmdline_user_args()


## 자동 테스트가 남긴 바로가기 목록 (data/checkpoints.json)
func dev_checkpoints() -> Array:
	var f := FileAccess.open("res://data/checkpoints.json", FileAccess.READ)
	if f == null:
		return []
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Array else []


## 바로가기: 그 시점의 가진 것·이야기 진행을 통째로 불러와서 그 맵, 그 자리로
func dev_load_checkpoint(cp: Dictionary) -> void:
	state.from_dict(cp["state"])
	_dev_jump(str(cp["map"]), cp["pos"], str(cp.get("hand", "axe")))


func dev_goto_map(id: String) -> void:
	_dev_jump(id, null, hand)


## 그림 바꿔 보기: 같은 자리에서 픽셀아트 ↔ 도형
func dev_toggle_art() -> void:
	art_pixel = not art_pixel
	_dev_jump(map_id, [player.position.x, player.position.y], hand)


## 진행 중이던 장면이 꼬이지 않게, 저장한 뒤 게임을 통째로 새로 시작해서 그 자리로 가요
func _dev_jump(map: String, pos, h: String) -> void:
	state.save()
	Engine.set_meta("dev_jump", {"map": map, "pos": pos, "hand": h, "god": dev_god, "onehit": dev_onehit, "pixel": art_pixel})
	get_tree().paused = false
	Engine.time_scale = 1.0
	var tree := get_tree()
	var parent := get_parent()
	var fresh = load("res://scenes/main.tscn").instantiate()
	fresh.process_mode = process_mode
	parent.remove_child(self)
	queue_free()
	parent.add_child(fresh)
	if parent == tree.root:
		tree.current_scene = fresh


func _open_ui(which: String) -> void:
	if ui.is_open():
		return
	# 화면이 열리면 눌려 있던 버튼·조이스틱을 모두 풀어줘요 (닫았을 때 혼자 움직이지 않게)
	player.attack_held = false
	for k in buttons:
		buttons[k].reset()
	joystick.reset()
	joystick.visible = false
	# 메뉴는 오른쪽 절반을 덮으니, 주인공(과 마을 사람)이 왼쪽 절반 가운데에 오게 카메라를 옮겨요
	_lead = Vector2.ZERO
	var center: Vector2 = player.position
	if nearby_npc != null and which == nearby_npc.npc_id:
		center = (player.position + nearby_npc.position) / 2.0
	var mult := 1.25
	var shift: float = get_viewport().get_visible_rect().size.x / 4.0 / (BASE_ZOOM * mult)
	cinematic_zoom(mult, 0.0, center + Vector2(shift, -10))
	ui.open(which)


# ───────── 이야기 장면용 도우미 (story.gd가 불러요) ─────────

## 장면 시작/끝: 조작 버튼을 숨기고 플레이어를 멈춰요
func set_cutscene(on: bool) -> void:
	cutscene = on
	player.attack_held = false
	player.auto_dir = Vector2.ZERO
	joystick.reset()
	for k in buttons:
		buttons[k].reset()
	for c in _controls:
		c.visible = not on
	if on:
		player.make_invincible(0.5)


## 밤: 어둠을 깔고 가로등·우물만 밝혀요
func set_night(on: bool) -> void:
	sound.set_ambient(map_id, on)
	if on:
		_overlay.dark = 0.62
		_overlay.lights = []
		for pd in map_data["props"]:
			if pd["t"] == "lamp":
				_overlay.lights.append([pd["p"] + Vector2(0, -20), 70.0, 0.85])
		_overlay.lights.append([Vector2(460, 320), 90.0, 0.7])
	else:
		_overlay.dark = map_data.get("dark", 0.0)
		_overlay.lights = map_data.get("lights", []).duplicate()


func add_npc(id: String, nm: String, pos: Vector2, talkable := true):
	var npc := Npc.new()
	npc.npc_id = id
	npc.npc_name = nm
	npc.position = pos
	npc.talkable = talkable
	npc.main = self
	world.add_child(npc)
	npcs.append(npc)
	return npc


func add_special(t: String, pos: Vector2):
	var sp := Special.new()
	sp.main = self
	sp.t = t
	sp.position = pos
	world.add_child(sp)
	return sp


## 망각의 기사 (땅굴 습격)
func spawn_knight(pos: Vector2) -> void:
	var m = MONSTER_SCRIPTS["knight"].new()
	m.kind = "knight"
	m.main = self
	m.player = player
	m.bounds = bounds
	m.position = pos.clamp(bounds.position + Vector2(30, 30), bounds.end - Vector2(30, 30))
	m.home = m.position
	m.aggro = true
	m.add_to_group("knights")
	world.add_child(m)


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
	sound.play("boom")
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
