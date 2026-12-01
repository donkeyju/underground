extends CharacterBody2D
## 새끼 두더지(몬스터) 스크립트예요.
## 행동 순서: 땅에서 솟아오름 → 플레이어 쫓아감 → 가까우면 공격 준비(!) → 돌진 → 숨 고르기 → 다시 쫓아감
## 공격 준비 동작이 눈에 보이게 해서, 플레이어가 보고 회피할 수 있게 했어요.

enum State { EMERGE, CHASE, WINDUP, LUNGE, RECOVER, HURT, DEAD }

# ───────── 조절 수치 ─────────
const EMERGE_TIME := 0.8     # 땅에서 나오는 시간 (이때는 무적)
const WINDUP_TIME := 0.5     # 공격 준비 시간 (빨간 ! 표시)
const LUNGE_TIME := 0.25     # 돌진 시간
const LUNGE_SPEED := 230.0
const RECOVER_TIME := 0.55   # 돌진 후 빈틈 (이때 때리면 좋아요)
const HURT_TIME := 0.18      # 맞고 움찔하는 시간
const ATTACK_RANGE := 46.0   # 이 거리 안에 들어오면 공격 준비 시작
const DEATH_TIME := 0.35

# ───────── main.gd가 넣어주는 값 ─────────
var main
var player
var arena: Rect2
var big := false   # 큰 두더지인지

var max_hp := 30
var hp := 30
var speed := 55.0
var damage := 8
var size_scale := 1.0

var state := State.EMERGE
var _t := 0.0
var _lunge_dir := Vector2.RIGHT
var _lunge_hit_done := false
var _knock := Vector2.ZERO
var _flash := 0.0
var _anim := 0.0
var _face := 1.0


func _ready() -> void:
	add_to_group("enemies")
	_anim = randf() * 10.0
	if big:
		max_hp = 90
		speed = 38.0
		damage = 16
		size_scale = 1.6
	else:
		speed = randf_range(48.0, 62.0)
	hp = max_hp
	# 충돌: 두더지끼리는 서로 밀어내지만, 플레이어와는 겹칠 수 있어요
	collision_layer = 2
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = body_radius()
	shape.shape = circle
	add_child(shape)
	main.spawn_burst(position, Color("7a5236"), 8, 70.0)


func body_radius() -> float:
	return 7.0 * size_scale


func can_be_hit() -> bool:
	return state != State.EMERGE and state != State.DEAD


func _physics_process(delta: float) -> void:
	_anim += delta
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)

	var to_player: Vector2 = player.position - position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector2.RIGHT
	var player_alive: bool = player.hp > 0

	match state:
		State.EMERGE:
			velocity = Vector2.ZERO
			if _t >= EMERGE_TIME:
				_set_state(State.CHASE)
				main.spawn_burst(position, Color("7a5236"), 10, 100.0)

		State.CHASE:
			velocity = dir * speed if player_alive else Vector2.ZERO
			if absf(dir.x) > 0.2:
				_face = signf(dir.x)
			if player_alive and dist < ATTACK_RANGE * (1.2 if big else 1.0):
				_set_state(State.WINDUP)
				_lunge_dir = dir

		State.WINDUP:
			velocity = Vector2.ZERO
			# 준비 동작 앞부분에서는 플레이어를 계속 조준, 뒷부분에서 방향 고정
			if _t < WINDUP_TIME * 0.6:
				_lunge_dir = dir
			if _t >= WINDUP_TIME:
				_set_state(State.LUNGE)
				_lunge_hit_done = false

		State.LUNGE:
			velocity = _lunge_dir * LUNGE_SPEED * (0.8 if big else 1.0)
			if not _lunge_hit_done and dist < body_radius() + 9.0:
				_lunge_hit_done = true
				player.take_damage(damage, position)
			if _t >= LUNGE_TIME:
				_set_state(State.RECOVER)

		State.RECOVER:
			velocity = Vector2.ZERO
			if _t >= RECOVER_TIME:
				_set_state(State.CHASE)

		State.HURT:
			velocity = Vector2.ZERO
			if _t >= HURT_TIME:
				_set_state(State.CHASE)

		State.DEAD:
			velocity = Vector2.ZERO
			if _t >= DEATH_TIME:
				queue_free()

	velocity += _knock
	move_and_slide()
	position = position.clamp(arena.position + Vector2(12, 12), arena.end - Vector2(12, 12))
	queue_redraw()


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


## 플레이어에게 맞았을 때 불려요
func take_hit(dmg: int, dir: Vector2, knock: float, strong: bool) -> void:
	if not can_be_hit():
		return
	hp -= dmg
	_flash = 0.1
	main.spawn_damage_number(position, dmg, strong, Color("ffe08a") if strong else Color.WHITE)
	main.spawn_burst(position + Vector2(0, -8), Color("7a5236"), 10 if strong else 5, 110.0)
	# 큰 두더지는 잘 안 밀려요 (묵직함)
	_knock = dir * knock * (0.35 if big else 1.0)
	if hp <= 0:
		_die(dir)
	elif not (big and (state == State.WINDUP or state == State.LUNGE)):
		# 작은 두더지는 맞으면 하던 행동이 끊겨요. 큰 두더지는 공격 중엔 안 끊겨요.
		_set_state(State.HURT)


func _die(dir: Vector2) -> void:
	_set_state(State.DEAD)
	remove_from_group("enemies")
	_knock = dir * 200.0
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	main.spawn_burst(position + Vector2(0, -6), Color("9a7050"), 16, 150.0)
	main.on_enemy_killed()


# ───────── 그리기 (임시 그림) ─────────

func _draw() -> void:
	var s := size_scale

	if state == State.EMERGE:
		# 흙더미가 부풀어 오르다가 두더지 머리가 쏙
		var p := _t / EMERGE_TIME
		var wobble := sin(_anim * 40.0) * 1.0
		_oval(Vector2(wobble, 0), 9.0 * s * minf(p * 1.5, 1.0), 4.5 * s * minf(p * 1.5, 1.0), Color("5a3d28"))
		_oval(Vector2(wobble, -1), 6.0 * s * minf(p * 1.5, 1.0), 3.0 * s * minf(p * 1.5, 1.0), Color("7a5236"))
		if p > 0.7:
			_oval(Vector2(0, -3 * s), 4.0 * s, 4.0 * s, Color("5a4033"))
			draw_circle(Vector2(3 * s, -4 * s), 1.6 * s, Color("ff9eb0"))
		return

	var alpha := 1.0
	if state == State.DEAD:
		alpha = 1.0 - _t / DEATH_TIME

	# 그림자
	_oval(Vector2.ZERO, 9.0 * s, 4.5 * s, Color(0, 0, 0, 0.35 * alpha))

	var shake := Vector2.ZERO
	if state == State.WINDUP:
		shake = Vector2(randf_range(-1, 1), 0)
	var bob := absf(sin(_anim * 12.0)) * -1.5 if state == State.CHASE else 0.0
	var squash := Vector2.ONE
	if state == State.WINDUP:
		squash = Vector2(1.15, 0.85)   # 웅크리기
	elif state == State.LUNGE:
		squash = Vector2(1.2, 0.9)

	draw_set_transform(shake + Vector2(0, bob), 0.0, Vector2(_face * s * squash.x, s * squash.y))

	var body_col := Color("4a352c")
	if state == State.WINDUP:
		body_col = body_col.lerp(Color("b04030"), _t / WINDUP_TIME * 0.7)
	body_col = _c(body_col, alpha)

	if big:
		# 큰 두더지: 등에 고철 조각을 붙이고 다녀요
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -12), Vector2(-3, -17), Vector2(1, -12)]), _c(Color("8a8f98"), alpha))
		draw_rect(Rect2(-4, -16, 5, 3), _c(Color("6d7078"), alpha))

	_oval(Vector2(0, -7), 9.5, 8.0, Color(0.1, 0.06, 0.04, alpha))  # 외곽선 (바닥과 구분되게)
	_oval(Vector2(0, -7), 8.5, 7.0, body_col)                       # 몸
	_oval(Vector2(2, -5), 5.0, 4.0, _c(Color("8a6a55"), alpha))     # 배
	draw_circle(Vector2(7.5, -8), 2.3, _c(Color("ff9eb0"), alpha))  # 코
	# 눈 (죽으면 X)
	if state == State.DEAD:
		draw_line(Vector2(3, -12), Vector2(5, -10), Color(0, 0, 0, alpha), 1.0)
		draw_line(Vector2(5, -12), Vector2(3, -10), Color(0, 0, 0, alpha), 1.0)
	else:
		draw_rect(Rect2(3.5, -11.5, 1.5, 1.5), Color(0, 0, 0, alpha))
	# 발톱
	draw_rect(Rect2(5, -2, 3, 2), _c(Color("e8d8c0"), alpha))
	draw_rect(Rect2(-4, -1, 3, 2), _c(Color("e8d8c0"), alpha))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 공격 준비 경고 표시
	if state == State.WINDUP:
		var top := -22.0 * s
		draw_rect(Rect2(-1.5, top, 3, 7), Color("ff4030"))
		draw_rect(Rect2(-1.5, top + 9, 3, 3), Color("ff4030"))

	# 체력바 (맞은 적 있을 때만)
	if hp < max_hp and state != State.DEAD:
		var w := 16.0 * s
		var y := -20.0 * s - 6.0
		draw_rect(Rect2(-w / 2, y, w, 2), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2, y, w * float(hp) / max_hp, 2), Color("e05040"))


func _c(col: Color, alpha: float) -> Color:
	var out := Color.WHITE if _flash > 0.0 else col
	out.a *= alpha
	return out


## 타원 그리기 (점 16개로 만든 다각형)
func _oval(center: Vector2, rx: float, ry: float, color: Color) -> void:
	if rx <= 0.1 or ry <= 0.1:
		return
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
