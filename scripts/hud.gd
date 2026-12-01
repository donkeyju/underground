extends Control
## 화면 위에 겹쳐 보이는 정보들: 체력바, 웨이브·처치 수, 안내 문구, 게임오버 화면

var main

var _info: Label
var _message: Label
var _message_t := 0.0
var _hint: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_info = _make_label(11, HORIZONTAL_ALIGNMENT_RIGHT)
	_info.anchor_left = 1.0
	_info.anchor_right = 1.0
	_info.offset_left = -200
	_info.offset_right = -10
	_info.offset_top = 8
	_info.offset_bottom = 24
	add_child(_info)

	_message = _make_label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.offset_left = -150
	_message.offset_right = 150
	_message.offset_top = -70
	_message.offset_bottom = -40
	_message.modulate.a = 0.0
	add_child(_message)

	# PC에서만 보이는 키보드 안내
	if not DisplayServer.is_touchscreen_available():
		_hint = _make_label(11, HORIZONTAL_ALIGNMENT_CENTER)
		_hint.text = "WASD 이동 · J 공격(꾹) · K 회피 · L 회전드릴"
		_hint.anchor_top = 1.0
		_hint.anchor_bottom = 1.0
		_hint.anchor_left = 0.5
		_hint.anchor_right = 0.5
		_hint.offset_left = -200
		_hint.offset_right = 200
		_hint.offset_top = -20
		_hint.offset_bottom = -4
		_hint.modulate.a = 0.7
		add_child(_hint)


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func show_message(text: String) -> void:
	_message.text = text
	_message_t = 1.6


func _process(delta: float) -> void:
	_info.text = "웨이브 %d   처치 %d" % [main.wave, main.kills]
	_message_t = maxf(_message_t - delta, 0.0)
	_message.modulate.a = clampf(_message_t / 0.4, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	# 체력바 (왼쪽 위)
	var ratio: float = main.player.hp_ratio()
	var rect := Rect2(10, 10, 110, 9)
	draw_rect(rect.grow(2), Color(0, 0, 0, 0.6))
	draw_rect(rect, Color("3a1a1a"))
	var col := Color("e05040") if ratio > 0.3 else Color("ff2a2a")
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)), col)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, 3)), Color(1, 1, 1, 0.25))


func show_game_over() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.6, 0.6)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -120
	box.offset_right = 120
	box.offset_top = -60
	box.offset_bottom = 60
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	var title := _make_label(22, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "쓰러졌다..."
	box.add_child(title)

	var stats := _make_label(11, HORIZONTAL_ALIGNMENT_CENTER)
	stats.text = "웨이브 %d 도달 · 두더지 %d마리 처치" % [main.wave, main.kills]
	box.add_child(stats)

	var btn := Button.new()
	btn.text = "다시 하기"
	btn.custom_minimum_size = Vector2(120, 34)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(main.restart)
	box.add_child(btn)
