extends Node2D
## 이야기와 관련된 '특별한 것'들을 그려요. (prop.gd는 한 번만 그리는 평범한 지형물, 이건 상태에 따라 바뀌는 것)
##   workshop  : 버려진 공방 (마을 작업대가 봉인되면 누군가 불을 켜 둠)
##   crack     : 땅굴 균열 (무기 +1이면 뚫림)
##   rathole   : 쥐굴 입구 (도둑쥐를 쫓아가면 드러남)
##   sunken    : 반쯤 묻힌 지붕 + 등불로만 보이는 문
##   junk      : 쥐굴의 잡동사니 더미
##   interior / heightmarks / table / musicbox : 가라앉은 집 안
## (그림은 임시 도형. 나중에 픽셀아트로 교체할 자리)

const Sfx = preload("res://scripts/sfx.gd")
const LAYER_OBSTACLE := 4

var main
var t := ""
var size := Vector2.ZERO
var hidden_flag := ""       # 등불로 찾아야 하는 것이면 그 표시 이름
var big := false
var _t := 0.0
var _anim := false          # 매 프레임 다시 그려야 하는지
var _playing := 0.0         # 오르골이 울리는 남은 시간
var _was_lit := false


func _ready() -> void:
	match t:
		"workshop":
			_add_rect_collision(Rect2(-size.x / 2, -size.y, size.x, size.y))
		"sunken":
			_add_rect_collision(Rect2(-36, -50, 72, 40))
			_anim = true
		"crack", "rathole", "interior", "heightmarks":
			z_index = -1   # 바닥·벽에 붙은 것: 캐릭터보다 항상 뒤
			_anim = t == "crack"
		"junk":
			_add_circle_collision(26.0 if big else 17.0)
			_anim = true
		"table":
			_add_rect_collision(Rect2(-26, -14, 52, 14))
		"musicbox":
			z_index = 1    # 식탁 위에 올려둔 것
			_anim = true
	main.state.changed.connect(queue_redraw)


func _process(delta: float) -> void:
	_t += delta
	if t == "musicbox":
		_update_musicbox(delta)
	if _anim:
		queue_redraw()


# ───────── 오르골: 등불 빛이 닿으면 자장가가 울려요 (늘 같은 소절에서 멈춤) ─────────

func _update_musicbox(delta: float) -> void:
	_playing = maxf(_playing - delta, 0.0)
	var lit: bool = main.is_lit(global_position)
	if lit and not _was_lit and _playing <= 0.0:
		_playing = main.play_lullaby()
	_was_lit = lit


# ───────── 그리기 ─────────

func _draw() -> void:
	match t:
		"workshop": _workshop()
		"crack": _crack()
		"rathole": _rathole()
		"sunken": _sunken()
		"junk": _junk()
		"interior": _interior()
		"heightmarks": _heightmarks()
		"table": _table()
		"musicbox": _musicbox()


func _workshop() -> void:
	var lit: bool = main.state.flag("smith_sealed")
	var w := size.x
	var d := size.y
	var stone := Color("6a625a")
	_oval(Vector2(0, 0), w / 2 + 6, 8, Color(0, 0, 0, 0.3))
	# 무너진 돌벽 (앞벽은 들쭉날쭉)
	var wall_h := 30.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-w / 2, 0), Vector2(w / 2, 0), Vector2(w / 2, -wall_h + 8), Vector2(w / 2 - 20, -wall_h),
		Vector2(w / 6, -wall_h + 4), Vector2(0, -wall_h + 12), Vector2(-w / 4, -wall_h - 2), Vector2(-w / 2, -wall_h + 6)]), stone)
	for i in 6:
		var y := -6.0 - i * 5.0
		draw_line(Vector2(-w / 2, y), Vector2(w / 2 - (i * 7), y), stone.darkened(0.2), 1.0)
	# 안쪽 뒷벽 + 내려앉은 지붕 들보
	draw_rect(Rect2(-w / 2 + 6, -wall_h - d + 6, w - 12, d - 4), Color("3e3631"))
	draw_line(Vector2(-w / 2 + 10, -wall_h - d + 4), Vector2(w / 2 - 30, -wall_h - 6), Color("5a3d28"), 4.0)
	draw_line(Vector2(-w / 4, -wall_h - d + 2), Vector2(w / 2 - 6, -wall_h - d + 30), Color("4e3422"), 3.0)
	# 옛 등불 틀 (안쪽 벽)
	var fx := w / 2 - 34
	var fy := -wall_h - d + 22
	draw_rect(Rect2(fx - 6, fy - 10, 12, 16), Color("2a2420"))
	draw_rect(Rect2(fx - 6, fy - 10, 12, 16), Color("8a7a60"), false, 1.0)
	# 문 자리 (뚫린 입구)
	draw_rect(Rect2(-14, -22, 20, 22), Color("1e1814"))
	if lit:
		# 누군가 켜 둔 불: 입구 안쪽이 따뜻하게 빛나고, 등불 틀에 불이 들어옴
		var f := 0.75 + 0.12 * sin(_t * 7.0) + 0.06 * sin(_t * 13.0)
		draw_rect(Rect2(-12, -20, 16, 20), Color(1.0, 0.7, 0.35, 0.55 * f))
		draw_circle(Vector2(fx, fy - 2), 9.0, Color(1.0, 0.8, 0.45, 0.25 * f))
		draw_circle(Vector2(fx, fy - 2), 3.0, Color(1.0, 0.9, 0.6, f))
		_anim = true
	# 앞마당 작업대 (오른쪽 앞)
	draw_rect(Rect2(14, 2, 40, 10), Color("4a3422"))
	draw_rect(Rect2(14, -2, 40, 5), Color("6a4a30"))
	if lit:
		# 할머니의 공구 꾸러미 (말아 둔 가죽)
		draw_rect(Rect2(24, -7, 18, 5), Color("8a5a3a"))
		draw_line(Vector2(28, -7), Vector2(28, -2), Color("3a2418"), 1.0)
		draw_line(Vector2(38, -7), Vector2(38, -2), Color("3a2418"), 1.0)
		draw_rect(Rect2(42, -9, 2, 7), Color("9aa0a8"))
	else:
		# 먼지 쌓인 빈 작업대
		draw_rect(Rect2(20, -4, 10, 2), Color("7a6a58"))


func _crack() -> void:
	var open: bool = main.state.weapon_level >= 1
	var pulse := 0.5 + 0.5 * sin(_t * 2.2)
	var glow := Color(0.35, 0.95, 0.85, 0.12 + 0.1 * pulse)
	_oval(Vector2(0, -2), 46, 18, glow)
	var pts := PackedVector2Array([
		Vector2(-34, -4), Vector2(-20, -9), Vector2(-12, -3), Vector2(-2, -12), Vector2(8, -5),
		Vector2(20, -10), Vector2(34, -2), Vector2(18, 2), Vector2(6, 7), Vector2(-6, 3), Vector2(-18, 8)])
	if open:
		# 뚫린 균열: 아래로 내려가는 어두운 구멍 + 새어 나오는 빛
		draw_colored_polygon(pts, Color("0c0a08"))
		_oval(Vector2(0, -1), 18, 6, Color(0.35, 0.95, 0.85, 0.25 + 0.15 * pulse))
		for k in 4:
			var x := -24.0 + k * 16.0
			draw_line(Vector2(x, -2), Vector2(x + 2, -14 - 6 * pulse), Color(0.4, 1.0, 0.9, 0.2), 2.0)
	else:
		# 단단한 균열: 가는 금 사이로 빛만 샌다
		draw_polyline(PackedVector2Array([Vector2(-34, -4), Vector2(-20, -6), Vector2(-12, -2), Vector2(-2, -8), Vector2(8, -3), Vector2(20, -7), Vector2(34, -2)]), Color("1a1410"), 3.0)
		draw_polyline(PackedVector2Array([Vector2(-34, -4), Vector2(-20, -6), Vector2(-12, -2), Vector2(-2, -8), Vector2(8, -3), Vector2(20, -7), Vector2(34, -2)]), Color(0.4, 1.0, 0.9, 0.35 + 0.3 * pulse), 1.0)
		draw_line(Vector2(-12, -2), Vector2(-16, 6), Color("1a1410"), 2.0)
		draw_line(Vector2(8, -3), Vector2(12, 5), Color("1a1410"), 2.0)


func _rathole() -> void:
	if not main.state.flag("rat_hole"):
		return
	_oval(Vector2(0, 0), 13, 6, Color("2a1c12"))
	_oval(Vector2(0, 1), 9, 4, Color("0c0806"))
	for k in 3:   # 긁힌 자국
		draw_line(Vector2(-14 + k * 4, 6), Vector2(-10 + k * 4, 10), Color("3a2a1e"), 1.0)


func _sunken() -> void:
	# 반쯤 묻힌 지붕: 헤드램프·햇빛으로는 그냥 흙더미 + 기와 끝
	_oval(Vector2(0, -26), 44, 24, Color("5a4030"))
	_oval(Vector2(0, -30), 38, 18, Color("664a36"))
	draw_colored_polygon(PackedVector2Array([Vector2(-30, -40), Vector2(30, -40), Vector2(22, -50), Vector2(-22, -50)]), Color("6a3a30"))
	for i in 3:
		draw_line(Vector2(-28 + i * 3, -42 - i * 3), Vector2(28 - i * 3, -42 - i * 3), Color("4a2a22"), 1.0)
	_oval(Vector2(-18, -12), 14, 6, Color("5a4030"))
	_oval(Vector2(20, -10), 12, 5, Color("5a4030"))
	# 숨은 문: 등불로 비춘 만큼만 보여요 (한 번 찾으면 계속 보임)
	var a: float = main.reveal_amount(hidden_flag)
	if a <= 0.01:
		return
	var teal := Color(0.4, 1.0, 0.9)
	draw_rect(Rect2(-10, -24, 20, 22), Color(0.05, 0.04, 0.03, a))
	draw_rect(Rect2(-10, -24, 20, 22), Color(teal, 0.8 * a), false, 1.0)
	draw_line(Vector2(-10, -24), Vector2(0, -30), Color(teal, 0.6 * a), 1.0)
	draw_line(Vector2(10, -24), Vector2(0, -30), Color(teal, 0.6 * a), 1.0)
	_oval(Vector2(0, -2), 16, 4, Color(teal, 0.15 * a * (0.7 + 0.3 * sin(_t * 2.0))))


func _junk() -> void:
	var s := 1.5 if big else 1.0
	_oval(Vector2(0, 0), 24 * s, 9 * s, Color(0, 0, 0, 0.3))
	var cols := [Color("8a8f98"), Color("6b5a48"), Color("a08a5a"), Color("5a6a70"), Color("7a6a60")]
	for i in 9:
		var a := TAU * i / 9.0
		var p := Vector2(cos(a) * 12 * s, -8 * s + sin(a) * 6 * s - (i % 3) * 3 * s)
		draw_rect(Rect2(p - Vector2(5, 4) * s, Vector2(10, 7) * s), cols[i % cols.size()])
	_oval(Vector2(0, -14 * s), 10 * s, 7 * s, Color("7a6a58"))
	# 반짝이는 톱니·단추
	for i in 5:
		var p := Vector2(sin(i * 2.3) * 14 * s, -10 * s - cos(i * 1.7) * 7 * s)
		var tw := maxf(0.0, sin(_t * 3.0 + i * 1.9))
		draw_circle(p, 2.0 * s, Color("e0c050"))
		if tw > 0.7:
			draw_line(p - Vector2(4, 0), p + Vector2(4, 0), Color(1, 1, 0.8, tw), 1.0)
			draw_line(p - Vector2(0, 4), p + Vector2(0, 4), Color(1, 1, 0.8, tw), 1.0)


func _interior() -> void:
	var sz: Vector2 = main.bounds.size
	# 뒷벽 (판자)
	draw_rect(Rect2(0, 0, sz.x, 92), Color("4a3a30"))
	for i in int(sz.x / 18):
		draw_line(Vector2(i * 18, 26), Vector2(i * 18, 92), Color("3a2c24"), 1.0)
	draw_rect(Rect2(0, 88, sz.x, 6), Color("2e241e"))
	# 닫힌 덧창
	draw_rect(Rect2(318, 36, 40, 28), Color("3a2a20"))
	draw_line(Vector2(338, 36), Vector2(338, 64), Color("2a1e16"), 2.0)
	# 바닥 널
	for i in int((sz.y - 94) / 14):
		draw_line(Vector2(0, 100 + i * 14), Vector2(sz.x, 100 + i * 14), Color(0, 0, 0, 0.12), 1.0)
	# 먼지 (발자국 없음)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		draw_circle(Vector2(rng.randf_range(10, sz.x - 10), rng.randf_range(100, sz.y - 10)), rng.randf_range(0.6, 1.4), Color(0.8, 0.75, 0.65, 0.12))


func _heightmarks() -> void:
	# 뒷벽의 문틀. 두 아이의 키 눈금이 나란히 새겨져 있고, 이름 자리는 긁혀 있다
	var wood := Color("6a4e38")
	draw_rect(Rect2(-20, -70, 4, 70), wood)
	draw_rect(Rect2(16, -70, 4, 70), wood)
	draw_rect(Rect2(-20, -74, 40, 5), wood)
	draw_rect(Rect2(-16, -69, 32, 69), Color("241c16"))
	var mark := Color("d8c8a8")
	for k in 6:   # 왼쪽 기둥 눈금
		var y := -10.0 - k * 9.0
		draw_line(Vector2(-20, y), Vector2(-15, y), mark, 1.0)
	for k in 6:   # 오른쪽 기둥 눈금 (거의 같은 높이)
		var y := -11.0 - k * 9.0
		draw_line(Vector2(15, y), Vector2(20, y), mark, 1.0)
	for x in [-18.0, 18.0]:   # 긁혀서 지워진 이름 자리
		for j in 3:
			draw_line(Vector2(x - 2, -64 + j * 2), Vector2(x + 2, -62 + j * 2), Color("8a7a60"), 1.0)


func _table() -> void:
	_oval(Vector2(0, 0), 30, 7, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-24, -10, 3, 10), Color("4a3422"))
	draw_rect(Rect2(21, -10, 3, 10), Color("4a3422"))
	draw_rect(Rect2(-28, -22, 56, 14), Color("6a4a30"))
	draw_rect(Rect2(-28, -10, 56, 3), Color("4a3422"))


func _musicbox() -> void:
	var playing := _playing > 0.0
	draw_rect(Rect2(-7, -8, 14, 8), Color("5a3a2a"))
	draw_rect(Rect2(-7, -8, 14, 2), Color("8a6a40"))
	if playing:
		# 열린 뚜껑 + 떠오르는 청록 음표
		draw_line(Vector2(-7, -8), Vector2(-9, -18), Color("6a4a30"), 2.0)
		for k in 3:
			var ph := fmod(_t * 0.6 + k / 3.0, 1.0)
			var p := Vector2(sin(ph * 6.0 + k) * 6.0, -12 - ph * 26.0)
			var a := (1.0 - ph) * 0.9
			draw_circle(p, 1.6, Color(0.45, 1.0, 0.9, a))
			draw_line(p + Vector2(1.4, 0), p + Vector2(1.4, -5), Color(0.45, 1.0, 0.9, a), 1.0)
	else:
		draw_rect(Rect2(-7, -10, 14, 2), Color("6a4a30"))


# ───────── 도우미 ─────────

func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _add_rect_collision(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER_OBSTACLE
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	body.add_child(cs)
	add_child(body)


func _add_circle_collision(radius: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER_OBSTACLE
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	cs.shape = shape
	cs.position = Vector2(0, -4)
	body.add_child(cs)
	add_child(body)
