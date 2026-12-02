extends Control
## 이야기 전달 장치 두 가지 (story.gd가 불러요)
## 1) 회상 컷: "아하!" 하는 순간, 앞에서 본 장면이 액자 속 그림으로 1초 남짓 스쳐요 (글 없이)
## 2) 장 제목: 새 장에 들어갈 때 화면 가운데 크게 「연의 장 — 지워진 이름」

var main                  # 소리를 울리려고 (main.gd가 넣어줘요)
var _kind := ""
var _a := 0.0            # 회상 컷이 보이는 정도 (0~1)
var _t := 0.0
var _title: Label
var _sub: Label

const SEPIA := Color(0.16, 0.13, 0.1)
const INK := Color(0.86, 0.8, 0.68)
const TEAL := Color(0.45, 1.0, 0.9)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Label.new()
	_sub = Label.new()
	for l in [_title, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.anchor_left = 0.0
		l.anchor_right = 1.0
		l.modulate.a = 0.0
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 6)
		add_child(l)
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color("f0e6d0"))
	_title.anchor_top = 0.36
	_sub.add_theme_font_size_override("font_size", 14)
	_sub.add_theme_color_override("font_color", Color("9af0e0"))
	_sub.anchor_top = 0.47


## 회상 컷: "glow"(등불 빛) / "rubbing"(탁본 두 칸) / "cups"(컵 둘·침대 둘) / "hum"(멈춘 노래) / "seal"(봉인 도장)
func show_flash(kind: String) -> void:
	_kind = kind
	_t = 0.0
	if main:
		main.sound.play("reveal", -3.0, 0.75)
	var tw := create_tween()
	tw.tween_property(self, "_a", 1.0, 0.35)
	tw.tween_interval(1.1)
	tw.tween_property(self, "_a", 0.0, 0.45)
	await tw.finished


## 장 제목이 떠 있는 중인지 (그동안 다른 알림·대화는 잠깐 기다려요)
func title_busy() -> bool:
	return _title.modulate.a > 0.02


func show_title(title: String, sub: String) -> void:
	_title.text = title
	_sub.text = sub
	if main:
		main.sound.play("page")
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(_sub, "modulate:a", 1.0, 0.9)
	tw.tween_interval(1.8)
	tw.tween_property(_title, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(_sub, "modulate:a", 0.0, 0.7)


func _process(delta: float) -> void:
	_t += delta
	if _a > 0.0:
		queue_redraw()


func _draw() -> void:
	if _a <= 0.01:
		return
	var sz := size
	var c := Vector2(sz.x / 2.0, sz.y * 0.3)
	var r := Rect2(c - Vector2(90, 54), Vector2(180, 108))
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.35 * _a))
	draw_rect(r.grow(4), Color(0.5, 0.42, 0.3, _a))
	draw_rect(r, Color(SEPIA, _a))
	var a := _a
	match _kind:
		"glow":   # 누리 앞에서 빛난 등불
			draw_circle(c, 34.0 + sin(_t * 6.0) * 2.0, Color(TEAL, 0.18 * a))
			draw_rect(Rect2(c + Vector2(-8, -12), Vector2(16, 22)), Color(0.3, 0.24, 0.18, a))
			draw_rect(Rect2(c + Vector2(-5, -8), Vector2(10, 14)), Color(TEAL, a))
			draw_circle(c + Vector2(34, 18), 7.0, Color(INK, 0.6 * a))   # 작은 손
		"rubbing":   # 탁본: 지워진 이름 두 칸
			draw_rect(Rect2(c + Vector2(-60, -36), Vector2(120, 72)), Color(INK, a))
			for i in 2:
				draw_rect(Rect2(c + Vector2(-44 + i * 48, -18), Vector2(40, 18)), Color(0.3, 0.28, 0.25, a), false, 2.0)
			draw_line(c + Vector2(-20, 20), c + Vector2(20, 20), Color(0.3, 0.28, 0.25, a), 1.0)
		"cups":   # 컵 둘, 작은 침대 둘
			for i in 2:
				var p := c + Vector2(-52 + i * 26, -20)
				draw_rect(Rect2(p, Vector2(14, 16)), Color(INK, a))
				draw_rect(Rect2(p + Vector2(14, 4), Vector2(4, 6)), Color(INK, a), false, 1.0)
			for i in 2:
				var b := c + Vector2(8 + i * 36, 6)
				draw_rect(Rect2(b, Vector2(30, 14)), Color(0.5, 0.36, 0.24, a))
				draw_rect(Rect2(b + Vector2(2, -4), Vector2(8, 6)), Color(INK, a))
		"hum":   # 늘 같은 곳에서 멈추는 노래
			for i in 5:
				var p := c + Vector2(-60 + i * 22, sin(i * 1.3) * 10.0)
				draw_circle(p, 4.0, Color(INK, a))
				draw_line(p + Vector2(4, 0), p + Vector2(4, -16), Color(INK, a), 1.5)
			draw_line(c + Vector2(48, -24), c + Vector2(48, 24), Color(0.8, 0.3, 0.25, a), 2.0)   # 멈춤
		"seal":   # 빈칸마다 찍힌 왕실 봉인
			draw_rect(Rect2(c + Vector2(-60, -36), Vector2(120, 72)), Color(INK, a))
			for i in 3:
				var p := c + Vector2(-34 + i * 34, 0)
				draw_circle(p, 10.0, Color(0.7, 0.15, 0.15, 0.85 * a))
				draw_circle(p, 6.0, Color(INK, 0.3 * a))
