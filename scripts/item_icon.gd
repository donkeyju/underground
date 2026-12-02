extends RefCounted
## 아이템 아이콘을 그리는 도우미예요. (그림 파일 대신 도형으로 그린 임시 아이콘)
## 사용법: ItemIcon.draw(그릴_곳, "helmet", 가운데_위치, 크기배율, 색)

static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	var dark := col.darkened(0.45)
	match kind:
		"helmet":
			_half_circle(ci, c + Vector2(0, 3) * s, 9 * s, col)
			ci.draw_rect(Rect2(c + Vector2(-11, 2) * s, Vector2(22, 3) * s), dark)
			ci.draw_rect(Rect2(c + Vector2(-3, -4) * s, Vector2(6, 5) * s), Color("fff4b0"))
		"suit":
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-10, -7) * s, c + Vector2(-4, -9) * s, c + Vector2(4, -9) * s, c + Vector2(10, -7) * s,
				c + Vector2(12, -1) * s, c + Vector2(7, 0) * s, c + Vector2(7, 9) * s, c + Vector2(-7, 9) * s,
				c + Vector2(-7, 0) * s, c + Vector2(-12, -1) * s]), col)
			ci.draw_rect(Rect2(c + Vector2(-7, 2) * s, Vector2(14, 2) * s), dark)
			ci.draw_line(c + Vector2(0, -9) * s, c + Vector2(0, 9) * s, dark, 1.0)
		"gloves":
			ci.draw_rect(Rect2(c + Vector2(-6, -3) * s, Vector2(12, 11) * s), col)
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-6 + i * 3, -8) * s, Vector2(2.5, 6) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-10, -1) * s, Vector2(5, 3) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-6, 6) * s, Vector2(12, 2) * s), dark)
		"boots":
			ci.draw_rect(Rect2(c + Vector2(-6, -9) * s, Vector2(8, 14) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-6, 3) * s, Vector2(14, 6) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-7, 8) * s, Vector2(16, 2) * s), dark)
			ci.draw_rect(Rect2(c + Vector2(-6, -9) * s, Vector2(8, 2) * s), dark)
		"axe":
			# 발굴꾼의 도끼: 비스듬한 자루 + 반달 날
			ci.draw_line(c + Vector2(-9, 9) * s, c + Vector2(5, -7) * s, Color("6b4a2b"), 3.0 * s)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -10) * s, c + Vector2(9, -11) * s, c + Vector2(12, -4) * s, c + Vector2(8, 1) * s, c + Vector2(3, -3) * s]), col)
			ci.draw_line(c + Vector2(9, -11) * s, c + Vector2(12, -4) * s, Color(1, 1, 1, 0.7), 1.0)
			ci.draw_line(c + Vector2(3, -3) * s, c + Vector2(6, -7) * s, dark, 1.0)
		"lantern":
			ci.draw_rect(Rect2(c + Vector2(-5, -6) * s, Vector2(10, 13) * s), Color("4a3a2a"))
			ci.draw_rect(Rect2(c + Vector2(-3, -4) * s, Vector2(6, 9) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-2, -10) * s, Vector2(4, 4) * s), Color("8a7a60"))
		"core_fire", "core_elec", "core":
			ci.draw_circle(c, 8 * s, Color(col, 0.25))
			ci.draw_circle(c, 5 * s, col)
			ci.draw_circle(c + Vector2(-1.5, -1.5) * s, 1.6 * s, Color(1, 1, 1, 0.8))
		"scrap":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -2) * s, c + Vector2(1, -7) * s, c + Vector2(7, -1) * s, c + Vector2(0, 6) * s]), col)
		"potion":
			ci.draw_rect(Rect2(c + Vector2(-5, -6) * s, Vector2(10, 12) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-5, -6) * s, Vector2(10, 3) * s), Color("e8e0d0"))
		"gears":
			for i in 6:
				var a := TAU * i / 6.0
				ci.draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * 6 * s - Vector2(1.5, 1.5) * s, Vector2(3, 3) * s), col)
			ci.draw_circle(c, 5 * s, col)
			ci.draw_circle(c, 2 * s, dark)


static func _half_circle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, col)
