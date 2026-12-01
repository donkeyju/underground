extends Control
## 화면 오른쪽의 동그란 버튼(공격, 회피, 스킬)이에요.
## 여러 손가락 동시 터치를 지원해서, 조이스틱으로 움직이면서 버튼을 누를 수 있어요.

signal pressed                    # 누른 순간
signal held_changed(held: bool)   # 누르고 있는지 상태가 바뀔 때

var label_text := ""
var radius := 24.0
var base_color := Color.GRAY
var cooldown_source: Callable     # 남은 쿨타임 비율(0~1)을 알려주는 함수

var _touch_index := -1
var _held := false
var _label: Label
var _press_anim := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	_label = label
	label.text = label_text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_constant_override("line_spacing", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var local := make_input_local(event) as InputEventScreenTouch
	var center := size / 2.0
	if event.pressed and _touch_index == -1 and local.position.distance_to(center) <= radius * 1.3:
		_touch_index = event.index
		_set_held(true)
		_press_anim = 1.0
		pressed.emit()
	elif not event.pressed and event.index == _touch_index:
		_touch_index = -1
		_set_held(false)


func _set_held(h: bool) -> void:
	if _held != h:
		_held = h
		held_changed.emit(h)


func _process(delta: float) -> void:
	_press_anim = maxf(_press_anim - delta * 6.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := radius * (1.0 - _press_anim * 0.1)
	var cd: float = cooldown_source.call() if cooldown_source.is_valid() else 0.0

	# 반투명: 버튼 밑의 적과 공격 예고가 보이게 (누르고 있을 때만 조금 진해짐)
	draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.15))
	var col := base_color.darkened(0.3) if _held else base_color
	col.a = 0.7 if _held else 0.42
	draw_circle(c, r, col)
	draw_arc(c, r, 0, TAU, 32, Color(1, 1, 1, 0.4), 2.0)

	# 쿨타임: 남은 만큼 어둡게 덮어요 (시계 방향으로 줄어듦)
	if cd > 0.0:
		var pts := PackedVector2Array([c])
		var steps := 24
		for i in steps + 1:
			var ang := -PI / 2.0 + TAU * cd * float(i) / steps
			pts.append(c + Vector2(cos(ang), sin(ang)) * r)
		draw_colored_polygon(pts, Color(0, 0, 0, 0.6))


func set_label(text: String) -> void:
	if _label and _label.text != text:
		_label.text = text


## 눌린 상태를 강제로 풀어요 (화면이 열릴 때)
func reset() -> void:
	_touch_index = -1
	_set_held(false)
