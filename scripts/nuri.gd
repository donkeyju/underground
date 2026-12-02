extends Node2D
## 누리: 우물에서 올라온 아이. 주인공 뒤를 따라다녀요.
## - 고대어와 몸짓으로만 말해요 (대사는 dialogue.gd로)
## - 숨은 것 근처에 가면 잠깐 멈춰서 그쪽을 바라봐요 (히든맵 힌트)
## - lead_to가 정해지면 앞장서서 그곳으로 가고, 주인공을 돌아보며 기다려요
## (그림은 임시 도형. 나중에 픽셀아트로 교체할 자리)

var main
var lead_to = null        # 앞장서 갈 곳 (없으면 null)
var hold := false         # true면 제자리 (장면 중 감독이 직접 움직일 때)
var alert := false        # 머리 위 '!'
var point_dir := Vector2.ZERO   # 가리키는 방향 (0이면 안 가리킴)
var alpha := 1.0

var _face := 1.0
var _t := 0.0
var _vel := Vector2.ZERO
var _look_t := 0.0        # 숨은 것을 바라보는 남은 시간
var _look_pos := Vector2.ZERO
var _looked := {}         # 이미 바라본 숨은 것 (한 번만)

const SPEED := 120.0


func _process(delta: float) -> void:
	_t += delta
	var p = main.player
	var target: Vector2 = position
	if not hold:
		_look_t = maxf(_look_t - delta, 0.0)
		_check_hidden()
		if _look_t > 0.0:
			target = position
			_face = signf(_look_pos.x - position.x) if absf(_look_pos.x - position.x) > 2.0 else _face
		elif lead_to != null:
			# 앞장서기: 목적지까지 가되, 주인공과 너무 멀어지면 기다려요
			if position.distance_to(p.position) < 150.0:
				target = lead_to
		else:
			# 주인공 뒤쪽 조금 떨어진 곳
			var back: Vector2 = -p.facing.normalized() if p.facing.length() > 0.1 else Vector2.LEFT
			target = p.position + back * 20.0 + Vector2(0, 2)
		var to := target - position
		var want := Vector2.ZERO
		if to.length() > 6.0:
			want = to.normalized() * minf(SPEED, to.length() * 4.0)
		_vel = _vel.lerp(want, clampf(8.0 * delta, 0.0, 1.0))
		position += _vel * delta
		if absf(_vel.x) > 8.0:
			_face = signf(_vel.x)
		elif lead_to != null and _vel.length() < 5.0:
			_face = signf(p.position.x - position.x) if absf(p.position.x - position.x) > 2.0 else _face
		# 너무 멀어지면(맵 이동 직후 등) 옆으로 붙기
		if position.distance_to(p.position) > 260.0 and lead_to == null:
			position = p.position + Vector2(-16, 2)
	queue_redraw()


## 숨은 것(아직 못 찾은 것) 근처면 잠깐 멈춰서 바라봐요
func _check_hidden() -> void:
	for h in main._hidden:
		if main.state.flag(h["flag"]) or _looked.has(h["flag"]):
			continue
		if main.player.position.distance_to(h["pos"]) < 140.0:
			_looked[h["flag"]] = true
			_look_t = 2.2
			_look_pos = h["pos"]
			return


func _draw() -> void:
	var a := alpha
	var bob := sin(_t * 3.0) * 0.6 if _vel.length() < 5.0 else absf(sin(_t * 14.0)) * -1.2
	draw_set_transform(Vector2(0, 0.5), 0.0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.3 * a))
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(_face, 1.0))
	# 몸 (낡은 망토)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3, -12), Vector2(-3, -12)]), Color(0.29, 0.33, 0.36, a))
	draw_rect(Rect2(-3, -1, 2, 1), Color(0.15, 0.12, 0.1, a))
	draw_rect(Rect2(1, -1, 2, 1), Color(0.15, 0.12, 0.1, a))
	# 두건
	draw_circle(Vector2(0, -16), 5.5, Color(0.24, 0.28, 0.3, a))
	draw_circle(Vector2(1, -15), 3.6, Color(0.85, 0.74, 0.62, a))   # 얼굴
	draw_rect(Rect2(2, -16, 1, 1), Color(0.1, 0.1, 0.1, a))
	# 이마의 문양 (청록빛)
	var glow := 0.6 + 0.4 * sin(_t * 2.4)
	draw_circle(Vector2(1, -18.5), 2.6, Color(0.45, 1.0, 0.9, 0.18 * glow * a))
	draw_rect(Rect2(0.3, -19.5, 1.6, 1.6), Color(0.45, 1.0, 0.9, glow * a))
	# 가리키기
	if point_dir != Vector2.ZERO:
		var d := Vector2(point_dir.x * _face, point_dir.y).normalized()
		draw_line(Vector2(2, -8), Vector2(2, -8) + d * 8.0, Color(0.85, 0.74, 0.62, a), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if alert or _look_t > 0.0:
		var y := -30.0 + sin(_t * 6.0) * 1.0
		draw_rect(Rect2(-1, y - 6, 2, 5), Color(0.45, 1.0, 0.9, a))
		draw_rect(Rect2(-1, y, 2, 2), Color(0.45, 1.0, 0.9, a))
