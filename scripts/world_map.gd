extends Node2D
## 1층 맵: 지표 마을 → 폐허 들판 → 녹슨 땅굴 → 여왕의 둥지 (왼쪽에서 오른쪽으로)
## 바닥과 장식을 그리고, 구역 정보와 몬스터가 나오는 굴 위치를 알려줘요.
## (그림은 임시. 나중에 픽셀아트 타일로 교체할 자리)

const BOUNDS := Rect2(-1300, -420, 2750, 840)   # 갈 수 있는 전체 범위

## 구역: 이름, x 시작~끝, 바닥 색들
const ZONES := [
	{"id": "village", "name": "지표 마을", "x0": -1300, "x1": -700,
		"base": Color("7d6448"), "tiles": [Color("866c4f"), Color("765d43")]},
	{"id": "field", "name": "폐허 들판", "x0": -700, "x1": 250,
		"base": Color("68492f"), "tiles": [Color("70503a"), Color("5f432c")]},
	{"id": "tunnel", "name": "녹슨 땅굴", "x0": 250, "x1": 900,
		"base": Color("4a3a31"), "tiles": [Color("54433a"), Color("413229")]},
	{"id": "nest", "name": "여왕의 둥지", "x0": 900, "x1": 1450,
		"base": Color("33261f"), "tiles": [Color("3c2d25"), Color("2b201a")]},
]

const PLAYER_START := Vector2(-960, 40)
const NEST_CENTER := Vector2(1180, 0)

## 몬스터 굴: 위치, 몬스터 종류, 마리 수
const SPAWN_POINTS := [
	{"pos": Vector2(-560, -200), "kind": "mole", "count": 2},
	{"pos": Vector2(-500, 180), "kind": "mole", "count": 2},
	{"pos": Vector2(-330, -40), "kind": "rat", "count": 1},
	{"pos": Vector2(-220, 250), "kind": "mole", "count": 3},
	{"pos": Vector2(-150, -250), "kind": "mole", "count": 2},
	{"pos": Vector2(0, 60), "kind": "rat", "count": 2},
	{"pos": Vector2(120, -180), "kind": "mole", "count": 3},
	{"pos": Vector2(150, 230), "kind": "rat", "count": 1},
	{"pos": Vector2(360, -150), "kind": "bot", "count": 1},
	{"pos": Vector2(420, 170), "kind": "mole", "count": 3},
	{"pos": Vector2(560, -10), "kind": "bot", "count": 2},
	{"pos": Vector2(700, -240), "kind": "mole", "count": 2},
	{"pos": Vector2(760, 220), "kind": "bot", "count": 1},
]

## 마을 사람들 위치
const NPCS := [
	{"id": "smith", "name": "조립공 할머니", "pos": Vector2(-1080, -150)},
	{"id": "shop", "name": "고물상", "pos": Vector2(-830, 160)},
	{"id": "chief", "name": "촌장", "pos": Vector2(-1180, 170)},
]


static func zone_at(x: float) -> Dictionary:
	for z in ZONES:
		if x >= z["x0"] and x < z["x1"]:
			return z
	return ZONES[ZONES.size() - 1]


func _ready() -> void:
	z_index = -10


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	draw_rect(BOUNDS.grow(400), Color("1e1611"))   # 바깥 어둠

	# 1) 구역별 바닥색 + 마름모 무늬 일부
	for z in ZONES:
		var r := Rect2(z["x0"], BOUNDS.position.y, z["x1"] - z["x0"], BOUNDS.size.y)
		draw_rect(r, z["base"])
		var tiles: Array = z["tiles"]
		for i in int(r.size.x * r.size.y / 900.0):
			var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
			p = (p / Vector2(32, 16)).floor() * Vector2(32, 16)   # 격자에 맞추기
			_diamond(p, 32, 16, tiles[rng.randi() % tiles.size()])

	# 2) 구역 경계를 부드럽게 (그라데이션 띠)
	for i in range(1, ZONES.size()):
		var x: float = ZONES[i]["x0"]
		for k in 6:
			var col: Color = ZONES[i]["base"]
			col.a = 0.5 - k * 0.08
			draw_rect(Rect2(x - 60 + k * 10, BOUNDS.position.y, 10, BOUNDS.size.y), col)

	_draw_village(rng)
	_draw_field(rng)
	_draw_tunnel(rng)
	_draw_nest(rng)

	# 3) 몬스터 굴
	for sp in SPAWN_POINTS:
		_oval(sp["pos"], 16, 8, Color("2a1c12"))
		_oval(sp["pos"] + Vector2(0, -1), 11, 5, Color("140d08"))
		for k in 5:
			var a := TAU * k / 5.0
			draw_circle(sp["pos"] + Vector2(cos(a) * 18, sin(a) * 9), 2.5, Color("8a6a50"))

	# 4) 테두리 바위
	var px := BOUNDS.position.x
	while px <= BOUNDS.end.x:
		for y in [BOUNDS.position.y, BOUNDS.end.y]:
			var rr := rng.randf_range(14, 24)
			_oval(Vector2(px, y), rr, rr * 0.6, Color("3d3029"))
			_oval(Vector2(px - 3, y - 4), rr * 0.6, rr * 0.35, Color("4d3e35"))
		px += 28
	var py := BOUNDS.position.y
	while py <= BOUNDS.end.y:
		for x in [BOUNDS.position.x, BOUNDS.end.x]:
			var rr := rng.randf_range(14, 24)
			_oval(Vector2(x, py), rr, rr * 0.6, Color("3d3029"))
		py += 24


func _draw_village(rng: RandomNumberGenerator) -> void:
	# 흙길
	draw_rect(Rect2(-1300, 10, 600, 46), Color("947a5c"))
	for i in 60:
		draw_circle(Vector2(rng.randf_range(-1300, -700), rng.randf_range(14, 52)), rng.randf_range(1, 2), Color("a48a6a"))
	# 집들
	_house(Vector2(-1200, -230), Color("6b5040"), Color("8a3b2e"))
	_house(Vector2(-960, -250), Color("75594a"), Color("5a6b3b"))
	_house(Vector2(-1020, 260), Color("6b5040"), Color("4a5a7a"))
	# 작업대 (할머니)
	draw_rect(Rect2(-1100, -175, 40, 14), Color("5a3d28"))
	draw_rect(Rect2(-1100, -181, 40, 6), Color("7a5a3a"))
	draw_rect(Rect2(-1090, -192, 10, 11), Color("8a8f98"))   # 바이스
	# 고물상 좌판
	draw_rect(Rect2(-870, 120, 80, 22), Color("6b4a2b"))
	for k in 6:
		draw_circle(Vector2(-862 + k * 13, 116), 5, [Color("9aa0a8"), Color("b8865a"), Color("d0606a")][k % 3])
	# 가로등
	for x in [-1250, -1050, -850, -730]:
		draw_rect(Rect2(x, -12, 3, 26), Color("3a2a20"))
		draw_circle(Vector2(x + 1.5, -14), 4, Color("ffd27a"))
		draw_circle(Vector2(x + 1.5, -14), 9, Color(1, 0.85, 0.5, 0.15))
	# 울타리
	var fx := -1290.0
	while fx < -700:
		draw_rect(Rect2(fx, -395, 3, 14), Color("6b5040"))
		fx += 18
	draw_rect(Rect2(-1290, -390, 590, 3), Color("6b5040"))


func _draw_field(rng: RandomNumberGenerator) -> void:
	# 무너진 기둥과 고철 더미
	for i in 18:
		var p := Vector2(rng.randf_range(-680, 230), rng.randf_range(-380, 380))
		if rng.randf() < 0.5:
			draw_rect(Rect2(p.x - 6, p.y - rng.randf_range(14, 30), 12, 30), Color("7a7068"))
			draw_rect(Rect2(p.x - 7, p.y - 4, 14, 6), Color("5e564f"))
		else:
			for k in 4:
				_oval(p + Vector2(rng.randf_range(-10, 10), rng.randf_range(-4, 4)), rng.randf_range(4, 8), 3, Color("6d7078"))
	for i in 160:
		draw_circle(Vector2(rng.randf_range(-700, 250), rng.randf_range(-400, 400)), rng.randf_range(1, 2.5), Color("8a6a52"))


func _draw_tunnel(rng: RandomNumberGenerator) -> void:
	# 낡은 철로
	for y in [-60.0, -38.0]:
		draw_rect(Rect2(250, y, 650, 3), Color("6d5a4e"))
	var x := 255.0
	while x < 900:
		draw_rect(Rect2(x, -66, 5, 34), Color("4a362a"))
		x += 22
	# 녹슨 파이프·기계 잔해
	for i in 12:
		var p := Vector2(rng.randf_range(270, 880), rng.randf_range(-380, 380))
		draw_rect(Rect2(p.x - 14, p.y - 5, 28, 8), Color("8a5a3a"))
		draw_circle(p + Vector2(-14, -1), 5, Color("6d4a30"))
	for i in 100:
		draw_circle(Vector2(rng.randf_range(250, 900), rng.randf_range(-400, 400)), rng.randf_range(1, 2), Color("5e4a3e"))


func _draw_nest(rng: RandomNumberGenerator) -> void:
	# 둥지 바닥: 고철과 흙이 엉킨 원형
	_oval(NEST_CENTER, 230, 150, Color("2a1d16"))
	_oval(NEST_CENTER, 200, 125, Color("3a2a20"))
	for i in 40:
		var a := rng.randf() * TAU
		var p := NEST_CENTER + Vector2(cos(a) * rng.randf_range(200, 250), sin(a) * rng.randf_range(125, 160))
		_oval(p, rng.randf_range(8, 16), 6, Color("5e5a58") if rng.randf() < 0.5 else Color("6b4a33"))


# ───────── 그리기 도우미 ─────────

func _house(p: Vector2, wall: Color, roof: Color) -> void:
	_oval(p + Vector2(0, 30), 50, 14, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(p.x - 40, p.y - 10, 80, 40), wall)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-48, -10), p + Vector2(0, -44), p + Vector2(48, -10)]), roof)
	draw_rect(Rect2(p.x - 8, p.y + 8, 16, 22), Color("3a2a20"))
	draw_rect(Rect2(p.x + 16, p.y + 2, 12, 10), Color("ffd27a"))


func _diamond(p: Vector2, w: float, h: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -h / 2), p + Vector2(w / 2, 0), p + Vector2(0, h / 2), p + Vector2(-w / 2, 0)
	]), c)


func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
