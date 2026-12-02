extends "res://scripts/enemy.gd"
## 1층 최종 보스 '이름을 삼키는 것' (우물 아래).
## 마을의 이름과 기억을 삼켜 온 거대한 것. 땅꺼짐의 진짜 원인.
##
## 핵심 공략 (지금까지 배운 것의 마무리 시험):
##  1) 떠올라 있을 때(SURFACE): 도끼로 때릴 수 있어요. 바닥 내리치기·검은 덩어리 뱉기로 반격.
##  2) '잊힘' 속으로 가라앉으면(HIDDEN): 안 보이고 안 맞아요. 검은 손이 계속 내리쳐요.
##     → 등불을 들고 어딘가 숨은 '심장'(청록 일렁임)을 찾아 비추면 끌려 나와 기절(STUNNED)
##     → 그때 도끼로 바꿔 들고 때리면 1.6배 피해
##  3) 너무 오래 못 찾으면 스스로 솟아오르며 큰 충격파 (막히지는 않게)

const Projectile = preload("res://scripts/projectile.gd")
enum State { SLEEP, INTRO, SURFACE, SLAM_WIND, SPIT, SINK, HIDDEN, STUNNED, RISE, DEAD }

var boss_title := "이름을 삼키는 것"
var wake_text := "물 밑에서 무언가가 눈을 뜬다"
var arena_rect: Rect2
var phase := 1
var state := State.SLEEP
var core := Vector2.ZERO          # 숨어 있을 때의 심장 위치
var _core_vel := Vector2.ZERO
var _found := 0.0                 # 등불로 비춘 시간
var _t := 0.0
var _cycle := 0
var _slams: Array = []            # 예고 원 [{pos, t}]
var _hand_timer := 0.0
var _away := 0.0
var _vis := 1.0                   # 보이는 정도 (가라앉으면 0)


func body_radius() -> float:
	return 26.0


func _knock_resist() -> float:
	return 0.0


func _blood_color() -> Color:
	return Color("1a1424")


func _hittable() -> bool:
	return state in [State.SURFACE, State.SLAM_WIND, State.SPIT, State.STUNNED]


func take_hit(base_dmg: float, dir: Vector2, knock: float, strong: bool, attr := "") -> int:
	if state == State.STUNNED:
		base_dmg *= 1.6
	return super.take_hit(base_dmg, dir, knock, strong, attr)


func _update_aggro(delta: float) -> void:
	if dead:
		return
	var inside: bool = arena_rect.has_point(player.position) and player.hp > 0
	if inside:
		_away = 0.0
		if state == State.SLEEP:
			_set_state(State.INTRO)
			main.on_boss_start(self)
	elif state != State.SLEEP:
		_away += delta
		if _away > 2.5:
			hp = max_hp
			phase = 1
			position = home
			_vis = 1.0
			_slams.clear()
			_set_state(State.SLEEP)
			for m in get_tree().get_nodes_in_group("minions"):
				m.queue_free()
			main.on_boss_reset()


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	velocity = Vector2.ZERO
	_update_slams(delta)
	match state:
		State.SLEEP:
			pass
		State.INTRO:
			if fmod(_t, 0.25) < delta:
				main.shake(3.0)
			if _t >= 1.6:
				_set_state(State.SURFACE)
		State.SURFACE:
			_vis = minf(_vis + delta * 3.0, 1.0)
			# 천천히 플레이어 쪽으로 밀려와요
			velocity = (player.position - position).normalized() * 18.0
			if _t >= 1.2:
				_cycle += 1
				if _cycle % 3 == 0:
					_set_state(State.SINK)
				elif _cycle % 2 == 0:
					_set_state(State.SPIT)
				else:
					_set_state(State.SLAM_WIND)
		State.SLAM_WIND:
			if _t < delta * 1.5:
				# 플레이어 자리(2페이즈는 주변까지) 바닥에 예고 원
				_add_slam(player.position)
				if phase == 2:
					_add_slam(player.position + Vector2(50, 20))
					_add_slam(player.position + Vector2(-50, -20))
			if _t >= 1.0:
				_set_state(State.SURFACE)
		State.SPIT:
			if _t >= 0.5 and _t - delta < 0.5:
				_spit_ring()
			if _t >= 0.9:
				_set_state(State.SURFACE)
		State.SINK:
			_vis = maxf(_vis - delta * 1.5, 0.0)
			if _t >= 0.8:
				# '잊힘' 속으로: 심장이 아레나 어딘가로 숨어요
				core = arena_rect.position + Vector2(randf_range(60, arena_rect.size.x - 60), randf_range(60, arena_rect.size.y - 60))
				_core_vel = Vector2.from_angle(randf() * TAU) * (30.0 if phase == 1 else 45.0)
				_found = 0.0
				_hand_timer = 0.8
				if phase == 2:
					for i in 2:
						main.spawn_minion(core + Vector2(randf_range(-60, 60), randf_range(-40, 40)))
				collision_layer = 0
				_set_state(State.HIDDEN)
		State.HIDDEN:
			_vis = 0.0
			# 심장은 천천히 떠돌아요
			core += _core_vel * delta
			if core.x < arena_rect.position.x + 50 or core.x > arena_rect.end.x - 50:
				_core_vel.x *= -1
			if core.y < arena_rect.position.y + 50 or core.y > arena_rect.end.y - 50:
				_core_vel.y *= -1
			position = core
			# 검은 손이 계속 내리쳐요
			_hand_timer -= delta
			if _hand_timer <= 0.0:
				_hand_timer = 1.6 if phase == 1 else 1.1
				_add_slam(player.position)
			# 등불로 심장을 비추면 끌려 나와요
			if main.is_lit(core):
				_found += delta
				if _found >= 0.7:
					main.shake(6.0)
					main.spawn_burst(core + Vector2(0, -20), Color("6ff0dc"), 24, 180.0)
					main.hud.show_message("끌려 나왔다 — 지금이다", 1.6)
					_set_state(State.STUNNED)
			else:
				_found = maxf(_found - delta * 0.5, 0.0)
			if _t >= 14.0:
				_set_state(State.RISE)
		State.STUNNED:
			_vis = 1.0
			if _t >= 4.0:
				_set_state(State.SURFACE)
		State.RISE:
			# 못 찾았을 때: 스스로 솟아오르며 충격파
			_vis = minf(_vis + delta * 2.0, 1.0)
			if _t >= 0.8 and _t - delta < 0.8:
				main.shake(9.0)
				if player.position.distance_to(position) < 120.0:
					player.take_damage(20, position)
				main.spawn_burst(position, Color("2a1a3a"), 30, 220.0)
			if _t >= 1.2:
				_set_state(State.SURFACE)
		State.DEAD:
			if fmod(_t, 0.15) < delta:
				main.spawn_burst(position + Vector2(randf_range(-30, 30), randf_range(-40, 0)), Color("6ff0dc"), 10, 160.0)
				main.shake(4.0)
			if _t >= 2.4:
				main.on_boss_defeated(self, "swallower")
				queue_free()
	_move()
	position = position.clamp(arena_rect.position + Vector2(30, 30), arena_rect.end - Vector2(30, 30))
	queue_redraw()


func _set_state(s: State) -> void:
	state = s
	_t = 0.0
	if s != State.HIDDEN and not dead:
		collision_layer = 2


func _add_slam(p: Vector2) -> void:
	_slams.append({"pos": p, "t": 0.0})


## 예고 원 → 0.9초 뒤 내리침
func _update_slams(delta: float) -> void:
	for s in _slams:
		s["t"] += delta
		if s["t"] >= 0.9 and not s.has("hit"):
			s["hit"] = true
			main.shake(3.0)
			main.spawn_burst(s["pos"], Color("2a1a3a"), 12, 130.0)
			if player.position.distance_to(s["pos"]) < 28.0:
				player.take_damage(damage if state != State.HIDDEN else 14, s["pos"])
	_slams = _slams.filter(func(s): return s["t"] < 1.2)


func _spit_ring() -> void:
	var n := 8 if phase == 1 else 12
	for i in n:
		var p := Projectile.new()
		p.main = main
		p.player = player
		p.damage = 10
		p.look = "dark"
		p.velocity = Vector2.from_angle(TAU * i / n + _anim) * 120.0
		p.position = position + Vector2(0, -16)
		main.world.add_child(p)


func _on_hurt(_strong: bool) -> void:
	if phase == 1 and hp <= max_hp / 2:
		phase = 2
		main.hud.show_message("삼킨 것들이 몸부림친다", 2.0)
		_set_state(State.SINK)


func _die(_dir: Vector2) -> void:
	dead = true
	remove_from_group("enemies")
	_slams.clear()
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	_set_state(State.DEAD)


# ───────── 그리기 ─────────

func _draw() -> void:
	# 예고 원 (바닥)
	for s in _slams:
		var lp: Vector2 = s["pos"] - position
		var k: float = clampf(s["t"] / 0.9, 0.0, 1.0)
		_oval(lp, 28.0, 12.0, Color(0.6, 0.1, 0.2, 0.15 + 0.25 * k))
		_oval(lp, 28.0 * k, 12.0 * k, Color(0.8, 0.2, 0.3, 0.25))
		if s.has("hit"):
			# 검은 손
			draw_colored_polygon(PackedVector2Array([lp + Vector2(-8, 0), lp + Vector2(8, 0), lp + Vector2(5, -40), lp + Vector2(-5, -40)]), Color(0.08, 0.05, 0.12, 0.8))
	if state == State.HIDDEN:
		# 숨어 있는 심장: 등불 빛 안에서만 청록으로 일렁여요
		if main.is_lit(core):
			var a := 0.4 + 0.3 * sin(_anim * 8.0) + _found
			_oval(Vector2.ZERO, 18, 8, Color(0.45, 1.0, 0.9, clampf(a, 0.0, 1.0) * 0.6))
			for i in 6:
				var ang := _anim * 2.0 + TAU * i / 6.0
				draw_circle(Vector2(cos(ang) * 14.0, -6 + sin(ang) * 6.0), 1.6, Color(0.45, 1.0, 0.9, 0.8))
		return
	var a := _vis * (1.0 - clampf(_t / 2.4, 0.0, 1.0) if state == State.DEAD else 1.0)
	if a <= 0.01:
		return
	var body := Color(0.09, 0.06, 0.13, a)
	if _flash > 0.0:
		body = Color(1, 1, 1, a)
	_oval(Vector2.ZERO, 40, 14, Color(0, 0, 0, 0.4 * a))
	# 몸통: 겹친 어둠 덩어리
	_oval(Vector2(0, -22), 34, 26, body)
	_oval(Vector2(-14, -36), 18, 16, body)
	_oval(Vector2(14, -38), 20, 18, body)
	# 삼킨 이름들: 몸 안에서 맴도는 청록 알갱이
	for i in 14:
		var ang := _anim * (0.6 + (i % 3) * 0.2) + i * 0.9
		var r := 10.0 + (i % 4) * 6.0
		draw_circle(Vector2(cos(ang) * r, -26 + sin(ang) * r * 0.5), 1.4, Color(0.45, 1.0, 0.9, 0.55 * a))
	# 눈 (여럿)
	var stun := state == State.STUNNED
	for e in [Vector2(-10, -34), Vector2(8, -38), Vector2(0, -26), Vector2(18, -28)]:
		if stun:
			draw_line(e + Vector2(-2, 0), e + Vector2(2, 0), Color(0.45, 1.0, 0.9, a), 1.0)
		else:
			draw_circle(e, 1.8, Color(0.45, 1.0, 0.9, a))
	if stun:
		for i in 3:
			var ang := _anim * 4.0 + TAU * i / 3.0
			draw_circle(Vector2(cos(ang) * 20.0, -62 + sin(ang) * 5.0), 1.6, Color(1, 1, 0.7, a))
	_draw_status(-70.0, 30.0)
