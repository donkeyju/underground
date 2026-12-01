extends Control
## 가방 화면의 '사람 모양 장비창'.
## 가운데 굴착꾼 그림 주위에 칸이 있어요: 왼쪽 = 안전모·작업복·장갑, 오른쪽 = 무기(+핵 2칸)·장화
## 장착한 장비는 칸 안의 아이콘과 그림 위 색깔로 보여요. 칸을 누르면 slot_pressed 신호가 나가요.

const Data = preload("res://scripts/data.gd")
const ItemIcon = preload("res://scripts/item_icon.gd")

signal slot_pressed(slot: String)

var state                  # game_state
var selected := ""         # 지금 고른 칸

## 칸 위치와, 몸의 어느 부분과 선으로 이을지
const SLOTS := {
	"helmet": {"rect": Rect2(10, 16, 44, 44), "to": Vector2(110, 50), "name": "안전모"},
	"suit": {"rect": Rect2(10, 84, 44, 44), "to": Vector2(108, 100), "name": "작업복"},
	"gloves": {"rect": Rect2(10, 152, 44, 44), "to": Vector2(99, 126), "name": "장갑"},
	"weapon": {"rect": Rect2(196, 38, 44, 44), "to": Vector2(162, 122), "name": "무기"},
	"core0": {"rect": Rect2(196, 102, 20, 20), "to": Vector2.ZERO, "name": ""},
	"core1": {"rect": Rect2(220, 102, 20, 20), "to": Vector2.ZERO, "name": ""},
	"boots": {"rect": Rect2(196, 152, 44, 44), "to": Vector2(141, 180), "name": "장화"},
}


func _ready() -> void:
	custom_minimum_size = Vector2(250, 214)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for id in SLOTS:
			if SLOTS[id]["rect"].grow(3).has_point(event.position):
				slot_pressed.emit(id)
				accept_event()
				return


func _grade_color(slot: String) -> Color:
	var eq = state.equipped.get(slot)
	return Data.GRADES[eq["grade"]]["color"] if eq != null else Color(0, 0, 0, 0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("221913"))
	var font := get_theme_default_font()

	# ── 몸통 그림 ──
	var cx := 125.0
	var skin := Color("e8c39e")
	var has := func(s): return state.equipped.get(s) != null
	var suit_col: Color = _grade_color("suit").darkened(0.35) if has.call("suit") else Color("4a4a52")
	var glove_col: Color = _grade_color("gloves").darkened(0.2) if has.call("gloves") else skin
	var boot_col: Color = _grade_color("boots").darkened(0.3) if has.call("boots") else Color("3a3030")
	_oval(Vector2(cx, 198), 34, 7, Color(0, 0, 0, 0.4))
	draw_rect(Rect2(cx - 15, 130, 12, 44), Color("2b2b33"))               # 다리
	draw_rect(Rect2(cx + 3, 130, 12, 44), Color("2b2b33"))
	draw_rect(Rect2(cx - 17, 172, 16, 14), boot_col)                       # 장화
	draw_rect(Rect2(cx + 1, 172, 16, 14), boot_col)
	draw_rect(Rect2(cx - 32, 76, 12, 44), suit_col.darkened(0.1))          # 팔
	draw_rect(Rect2(cx + 20, 76, 12, 44), suit_col.darkened(0.1))
	draw_rect(Rect2(cx - 20, 70, 40, 62), suit_col)                        # 몸통 (작업복)
	draw_rect(Rect2(cx - 20, 112, 40, 6), Color("7a5230"))                 # 벨트
	draw_circle(Vector2(cx - 26, 124), 7, glove_col)                       # 손 (장갑)
	draw_circle(Vector2(cx + 26, 124), 7, glove_col)
	draw_circle(Vector2(cx, 50), 16, skin)                                 # 머리
	draw_rect(Rect2(cx + 3, 46, 7, 4), Color("1a1a1a"))                    # 고글
	if has.call("helmet"):
		var hc: Color = _grade_color("helmet").darkened(0.15)
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			pts.append(Vector2(cx, 44) + Vector2(cos(a), sin(a)) * 18)
		draw_colored_polygon(pts, hc)
		draw_rect(Rect2(cx - 21, 42, 42, 5), hc.darkened(0.3))
		draw_rect(Rect2(cx - 4, 30, 8, 7), Color("fff4b0"))
	else:
		draw_rect(Rect2(cx - 15, 34, 30, 8), Color("5a3a2a"))              # 머리카락
	# 드릴 (오른손)
	ItemIcon.draw(self, "drill", Vector2(cx + 42, 124), 1.6, Color("b8bcc4"))

	# ── 칸 ──
	for id in SLOTS:
		var d: Dictionary = SLOTS[id]
		var r: Rect2 = d["rect"]
		if d["to"] != Vector2.ZERO:
			var from := Vector2(r.end.x if r.position.x < cx else r.position.x, r.get_center().y)
			draw_line(from, d["to"], Color(1, 0.85, 0.6, 0.25), 1.0)
		var border := Color("6a5440")
		var content_col := Color(0, 0, 0, 0)
		var kind := ""
		var level := 0
		var filled := false
		match id:
			"weapon":
				filled = true
				kind = "drill"
				content_col = Color("b8bcc4")
				level = state.weapon_level
				border = Color("ffd27a")
			"core0", "core1":
				var cid: String = state.cores[int(id.substr(4))]
				filled = cid != ""
				kind = "core"
				content_col = Data.ITEMS[cid]["color"] if filled else Color(1, 1, 1, 0.15)
				if filled:
					border = content_col
			_:
				var eq = state.equipped[id]
				kind = id
				filled = eq != null
				if filled:
					content_col = Data.GRADES[eq["grade"]]["color"]
					border = content_col
					level = eq["level"]
				else:
					content_col = Color(1, 1, 1, 0.12)
		draw_rect(r, Color("2f2620"))
		if selected == id:
			draw_rect(r.grow(2), Color("ffd27a"), false, 2.0)
		draw_rect(r, border, false, 1.0)
		var s := 1.4 if r.size.x > 30 else 0.7
		ItemIcon.draw(self, kind, r.get_center(), s, content_col)
		if level > 0:
			draw_string(font, r.position + Vector2(r.size.x - 18, r.size.y - 3), "+%d" % level, HORIZONTAL_ALIGNMENT_RIGHT, 16, 11, Color.WHITE)
		if d["name"] != "":
			draw_string(font, Vector2(r.position.x - 6, r.end.y + 12), d["name"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 12, 11, Color("c8b8a0"))
	draw_string(font, Vector2(196, 135), "핵 칸", HORIZONTAL_ALIGNMENT_CENTER, 44, 11, Color("9a8a7a"))


func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
