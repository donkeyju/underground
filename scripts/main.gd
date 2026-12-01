extends Node2D
## 게임 전체를 조립하고 진행을 관리하는 '감독' 스크립트예요.
## - 바닥, 플레이어, 몬스터, 화면 버튼(UI)을 만들어 배치하고
## - 웨이브(몬스터 무리)를 순서대로 내보내고
## - 화면 흔들림, 타격 멈춤(히트스톱) 같은 손맛 효과를 담당해요.

const Ground = preload("res://scripts/ground.gd")
const Player = preload("res://scripts/player.gd")
const Mole = preload("res://scripts/mole.gd")
const Joystick = preload("res://scripts/joystick.gd")
const ActionButton = preload("res://scripts/action_button.gd")
const Hud = preload("res://scripts/hud.gd")
const DamageNumber = preload("res://scripts/damage_number.gd")

## 싸움터 크기 (가운데가 0,0)
const ARENA := Rect2(-450, -280, 900, 560)

var world: Node2D        # 캐릭터들이 들어가는 곳 (y 좌표 순서로 앞뒤가 정해짐)
var fx_layer: Node2D     # 데미지 숫자, 흙먼지 같은 효과가 들어가는 곳
var camera: Camera2D
var player
var hud
var joystick

var wave := 0
var kills := 0
var alive_enemies := 0
var game_over_flag := false

var _shake_strength := 0.0


func _ready() -> void:
	_setup_keyboard()

	# 1) 바닥
	var ground := Ground.new()
	ground.arena = ARENA
	add_child(ground)

	# 2) 캐릭터들이 들어갈 층. y_sort를 켜면 화면 아래쪽(앞쪽)에 있는 게 위에 그려져요.
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	fx_layer = Node2D.new()
	fx_layer.z_index = 50
	add_child(fx_layer)

	# 3) 플레이어
	player = Player.new()
	player.main = self
	player.arena = ARENA
	world.add_child(player)

	# 4) 카메라: 플레이어를 부드럽게 따라가요
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.zoom = Vector2(1.3, 1.3)   # 폰 화면에서 캐릭터가 잘 보이게 살짝 확대
	camera.limit_left = int(ARENA.position.x)
	camera.limit_top = int(ARENA.position.y)
	camera.limit_right = int(ARENA.end.x)
	camera.limit_bottom = int(ARENA.end.y)
	add_child(camera)

	# 5) 화면 UI (조이스틱, 버튼, 체력바)
	_build_ui()

	_next_wave()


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

	# 오른쪽 아래 버튼들. 화면 오른쪽 아래 모서리 기준으로 위치를 잡아요.
	var attack_btn = _make_button(root, "공격", 34.0, Vector2(-62, -62), Color(0.85, 0.45, 0.2))
	attack_btn.held_changed.connect(func(h): player.attack_held = h)
	attack_btn.pressed.connect(func(): player.queue_attack())

	var dodge_btn = _make_button(root, "회피", 22.0, Vector2(-138, -40), Color(0.3, 0.6, 0.85))
	dodge_btn.pressed.connect(func(): player.try_dodge())
	dodge_btn.cooldown_source = func(): return player.dodge_cooldown_ratio()

	var skill_btn = _make_button(root, "회전\n드릴", 22.0, Vector2(-92, -138), Color(0.75, 0.6, 0.2))
	skill_btn.pressed.connect(func(): player.try_skill())
	skill_btn.cooldown_source = func(): return player.skill_cooldown_ratio()

	hud = Hud.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.main = self
	root.add_child(hud)


func _make_button(parent: Control, text: String, radius: float, offset: Vector2, color: Color):
	var b := ActionButton.new()
	b.label_text = text
	b.radius = radius
	b.base_color = color
	# 오른쪽 아래 모서리에 붙이고, 거기서 offset만큼 떨어뜨려요
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset.x - radius
	b.offset_right = offset.x + radius
	b.offset_top = offset.y - radius
	b.offset_bottom = offset.y + radius
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	camera.position = player.position
	# 화면 흔들림: 세기가 점점 줄어들어요
	if _shake_strength > 0.1:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_strength
		_shake_strength = lerpf(_shake_strength, 0.0, 12.0 * delta)
	else:
		camera.offset = Vector2.ZERO


# ───────── 손맛 효과 ─────────

func shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


## 히트스톱: 때린 순간 아주 잠깐 게임을 거의 멈춰서 '묵직하게 맞은' 느낌을 줘요.
func hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	# 마지막 인자 true = 게임 속도와 상관없이 실제 시간으로 기다림
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func spawn_damage_number(pos: Vector2, amount: int, strong: bool, color := Color.WHITE) -> void:
	var d := DamageNumber.new()
	d.position = pos + Vector2(randf_range(-6, 6), -22)
	d.setup(str(amount), strong, color)
	fx_layer.add_child(d)


## 흙먼지/파편 튀기기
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


# ───────── 웨이브 진행 ─────────

func _next_wave() -> void:
	wave += 1
	hud.show_message("웨이브 %d" % wave)
	await get_tree().create_timer(1.2).timeout
	if game_over_flag:
		return
	var count := 2 + wave * 2
	var big_count := wave / 3   # 3웨이브마다 큰 두더지 1마리씩 추가
	for i in count:
		_spawn_mole(false)
		await get_tree().create_timer(0.35).timeout
	for i in big_count:
		_spawn_mole(true)


func _spawn_mole(big: bool) -> void:
	if game_over_flag:
		return
	var m := Mole.new()
	m.main = self
	m.player = player
	m.arena = ARENA
	m.big = big
	# 플레이어 주변 120~220 거리, 싸움터 안쪽 어딘가에서 땅을 뚫고 나와요
	var pos := Vector2.ZERO
	for _try in 10:
		pos = player.position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(120, 220)
		if ARENA.grow(-30).has_point(pos):
			break
	m.position = ARENA.grow(-30).get_center() if not ARENA.grow(-30).has_point(pos) else pos
	world.add_child(m)
	alive_enemies += 1


func on_enemy_killed() -> void:
	kills += 1
	alive_enemies -= 1
	if alive_enemies <= 0 and not game_over_flag:
		await get_tree().create_timer(1.0).timeout
		if not game_over_flag:
			_next_wave()


func on_player_died() -> void:
	game_over_flag = true
	hud.show_game_over()


func restart() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
