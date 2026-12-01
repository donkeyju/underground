extends "res://scripts/enemy.gd"
## 녹슨 경비봇. 느리고 단단해요. 바닥에 빨간 원이 그려지면 내려찍기가 와요 → 원 밖으로 피하세요!
## 기계형이라 전기에 약하고, 화염에는 강해요.

enum State { ROAM, WINDUP, SLAM, RECOVER, DEAD }

const SPEED := 32.0
const ATTACK_RANGE := 44.0
const WINDUP_TIME := 0.85
const SLAM_RADIUS := 40.0
const RECOVER_TIME := 0.9
const DEATH_TIME := 0.5

var state := State.ROAM
var _t := 0.0
var _slam_center := Vector2.ZERO


func body_radius() -> float:
	return 10.0


func _knock_resist() -> float:
	return 0.25


func _blood_color() -> Color:
	return Color("8a5a3a")


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	var to_player: Vector2 = player.position - position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector2.RIGHT

	match state:
		State.ROAM:
			if aggro:
				velocity = dir * SPEED
				if absf(dir.x) > 0.2:
					_face = signf(dir.x)
				if dist < ATTACK_RANGE:
					_set_state(State.WINDUP)
					_slam_center = position + dir * 16.0
			else:
				velocity = _wander(delta, SPEED * 1.5)
		State.WINDUP:
			velocity = Vector2.ZERO
			if _t >= WINDUP_TIME:
				_set_state(State.SLAM)
				main.shake(4.0)
				main.spawn_burst(_slam_center, Color("8a7060"), 14, 140.0)
				if player.position.distance_to(_slam_center) < SLAM_RADIUS:
					player.take_damage(damage, _slam_center)
		State.SLAM:
			velocity = Vector2.ZERO
			if _t >= 0.15:
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity = Vector2.ZERO
			if _t >= RECOVER_TIME:
				_set_state(State.ROAM)
		State.DEAD:
			velocity = Vector2.ZERO
			if _t >= DEATH_TIME:
				queue_free()
	_move()


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


func _die(dir: Vector2) -> void:
	super._die(dir)
	_set_state(State.DEAD)
	main.shake(3.0)


func _draw() -> void:
	# 내려찍기 예고 원
	if state == State.WINDUP:
		var rel := _slam_center - position
		var k := _t / WINDUP_TIME
		_oval(rel, SLAM_RADIUS, SLAM_RADIUS * 0.5, Color(1, 0.2, 0.15, 0.12 + 0.1 * k))
		_oval(rel, SLAM_RADIUS * k, SLAM_RADIUS * 0.5 * k, Color(1, 0.25, 0.2, 0.25))

	var alpha := 1.0 - _t / DEATH_TIME if state == State.DEAD else 1.0
	_oval(Vector2.ZERO, 12.0, 5.0, Color(0, 0, 0, 0.35 * alpha))
	var lift := 0.0
	if state == State.WINDUP:
		lift = -6.0 * (_t / WINDUP_TIME)   # 팔을 들어올리듯 몸이 솟음
	elif state == State.SLAM:
		lift = 2.0
	var walk := sin(_anim * 6.0) * 1.5 if velocity.length() > 3.0 else 0.0
	draw_set_transform(Vector2(0, lift), 0.0, Vector2(_face, 1.0))
	# 다리
	draw_rect(Rect2(-8, -6 + walk * 0.5, 5, 6), _c(Color("4a4440"), alpha))
	draw_rect(Rect2(3, -6 - walk * 0.5, 5, 6), _c(Color("4a4440"), alpha))
	# 몸통
	draw_rect(Rect2(-11, -25, 22, 20), Color(0.08, 0.06, 0.05, alpha))
	draw_rect(Rect2(-10, -24, 20, 18), _c(Color("8a5a3a"), alpha))
	draw_rect(Rect2(-10, -24, 20, 4), _c(Color("a87050"), alpha))
	draw_rect(Rect2(-7, -15, 14, 3), _c(Color("6d7078"), alpha))
	# 녹 자국
	draw_circle(Vector2(-5, -10), 2.0, _c(Color("6a3a20"), alpha))
	draw_circle(Vector2(6, -19), 1.5, _c(Color("6a3a20"), alpha))
	# 눈
	var eye := Color("ff3020") if state != State.DEAD else Color("402020")
	draw_rect(Rect2(3, -21, 5, 3), Color(eye, alpha))
	# 안테나
	draw_line(Vector2(-4, -25), Vector2(-6, -31), _c(Color("4a4440"), alpha), 1.0)
	draw_circle(Vector2(-6, -32), 1.5, Color(1, 0.3, 0.2, alpha * (0.5 + 0.5 * sin(_anim * 8.0))))
	# 팔
	draw_rect(Rect2(10, -20 + lift * 0.5, 4, 10), _c(Color("6d7078"), alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_status(-38.0, 22.0)
