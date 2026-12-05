extends CharacterBody2D
## 플레이어(발굴꾼) 스크립트예요.
## 움직이기, 3단 콤보 공격, 회피(무적 대시), 스킬(회전 베기)을 담당해요.
##
## '상태(State)'라는 개념을 써요. 캐릭터는 한 번에 한 가지 상태만 가져요.
##   NORMAL(평소) → 공격 버튼 → ATTACK(공격 중) → 끝나면 다시 NORMAL
## 이렇게 하면 "공격 중에는 걷지 못한다" 같은 규칙을 정리하기 쉬워요.

enum State { NORMAL, ATTACK, DODGE, SKILL, DEAD }

const Data = preload("res://scripts/data.gd")

# ───────── 조절 수치 (손맛을 바꾸고 싶으면 여기 숫자를 바꿔요) ─────────
# 이동 속도·최대 체력은 장비에 따라 달라져서 data.gd와 game_state.gd에서 계산해요
const AUTO_AIM_RANGE := 90.0   # 이 거리 안의 가장 가까운 적을 자동으로 바라봐요

## 3단 콤보: 각 타격의 데미지, 사거리, 밀쳐내는 힘, 동작 시간, 앞으로 나가는 힘
const COMBO := [
	{"damage": 10, "reach": 22.0, "knock": 110.0, "time": 0.24, "lunge": 70.0},
	{"damage": 12, "reach": 22.0, "knock": 110.0, "time": 0.24, "lunge": 70.0},
	{"damage": 22, "reach": 30.0, "knock": 260.0, "time": 0.40, "lunge": 120.0},
]
const COMBO_RESET := 0.45      # 이 시간 동안 공격 안 하면 콤보가 1타로 돌아가요

const DODGE_SPEED := 340.0
const DODGE_TIME := 0.2
const DODGE_COOLDOWN := 0.6

const SKILL_TIME := 0.75
const SKILL_TICK := 0.13       # 회전 베기가 몇 초마다 한 번씩 때리는지
const SKILL_DAMAGE := 7
const SKILL_RADIUS := 50.0
const SKILL_COOLDOWN := 5.0

const INVINCIBLE_AFTER_HIT := 0.6

# ───────── main.gd가 넣어주는 값 ─────────
var main
var arena: Rect2
var joystick

# ───────── 현재 상태 ─────────
var hp := 100
var _potion_cd := 0.0
var state := State.NORMAL
var facing := Vector2.RIGHT     # 바라보는 방향
var attack_held := false        # 공격 버튼을 누르고 있는지 (꾹 누르면 연속 공격)
var auto_dir := Vector2.ZERO    # 장면(컷신) 중 자동으로 걷는 방향

var _attack_buffered := false   # 공격 중에 미리 눌러둔 다음 공격 (선입력)
var _combo_index := 0
var _combo_timer := 0.0
var _state_timer := 0.0
var _hit_done := false
var _dodge_dir := Vector2.RIGHT
var _dodge_cd := 0.0
var _skill_cd := 0.0
var _skill_tick_timer := 0.0
var _invincible := 0.0
var _knock := Vector2.ZERO
var _step_d := 0.0          # 발소리용: 지난 발소리 뒤로 걸은 거리
var _anim_time := 0.0
var _flash := 0.0
var _slash_timer := 0.0
var _slash_dir := Vector2.RIGHT
var _slash_big := false
var _trail: Array = []          # 회피할 때 남는 잔상 위치들


func _ready() -> void:
	add_to_group("player")
	# 충돌: 몬스터는 통과하고(밀려서 갇히는 답답함 방지), 건물·바위 같은 지형물(레이어 값 4)에는 막혀요
	collision_layer = 1
	collision_mask = 4
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	shape.shape = circle
	add_child(shape)
	hp = max_hp()


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	_skill_cd = maxf(_skill_cd - delta, 0.0)
	_invincible = maxf(_invincible - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_slash_timer = maxf(_slash_timer - delta, 0.0)
	_potion_cd = maxf(_potion_cd - delta, 0.0)
	hp = mini(hp, max_hp())   # 작업복을 벗으면 최대 체력이 줄어요
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	_update_trail(delta)

	if state == State.DEAD:
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return

	var input_dir := _get_input_dir()

	# 키보드 입력 (PC 테스트용)
	if Input.is_action_just_pressed("attack"):
		_attack_buffered = true
	if Input.is_action_just_pressed("dodge"):
		try_dodge()
	if Input.is_action_just_pressed("skill"):
		try_skill()
	if Input.is_action_just_pressed("potion"):
		try_potion()
	var wants_attack := attack_held or Input.is_action_pressed("attack") or _attack_buffered
	# 등불을 들고 있으면 공격할 수 없어요 (회피는 가능)
	if (main.lantern_up and main.nearby_npc == null) or main.cutscene:
		wants_attack = false
		_attack_buffered = false

	match state:
		State.NORMAL:
			velocity = input_dir * _move_speed()
			# 발소리: 일정 거리를 걸을 때마다 한 번
			_step_d += velocity.length() * delta
			if _step_d > 30.0:
				_step_d = 0.0
				main.sound.play("step")
			if input_dir.length() > 0.1:
				facing = input_dir.normalized()
			_combo_timer += delta
			if _combo_timer > COMBO_RESET:
				_combo_index = 0
			if wants_attack:
				_start_attack()

		State.ATTACK:
			_state_timer += delta
			var a: Dictionary = COMBO[_combo_index]
			var t: float = _state_timer / a["time"]
			# 동작 앞부분에서 살짝 앞으로 내딛어요
			velocity = facing * a["lunge"] * (1.0 - t * 2.0) if t < 0.5 else Vector2.ZERO
			# 동작의 35% 지점에서 실제로 맞는 판정
			if not _hit_done and _state_timer >= a["time"] * 0.35:
				_hit_done = true
				_do_attack_hit(a)
			if _state_timer >= a["time"]:
				_combo_index = (_combo_index + 1) % COMBO.size()
				_combo_timer = 0.0
				state = State.NORMAL
				if wants_attack:
					_start_attack()

		State.DODGE:
			_state_timer += delta
			velocity = _dodge_dir * DODGE_SPEED * (1.0 - _state_timer / DODGE_TIME * 0.5)
			if _state_timer >= DODGE_TIME:
				state = State.NORMAL

		State.SKILL:
			_state_timer += delta
			velocity = input_dir * _move_speed() * 0.55
			_skill_tick_timer -= delta
			if _skill_tick_timer <= 0.0:
				_skill_tick_timer = SKILL_TICK
				_skill_hit()
			if _state_timer >= SKILL_TIME:
				state = State.NORMAL

	velocity += _knock
	move_and_slide()
	# 싸움터 밖으로 못 나가게
	position = position.clamp(arena.position + Vector2(12, 12), arena.end - Vector2(12, 12))
	queue_redraw()


func _get_input_dir() -> Vector2:
	if main.cutscene:
		return auto_dir   # 장면 중에는 이야기 감독(story.gd)이 대신 걸려요
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if joystick and joystick.output.length() > v.length():
		v = joystick.output
	return v


# ───────── 공격 ─────────

func queue_attack() -> void:
	# 버튼을 '톡' 눌렀을 때: 지금 공격 중이면 끝나자마자 다음 공격이 나가요
	_attack_buffered = true


func _move_speed() -> float:
	var sp: float = Data.PLAYER_BASE_SPEED * main.state.speed_mult()
	return sp * Data.LANTERN_WALK if main.lantern_up else sp


func max_hp() -> int:
	return main.state.max_hp()


func _start_attack() -> void:
	_attack_buffered = false
	# 마을 사람 옆이면 공격 대신 대화
	if main.nearby_npc != null:
		attack_held = false
		main.interact()
		return
	state = State.ATTACK
	_state_timer = 0.0
	_hit_done = false
	if _combo_index == COMBO.size() - 1:
		main.sound.play("swing_big")
	else:
		main.sound.play("swing", 0.0, 1.0 + _combo_index * 0.08)
	# 자동 조준: 가까운 적을 바라봐요
	var target = _nearest_enemy(AUTO_AIM_RANGE)
	if target:
		facing = (target.position - position).normalized()


func _do_attack_hit(a: Dictionary) -> void:
	var is_finisher := _combo_index == COMBO.size() - 1
	var hit_center: Vector2 = position + facing * (a["reach"] * 0.6)
	var dmg: float = a["damage"] * main.state.attack_mult() * (20.0 if main.dev_onehit else 1.0)
	var attr: String = main.state.weapon_attr()
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.can_be_hit():
			continue
		if e.position.distance_to(hit_center) <= a["reach"] + e.body_radius():
			var dir: Vector2 = (e.position - position).normalized()
			e.take_hit(dmg, dir, a["knock"], is_finisher, attr)
			_apply_attr_effects(e, dmg, attr)
			hit_any = true
	_slash_timer = 0.12
	_slash_dir = facing
	_slash_big = is_finisher
	if hit_any:
		main.hitstop(0.09 if is_finisher else 0.045)
		main.shake(5.0 if is_finisher else 2.0)
		# 과부하(화염+전기): 마무리 공격에 폭발
		if is_finisher and attr == "overload":
			_overload_explosion(hit_center, dmg)


## 속성 효과: 화염 = 화상, 전기 = 옆 적에게 연쇄
func _apply_attr_effects(target, dmg: float, attr: String) -> void:
	if attr == "fire" or attr == "overload":
		target.apply_burn()
	if attr == "elec" or attr == "overload":
		var best = null
		var best_d: float = Data.CHAIN_RANGE
		for e in get_tree().get_nodes_in_group("enemies"):
			if e == target or not e.can_be_hit():
				continue
			var d: float = e.position.distance_to(target.position)
			if d < best_d:
				best_d = d
				best = e
		if best:
			main.spawn_lightning(target.position + Vector2(0, -8), best.position + Vector2(0, -8))
			best.take_hit(dmg * Data.CHAIN_RATIO, Vector2.ZERO, 0.0, false, "elec")


func _overload_explosion(center: Vector2, dmg: float) -> void:
	main.spawn_explosion(center, Data.OVERLOAD_RADIUS)
	main.shake(8.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.can_be_hit() and e.position.distance_to(center) <= Data.OVERLOAD_RADIUS + e.body_radius():
			e.take_hit(dmg * Data.OVERLOAD_RATIO, (e.position - center).normalized(), 160.0, true, "overload")


func _nearest_enemy(max_dist: float):
	var best = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.can_be_hit():
			continue
		var d := position.distance_to(e.position)
		if d < best_d:
			best_d = d
			best = e
	return best


# ───────── 회피 ─────────

func try_dodge() -> void:
	if main.cutscene:
		return
	if state == State.DEAD or state == State.SKILL or _dodge_cd > 0.0:
		return
	var dir := _get_input_dir()
	_dodge_dir = dir.normalized() if dir.length() > 0.1 else facing
	facing = _dodge_dir
	state = State.DODGE   # 공격 도중에도 회피로 끊을 수 있어요
	main.sound.play("dodge")
	_state_timer = 0.0
	_attack_buffered = false
	_dodge_cd = DODGE_COOLDOWN
	_invincible = maxf(_invincible, DODGE_TIME + 0.05)
	main.spawn_burst(position, Color("a07a5a"), 6, 60.0)


# ───────── 스킬: 회전 베기 ─────────

func try_skill() -> void:
	if main.cutscene:
		return
	if state == State.DEAD or state == State.DODGE or _skill_cd > 0.0 or main.lantern_up:
		return
	state = State.SKILL
	_state_timer = 0.0
	_skill_tick_timer = 0.0
	_skill_cd = SKILL_COOLDOWN
	_attack_buffered = false
	main.shake(3.0)
	main.sound.play("spin")


func _skill_hit() -> void:
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.can_be_hit():
			continue
		if e.position.distance_to(position) <= SKILL_RADIUS + e.body_radius():
			var dir: Vector2 = (e.position - position).normalized()
			var attr: String = main.state.weapon_attr()
			e.take_hit(SKILL_DAMAGE * main.state.attack_mult(), dir, 70.0, false, attr)
			if attr == "fire" or attr == "overload":
				e.apply_burn()
			hit_any = true
	if hit_any:
		main.shake(1.5)
	main.spawn_burst(position, Color("8a6a52"), 4, 90.0)


# ───────── 맞았을 때 ─────────

# ───────── 회복 아이템 ─────────

func try_potion() -> void:
	if state == State.DEAD or _potion_cd > 0.0 or hp >= max_hp():
		return
	if main.state.use_potion():
		_potion_cd = 1.0
		main.sound.play("potion")
		var before := hp
		hp = mini(hp + Data.POTION_HEAL, max_hp())
		main.spawn_damage_number(position, hp - before, false, Color("6fdc6f"))
		main.spawn_burst(position + Vector2(0, -12), Color("8fec8f"), 10, 70.0)


func take_damage(amount: int, from_pos: Vector2) -> void:
	if state == State.DEAD or _invincible > 0.0 or main.cutscene or main.dev_god:
		return
	amount = maxi(1, amount - main.state.defense())   # 방어력만큼 덜 아파요
	hp -= amount
	_invincible = INVINCIBLE_AFTER_HIT
	_flash = 0.12
	main.sound.play("hurt")
	_knock = (position - from_pos).normalized() * 180.0
	main.shake(6.0)
	main.hitstop(0.06)
	main.spawn_damage_number(position, amount, false, Color("ff5a5a"))
	if hp <= 0:
		hp = 0
		state = State.DEAD
		main.on_player_died()


func make_invincible(sec: float) -> void:
	_invincible = maxf(_invincible, sec)


func respawn() -> void:
	hp = max_hp()
	state = State.NORMAL
	_invincible = 1.5
	_knock = Vector2.ZERO
	_trail.clear()


func hp_ratio() -> float:
	return clampf(float(hp) / max_hp(), 0.0, 1.0)


func dodge_cooldown_ratio() -> float:
	return _dodge_cd / DODGE_COOLDOWN


func skill_cooldown_ratio() -> float:
	return _skill_cd / SKILL_COOLDOWN


# ───────── 그리기 (임시 그림: 나중에 픽셀아트로 교체) ─────────

func _update_trail(delta: float) -> void:
	for p in _trail:
		p["t"] -= delta
	_trail = _trail.filter(func(p): return p["t"] > 0.0)
	if state == State.DODGE:
		_trail.append({"pos": position, "t": 0.18})


func _draw() -> void:
	# 회피 잔상
	for p in _trail:
		var rel: Vector2 = p["pos"] - position
		var a: float = p["t"] / 0.18 * 0.4
		draw_rect(Rect2(rel + Vector2(-5, -18), Vector2(10, 14)), Color(0.5, 0.8, 1.0, a))
		draw_circle(rel + Vector2(0, -21), 5, Color(0.5, 0.8, 1.0, a))

	# 그림자
	_ellipse(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.35))

	# 무적 시간 동안 깜빡임
	var visible_now := true
	if _invincible > 0.0 and state != State.DODGE and state != State.DEAD:
		visible_now = int(_anim_time * 20.0) % 2 == 0
	if not visible_now:
		return

	var moving := velocity.length() > 10.0 and state == State.NORMAL
	var bob := sin(_anim_time * 16.0) * 1.0 if moving else 0.0
	var sx := 1.0 if facing.x >= 0.0 else -1.0
	var up := facing.y < -0.3   # 위쪽을 보면 무기를 몸 뒤에 그려요

	if main.art_pixel:
		_draw_pixel_body(moving, sx, up)
	elif state == State.DEAD:
		# 쓰러진 모습
		draw_rect(Rect2(-10, -6, 20, 7), _c(Color("3d6b8c")))
		draw_circle(Vector2(12 * sx, -3), 5, _c(Color("e8c39e")))
		return
	else:
		_draw_shape_body(bob, sx, up)

	# 베기 궤적
	if _slash_timer > 0.0:
		var a := _slash_timer / 0.12
		var r := 30.0 if _slash_big else 22.0
		var ang := _slash_dir.angle()
		draw_arc(Vector2(0, -10), r, ang - 1.1, ang + 1.1, 16, Color(1, 0.95, 0.8, a), 4.0 if _slash_big else 2.5)

	# 회전 베기 이펙트
	if state == State.SKILL:
		for i in 3:
			var start := _anim_time * 18.0 + i * TAU / 3.0
			draw_arc(Vector2(0, -6), SKILL_RADIUS * 0.8, start, start + 1.2, 12, Color(1, 0.85, 0.4, 0.55), 3.0)


const SPR_PLAYER = preload("res://assets/sprites/hero.png")    # 사용자가 준 그림(AI)을 줄여 만든 주인공
const SPR_AXE = preload("res://assets/sprites/pickaxe.png")    # 같은 그림에서 떼어 낸 곡괭이
## 주인공 그림 한 칸 = 30×60 (2배 가까이 촘촘) → 게임 속 크기로 줄여 그려요
const HERO_FW := 30.0
const HERO_FH := 60.0
const HERO_K := 0.6          # 그림 1픽셀 = 게임 0.6칸
const PICK_K := 0.7


## 픽셀아트 몸: player.png 안의 프레임 (0~1 서 있기, 2~5 걷기, 6 맞음)
func _draw_pixel_body(moving: bool, sx: float, up: bool) -> void:
	if state == State.DEAD:
		draw_set_transform(Vector2(0, -2), -PI / 2 * sx, Vector2(sx, 1.0))
		draw_texture_rect_region(SPR_PLAYER, _hero_rect(), Rect2(6 * HERO_FW, 0, HERO_FW, HERO_FH), _mod())
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var frame := 0
	if _flash > 0.0 or _knock.length() > 30.0:
		frame = 6
	elif moving or state == State.DODGE:
		frame = 2 + int(_anim_time * 10.0) % 4
	else:
		frame = int(_anim_time * 1.6) % 2
	if up:
		_draw_axe_sprite()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
	draw_texture_rect_region(SPR_PLAYER, _hero_rect(), Rect2(frame * HERO_FW, 0, HERO_FW, HERO_FH), _mod())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not up:
		_draw_axe_sprite()
	_draw_lantern(0.0, sx)


func _hero_rect() -> Rect2:
	# 발바닥이 (0,0), 몸 가운데(그림 16번째 칸)가 x=0 에 오게
	return Rect2(-16.0 * HERO_K, -HERO_FH * HERO_K, HERO_FW * HERO_K, HERO_FH * HERO_K)


func _mod() -> Color:
	# 맞은 순간 하얗게: 색에 큰 수를 곱하면 하얗게 날아가요
	return Color(8, 8, 8, 1) if _flash > 0.0 else Color.WHITE


func _draw_axe_sprite() -> void:
	if main.lantern_up:
		return
	var ang := facing.angle()
	var extend := 0.0
	if state == State.ATTACK:
		var a: Dictionary = COMBO[_combo_index]
		var t: float = clampf(_state_timer / a["time"], 0.0, 1.0)
		if _combo_index == COMBO.size() - 1:
			extend = sin(t * PI) * 8.0
		else:
			var side := 1.0 if _combo_index == 0 else -1.0
			ang += lerpf(-1.3, 1.3, t) * side
	elif state == State.SKILL:
		ang = _anim_time * 25.0
	else:
		# 평소엔 곡괭이를 아래로 늘어뜨려 들고 있어요
		var side := 1.0 if facing.x >= 0.0 else -1.0
		ang = (0.0 if side > 0 else PI) + 1.05 * side
	# 왼쪽을 볼 때는 도끼날이 위로 오게 세로로 뒤집어요
	var fy := 1.0 if cos(ang) >= 0.0 else -1.0
	draw_set_transform(Vector2(-1.0 if facing.x < 0.0 else 1.0, -14), ang, Vector2(1, fy))
	draw_texture_rect_region(SPR_AXE, Rect2(extend - 1, -8.5 * PICK_K, 21 * PICK_K, 16 * PICK_K), Rect2(0, 0, 21, 16), _mod())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 예전 도형 몸 (비교용으로 남겨 둬요)
func _draw_shape_body(bob: float, sx: float, up: bool) -> void:
	if up:
		_draw_weapon(bob)

	draw_set_transform(Vector2(0, bob), 0.0, Vector2(sx, 1.0))
	# 다리
	var step := sin(_anim_time * 16.0) * 2.0 if bob != 0.0 else 0.0
	draw_rect(Rect2(-4, -6 + step * 0.5, 3, 6), _c(Color("2b2b33")))
	draw_rect(Rect2(1, -6 - step * 0.5, 3, 6), _c(Color("2b2b33")))
	# 몸통 (작업복)
	draw_rect(Rect2(-5, -16, 10, 11), _c(Color("3d6b8c")))
	draw_rect(Rect2(-5, -10, 10, 2), _c(Color("7a5230")))  # 벨트
	# 머리
	draw_circle(Vector2(0, -21), 5.0, _c(Color("e8c39e")))
	# 안전모 + 헤드램프
	draw_rect(Rect2(-6, -27, 12, 4), _c(Color("e0b030")))
	draw_rect(Rect2(-4, -29, 8, 2), _c(Color("e0b030")))
	draw_rect(Rect2(3, -27, 3, 3), _c(Color("fff4b0")))
	# 눈 (고글)
	draw_rect(Rect2(1, -22, 3, 2), _c(Color("1a1a1a")))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not up:
		_draw_weapon(bob)
	_draw_lantern(bob, sx)


## 기억의 등불: 평소엔 허리춤에, 들면 머리 위로 (청록빛)
## 2단계부터는 숨은 것 근처에서 허리의 등불이 저절로 떨려요
func _draw_lantern(bob: float, sx: float) -> void:
	var teal := Color(0.45, 1.0, 0.9)
	if main.lantern_up:
		var p := Vector2(-7 * sx, -34 + bob)
		draw_line(Vector2(-4 * sx, -18 + bob), p + Vector2(0, 2), Color("6b4a2b"), 1.5)   # 든 팔
		draw_circle(p + Vector2(0, 2), 9.0, Color(teal, 0.18 + 0.05 * sin(_anim_time * 9.0)))
		draw_rect(Rect2(p + Vector2(-3, -2), Vector2(6, 8)), Color("4a3a2a"))
		draw_rect(Rect2(p + Vector2(-2, -1), Vector2(4, 6)), teal)
		draw_rect(Rect2(p + Vector2(-1, -5), Vector2(2, 3)), Color("8a7a60"))
	else:
		var shake := 0.0
		if main.lantern_near_hidden:
			shake = sin(_anim_time * 38.0) * 1.2
		var p := Vector2(-6 * sx + shake, -10 + bob)
		draw_rect(Rect2(p + Vector2(-2, 0), Vector2(4, 5)), Color("4a3a2a"))
		draw_rect(Rect2(p + Vector2(-1, 1), Vector2(2, 3)), Color(teal, 0.35 + (0.4 if main.lantern_near_hidden else 0.0)))


func _draw_weapon(bob: float) -> void:
	# 등불을 들고 있으면 도끼는 등에 메고 있어요 (안 그림)
	if main.lantern_up:
		return
	# 도끼: 바라보는 방향으로 회전시켜 그려요
	var ang := facing.angle()
	var extend := 0.0
	if state == State.ATTACK:
		var a: Dictionary = COMBO[_combo_index]
		var t: float = clampf(_state_timer / a["time"], 0.0, 1.0)
		if _combo_index == COMBO.size() - 1:
			extend = sin(t * PI) * 8.0          # 3타: 앞으로 찌르기
		else:
			var side := 1.0 if _combo_index == 0 else -1.0
			ang += lerpf(-1.3, 1.3, t) * side   # 1·2타: 좌우로 휘두르기
	elif state == State.SKILL:
		ang = _anim_time * 25.0
	draw_set_transform(Vector2(0, -12 + bob), ang, Vector2.ONE)
	draw_rect(Rect2(2 + extend, -1, 13, 2), _c(Color("6b4a2b")))   # 자루
	var tip := 12.0 + extend
	draw_colored_polygon(PackedVector2Array([
		Vector2(tip - 1, -1.5), Vector2(tip + 2, -7), Vector2(tip + 6, -6), Vector2(tip + 7, 0),
		Vector2(tip + 6, 4), Vector2(tip + 2, 5), Vector2(tip - 1, 1.5)
	]), _c(Color("b8bcc4")))
	draw_line(Vector2(tip + 6, -6), Vector2(tip + 7, 0), _c(Color("f0f2f4")), 1.0)   # 날 끝 반짝임
	draw_line(Vector2(tip + 7, 0), Vector2(tip + 6, 4), _c(Color("f0f2f4")), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _c(col: Color) -> Color:
	# 맞은 순간에는 하얗게 번쩍
	return Color.WHITE if _flash > 0.0 else col


func _ellipse(center: Vector2, radius: float, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
