extends Control
## 화면 아래 1/3을 덮는 대화창이에요.
## - 한 줄씩 타자 치듯 글자가 나오고, 화면을 누르면 다음 줄로 넘어가요.
##   (글자가 아직 나오는 중에 누르면 그 줄을 바로 다 보여줘요)
## - 위쪽 2/3에는 게임 화면(말하는 사람들)이 그대로 보여요.
##
## 쓰는 법 (story.gd에서):  await dialogue.show_lines(["설명 한 줄", {"who": "연", "text": "…"}])
##   who가 없으면 '지문'(이름 없는 설명), glyph = true면 고대어처럼 크게·청록색으로

signal _advance
signal _chosen(index: int)

const TYPE_SPEED := 30.0    # 1초에 나오는 글자 수

var auto_advance := false   # 자동 테스트용: 누르지 않아도 넘어가요
var auto_choice := 0        # 자동 테스트용: 고르기에서 고를 번호
var _choosing := false
var main_ref               # 소리용 (main.gd가 넣어줘요)
var _band: Panel
var _name: Label
var _text: RichTextLabel
var _arrow: Label
var _typing := false
var _t := 0.0


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_band = Panel.new()
	_band.anchor_left = 0.0
	_band.anchor_right = 1.0
	_band.anchor_top = 2.0 / 3.0
	_band.anchor_bottom = 1.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.05, 0.9)
	sb.border_color = Color("8a6a4a")
	sb.border_width_top = 2
	_band.add_theme_stylebox_override("panel", sb)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_band)

	_name = Label.new()
	_name.position = Vector2(24, 10)
	_name.add_theme_font_size_override("font_size", 13)
	_name.add_theme_color_override("font_color", Color("ffd27a"))
	_band.add_child(_name)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.fit_content = false
	_text.anchor_right = 1.0
	_text.anchor_bottom = 1.0
	_text.offset_left = 24
	_text.offset_top = 32
	_text.offset_right = -40
	_text.offset_bottom = -10
	_text.add_theme_font_size_override("normal_font_size", 14)
	_text.add_theme_color_override("default_color", Color("f0e6d8"))
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(_text)

	_arrow = Label.new()
	_arrow.text = "▼"
	_arrow.anchor_left = 1.0
	_arrow.anchor_right = 1.0
	_arrow.anchor_top = 1.0
	_arrow.anchor_bottom = 1.0
	_arrow.offset_left = -30
	_arrow.offset_top = -26
	_arrow.add_theme_color_override("font_color", Color("ffd27a"))
	_band.add_child(_arrow)


## 여러 줄을 차례대로 보여주고, 다 끝나면 돌아와요
func show_lines(lines: Array) -> void:
	visible = true
	for line in lines:
		var who := ""
		var text := ""
		var glyph := false
		var inner := false
		if line is Dictionary:
			who = line.get("who", "")
			text = line.get("text", "")
			glyph = line.get("glyph", false)
			inner = line.get("inner", false)
		else:
			text = str(line)
		_name.text = who
		_name.visible = who != ""
		if inner:
			# 주인공의 속마음 (1층에 3번만): 가운데, 옅은 하늘색
			_text.text = "[center][color=#bfe8ff]%s[/color][/center]" % text
		elif glyph:
			_text.text = "[center][font_size=26][color=#7af0e0]%s[/color][/font_size][/center]" % text
		elif who == "":
			_text.text = "[color=#d8ccb8]%s[/color]" % text   # 지문은 살짝 흐린 색
		else:
			_text.text = text
		_text.visible_ratio = 0.0
		_typing = true
		_t = 0.0
		await _advance
	visible = false


## 고르기: 한 줄을 보여주고 버튼 중 하나를 누를 때까지 기다려요. 고른 번호를 돌려줘요
func show_choice(line, options: Array) -> int:
	visible = true
	var who := ""
	var text := str(line)
	if line is Dictionary:
		who = line.get("who", "")
		text = line.get("text", "")
	_name.text = who
	_name.visible = who != ""
	_text.text = text if who != "" else "[color=#d8ccb8]%s[/color]" % text
	_text.visible_ratio = 1.0
	_typing = false
	_choosing = true
	var row := HBoxContainer.new()
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 24
	row.offset_right = -24
	row.offset_top = -46
	row.offset_bottom = -10
	row.add_theme_constant_override("separation", 10)
	_band.add_child(row)
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		for st_name in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("3a3028") if st_name != "pressed" else Color("5a4a36")
			sb.border_color = Color("c8a868")
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(4)
			b.add_theme_stylebox_override(st_name, sb)
		var idx := i
		b.pressed.connect(func():
			if main_ref:
				main_ref.sound.play("click")
			_chosen.emit(idx))
		row.add_child(b)
	if auto_advance:
		get_tree().create_timer(0.4).timeout.connect(func(): _chosen.emit(auto_choice))
	var picked: int = await _chosen
	row.queue_free()
	_choosing = false
	visible = false
	return picked


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _typing:
		var total := maxi(_text.get_total_character_count(), 1)
		_text.visible_ratio = minf(_t * TYPE_SPEED / total, 1.0)
		if _text.visible_ratio >= 1.0:
			_typing = false
			_t = 0.0
	_arrow.visible = not _typing and not _choosing and fmod(_t, 0.8) < 0.5
	if auto_advance and not _typing and _t > 0.25:
		_advance.emit()


func _input(event: InputEvent) -> void:
	if not visible or _choosing:
		return
	var tap := false
	if event is InputEventScreenTouch and event.pressed:
		tap = true
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_J]:
		tap = true
	if not tap:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_typing = false
		_text.visible_ratio = 1.0
		_t = 0.0
	else:
		_advance.emit()
