extends "res://scripts/enemy.gd"
## 중간 보스 '이름 먹는 새': 묘지의 거대한 까마귀. 묘비의 이름을 쪼아 먹고 자랐어요.
## 패턴: 공중에서 맴돌기 → (내리꽂기 | 깃털 날리기) → 땅에 내려앉아 숨 고르기(이때가 때릴 기회)
## 2페이즈(체력 절반)부터 까마귀를 불러요.

const Projectile = preload("res://scripts/projectile.gd")
enum State { SLEEP, INTRO, HOVER, DIVE_WIND, DIVE, FEATHER, LANDED, PHASE_CHANGE, DEAD }

var boss_title := "이름 먹는 새"
var wake_text := "까마귀들이 일제히 날아오른다"
var arena_rect: Rect2
var phase := 1
var state := State.SLEEP
var _t := 0.0
var _dive_dir := Vector2.ZERO
var _hit_done := false
var _toggle := false
var _away := 0.0


func body_radius() -> float:
	return 15.0


func _knock_resist() -> float:
	return 0.05


func _blood_color() -> Color:
	return Color("2a2a34")


func _hittable() -> bool:
	return state in [State.LANDED, State.FEATHER, State.DIVE_WIND]


func _height() -> float:
	match state:
		State.HOVER: return -26.0 + sin(_anim * 3.0) * 3.0
		State.DIVE_WIND: return -18.0
		State.DIVE: return -8.0
		State.FEATHER: return -16.0
		State.SLEEP, State.LANDED, State.DEAD, State.INTRO: return 0.0
	return -14.0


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
			_set_state(State.SLEEP)
			for m in get_tree().get_nodes_in_group("minions"):
				m.queue_free()
			main.on_boss_reset()


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	var to_p: Vector2 = player.position - position
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 0.1 else Vector2.RIGHT
	match state:
		State.SLEEP:
			velocity = Vector2.ZERO
		State.INTRO:
			velocity = Vector2.ZERO
			if fmod(_t, 0.3) < delta:
				main.spawn_burst(position + Vector2(randf_range(-20, 20), -20), Color("1a1a22"), 6, 120.0)
			if _t >= 1.4:
				_set_state(State.HOVER)
		State.HOVER:
			# 플레이어와 거리를 두고 맴돌아요
			var want: Vector2 = player.position + Vector2(cos(_anim), sin(_anim) * 0.6) * 110.0
			var tw: Vector2 = want - position
			velocity = tw.normalized() * minf(130.0 if phase == 1 else 160.0, tw.length() * 3.0)
			if _t >= (1.4 if phase == 1 else 1.0):
				_toggle = not _toggle
				if phase == 2 and randf() < 0.3:
					_summon()
				_set_state(State.DIVE_WIND if _toggle else State.FEATHER)
		State.DIVE_WIND:
			velocity = Vector2.ZERO
			_dive_dir = dir
			if _t >= 0.75:
				_hit_done = false
				_set_state(State.DIVE)
		State.DIVE:
			velocity = _dive_dir * 320.0
			if not _hit_done and dist < 22.0:
				_hit_done = true
				player.take_damage(damage, position)
			if _t >= 0.5:
				main.shake(4.0)
				main.spawn_burst(position, Color("6a5a48"), 14, 140.0)
				_set_state(State.LANDED)
		State.FEATHER:
			velocity = Vector2.ZERO
			if _t >= 0.55 and _t - delta < 0.55:
				_feathers(dir)
			if _t >= 0.9:
				_set_state(State.LANDED)
		State.LANDED:
			# 내려앉아 숨 고르기: 때릴 기회
			velocity = Vector2.ZERO
			if _t >= (1.6 if phase == 1 else 1.1):
				_set_state(State.HOVER)
		State.PHASE_CHANGE:
			velocity = Vector2.ZERO
			if fmod(_t, 0.25) < delta:
				main.spawn_burst(position + Vector2(randf_range(-20, 20), -24), Color("1a1a22"), 10, 160.0)
				main.shake(3.0)
			if _t >= 1.5:
				phase = 2
				_summon()
				_set_state(State.HOVER)
		State.DEAD:
			velocity = Vector2.ZERO
			if fmod(_t, 0.2) < delta:
				main.spawn_burst(position + Vector2(randf_range(-20, 20), randf_range(-30, 0)), Color("1a1a22"), 12, 160.0)
			if _t >= 1.6:
				main.on_boss_defeated(self, "namebird")
				queue_free()
	if absf(velocity.x) > 10.0:
		_face = signf(velocity.x)
	elif state in [State.DIVE_WIND, State.FEATHER]:
		_face = signf(dir.x) if absf(dir.x) > 0.1 else _face
	_move()
	position = position.clamp(arena_rect.position + Vector2(20, 20), arena_rect.end - Vector2(20, 20))
	queue_redraw()


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


func _feathers(dir: Vector2) -> void:
	var n := 5 if phase == 1 else 7
	for i in n:
		var a := (i - (n - 1) / 2.0) * 0.26
		var p := Projectile.new()
		p.main = main
		p.player = player
		p.damage = 9
		p.look = "feather"
		p.velocity = dir.rotated(a) * 170.0
		p.position = position + Vector2(0, -6)
		main.world.add_child(p)


func _summon() -> void:
	if get_tree().get_nodes_in_group("minions").size() >= 3:
		return
	for i in 2:
		main.spawn_minion(position + Vector2(randf_range(-60, 60), randf_range(-30, 30)), "crow")


func _on_hurt(_strong: bool) -> void:
	if phase == 1 and hp <= max_hp / 2 and state != State.PHASE_CHANGE:
		_set_state(State.PHASE_CHANGE)
		main.hud.show_message("까마귀들이 모여든다", 2.0)


func _die(_dir: Vector2) -> void:
	dead = true
	remove_from_group("enemies")
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	_set_state(State.DEAD)


func _draw() -> void:
	var S := 2.6
	var alpha := 1.0 - clampf(_t / 1.6, 0.0, 1.0) * 0.8 if state == State.DEAD else 1.0
	var h := _height()
	_oval(Vector2.ZERO, 16.0, 6.0, Color(0, 0, 0, 0.35 * alpha))
	if state == State.DIVE_WIND:
		# 내리꽂을 방향 예고선
		var end_p := _dive_dir * 150.0
		draw_line(Vector2.ZERO, end_p, Color(1, 0.3, 0.2, 0.25 + 0.3 * (_t / 0.75)), 10.0)
	draw_set_transform(Vector2(0, h), 0.0, Vector2(_face * S, S))
	var body := Color("1a1a22")
	if _flash > 0.0:
		body = Color.WHITE
	var flap := sin(_anim * (12.0 if state != State.LANDED else 2.0)) * 5.0
	if state == State.LANDED:
		flap = -2.0
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -2), Vector2(-11, -6 - flap), Vector2(-4, 1)]), _c(body, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(4, -3), Vector2(7, 0), Vector2(3, 3), Vector2(-6, 3)]), _c(body, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(-11, -1), Vector2(-11, 3), Vector2(-6, 3)]), _c(body, alpha))   # 꽁지
	draw_circle(Vector2(5, -3), 3.0, _c(body, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(7.5, -4), Vector2(11, -2.5), Vector2(7.5, -1.5)]), _c(Color("5a5040"), alpha))
	draw_rect(Rect2(5, -4.5, 1.2, 1.2), Color(0.45, 1.0, 0.9, alpha))
	draw_rect(Rect2(3.2, -4.0, 0.8, 0.8), Color(0.45, 1.0, 0.9, alpha * 0.7))
	# 부리에 물린 종잇조각 (쪼아 먹은 이름)
	draw_rect(Rect2(9, -2, 2, 1.5), _c(Color("d8ccb0"), alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -1), Vector2(-6, -10 + flap), Vector2(3, -2)]), _c(body.lightened(0.08), alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_status(h - 34.0, 24.0)
