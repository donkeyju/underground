extends Node2D
## 마을 사람. 가까이 가면 머리 위에 말풍선이 뜨고, 공격 버튼이 '대화' 버튼으로 바뀌어요.

var npc_id := ""
var npc_name := ""
var near := false      # 플레이어가 가까이 있는지 (main.gd가 정해줘요)
var _t := 0.0

const TALK_RANGE := 40.0


func _ready() -> void:
	var label := Label.new()
	label.text = npc_name
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("ffe9b0"))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(100, 16)
	label.scale = Vector2.ONE / 2.15 * 1.3   # 카메라 확대와 상관없이 읽기 좋은 크기로
	label.position = Vector2(-50 * label.scale.x, -62)
	add_child(label)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if npc_id != "forge":   # 공방은 사람이 아니라 작업대 자리라서 그림자 없음
		draw_set_transform(Vector2(0, 0.5), 0.0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var bob := sin(_t * 2.0) * 0.6
	match npc_id:
		"smith":   # 조립공 할머니: 흰 머리 쪽, 앞치마, 렌치
			draw_rect(Rect2(-5, -16 + bob, 10, 16), Color("6a4a5a"))
			draw_rect(Rect2(-4, -12 + bob, 8, 11), Color("c8b8a0"))
			draw_circle(Vector2(0, -21 + bob), 5.0, Color("e0bfa0"))
			draw_circle(Vector2(0, -25 + bob), 4.5, Color("e8e8e8"))
			draw_circle(Vector2(-3, -28 + bob), 2.5, Color("e8e8e8"))
			draw_rect(Rect2(6, -14 + bob, 2, 9), Color("8a8f98"))
			draw_rect(Rect2(5, -16 + bob, 4, 3), Color("8a8f98"))
		"shop":    # 고물상: 고철을 잔뜩 짊어진 커다란 등짐
			draw_circle(Vector2(-6, -18 + bob), 8.0, Color("6b4a2b"))
			draw_circle(Vector2(-9, -24 + bob), 2.5, Color("9aa0a8"))
			draw_circle(Vector2(-3, -26 + bob), 2.0, Color("d0606a"))
			draw_rect(Rect2(-4, -16 + bob, 9, 16), Color("4a6a4a"))
			draw_circle(Vector2(1, -21 + bob), 5.0, Color("d8b090"))
			draw_rect(Rect2(-4, -27 + bob, 10, 3), Color("3a3a2a"))
		"chief":   # 촌장: 모자와 지팡이
			draw_rect(Rect2(-5, -17 + bob, 10, 17), Color("4a4a6a"))
			draw_circle(Vector2(0, -22 + bob), 5.0, Color("d8b090"))
			draw_rect(Rect2(-6, -28 + bob, 12, 3), Color("2a2a3a"))
			draw_rect(Rect2(-4, -32 + bob, 8, 5), Color("2a2a3a"))
			draw_rect(Rect2(-2, -17 + bob, 4, 2), Color("e8e8e8"))   # 수염
			draw_line(Vector2(7, -14), Vector2(8, 0), Color("6b4a2b"), 1.5)
	if near:
		# 말풍선
		var y := -42.0 + sin(_t * 5.0) * 1.5
		draw_rect(Rect2(-7, y - 7, 14, 11), Color("fff4d0"))
		draw_colored_polygon(PackedVector2Array([Vector2(-2, y + 4), Vector2(2, y + 4), Vector2(0, y + 7)]), Color("fff4d0"))
		for k in 3:
			draw_circle(Vector2(-3.5 + k * 3.5, y - 1.5), 1.0, Color("3a2a20"))
