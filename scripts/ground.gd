extends Node2D
## 바닥을 그리는 스크립트예요.
## 그림 파일 대신 코드로 마름모 타일을 그려서 '쿼터뷰' 느낌의 흙바닥을 만들어요.
## (나중에 진짜 픽셀아트 타일로 바꿀 자리예요)

var arena: Rect2

const TILE_W := 32.0   # 마름모 타일 가로
const TILE_H := 16.0   # 마름모 타일 세로 (가로의 절반 → 비스듬히 내려다보는 느낌)


func _ready() -> void:
	z_index = -10


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # 매번 같은 모양이 나오게 고정

	var outer := arena.grow(260)
	# 싸움터 바깥은 어두운 흙
	draw_rect(outer, Color("2a1e17"))

	# 마름모 타일 깔기
	var colors := [Color("6b4a33"), Color("634430"), Color("70503a")]
	var y := arena.position.y
	var row := 0
	while y <= arena.end.y + TILE_H:
		var x := arena.position.x + (TILE_W * 0.5 if row % 2 == 1 else 0.0)
		while x <= arena.end.x + TILE_W:
			var c: Color = colors[rng.randi_range(0, colors.size() - 1)]
			var pts := PackedVector2Array([
				Vector2(x, y - TILE_H * 0.5),
				Vector2(x + TILE_W * 0.5, y),
				Vector2(x, y + TILE_H * 0.5),
				Vector2(x - TILE_W * 0.5, y),
			])
			draw_colored_polygon(pts, c)
			x += TILE_W
		y += TILE_H * 0.5
		row += 1

	# 자갈, 작은 구멍 같은 장식
	for i in 140:
		var p := Vector2(rng.randf_range(arena.position.x, arena.end.x), rng.randf_range(arena.position.y, arena.end.y))
		if rng.randf() < 0.75:
			draw_circle(p, rng.randf_range(1.0, 2.5), Color("8a6a52"))
		else:
			_draw_ellipse(p, 6.0, Color("3b281c"))
			_draw_ellipse(p + Vector2(0, -1), 4.0, Color("24180f"))

	# 테두리 바위
	var edge_col := Color("4a3a30")
	var edge_hi := Color("5e4b3e")
	var perimeter_pts: Array[Vector2] = []
	var step := 26.0
	var px := arena.position.x
	while px <= arena.end.x:
		perimeter_pts.append(Vector2(px, arena.position.y))
		perimeter_pts.append(Vector2(px, arena.end.y))
		px += step
	var py := arena.position.y
	while py <= arena.end.y:
		perimeter_pts.append(Vector2(arena.position.x, py))
		perimeter_pts.append(Vector2(arena.end.x, py))
		py += step
	for p in perimeter_pts:
		var r := rng.randf_range(12, 20)
		_draw_ellipse(p, r, edge_col)
		_draw_ellipse(p + Vector2(-2, -3), r * 0.6, edge_hi)


func _draw_ellipse(center: Vector2, radius: float, color: Color) -> void:
	# 원을 세로로 납작하게 눌러서 바닥에 놓인 타원처럼 그려요
	draw_set_transform(center, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
