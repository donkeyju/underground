extends Node2D
## 땅에 떨어진 아이템. 톡 튀어나와 떨어지고, 플레이어가 '위로 지나가면' 주워져요.
## 필요 없는 건 피해서 지나가면 안 주워요. 장비와 핵 부품은 이름표가 떠서 뭔지 알 수 있어요.

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")

var main
var player
var kind := "gears"         # "gears"(톱니) / "item"(재료·소모품) / "equip"(장비)
var amount := 1
var item_id := ""
var equip: Dictionary = {}
var still := false
var flag := ""              # 주우면 켜지는 진행 표시 (한 번만 있는 물건)          # true면 튀지 않고 그 자리에 놓여 있어요 (원래 거기 있던 물건)

const PICKUP_RANGE := 13.0   # 이 거리 안으로 밟고 지나가면 주워요
const LIFETIME := 120.0

var _vel := Vector2.ZERO
var _h := 0.0               # 공중 높이
var _vh := 0.0              # 위로 튀는 속도
var _t := 0.0


func _ready() -> void:
	if not still:
		_vel = Vector2(randf_range(-55, 55), randf_range(-30, 30))
		_vh = randf_range(110, 150)
	# 장비·핵 부품은 이름표
	var label_text := ""
	var col := Color.WHITE
	if kind == "equip":
		label_text = GameState.equip_name(equip)
		col = Data.GRADES[equip["grade"]]["color"]
	elif kind == "item" and (item_id.begins_with("core") or item_id in ["glass", "wick", "queen_shard", "cart_part", "ring", "memory_jar"]):
		label_text = Data.ITEMS[item_id]["name"]
		col = Data.ITEMS[item_id]["color"]
	if label_text != "":
		var l := Label.new()
		l.text = label_text
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", col)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(120, 14)
		l.position = Vector2(-60, -26)
		l.scale = Vector2.ONE / 2.15 * 1.05   # 카메라 확대 상쇄
		l.pivot_offset = Vector2(60, 7)
		add_child(l)


func _physics_process(delta: float) -> void:
	_t += delta
	# 1) 튀어 올랐다 떨어지기
	if _h > 0.0 or _vh > 0.0:
		_vh -= 420.0 * delta
		_h = maxf(_h + _vh * delta, 0.0)
		position += _vel * delta
		if _h <= 0.0 and _vh < 0.0:
			_vh = 0.0
	# 2) 땅에 떨어진 뒤, 플레이어가 밟으면 줍기
	if _t > 0.4 and _h <= 0.0 and player.hp > 0 and position.distance_to(player.position) < PICKUP_RANGE:
		main.collect(self)
		queue_free()
		return
	if _t > LIFETIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var bob := sin(_t * 4.0) * 1.0 if _h <= 0.0 else 0.0
	var y := -_h - 4.0 + bob
	draw_circle(Vector2(0, 1), 3.5, Color(0, 0, 0, 0.3))
	match kind:
		"gears":
			_cog(Vector2(0, y), Color("e0c050"))
		"item":
			var col: Color = Data.ITEMS[item_id]["color"]
			if item_id == "scrap":
				draw_colored_polygon(PackedVector2Array([Vector2(-4, y - 2), Vector2(1, y - 4), Vector2(4, y), Vector2(-1, y + 3)]), col)
			elif item_id == "potion":
				draw_rect(Rect2(-3, y - 4, 6, 7), col)
				draw_rect(Rect2(-3, y - 4, 6, 2), Color("e8e0d0"))
			elif item_id == "memory":
				# 기억 조각: 작은 청록 가루 세 알
				for k in 3:
					var a := TAU * k / 3.0 + _t
					draw_circle(Vector2(cos(a) * 2.5, y + sin(a) * 1.5), 1.4, col)
				draw_circle(Vector2(0, y), 4.5, Color(col, 0.15))
			else:
				# 핵 부품: 빛나는 구슬
				draw_circle(Vector2(0, y), 7.0, Color(col, 0.2 + 0.1 * sin(_t * 6.0)))
				draw_circle(Vector2(0, y), 3.5, col)
				draw_circle(Vector2(-1, y - 1), 1.2, Color(1, 1, 1, 0.8))
		"equip":
			var gcol: Color = Data.GRADES[equip["grade"]]["color"]
			if equip["grade"] >= 1:
				# 좋은 장비는 빛기둥이 솟아요
				draw_rect(Rect2(-2, y - 40, 4, 40), Color(gcol, 0.18 + 0.08 * sin(_t * 5.0)))
			draw_rect(Rect2(-5, y - 4, 10, 8), Color(0.1, 0.1, 0.1))
			draw_rect(Rect2(-4, y - 3, 8, 6), gcol.darkened(0.3))
			draw_rect(Rect2(-4, y - 3, 8, 2), gcol)


func _cog(c: Vector2, col: Color) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + _t * 2.0
		draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * 3.5 - Vector2(1, 1), Vector2(2, 2)), col)
	draw_circle(c, 3.0, col)
	draw_circle(c, 1.2, Color("8a6a20"))
