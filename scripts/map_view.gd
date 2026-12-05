extends Node2D
## 맵의 바닥을 그려요: 흙바닥, 길, 광장, 철로, 몬스터 굴, 출구 표시, 테두리
## (건물·바위 같은 '서 있는' 것들은 prop.gd가 따로 그려요 — 캐릭터와 앞뒤가 맞게)

var data: Dictionary
var map_id := ""
var pixel := true           # 픽셀아트 그림 시험 중이면 바닥 질감·소품을 깔아요

const GROUND_TEX = preload("res://assets/sprites/ground_detail.png")
const PROPS_TEX = preload("res://assets/sprites/props.png")
## props.png 안의 순서 (tools/make_sprites.py 의 PROP_ORDER 와 같아야 해요)
const PROP_ORDER := ["grass", "grass2", "flower", "rock", "pebbles", "scrap", "gearbit", "mushroom", "bones", "dirt"]
## 맵마다 어떤 소품을 깔지 (같은 이름을 여러 번 넣으면 더 자주 나와요)
const THEMES := {
	"village": ["grass", "grass", "grass2", "grass2", "flower", "pebbles", "rock"],
	"field": ["grass", "grass2", "grass2", "pebbles", "rock", "scrap", "dirt", "grass"],
	"gate_road": ["grass2", "pebbles", "pebbles", "rock", "dirt", "grass"],
	"junk_hill": ["scrap", "scrap", "gearbit", "pebbles", "dirt", "rock"],
	"graveyard": ["grass2", "grass2", "bones", "rock", "pebbles", "flower"],
	"archive": ["pebbles"],
	"sunken_house": ["pebbles", "dirt"],
}
const CAVE_THEME := ["pebbles", "pebbles", "rock", "mushroom", "scrap", "dirt", "bones"]


func _ready() -> void:
	z_index = -10
	# 바닥은 한 번만 그리고, 반짝이는 출구 표시만 따로 매번 다시 그려요 (가볍게)
	var glow := ExitGlow.new()
	glow.data = data
	add_child(glow)


func _draw() -> void:
	var size: Vector2 = data["size"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(data["name"])
	var area := Rect2(Vector2.ZERO, size)

	draw_rect(area.grow(500), Color("140e0a"))
	draw_rect(area, data["base"])
	if pixel:
		# 흙 질감 (작은 그림을 바둑판처럼 이어 깔아요)
		draw_texture_rect(GROUND_TEX, area, true)

	# 마름모 무늬 (일부만)
	var tiles: Array = data["tiles"]
	for i in int(size.x * size.y / 1100.0):
		var p := Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y))
		p = (p / Vector2(32, 16)).floor() * Vector2(32, 16)
		_diamond(p, tiles[rng.randi() % tiles.size()])

	# 광장
	for pl in data["plazas"]:
		var pc: Color = data.get("plaza_color", data["road_color"])
		_oval(pl["c"], pl["r"] + 6, (pl["r"] + 6) * 0.62, pc.darkened(0.15))
		_oval(pl["c"], pl["r"], pl["r"] * 0.62, pc)

	# 길
	var rc: Color = data["road_color"]
	# 길 가장자리(어두운 색)를 먼저 전부 그리고, 그 위에 길 안쪽을 그려요 (꺾이는 곳 이음새가 안 보이게)
	for road in data["roads"]:
		var pts := PackedVector2Array(road["pts"])
		var w: float = road["w"]
		draw_polyline(pts, rc.darkened(0.15), w + 6)
		for p in pts:
			draw_circle(p, (w + 6) / 2.0, rc.darkened(0.15))
	for road in data["roads"]:
		var pts := PackedVector2Array(road["pts"])
		var w: float = road["w"]
		draw_polyline(pts, rc, w)
		for p in pts:
			draw_circle(p, w / 2.0, rc)
		# 길 위 자갈
		for i in int(pts.size() * 25):
			var a: Vector2 = pts[rng.randi() % (pts.size() - 1)]
			var b: Vector2 = pts[(pts.find(a) + 1) % pts.size()]
			var q := a.lerp(b, rng.randf()) + Vector2(0, rng.randf_range(-w * 0.4, w * 0.4))
			draw_circle(q, rng.randf_range(0.8, 1.8), rc.lightened(0.15))

	# 철로 (땅굴)
	if data.get("rails", false):
		var y := 340.0
		var x := 4.0
		while x < size.x:
			draw_rect(Rect2(x, y - 13, 6, 26), Color("3e2c20"))
			x += 20
		draw_rect(Rect2(0, y - 9, size.x, 3), Color("7a6a60"))
		draw_rect(Rect2(0, y + 6, size.x, 3), Color("7a6a60"))

	# 잔돌
	for i in int(size.x * size.y / 3500.0):
		draw_circle(Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y)), rng.randf_range(1, 2.2), Color(data["base"]).lightened(0.12))

	if pixel:
		_draw_props(rng, size)

	# 몬스터 굴
	for sp in data["spawns"]:
		var c: Vector2 = sp["pos"]
		_oval(c, 16, 8, Color("2a1c12"))
		_oval(c + Vector2(0, -1), 11, 5, Color("120b07"))
		for k in 5:
			var a := TAU * k / 5.0
			draw_circle(c + Vector2(cos(a) * 18, sin(a) * 9), 2.5, Color("8a6a50"))

	# 테두리: 위쪽은 흙벽, 나머지는 어두운 가장자리
	draw_rect(Rect2(0, 0, size.x, 26), Color(data["base"]).darkened(0.45))
	draw_rect(Rect2(0, 22, size.x, 6), Color(data["base"]).darkened(0.25))
	for edge in [Rect2(0, size.y - 10, size.x, 10), Rect2(0, 0, 8, size.y), Rect2(size.x - 8, 0, 8, size.y)]:
		draw_rect(edge, Color(data["base"]).darkened(0.4))


## 바닥 소품: 풀·돌·고철 조각·버섯… 길·광장·출구 위는 피해서
func _draw_props(rng: RandomNumberGenerator, size: Vector2) -> void:
	var theme: Array = THEMES.get(map_id, CAVE_THEME)
	var dense := 0.6 if map_id in ["archive", "sunken_house"] else 1.0
	var count := int(size.x * size.y / 1500.0 * dense)
	for i in count:
		var p := Vector2(rng.randf_range(14, size.x - 14), rng.randf_range(34, size.y - 14))
		var kind: String = theme[rng.randi() % theme.size()]
		if not _free_spot(p):
			continue
		# 풀은 모여 나게: 가까이에 한두 포기 더
		var extra := 2 if kind.begins_with("grass") and rng.randf() < 0.5 else 0
		for k in extra + 1:
			var q := p + (Vector2(rng.randf_range(-10, 10), rng.randf_range(-5, 5)) if k > 0 else Vector2.ZERO)
			var idx := PROP_ORDER.find(kind)
			var flip := -1.0 if rng.randf() < 0.5 else 1.0
			draw_set_transform(q, 0.0, Vector2(flip, 1.0))
			draw_texture_rect_region(PROPS_TEX, Rect2(-6, -11, 12, 12), Rect2(idx * 12, 0, 12, 12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _free_spot(p: Vector2) -> bool:
	for road in data["roads"]:
		var pts: Array = road["pts"]
		var w: float = road["w"]
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < w * 0.5 + 8:
				return false
	for pl in data["plazas"]:
		var d: Vector2 = p - pl["c"]
		var r: float = pl["r"] + 8
		if (d.x * d.x) / (r * r) + (d.y * d.y) / (r * r * 0.39) < 1.0:
			return false
	for ex in data["exits"]:
		if ex["rect"].grow(14).has_point(p):
			return false
	for sp in data["spawns"]:
		if p.distance_to(sp["pos"]) < 26:
			return false
	return true


func _diamond(p: Vector2, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(16, 0), p + Vector2(0, 8), p + Vector2(-16, 0)]), c)


func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


## 출구 표시 (반짝이는 화살표). 이 작은 부분만 매 프레임 다시 그려요.
class ExitGlow extends Node2D:
	var data: Dictionary
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var size: Vector2 = data["size"]
		# 출구: 바닥에 빛나는 화살표
		for ex in data["exits"]:
			if ex.get("hide_glow", false):
				continue   # 균열·숨은 입구는 special.gd가 따로 그려요
			var r: Rect2 = ex["rect"]
			var glow := 0.25 + 0.15 * sin(_t * 4.0)
			draw_rect(r, Color(1, 0.85, 0.5, glow))
			var c := r.get_center()
			# 화살표 방향: 아래쪽 끝 출구는 아래로, 나머지는 왼쪽/오른쪽
			var dir := Vector2(1, 0) if c.x > size.x / 2 else Vector2(-1, 0)
			if r.position.y > size.y - 40:
				dir = Vector2(0, 1)
			var side := Vector2(-dir.y, dir.x)
			for k in 2:
				var off := dir * ((-14 - k * 12) + fmod(_t * 20.0, 12.0))
				draw_colored_polygon(PackedVector2Array([
					c + off + dir * 6, c + off - dir * 2 + side * 6, c + off - dir * 2 - side * 6
				]), Color(1, 0.9, 0.6, 0.6))
