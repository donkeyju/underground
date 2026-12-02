extends "res://scripts/enemy.gd"
## 묘지 까마귀: 묘비의 이름을 쪼아 먹는 새. 하늘을 빙빙 돌다가 내리꽂고 다시 날아올라요 (치고 빠지기).
## 빨간 ! 가 뜨면 곧 내리꽂아요 → 그때 피하면 돼요.

enum State { CIRCLE, WINDUP, DIVE, RETREAT, DEAD }
const DEATH_TIME := 0.5

var state := State.CIRCLE
var _t := 0.0
var _angle := 0.0
var _dive_dir := Vector2.ZERO
var _hit_done := false
var _circle_time := 2.0


func _setup() -> void:
	_angle = randf() * TAU
	_circle_time = randf_range(1.6, 2.8)


func body_radius() -> float:
	return 6.0


func _blood_color() -> Color:
	return Color("2a2a32")


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	var to_p: Vector2 = player.position - position
	match state:
		State.CIRCLE:
			if aggro:
				# 플레이어 둘레를 빙빙
				_angle += delta * 1.6
				var want: Vector2 = player.position + Vector2(cos(_angle), sin(_angle) * 0.6) * 70.0
				var to_want: Vector2 = want - position
				velocity = to_want.normalized() * minf(120.0, to_want.length() * 3.0)
				if _t >= _circle_time:
					_set_state(State.WINDUP)
			else:
				velocity = _wander(delta, 40.0)
		State.WINDUP:
			velocity = Vector2.ZERO
			_face = signf(to_p.x) if absf(to_p.x) > 1.0 else _face
			if _t >= 0.45:
				_dive_dir = to_p.normalized()
				_hit_done = false
				_set_state(State.DIVE)
		State.DIVE:
			velocity = _dive_dir * 240.0
			if not _hit_done and to_p.length() < 14.0:
				_hit_done = true
				player.take_damage(damage, position)
			if _t >= 0.35:
				_set_state(State.RETREAT)
		State.RETREAT:
			velocity = -to_p.normalized() * 110.0 + Vector2(0, -30)
			if _t >= 0.6:
				_circle_time = randf_range(1.4, 2.6)
				_set_state(State.CIRCLE)
		State.DEAD:
			velocity = Vector2.ZERO
			if _t >= DEATH_TIME:
				queue_free()
	if absf(velocity.x) > 10.0 and state != State.WINDUP:
		_face = signf(velocity.x)
	_move()
	queue_redraw()


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


func _die(dir: Vector2) -> void:
	super._die(dir)
	main.spawn_burst(position + Vector2(0, -16), Color("1a1a22"), 10, 90.0)   # 깃털
	_set_state(State.DEAD)


func _draw() -> void:
	var alpha := 1.0 - _t / DEATH_TIME if state == State.DEAD else 1.0
	var fly := -14.0 + sin(_anim * 6.0) * 2.0   # 날고 있는 높이
	if state == State.DIVE:
		fly = -6.0
	_oval(Vector2.ZERO, 6.0, 2.5, Color(0, 0, 0, 0.3 * alpha))
	draw_set_transform(Vector2(0, fly), 0.0, Vector2(_face, 1.0))
	var body := Color("1e1e26")
	var flap := sin(_anim * (18.0 if state != State.WINDUP else 4.0)) * 5.0
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -2), Vector2(-9, -5 - flap), Vector2(-4, 1)]), _c(body, alpha))   # 뒷날개
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(4, -3), Vector2(7, 0), Vector2(3, 3), Vector2(-5, 3)]), _c(body, alpha))
	draw_circle(Vector2(5, -3), 2.6, _c(body, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(7, -3.5), Vector2(10, -2.5), Vector2(7, -2)]), _c(Color("4a4a40"), alpha))   # 부리
	draw_rect(Rect2(5, -4, 1, 1), Color(0.45, 1.0, 0.9, alpha))   # 청록 눈 (기억을 먹은 것)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -1), Vector2(-5, -8 + flap), Vector2(3, -2)]), _c(body.lightened(0.1), alpha))   # 앞날개
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == State.WINDUP:
		draw_rect(Rect2(-1.5, fly - 20, 3, 7), Color("ff4030"))
		draw_rect(Rect2(-1.5, fly - 11, 3, 3), Color("ff4030"))
	_draw_status(fly - 14.0, 12.0)
