extends Node2D
## 이야기와 관련된 '특별한 것'들을 그려요. (prop.gd는 한 번만 그리는 평범한 지형물, 이건 상태에 따라 바뀌는 것)
##   workshop  : 버려진 공방 (마을 작업대가 봉인되면 누군가 불을 켜 둠)
##   crack     : 땅굴 균열 (무기 +1이면 뚫림)
##   rathole   : 쥐굴 입구 (도둑쥐를 쫓아가면 드러남)
##   sunken    : 반쯤 묻힌 지붕 + 등불로만 보이는 문
##   junk      : 쥐굴의 잡동사니 더미
##   interior / heightmarks / table / musicbox : 가라앉은 집 안
##   (이야기) wellglow 우물 빛 / wellseal 봉쇄 줄 / castle 성벽 / herbs 약초밭 / watch 회중시계 / stone 비석
##           chasm 끊긴 철로 / oldbot 잊힌 경비봇 / record 기록 사본 / crystal 기억 결정 / deephole 아래로 가는 굴
##           letter 빈 편지 / silhouette 성벽 위 가면 쓴 그림자
## (그림은 임시 도형. 나중에 픽셀아트로 교체할 자리)

const Sfx = preload("res://scripts/sfx.gd")
const LAYER_OBSTACLE := 4

var main
var t := ""
var size := Vector2.ZERO
var hidden_flag := ""       # 등불로 찾아야 하는 것이면 그 표시 이름
var big := false
var sid := ""               # 같은 종류가 여러 개일 때 구분 (비석 1·2·3 등)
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
		"wellglow", "castle", "herbs", "watch", "record", "letter":
			z_index = -1
			_anim = true
		"wellseal":
			_anim = false
		"stone":
			_add_circle_collision(8.0)
			_anim = true
		"chasm":
			z_index = -1
			_add_rect_collision(Rect2(-70, 0, 140, main.bounds.size.y))
		"oldbot":
			_add_circle_collision(12.0)
			_anim = true
		"crystal", "silhouette":
			_anim = true
		"towngate":
			_add_rect_collision(Rect2(-40, -10, 14, 10))
			_add_rect_collision(Rect2(26, -10, 14, 10))
		"castlegate":
			_add_rect_collision(Rect2(-450, -60, 900, 60))
		"jars":
			_anim = true
		"board":
			pass
		"cradle", "rubbing", "drain", "ledger", "wellwall", "deepgate":
			z_index = -1
			_anim = t in ["drain", "deepgate", "ledger", "cradle", "wellwall"]
		"shelf":
			z_index = -1
		"desk":
			_add_rect_collision(Rect2(-30, -14, 60, 14))
		"warehouse":
			_add_rect_collision(Rect2(-size.x / 2, -size.y, size.x, size.y))
			_anim = true
		"grave":
			_add_rect_collision(Rect2(-7, -6, 14, 6))
			_anim = true
		"keepergrave":
			_add_rect_collision(Rect2(-9, -6, 18, 6))
			_anim = true
		"deephole":
			z_index = -1
			_add_rect_collision(Rect2(-30, -40, 50, 80))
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
		"wellglow": _wellglow()
		"wellseal": _wellseal()
		"castle": _castle()
		"herbs": _herbs()
		"watch": _watch()
		"stone": _stone()
		"chasm": _chasm()
		"oldbot": _oldbot()
		"record": _record()
		"crystal": _crystal()
		"deephole": _deephole()
		"letter": _letter()
		"silhouette": _silhouette()
		"towngate": _towngate()
		"jars": _jars()
		"board": _board()
		"cradle": _cradle()
		"rubbing": _rubbing()
		"castlegate": _castlegate()
		"drain": _drain()
		"shelf": _shelf()
		"desk": _desk()
		"ledger": _ledger()
		"warehouse": _warehouse()
		"grave": _grave()
		"keepergrave": _keepergrave()
		"wellwall": _wellwall()
		"deepgate": _deepgate()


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
	if not main.state.flag("stones_done"):
		# 비석을 다 찾기 전: 그냥 땅의 가는 금
		draw_polyline(PackedVector2Array([Vector2(-30, -4), Vector2(-14, -3), Vector2(-2, -7), Vector2(12, -3), Vector2(28, -2)]), Color(0.1, 0.08, 0.06, 0.6), 1.5)
		return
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


# ───────── 이야기 소품 ─────────

const TEAL := Color(0.45, 1.0, 0.9)


func _wellglow() -> void:
	var g: float = main.story.well_glow
	if g <= 0.01:
		return
	var f := g * (0.8 + 0.2 * sin(_t * 3.0))
	_oval(Vector2(0, -6), 26, 12, Color(TEAL, 0.25 * f))
	draw_rect(Rect2(-9, -90 * g, 18, 90 * g - 6), Color(TEAL, 0.12 * f))
	draw_rect(Rect2(-4, -90 * g, 8, 90 * g - 6), Color(TEAL, 0.18 * f))
	for k in 5:   # 떠오르는 빛 알갱이
		var ph := fmod(_t * 0.4 + k * 0.2, 1.0)
		draw_circle(Vector2(sin(k * 2.1 + _t) * 10.0, -10 - ph * 70.0 * g), 1.4, Color(TEAL, (1.0 - ph) * f))


func _wellseal() -> void:
	if not main.state.flag("proclamation") or main.state.flag("well_open"):
		return
	var rope := Color("c8a868")
	for p in [Vector2(-28, 4), Vector2(28, 4), Vector2(-28, -26), Vector2(28, -26)]:
		draw_rect(Rect2(p + Vector2(-1.5, -14), Vector2(3, 14)), Color("5a3d28"))
	draw_line(Vector2(-28, -8), Vector2(28, -8), rope, 1.5)
	draw_line(Vector2(-28, -8), Vector2(-28, -38), rope, 1.0)
	draw_line(Vector2(28, -8), Vector2(28, -38), rope, 1.0)
	draw_line(Vector2(-28, -38), Vector2(28, -38), rope, 1.0)
	# 왕실 봉인 표
	draw_rect(Rect2(-5, -12, 10, 8), Color("e8dcc0"))
	draw_circle(Vector2(0, -8), 2.2, Color("a03030"))


func _castle() -> void:
	# 마을 북쪽 멀리 보이는 성벽 (배경)
	var stone := Color("4a4640")
	draw_rect(Rect2(-200, -34, 400, 34), stone)
	for i in 20:
		draw_rect(Rect2(-200 + i * 20, -42, 12, 8), stone)
	for i in 10:
		draw_line(Vector2(-200, -28 + i * 3), Vector2(200, -28 + i * 3), stone.darkened(0.15), 1.0)
	draw_rect(Rect2(-18, -60, 36, 60), stone.darkened(0.1))   # 망루
	draw_rect(Rect2(-6, -48, 12, 14), Color("1a1612"))


func _herbs() -> void:
	for i in 7:
		var p := Vector2(-22 + i * 7, sin(i * 1.7) * 5)
		draw_line(p, p + Vector2(-2, -8), Color("5a7a3a"), 1.5)
		draw_line(p, p + Vector2(2, -7), Color("6a8a42"), 1.5)
	if not main.state.flag("basket"):
		draw_rect(Rect2(14, -8, 12, 8), Color("9a7a48"))
		draw_arc(Vector2(20, -8), 5, PI, TAU, 8, Color("7a5a30"), 1.5)
		draw_circle(Vector2(18, -9), 1.5, Color("7aa050"))


func _watch() -> void:
	if main.state.flag("watch_done"):
		return
	var a: float = main.reveal_amount(hidden_flag)
	# 등불 전에도 아주 작게 반짝 (누리가 멈추는 이유)
	if fmod(_t, 2.0) < 0.15:
		draw_circle(Vector2(0, -2), 1.5, Color(1, 1, 0.8, 0.7))
	if a <= 0.01:
		return
	draw_circle(Vector2(0, -3), 5.0, Color("b89a50", a))
	draw_circle(Vector2(0, -3), 3.8, Color("f0e0b0", a))
	draw_line(Vector2(0, -3), Vector2(0, -6), Color("3a2a1a", a), 1.0)
	draw_line(Vector2(0, -3), Vector2(2, -3), Color("3a2a1a", a), 1.0)
	draw_circle(Vector2(0, -3), 8.0, Color(TEAL, 0.15 * a))


func _stone() -> void:
	var a: float = main.reveal_amount(hidden_flag)
	if a <= 0.01:
		return
	var done: bool = main.state.flag(sid)
	_oval(Vector2(0, 0), 12, 4, Color(0, 0, 0, 0.3 * a))
	draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(7, -24), Vector2(3, -28), Vector2(-4, -28), Vector2(-7, -24)]), Color(0.47, 0.45, 0.42, a))
	draw_line(Vector2(-7, -24), Vector2(7, -24), Color(0.35, 0.34, 0.32, a), 1.0)
	# 새겨진 고대어 ◇△ (찾으면 청록빛)
	var c := Color(TEAL, a) if done else Color(0.25, 0.24, 0.22, a)
	draw_polyline(PackedVector2Array([Vector2(-4, -17), Vector2(-2, -20), Vector2(0, -17), Vector2(-2, -14), Vector2(-4, -17)]), c, 1.2)
	draw_polyline(PackedVector2Array([Vector2(1, -14), Vector2(3.5, -20), Vector2(6, -14), Vector2(1, -14)]), c, 1.2)


func _chasm() -> void:
	var h: float = main.bounds.size.y
	draw_rect(Rect2(-70, 0, 140, h), Color("0c0907"))
	draw_rect(Rect2(-74, 0, 6, h), Color("2a1e16"))
	draw_rect(Rect2(68, 0, 6, h), Color("2a1e16"))
	# 끊긴 철로 끝 (휘어져 내려앉음)
	var y := 340.0
	draw_line(Vector2(-74, y - 8), Vector2(-60, y - 2), Color("7a6a60"), 3.0)
	draw_line(Vector2(-74, y + 7), Vector2(-62, y + 14), Color("7a6a60"), 3.0)
	draw_line(Vector2(74, y - 8), Vector2(62, y + 2), Color("7a6a60"), 3.0)
	draw_line(Vector2(74, y + 7), Vector2(64, y + 16), Color("7a6a60"), 3.0)
	if main.state.flag("cart_fixed"):
		# 고친 뒤: 건너질러 놓은 임시 레일 (광차만 지나갈 수 있음)
		draw_line(Vector2(-74, y - 8), Vector2(74, y - 8), Color("9a8a70"), 2.0)
		draw_line(Vector2(-74, y + 7), Vector2(74, y + 7), Color("9a8a70"), 2.0)
		for i in 7:
			draw_rect(Rect2(-66 + i * 20, y - 11, 5, 22), Color("4a3828"))


func _oldbot() -> void:
	_oval(Vector2(0, 0), 14, 5, Color(0, 0, 0, 0.3))
	var body := Color("6a6a62")
	draw_rect(Rect2(-10, -22, 20, 20), body)
	draw_rect(Rect2(-8, -30, 16, 9), body.darkened(0.1))
	draw_rect(Rect2(-5, -27, 10, 3), Color("2a1a14"))   # 꺼진 눈
	draw_rect(Rect2(-12, -2, 6, 3), body.darkened(0.3))
	draw_rect(Rect2(6, -2, 6, 3), body.darkened(0.3))
	for i in 4:   # 녹
		draw_circle(Vector2(-6 + i * 4, -12 + (i % 2) * 5), 1.5, Color("8a5a3a"))
	var a: float = main.reveal_amount(hidden_flag)
	if a > 0.01:
		# 등불로 비추면: 몸체에 우물과 같은 문양 (원 + 세 줄)
		draw_arc(Vector2(0, -12), 5, 0, TAU, 14, Color(TEAL, a), 1.2)
		for k in 3:
			draw_line(Vector2(-3 + k * 3, -9), Vector2(-3 + k * 3, -5), Color(TEAL, a), 1.0)


func _record() -> void:
	if main.state.flag("record_done"):
		return
	var a: float = main.reveal_amount(hidden_flag)
	if a <= 0.01:
		return
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -3), Vector2(5, -5), Vector2(7, 2), Vector2(-4, 4)]), Color(0.88, 0.84, 0.74, a))
	for i in 3:
		draw_line(Vector2(-3, -2 + i * 2), Vector2(4, -3 + i * 2), Color(0.3, 0.25, 0.2, a), 1.0)
	draw_circle(Vector2(0, 0), 9.0, Color(TEAL, 0.12 * a))


func _crystal() -> void:
	var pulse := 0.7 + 0.3 * sin(_t * 2.0)
	_oval(Vector2(0, 0), 26, 9, Color(TEAL, 0.18 * pulse))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-14, -18), Vector2(-4, -38), Vector2(6, -30), Vector2(12, -12), Vector2(8, 0)]), Color(0.3, 0.85, 0.8, 0.85))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -38), Vector2(6, -30), Vector2(0, -12), Vector2(-6, -16)]), Color(0.75, 1.0, 0.95, 0.7))
	draw_circle(Vector2(0, -18), 18.0 * pulse, Color(TEAL, 0.1))


func _deephole() -> void:
	_oval(Vector2(0, 0), 28, 40, Color("0a0706"))
	_oval(Vector2(0, 0), 20, 32, Color("000000"))
	_oval(Vector2(0, 6), 10, 16, Color(TEAL, 0.05 + 0.04 * sin(_t * 1.5)))


func _letter() -> void:
	if not main.state.flag("epilogue_start") or main.state.flag("letter_read"):
		return
	draw_rect(Rect2(-6, -4, 12, 8), Color("e8dcc0"))
	draw_line(Vector2(-6, -4), Vector2(0, 0), Color("b8ac90"), 1.0)
	draw_line(Vector2(6, -4), Vector2(0, 0), Color("b8ac90"), 1.0)
	# 반쪽이 깎인 두 개의 등불 문장
	draw_circle(Vector2(0, 1), 2.6, Color("4a3a6a"))
	draw_rect(Rect2(-1.6, -0.5, 1.2, 2.4), Color("c8b8e0"))
	draw_rect(Rect2(0.4, -0.5, 1.2, 1.2), Color("c8b8e0"))


func _silhouette() -> void:
	var a: float = main.story.silhouette_alpha
	if a <= 0.01:
		return
	var c := Color(0.08, 0.07, 0.1, a)
	draw_rect(Rect2(-4, -18, 8, 16), c)
	draw_circle(Vector2(0, -22), 4.0, c)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -2), Vector2(6, -2), Vector2(9, 2), Vector2(-9, 2)]), c)   # 망토 자락
	draw_circle(Vector2(0, -22), 2.6, Color(0.92, 0.9, 0.86, a))    # 흰 가면
	draw_rect(Rect2(-1.6, -23, 1, 1), Color(0, 0, 0, a))
	draw_rect(Rect2(0.6, -23, 1, 1), Color(0, 0, 0, a))


# ───────── 1층 확장 소품 ─────────

func _jars() -> void:
	# 모리 가게 진열대의 병들. 등불 빛 안에서 몇 개만 청록으로 빛나요 (누가 아직 기억하는 물건)
	draw_rect(Rect2(-24, -16, 48, 4), Color("5a4430"))
	draw_rect(Rect2(-22, -12, 3, 12), Color("4a3422"))
	draw_rect(Rect2(19, -12, 3, 12), Color("4a3422"))
	var lit: float = maxf(main.story.jars_lit, 1.0 if main.is_lit(global_position) else 0.0)
	for i in 5:
		var x := -20.0 + i * 9.0
		draw_rect(Rect2(x, -26, 6, 10), Color(0.7, 0.75, 0.75, 0.55))
		draw_rect(Rect2(x + 1, -28, 4, 2), Color("8a6a40"))
		if i in [1, 3] and lit > 0.0:
			draw_circle(Vector2(x + 3, -21), 2.4, Color(TEAL, lit))
			draw_circle(Vector2(x + 3, -21), 6.0, Color(TEAL, 0.15 * lit))


func _board() -> void:
	# 우물 북쪽 포고문 게시판: 진행할수록 종이가 늘어나요
	draw_rect(Rect2(-2, -30, 3, 30), Color("4a3422"))
	draw_rect(Rect2(-20, -34, 40, 22), Color("6a4a30"))
	var n: int = main.story.notices().size() if main.state.flag("prologue_done") else 0
	for i in n:
		var p := Vector2(-17 + (i % 2) * 18, -32 + int(i / 2) * 10)
		draw_rect(Rect2(p, Vector2(15, 8)), Color("e8dcc0"))
		draw_circle(p + Vector2(12, 5), 1.4, Color("a03030"))


func _towngate() -> void:
	# 마을 북쪽 문: 돌기둥 둘 + 위 가로대 (에필로그의 그림자가 여기 위에 섬)
	var stone := Color("6a645a")
	draw_rect(Rect2(-40, -44, 14, 44), stone)
	draw_rect(Rect2(26, -44, 14, 44), stone)
	draw_rect(Rect2(-44, -50, 88, 8), stone.darkened(0.15))
	for y in [-34, -22, -10]:
		draw_line(Vector2(-40, y), Vector2(-26, y), stone.darkened(0.25), 1.0)
		draw_line(Vector2(26, y), Vector2(40, y), stone.darkened(0.25), 1.0)


func _cradle() -> void:
	if not main.state.flag("prologue_done"):
		return
	_oval(Vector2(0, 0), 12, 4, Color(0, 0, 0, 0.25))
	var rock := sin(_t * 1.2) * 0.08 if not main.state.flag("jar_returned") else 0.0
	draw_set_transform(Vector2(0, -6), rock, Vector2.ONE)
	draw_arc(Vector2(0, 0), 9, 0.15, PI - 0.15, 10, Color("7a5a3a"), 3.0)
	draw_line(Vector2(-10, 1), Vector2(10, 1), Color("6a4a2e"), 2.0)
	draw_rect(Rect2(-6, -2, 12, 3), Color("d8ccb4"))   # 빈 이불
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _rubbing() -> void:
	# 연이 사라진 뒤 우물가에 남은 탁본 종이
	if not main.state.flag("yeon_gone"):
		return
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -3), Vector2(6, -5), Vector2(8, 2), Vector2(-5, 4)]), Color("e0d8c4"))
	draw_line(Vector2(-4, -1), Vector2(-1, -2), Color("4a4440"), 1.0)
	draw_line(Vector2(2, -2), Vector2(5, -3), Color("4a4440"), 1.0)


func _castlegate() -> void:
	var stone := Color("5a564e")
	draw_rect(Rect2(-450, -60, 900, 60), stone)
	for i in 45:
		draw_rect(Rect2(-450 + i * 20, -70, 12, 10), stone)
	for i in 6:
		draw_line(Vector2(-450, -52 + i * 9), Vector2(450, -52 + i * 9), stone.darkened(0.15), 1.0)
	# 굳게 닫힌 성문 + 왕실 봉인
	draw_rect(Rect2(-36, -56, 72, 56), Color("3a2a1e"))
	draw_line(Vector2(0, -56), Vector2(0, 0), Color("2a1a10"), 2.0)
	for y in [-44, -24]:
		draw_line(Vector2(-36, y), Vector2(36, y), Color("6a6a70"), 2.0)
	draw_circle(Vector2(0, -30), 4.0, Color("a03030"))


func _drain() -> void:
	# 성벽 아래 배수로: 헤드램프로는 그냥 돌벽 + 물 자국, 등불로 비추면 쇠창살 틈이 보여요
	draw_rect(Rect2(-16, -8, 32, 8), Color("4a4640"))
	draw_line(Vector2(-10, 0), Vector2(-14, 10), Color(0.3, 0.35, 0.35, 0.5), 2.0)
	var a: float = main.reveal_amount(hidden_flag)
	if a <= 0.01:
		return
	draw_rect(Rect2(-11, -8, 22, 10), Color(0.04, 0.04, 0.04, a))
	for i in 4:
		draw_line(Vector2(-8 + i * 5, -8), Vector2(-8 + i * 5, 2), Color(0.4, 0.4, 0.42, a), 1.0)
	draw_line(Vector2(-3, -8), Vector2(2, 2), Color(0.1, 0.1, 0.1, a), 2.0)   # 휜 창살 = 지나갈 틈
	draw_rect(Rect2(-11, -8, 22, 10), Color(TEAL, 0.6 * a), false, 1.0)


func _shelf() -> void:
	draw_rect(Rect2(-24, -70, 48, 70), Color("4a3626"))
	for i in 4:
		var y := -62.0 + i * 16
		draw_rect(Rect2(-22, y, 44, 2), Color("2a1e16"))
		for k in 7:
			var col: Color = [Color("6a4a3a"), Color("4a5a6a"), Color("7a6a4a"), Color("5a3a3a")][(k + i) % 4]
			draw_rect(Rect2(-20 + k * 6, y - 10, 5, 10), col)


func _desk() -> void:
	_oval(Vector2(0, 0), 32, 7, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-28, -10, 3, 10), Color("4a3422"))
	draw_rect(Rect2(25, -10, 3, 10), Color("4a3422"))
	draw_rect(Rect2(-30, -20, 60, 12), Color("6a4a30"))
	# 흩어진 종이 + 촛대 (불은 꺼짐)
	draw_rect(Rect2(-24, -24, 10, 5), Color("e0d8c4"))
	draw_rect(Rect2(-12, -23, 8, 4), Color("d8d0bc"))
	draw_rect(Rect2(18, -28, 3, 8), Color("e8e0cc"))


func _ledger() -> void:
	# 바닥에 펼쳐진 명부
	draw_rect(Rect2(-12, -6, 24, 10), Color("e0d6c0"))
	draw_line(Vector2(0, -6), Vector2(0, 4), Color("8a7a60"), 1.0)
	for i in 3:
		draw_line(Vector2(-10, -3 + i * 3), Vector2(-3, -3 + i * 3), Color("4a4440"), 1.0)
		draw_line(Vector2(3, -3 + i * 3), Vector2(10, -3 + i * 3), Color("c8bca8"), 1.0)   # 비어 있는 칸
		draw_circle(Vector2(7, -3 + i * 3), 1.2, Color("a03030"))   # 빈칸마다 왕실 봉인
	if not main.state.flag("archive_done"):
		draw_circle(Vector2(0, -1), 14.0, Color(TEAL, 0.06 + 0.04 * sin(_t * 2.0)))


func _warehouse() -> void:
	# 모리 영감의 창고: 판자벽 + 선반의 병들
	var w := size.x
	var d := size.y
	_oval(Vector2(0, 0), w / 2 + 6, 8, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-w / 2, -d, w, d), Color("5a4634"))
	for i in int(w / 12):
		draw_line(Vector2(-w / 2 + i * 12, -d), Vector2(-w / 2 + i * 12, 0), Color("4a3828"), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-w / 2 - 8, -d), Vector2(w / 2 + 8, -d), Vector2(w / 2 - 10, -d - 24), Vector2(-w / 2 + 10, -d - 24)]), Color("6a5a4a"))
	draw_rect(Rect2(-14, -24, 28, 24), Color("1e1610"))   # 열린 문
	for i in 5:   # 처마 밑 병들 (기억 결정)
		var x := -w / 2 + 14 + i * 12
		draw_rect(Rect2(x, -d + 8, 6, 9), Color(0.6, 0.8, 0.8, 0.5))
		draw_circle(Vector2(x + 3, -d + 13), 1.6, Color(TEAL, 0.5 + 0.3 * sin(_t * 2.0 + i)))


func _grave() -> void:
	# 묘비: 잊힐수록 이름이 흐려져요. 등불로 비추면 잠깐 또렷해짐
	_oval(Vector2(0, 0), 10, 3.5, Color(0, 0, 0, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(7, -16), Vector2(4, -20), Vector2(-4, -20), Vector2(-7, -16)]), Color("7a7a72"))
	var lit: bool = main.is_lit(global_position)
	var fade := 0.15 + 0.1 * float(int(sid) % 3) if sid.is_valid_int() else 0.2
	var a := 0.9 if lit else fade
	for i in 2:
		draw_line(Vector2(-4, -14 + i * 4), Vector2(4, -14 + i * 4), Color(0.2, 0.2, 0.2, a), 1.0)
	if lit:
		draw_circle(Vector2(0, -10), 9.0, Color(TEAL, 0.08))


func _keepergrave() -> void:
	# 가장 안쪽, 이름 없는 묘비 + 할머니가 매일 갈아 두는 작은 등불
	_oval(Vector2(0, 0), 14, 4, Color(0, 0, 0, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(9, -22), Vector2(5, -27), Vector2(-5, -27), Vector2(-9, -22)]), Color("8a8a80"))
	if main.is_lit(global_position) or main.state.flag("grave_done"):
		# 등불 빛 안에서만: '마지막 우물지기' (우물 문양)
		draw_arc(Vector2(0, -15), 4, 0, TAU, 12, TEAL, 1.2)
		for k in 3:
			draw_line(Vector2(-2 + k * 2, -12), Vector2(-2 + k * 2, -9), TEAL, 1.0)
	# 작은 등불
	var f := 0.7 + 0.2 * sin(_t * 6.0)
	draw_rect(Rect2(12, -8, 6, 8), Color("4a3a2a"))
	draw_rect(Rect2(13, -7, 4, 5), Color(1.0, 0.8, 0.4, f))
	draw_circle(Vector2(15, -5), 7.0, Color(1.0, 0.8, 0.4, 0.12 * f))


func _wellwall() -> void:
	# 우물 아래: 둥근 돌벽과 얕은 물웅덩이
	_oval(Vector2(0, 10), 300, 220, Color(0.12, 0.16, 0.18))
	_oval(Vector2(0, 10), 280, 200, Color(0.14, 0.18, 0.2))
	for i in 5:
		var p := Vector2(-180 + i * 90, 60 + (i % 2) * 70)
		_oval(p, 40, 12, Color(0.2, 0.35, 0.38, 0.6))
		_oval(p, 30 + sin(_t + i) * 3.0, 8, Color(0.3, 0.6, 0.6, 0.2))
	# 위에서 내려오는 희미한 빛 (우물 입구)
	draw_rect(Rect2(-20, -260, 40, 60), Color(0.6, 0.9, 0.9, 0.06))


func _deepgate() -> void:
	# 최종 보스를 쓰러뜨린 뒤 열린 바닥 = 2층으로 가는 길
	_oval(Vector2(0, 0), 34, 16, Color("040404"))
	_oval(Vector2(0, 0), 26, 11, Color("000000"))
	for i in 6:
		var ph := fmod(_t * 0.3 + i / 6.0, 1.0)
		draw_circle(Vector2(sin(i * 2.4) * 16.0, -ph * 40.0), 1.5, Color(TEAL, (1.0 - ph) * 0.8))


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
