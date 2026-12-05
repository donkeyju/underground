extends "res://scripts/enemy.gd"
## 새끼 두더지. (공통 부분은 enemy.gd에 있어요)
## 굴에서 솟아나와 주변을 어슬렁 → 플레이어가 다가오면 쫓아감 → 빨간 ! 후 돌진

enum State { EMERGE, ROAM, WINDUP, LUNGE, RECOVER, HURT, DEAD }

const EMERGE_TIME := 0.8
const WINDUP_TIME := 0.5
const LUNGE_TIME := 0.25
const LUNGE_SPEED := 230.0
const RECOVER_TIME := 0.55
const HURT_TIME := 0.18
const ATTACK_RANGE := 46.0
const DEATH_TIME := 0.35

var speed := 55.0
var state := State.EMERGE
var _t := 0.0
var _lunge_dir := Vector2.RIGHT
var _lunge_hit_done := false


func _setup() -> void:
	speed = randf_range(48.0, 62.0)


func _ready() -> void:
	super._ready()
	main.spawn_burst(position, Color("7a5236"), 8, 70.0)


func _hittable() -> bool:
	return state != State.EMERGE


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	var to_player: Vector2 = player.position - position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector2.RIGHT

	match state:
		State.EMERGE:
			velocity = Vector2.ZERO
			if _t >= EMERGE_TIME:
				_set_state(State.ROAM)
				main.spawn_burst(position, Color("7a5236"), 10, 100.0)
		State.ROAM:
			if aggro:
				velocity = dir * speed
				if absf(dir.x) > 0.2:
					_face = signf(dir.x)
				if dist < ATTACK_RANGE:
					_set_state(State.WINDUP)
					_lunge_dir = dir
			else:
				velocity = _wander(delta, speed)
		State.WINDUP:
			velocity = Vector2.ZERO
			if _t < WINDUP_TIME * 0.6:
				_lunge_dir = dir
			if _t >= WINDUP_TIME:
				_set_state(State.LUNGE)
				_lunge_hit_done = false
		State.LUNGE:
			velocity = _lunge_dir * LUNGE_SPEED
			if not _lunge_hit_done and dist < body_radius() + 9.0:
				_lunge_hit_done = true
				player.take_damage(damage, position)
			if _t >= LUNGE_TIME:
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity = Vector2.ZERO
			if _t >= RECOVER_TIME:
				_set_state(State.ROAM)
		State.HURT:
			velocity = Vector2.ZERO
			if _t >= HURT_TIME:
				_set_state(State.ROAM)
		State.DEAD:
			velocity = Vector2.ZERO
			if _t >= DEATH_TIME:
				queue_free()
	_move()


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


func _on_hurt(strong: bool) -> void:
	# 공격 준비·돌진 중에는 약한 공격에 끊기지 않아요 (마무리 3타는 끊어요)
	# → 공격만 연타해서는 못 이기고, 빨간 !가 보이면 회피하거나 3타로 끊어야 해요
	if not strong and (state == State.WINDUP or state == State.LUNGE):
		return
	_set_state(State.HURT)


func _die(dir: Vector2) -> void:
	super._die(dir)
	_set_state(State.DEAD)


const SPR = preload("res://assets/sprites/mole.png")


func _draw() -> void:
	if state == State.EMERGE:
		var p := _t / EMERGE_TIME
		var k := minf(p * 1.5, 1.0)
		var wobble := sin(_anim * 40.0)
		_oval(Vector2(wobble, 0), 9.0 * k, 4.5 * k, Color("5a3d28"))
		_oval(Vector2(wobble, -1), 6.0 * k, 3.0 * k, Color("7a5236"))
		if p > 0.7:
			_oval(Vector2(0, -3), 4.0, 4.0, Color("4a352c"))
			draw_circle(Vector2(3, -4), 1.6, Color("ff9eb0"))
		return

	var alpha := 1.0 - _t / DEATH_TIME if state == State.DEAD else 1.0
	_oval(Vector2.ZERO, 9.0, 4.5, Color(0, 0, 0, 0.35 * alpha))

	var shake := Vector2(randf_range(-1, 1), 0) if state == State.WINDUP else Vector2.ZERO
	var moving := velocity.length() > 5.0 and state == State.ROAM
	var bob := absf(sin(_anim * 12.0)) * -1.5 if moving else 0.0
	var squash := Vector2.ONE
	if state == State.WINDUP:
		squash = Vector2(1.15, 0.85)
	elif state == State.LUNGE:
		squash = Vector2(1.2, 0.9)
	draw_set_transform(shake + Vector2(0, bob), 0.0, Vector2(_face * squash.x, squash.y))

	if main.art_pixel:
		var frame := int(_anim * 8.0) % 2 if moving else 0
		var m := _mod(alpha)
		if state == State.WINDUP and _flash <= 0.0:
			m = Color(1, 1, 1, alpha).lerp(Color(1.8, 0.6, 0.5, alpha), _t / WINDUP_TIME)
		if state == State.DEAD:
			draw_set_transform(Vector2(0, -2), 0.0, Vector2(_face, -1.0))   # 뒤집혀 쓰러짐
			draw_texture_rect_region(SPR, Rect2(-11, -14, 22, 17), Rect2(0, 0, 22, 17), m)
		else:
			draw_texture_rect_region(SPR, Rect2(-11, -16, 22, 17), Rect2(frame * 22, 0, 22, 17), m)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if state == State.WINDUP:
			draw_rect(Rect2(-1.5, -26, 3, 7), Color("ff4030"))
			draw_rect(Rect2(-1.5, -17, 3, 3), Color("ff4030"))
		_draw_status(-24.0, 16.0)
		return

	var body_col := Color("4a352c")
	if state == State.WINDUP:
		body_col = body_col.lerp(Color("b04030"), _t / WINDUP_TIME * 0.7)
	_oval(Vector2(0, -7), 9.5, 8.0, Color(0.1, 0.06, 0.04, alpha))
	_oval(Vector2(0, -7), 8.5, 7.0, _c(body_col, alpha))
	_oval(Vector2(2, -5), 5.0, 4.0, _c(Color("8a6a55"), alpha))
	draw_circle(Vector2(7.5, -8), 2.3, _c(Color("ff9eb0"), alpha))
	if state == State.DEAD:
		draw_line(Vector2(3, -12), Vector2(5, -10), Color(0, 0, 0, alpha), 1.0)
		draw_line(Vector2(5, -12), Vector2(3, -10), Color(0, 0, 0, alpha), 1.0)
	else:
		draw_rect(Rect2(3.5, -11.5, 1.5, 1.5), Color(0, 0, 0, alpha))
	draw_rect(Rect2(5, -2, 3, 2), _c(Color("e8d8c0"), alpha))
	draw_rect(Rect2(-4, -1, 3, 2), _c(Color("e8d8c0"), alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if state == State.WINDUP:
		draw_rect(Rect2(-1.5, -24, 3, 7), Color("ff4030"))
		draw_rect(Rect2(-1.5, -15, 3, 3), Color("ff4030"))
	_draw_status(-22.0, 16.0)
