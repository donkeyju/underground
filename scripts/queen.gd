extends "res://scripts/enemy.gd"
## 1층 보스: 고철 두더지 여왕
## 1페이즈: 고철 갑옷 (기계형, 약점 전기) — 땅속 습격, 고철 뱉기
## 2페이즈: 체력 절반에서 갑옷이 벗겨짐 (생물형, 약점 화염) — 더 빨라지고 새끼 두더지를 불러요
## 몸속에는 고대어가 새겨진 유물이 빛나고 있어요.

const Projectile = preload("res://scripts/projectile.gd")

enum State { SLEEP, INTRO, CHASE, BURROW, UNDER, ERUPT, SPIT_WIND, RECOVER, PHASE_CHANGE, DEAD }

const SPEED := [0.0, 40.0, 56.0]          # 페이즈별 이동 속도
const CHASE_TIME := [0.0, 1.9, 1.3]       # 페이즈별 공격 사이 간격
const ERUPT_RADIUS := 48.0
const ERUPT_DAMAGE := 22
const SPIT_DAMAGE := 10
const SUMMON_INTERVAL := 9.0

var nest_rect: Rect2
var boss_title := "고철 두더지 여왕"
var wake_text := "고철 두더지 여왕이 깨어났다!"
var phase := 1
var state := State.SLEEP
var _t := 0.0
var _attack_toggle := false
var _summon_timer := 0.0
var _away_timer := 0.0


func _setup() -> void:
	pass


func body_radius() -> float:
	return 18.0


func _knock_resist() -> float:
	return 0.05


func _blood_color() -> Color:
	return Color("6d7078") if phase == 1 else Color("8a4a3a")


func _hittable() -> bool:
	return not (state in [State.SLEEP, State.INTRO, State.UNDER, State.PHASE_CHANGE])


## 여왕은 둥지 밖으로 따라오지 않아요. 플레이어가 둥지를 떠나면 원래대로 돌아가요.
func _update_aggro(delta: float) -> void:
	if dead:
		return
	var inside: bool = nest_rect.has_point(player.position) and player.hp > 0
	if inside:
		_away_timer = 0.0
		if state == State.SLEEP:
			_set_state(State.INTRO)
			main.on_boss_start(self)
	elif state != State.SLEEP:
		_away_timer += delta
		if _away_timer > 2.5:
			_reset_boss()


func _reset_boss() -> void:
	hp = max_hp
	phase = 1
	weak = "elec"
	_burn_ticks = 0
	position = home
	_set_state(State.SLEEP)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	main.on_boss_reset()


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	var to_player: Vector2 = player.position - position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector2.RIGHT
	if absf(dir.x) > 0.2 and state in [State.CHASE, State.SPIT_WIND]:
		_face = signf(dir.x)

	match state:
		State.SLEEP:
			velocity = Vector2.ZERO
		State.INTRO:
			velocity = Vector2.ZERO
			if _t < 1.0:
				main.shake(2.0)
			if _t >= 1.4:
				_set_state(State.CHASE)
		State.CHASE:
			velocity = dir * SPEED[phase]
			if dist < body_radius() + 8.0:
				player.take_damage(10, position)
			if phase == 2:
				_summon_timer += delta
				if _summon_timer >= SUMMON_INTERVAL:
					_summon_timer = 0.0
					_summon()
			if _t >= CHASE_TIME[phase]:
				_attack_toggle = not _attack_toggle
				if dist > 140.0 or _attack_toggle:
					_set_state(State.BURROW)
				else:
					_set_state(State.SPIT_WIND)
		State.BURROW:
			velocity = Vector2.ZERO
			if _t >= 0.5:
				_set_state(State.UNDER)
				main.spawn_burst(position, Color("6b4a33"), 14, 120.0)
		State.UNDER:
			# 땅속에서 플레이어 쪽으로 파고들어요 (흙더미만 보임)
			velocity = dir * (120.0 if phase == 1 else 150.0)
			if _t >= 1.3:
				_set_state(State.ERUPT)
				main.shake(7.0)
				main.spawn_burst(position, Color("7a5236"), 24, 200.0)
				if player.position.distance_to(position) < ERUPT_RADIUS:
					player.take_damage(ERUPT_DAMAGE, position)
		State.ERUPT:
			velocity = Vector2.ZERO
			if _t >= 0.5:
				_set_state(State.RECOVER)
		State.SPIT_WIND:
			velocity = Vector2.ZERO
			if _t >= 0.6:
				_spit(dir)
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity = Vector2.ZERO
			if _t >= (1.0 if phase == 1 else 0.7):
				_set_state(State.CHASE)
		State.PHASE_CHANGE:
			velocity = Vector2.ZERO
			if fmod(_t, 0.25) < delta:
				main.spawn_burst(position + Vector2(randf_range(-16, 16), -20), Color("8a8f98"), 8, 160.0)
				main.shake(4.0)
			if _t >= 1.5:
				phase = 2
				_set_state(State.CHASE)
		State.DEAD:
			velocity = Vector2.ZERO
			if fmod(_t, 0.2) < delta:
				main.spawn_burst(position + Vector2(randf_range(-20, 20), randf_range(-30, 0)), Color("9a7050"), 12, 180.0)
				main.shake(5.0)
			if _t >= 1.6:
				main.on_queen_defeated(self)
				queue_free()
	_move()
	# 둥지 밖으로 못 나가게
	position = position.clamp(nest_rect.position + Vector2(20, 20), nest_rect.end - Vector2(20, 20))


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


## 고철 덩어리를 부채꼴로 뱉어요 (1페이즈 3개, 2페이즈 5개)
func _spit(dir: Vector2) -> void:
	var count := 3 if phase == 1 else 5
	var spread := 0.32
	for i in count:
		var a := (i - (count - 1) / 2.0) * spread
		var p := Projectile.new()
		p.main = main
		p.player = player
		p.damage = SPIT_DAMAGE
		p.velocity = dir.rotated(a) * 150.0
		p.position = position + dir * 20.0 + Vector2(0, -10)
		main.world.add_child(p)
	main.shake(2.0)


func _summon() -> void:
	if get_tree().get_nodes_in_group("minions").size() >= 4:
		return
	for i in 2:
		main.spawn_minion(position + Vector2(randf_range(-50, 50), randf_range(-30, 30)))


func _on_hurt(_strong: bool) -> void:
	if phase == 1 and hp <= max_hp / 2 and state != State.PHASE_CHANGE:
		weak = "fire"
		_burn_ticks = 0
		_set_state(State.PHASE_CHANGE)
		main.hud.show_message("갑옷이 벗겨졌다! 약점: 화염", 2.5)


func _die(dir: Vector2) -> void:
	dead = true
	remove_from_group("enemies")
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	_set_state(State.DEAD)


# ───────── 그리기 ─────────

func _draw() -> void:
	var S := 2.4   # 새끼 두더지보다 2.4배 커요
	if state == State.UNDER:
		var wob := sin(_anim * 30.0) * 2.0
		_oval(Vector2(wob, 0), 22, 10, Color("4a3020"))
		_oval(Vector2(wob, -2), 15, 6, Color("6b4a33"))
		for k in 4:
			draw_circle(Vector2(randf_range(-18, 18), randf_range(-6, 4)), 2.0, Color("8a6a50"))
		return

	var sink := 0.0
	if state == State.BURROW:
		sink = _t / 0.5
	elif state == State.ERUPT:
		sink = 1.0 - _t / 0.5
	var alpha := 1.0 - _t / 1.6 if state == State.DEAD else 1.0

	_oval(Vector2.ZERO, 24, 10, Color(0, 0, 0, 0.4 * alpha))
	var shake := Vector2.ZERO
	if state in [State.INTRO, State.PHASE_CHANGE, State.DEAD]:
		shake = Vector2(randf_range(-2, 2), randf_range(-1, 1))
	var lean := 0.0
	if state == State.SPIT_WIND:
		lean = -0.25 * (_t / 0.6)
	var breathe := sin(_anim * 3.0) * 0.03
	draw_set_transform(shake + Vector2(0, sink * 12.0), lean * _face, Vector2(_face * S, S * (1.0 - sink * 0.7 + breathe)))

	var body := Color("4a352c") if phase == 1 else Color("6a3a30")
	_oval(Vector2(0, -8), 10.5, 9.0, Color(0.08, 0.05, 0.04, alpha))
	_oval(Vector2(0, -8), 9.5, 8.0, _c(body, alpha))
	_oval(Vector2(2, -5), 5.5, 4.5, _c(Color("8a6a55"), alpha))
	# 몸속 유물의 빛 (배 쪽)
	var glow := 0.5 + 0.5 * sin(_anim * 4.0)
	var gcol := Color("7af0e0")
	draw_circle(Vector2(1, -5), 2.2 + glow * 0.6, Color(gcol, (0.35 if phase == 1 else 0.8) * alpha))
	draw_circle(Vector2(1, -5), 4.5, Color(gcol, 0.12 * glow * alpha))
	# 1페이즈: 고철 갑옷
	if phase == 1 and state != State.PHASE_CHANGE or (state == State.PHASE_CHANGE and _t < 0.75):
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -9), Vector2(-4, -17), Vector2(3, -16), Vector2(0, -9)]), _c(Color("8a8f98"), alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -5), Vector2(-9, -12), Vector2(-4, -8), Vector2(-6, -2)]), _c(Color("6d7078"), alpha))
		draw_rect(Rect2(2, -15, 6, 3), _c(Color("8a5a3a"), alpha))
		draw_circle(Vector2(-5, -14), 0.8, Color(0.2, 0.2, 0.2, alpha))
		draw_circle(Vector2(0, -13), 0.8, Color(0.2, 0.2, 0.2, alpha))
	# 왕관 (고철 조각)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -15), Vector2(3, -19), Vector2(4.5, -16), Vector2(6, -19.5), Vector2(7, -15.5)]), _c(Color("d0a040"), alpha))
	draw_circle(Vector2(8, -9), 2.4, _c(Color("ff9eb0"), alpha))   # 코
	if state == State.SLEEP:
		draw_line(Vector2(4, -11.5), Vector2(6, -11.5), Color(0, 0, 0, alpha), 0.6)
	elif state == State.DEAD:
		draw_line(Vector2(4, -13), Vector2(6, -11), Color(0, 0, 0, alpha), 0.6)
		draw_line(Vector2(6, -13), Vector2(4, -11), Color(0, 0, 0, alpha), 0.6)
	else:
		draw_rect(Rect2(4, -12.5, 1.6, 1.6), Color(1, 0.2, 0.1, alpha) if phase == 2 else Color(0, 0, 0, alpha))
	draw_rect(Rect2(6, -2, 3.5, 2), _c(Color("e8d8c0"), alpha))
	draw_rect(Rect2(-5, -1, 3.5, 2), _c(Color("e8d8c0"), alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if state == State.SLEEP:
		var zt := fmod(_anim, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(20, -50 - zt * 10), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 1.0 - zt / 2.0))
	if state == State.SPIT_WIND:
		draw_rect(Rect2(-1.5, -62, 3, 8), Color("ff4030"))
		draw_rect(Rect2(-1.5, -51, 3, 3), Color("ff4030"))
	if not dead and state != State.SLEEP:
		_attr_icon(Vector2(0, -58), weak, false)
