extends Control
## 화면 위에 겹쳐 보이는 정보들: 체력바, 톱니, 무기 정보, 보스 체력바, 안내 문구

const Data = preload("res://scripts/data.gd")

var main
var boss = null     # 싸우는 중인 보스 (없으면 null)

var _info: Label
var _boss_label: Label
var _message: Label
var _goal: Label        # 지금 목표
var _message_t := 0.0
var _message_len := 1.6


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_info = _make_label(11, HORIZONTAL_ALIGNMENT_LEFT)
	_info.position = Vector2(10, 22)
	_info.size = Vector2(240, 30)
	add_child(_info)

	_goal = _make_label(11, HORIZONTAL_ALIGNMENT_LEFT)
	_goal.position = Vector2(10, 54)
	_goal.size = Vector2(330, 16)
	_goal.add_theme_color_override("font_color", Color("9af0e0"))
	add_child(_goal)

	_boss_label = _make_label(11, HORIZONTAL_ALIGNMENT_CENTER)
	_boss_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_label.offset_left = -120
	_boss_label.offset_right = 120
	_boss_label.offset_top = 6
	_boss_label.offset_bottom = 20
	add_child(_boss_label)

	_message = _make_label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.offset_left = -220
	_message.offset_right = 220
	_message.offset_top = -80
	_message.offset_bottom = -50
	_message.modulate.a = 0.0
	add_child(_message)

	# PC에서만 보이는 키보드 안내
	if not DisplayServer.is_touchscreen_available():
		var hint := _make_label(11, HORIZONTAL_ALIGNMENT_CENTER)
		hint.text = "WASD 이동 · J 공격/대화 · K 회피 · L 회전 베기 · H 회복 · E 도끼↔등불 · I 가방"
		hint.anchor_top = 1.0
		hint.anchor_bottom = 1.0
		hint.anchor_left = 0.5
		hint.anchor_right = 0.5
		hint.offset_left = -280
		hint.offset_right = 280
		hint.offset_top = -18
		hint.offset_bottom = -4
		hint.modulate.a = 0.6
		add_child(hint)


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func show_message(text: String, duration := 1.6) -> void:
	_message.text = text
	_message_t = duration
	_message_len = duration


func _process(delta: float) -> void:
	var st = main.state
	var attr: String = st.weapon_attr()
	var attr_text := ""
	match attr:
		"fire": attr_text = " · 화염"
		"elec": attr_text = " · 전기"
		"overload": attr_text = " · 과부하"
	_info.text = "톱니 %d\n도끼 +%d%s" % [st.gears, st.weapon_level, attr_text]

	if boss != null and is_instance_valid(boss) and not boss.dead:
		var title: String = boss.boss_title
		if boss.weak != "":
			title += "  (약점: %s)" % Data.ATTR_INFO[boss.weak]["name"]
		_boss_label.text = title
		_boss_label.visible = true
	else:
		_boss_label.visible = false

	_goal.text = ("◆ " + main.objective) if main.objective != "" else ""
	_message_t = maxf(_message_t - delta, 0.0)
	_message.modulate.a = clampf(_message_t / 0.4, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var p = main.player
	# 체력바 (왼쪽 위)
	var ratio: float = p.hp_ratio()
	var rect := Rect2(10, 8, 120, 10)
	draw_rect(rect.grow(2), Color(0, 0, 0, 0.6))
	draw_rect(rect, Color("3a1a1a"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)), Color("e05040") if ratio > 0.3 else Color("ff2a2a"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, 3)), Color(1, 1, 1, 0.25))
	draw_string(get_theme_default_font(), Vector2(136, 17), "%d/%d" % [p.hp, p.max_hp()], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

	# 보스 체력바 (가운데 위)
	if boss != null and is_instance_valid(boss) and not boss.dead:
		var w := minf(size.x * 0.5, 320.0)
		var br := Rect2(size.x / 2 - w / 2, 22, w, 7)
		draw_rect(br.grow(2), Color(0, 0, 0, 0.7))
		draw_rect(br, Color("3a1a1a"))
		var bratio := clampf(float(boss.hp) / boss.max_hp, 0.0, 1.0)
		draw_rect(Rect2(br.position, Vector2(br.size.x * bratio, br.size.y)), Color("c04030"))
		# 절반 지점 표시 (갑옷이 벗겨지는 곳)
		draw_line(br.position + Vector2(br.size.x / 2, 0), br.position + Vector2(br.size.x / 2, br.size.y), Color(1, 1, 1, 0.5), 1.0)
