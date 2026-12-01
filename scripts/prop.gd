extends Node2D
## 지형물·건물 하나. 캐릭터와 같은 층에 있어서, 뒤로 지나가면 가려지고 앞으로 지나가면 보여요.
## 실제로 부딪히는 '충돌 영역'(StaticBody2D)도 같이 만들어요.
## (그림은 임시 도형. 나중에 픽셀아트로 교체할 자리)

const LAYER_OBSTACLE := 4   # 충돌 레이어 3번 (값 4)

var t := ""                 # 종류 (maps.gd 참고)
var size := Vector2.ZERO    # 건물·벽처럼 크기가 있는 것의 바닥 면적
var text := ""              # 표지판 글자
var _seed := 0


func _ready() -> void:
	_seed = int(position.x * 7 + position.y * 13)
	match t:
		"house", "smithy", "shop", "chief_house", "wall", "pipe":
			_add_rect_collision(Rect2(-size.x / 2, -size.y, size.x, size.y))
		"machine":
			_add_rect_collision(Rect2(-22, -16, 44, 16))
		"cart":
			_add_rect_collision(Rect2(-15, -10, 30, 10))
		"crate":
			_add_rect_collision(Rect2(-8, -8, 16, 8))
		"well":
			_add_circle_collision(16)
		"tree":
			_add_circle_collision(8)
		"pillar":
			_add_circle_collision(9)
		"rock":
			_add_circle_collision(14)
		"scrap":
			_add_circle_collision(12)
		"scrapwall":
			_add_circle_collision(26)
		"beam", "lamp":
			_add_circle_collision(4)
	if t == "sign":
		var l := Label.new()
		l.text = text
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", Color("3a2a1a"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(80, 14)
		l.position = Vector2(-40, -33)
		add_child(l)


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
	cs.position = Vector2(0, -2)
	body.add_child(cs)
	add_child(body)


# ───────── 그리기 ─────────

func _draw() -> void:
	match t:
		"house": _building(Color("7a5e48"), Color("8a3b2e"), 30)
		"smithy": _smithy()
		"shop": _shop()
		"chief_house": _chief()
		"well": _well()
		"lamp": _lamp()
		"tree": _tree()
		"crate": _crate()
		"sign": _sign()
		"wall": _ruin_wall()
		"pillar": _pillar()
		"rock": _rock()
		"scrap": _scrap()
		"pipe": _pipe()
		"machine": _machine()
		"cart": _cart()
		"beam": _beam()
		"scrapwall": _scrapwall()


func _shadow(rx: float, ry: float) -> void:
	_oval(Vector2(0, -1), rx, ry, Color(0, 0, 0, 0.3))


## 집: 앞벽(아래쪽) + 지붕(위쪽). 바닥 면적 size, 벽 높이 wall_h
func _building(wall: Color, roof: Color, wall_h: float) -> void:
	var w := size.x
	var d := size.y
	draw_rect(Rect2(-w / 2 - 4, -4, w + 8, 8), Color(0, 0, 0, 0.3))
	# 앞벽
	draw_rect(Rect2(-w / 2, -wall_h, w, wall_h), wall)
	draw_rect(Rect2(-w / 2, -wall_h, w, 3), wall.darkened(0.3))
	for i in int(w / 12):   # 판자 무늬
		draw_line(Vector2(-w / 2 + i * 12, -wall_h + 3), Vector2(-w / 2 + i * 12, 0), wall.darkened(0.15), 1.0)
	# 지붕 (바닥 깊이만큼 위로)
	var top := -wall_h - d - 10
	draw_colored_polygon(PackedVector2Array([
		Vector2(-w / 2 - 8, -wall_h + 2), Vector2(w / 2 + 8, -wall_h + 2),
		Vector2(w / 2 - 6, top), Vector2(-w / 2 + 6, top)]), roof)
	draw_rect(Rect2(-w / 2 - 8, -wall_h - 2, w + 16, 4), roof.darkened(0.3))
	draw_line(Vector2(-w / 2 + 6, top), Vector2(w / 2 - 6, top), roof.lightened(0.2), 2.0)
	for i in 4:   # 기와 줄
		var yy := lerpf(-wall_h, top, (i + 1) / 5.0)
		draw_line(Vector2(-w / 2 - 6 + i * 3, yy), Vector2(w / 2 + 6 - i * 3, yy), roof.darkened(0.15), 1.0)
	# 문과 창문
	draw_rect(Rect2(-7, -20, 14, 20), Color("3a2a1e"))
	draw_circle(Vector2(4, -10), 1.2, Color("d0a040"))
	if w > 90:
		draw_rect(Rect2(-w / 2 + 12, -22, 14, 10), Color("ffd27a"))
		draw_rect(Rect2(w / 2 - 26, -22, 14, 10), Color("ffd27a"))
		draw_line(Vector2(-w / 2 + 19, -22), Vector2(-w / 2 + 19, -12), Color("5a4030"), 1.0)
		draw_line(Vector2(w / 2 - 19, -22), Vector2(w / 2 - 19, -12), Color("5a4030"), 1.0)


func _smithy() -> void:
	_building(Color("6a5a50"), Color("5a3a30"), 34)
	# 굴뚝과 연기
	var cx := size.x / 2 - 30
	draw_rect(Rect2(cx, -34 - size.y - 30, 12, 26), Color("5a4a44"))
	for i in 3:
		draw_circle(Vector2(cx + 6 + i * 4, -34 - size.y - 38 - i * 8), 4 + i, Color(0.7, 0.7, 0.7, 0.35 - i * 0.08))
	# 간판 (톱니)
	draw_circle(Vector2(-size.x / 2 + 28, -40), 8, Color("8a8f98"))
	draw_circle(Vector2(-size.x / 2 + 28, -40), 3, Color("5a4a44"))
	# 앞마당 작업대
	draw_rect(Rect2(30, 6, 34, 10), Color("5a3d28"))
	draw_rect(Rect2(30, 2, 34, 5), Color("7a5a3a"))
	draw_rect(Rect2(40, -6, 9, 8), Color("8a8f98"))


func _shop() -> void:
	_building(Color("7a6a50"), Color("4a5a3a"), 32)
	# 줄무늬 차양
	var w := size.x
	for i in 8:
		var col := Color("d8c8a0") if i % 2 == 0 else Color("b04a3a")
		draw_rect(Rect2(-w / 2 + i * w / 8.0, -36, w / 8.0, 10), col)
	# 좌판 위 고물들
	draw_rect(Rect2(-w / 2 + 8, -6, 40, 8), Color("6b4a2b"))
	for k in 4:
		draw_circle(Vector2(-w / 2 + 14 + k * 9, -9), 4, [Color("9aa0a8"), Color("d0606a"), Color("b8865a"), Color("e0c050")][k])


func _chief() -> void:
	_building(Color("7a6a5a"), Color("4a4a6a"), 34)
	# 깃발
	draw_line(Vector2(size.x / 2 - 14, -34 - size.y - 12), Vector2(size.x / 2 - 14, -34 - size.y - 44), Color("5a4a3a"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(size.x / 2 - 13, -34 - size.y - 44), Vector2(size.x / 2 + 5, -34 - size.y - 38), Vector2(size.x / 2 - 13, -34 - size.y - 32)]), Color("c04a3a"))


func _well() -> void:
	_shadow(20, 9)
	_oval(Vector2(0, -6), 17, 9, Color("6a6a70"))
	_oval(Vector2(0, -8), 12, 6, Color("1a2a3a"))
	draw_rect(Rect2(-15, -30, 3, 24), Color("5a3d28"))
	draw_rect(Rect2(12, -30, 3, 24), Color("5a3d28"))
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -28), Vector2(20, -28), Vector2(0, -40)]), Color("8a3b2e"))


func _lamp() -> void:
	_shadow(5, 2)
	draw_rect(Rect2(-1.5, -28, 3, 28), Color("3a2a20"))
	draw_circle(Vector2(0, -30), 10, Color(1, 0.85, 0.5, 0.15))
	draw_circle(Vector2(0, -30), 4, Color("ffd27a"))


func _tree() -> void:
	_shadow(16, 7)
	draw_rect(Rect2(-3, -16, 6, 16), Color("5a3d28"))
	draw_circle(Vector2(0, -30), 17, Color("3a5a30"))
	draw_circle(Vector2(-7, -36), 10, Color("4a6a3a"))
	draw_circle(Vector2(6, -26), 9, Color("324e2a"))


func _crate() -> void:
	_shadow(10, 4)
	draw_rect(Rect2(-8, -16, 16, 16), Color("8a6a40"))
	draw_rect(Rect2(-8, -16, 16, 16), Color("5a4020"), false, 1.0)
	draw_line(Vector2(-8, -16), Vector2(8, 0), Color("5a4020"), 1.0)


func _sign() -> void:
	draw_rect(Rect2(-1.5, -22, 3, 22), Color("5a3d28"))
	draw_rect(Rect2(-36, -35, 72, 16), Color("c8a878"))
	draw_rect(Rect2(-36, -35, 72, 16), Color("6a4a2a"), false, 1.0)


func _ruin_wall() -> void:
	var w := size.x
	var d := size.y
	var h := 22.0
	draw_rect(Rect2(-w / 2 - 2, -2, w + 4, 5), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-w / 2, -h - d, w, d), Color("9a9088"))          # 윗면
	draw_rect(Rect2(-w / 2, -h, w, h), Color("7a7068"))               # 앞면
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for i in int(w / 10):   # 벽돌 줄
		draw_line(Vector2(-w / 2 + i * 10, -h), Vector2(-w / 2 + i * 10, 0), Color("5e564f"), 1.0)
	draw_line(Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2), Color("5e564f"), 1.0)
	for i in 3:   # 무너진 윗부분
		var x := rng.randf_range(-w / 2, w / 2 - 10)
		draw_rect(Rect2(x, -h - d, rng.randf_range(6, 14), rng.randf_range(3, 6)), Color("5e564f"))
		_oval(Vector2(x + 4, 4), 5, 2, Color("7a7068"))   # 떨어진 벽돌 조각


func _pillar() -> void:
	_shadow(11, 5)
	var h := 30.0 + float(_seed % 14)
	draw_rect(Rect2(-8, -h, 16, h), Color("8a8078"))
	draw_rect(Rect2(-8, -h, 4, h), Color("9a9088"))
	draw_rect(Rect2(-10, -6, 20, 6), Color("6e665e"))
	# 부서진 윗부분 (들쭉날쭉)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -h + 5), Vector2(-4, -h - 2), Vector2(1, -h + 1), Vector2(5, -h - 4), Vector2(8, -h + 2), Vector2(8, -h + 6)]), Color("6e665e"))


func _rock() -> void:
	_shadow(18, 7)
	_oval(Vector2(-4, -8), 13, 10, Color("5e5650"))
	_oval(Vector2(7, -5), 9, 7, Color("6e665e"))
	_oval(Vector2(-6, -12), 6, 4, Color("7e766e"))


func _scrap() -> void:
	_shadow(16, 6)
	draw_colored_polygon(PackedVector2Array([Vector2(-15, 0), Vector2(-8, -14), Vector2(2, -18), Vector2(12, -8), Vector2(15, 0)]), Color("6d7078"))
	draw_rect(Rect2(-6, -16, 10, 4), Color("8a5a3a"))
	draw_circle(Vector2(7, -9), 4, Color("8a8f98"))
	draw_circle(Vector2(7, -9), 1.5, Color("4a4e56"))
	draw_line(Vector2(-12, -4), Vector2(-2, -12), Color("9aa0a8"), 1.5)


func _pipe() -> void:
	var w := size.x
	draw_rect(Rect2(-w / 2, -2, w, 5), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-w / 2, -14, w, 12), Color("8a5a3a"))
	draw_rect(Rect2(-w / 2, -14, w, 3), Color("a87050"))
	for i in int(w / 40) + 1:
		var x := -w / 2 + i * 40
		draw_rect(Rect2(x - 2, -16, 6, 16), Color("6a4030"))
	draw_circle(Vector2(-w / 4, -8), 2, Color("5a3020"))


func _machine() -> void:
	_shadow(26, 8)
	draw_rect(Rect2(-22, -34, 44, 34), Color("6d5a4a"))
	draw_rect(Rect2(-22, -34, 44, 5), Color("8a7060"))
	draw_circle(Vector2(-8, -18), 8, Color("8a8f98"))
	draw_circle(Vector2(-8, -18), 3, Color("4a4e56"))
	draw_rect(Rect2(4, -26, 12, 8), Color("2a2020"))
	draw_circle(Vector2(10, -22), 1.5, Color("a04020"))
	draw_rect(Rect2(-24, -36, 6, 8), Color("8a5a3a"))


func _cart() -> void:
	_shadow(17, 5)
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -20), Vector2(15, -20), Vector2(12, -5), Vector2(-12, -5)]), Color("7a5a40"))
	draw_rect(Rect2(-15, -21, 30, 3), Color("5a3d28"))
	draw_circle(Vector2(-8, -3), 3.5, Color("3a3a40"))
	draw_circle(Vector2(8, -3), 3.5, Color("3a3a40"))
	for k in 3:   # 실린 광석
		draw_circle(Vector2(-7 + k * 7, -21), 4, Color("8a7a6a"))


func _beam() -> void:
	_shadow(6, 3)
	draw_rect(Rect2(-3, -46, 6, 46), Color("6b4a2b"))
	draw_rect(Rect2(-3, -46, 2, 46), Color("8a6a4a"))
	draw_line(Vector2(3, -40), Vector2(10, -34), Color("5a3d28"), 1.0)
	draw_circle(Vector2(10, -30), 7, Color(1, 0.8, 0.4, 0.15))
	draw_circle(Vector2(10, -30), 3, Color("ffc860"))


func _scrapwall() -> void:
	_shadow(30, 10)
	draw_colored_polygon(PackedVector2Array([Vector2(-30, 0), Vector2(-24, -22), Vector2(-8, -34), Vector2(10, -30), Vector2(26, -18), Vector2(30, 0)]), Color("4e4a48"))
	draw_rect(Rect2(-18, -26, 16, 6), Color("8a5a3a"))
	draw_circle(Vector2(12, -16), 6, Color("6d7078"))
	draw_line(Vector2(-22, -8), Vector2(4, -24), Color("8a8f98"), 2.0)
	draw_circle(Vector2(-6, -12), 2, Color("7af0e0"))


func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
