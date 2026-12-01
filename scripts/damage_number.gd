extends Node2D
## 맞을 때 튀어 오르는 데미지 숫자예요.

var _label: Label
var _vel := Vector2(0, -60)
var _life := 0.7
var _t := 0.0
var slow := false
var base_scale := Vector2.ONE   # 카메라 확대를 상쇄하는 기본 크기   # 아이템 획득 문구처럼 천천히 떠오르는 글자


func setup(text: String, strong: bool, color: Color) -> void:
	_label = Label.new()
	_label.text = text
	_label.add_theme_font_size_override("font_size", 22 if strong else 11)
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.add_theme_constant_override("outline_size", 4)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(60, 24)
	_label.position = Vector2(-30, -12)
	add_child(_label)
	base_scale = Vector2.ONE / 2.15 * 1.3   # 예전(확대 1.3배)과 같은 크기로 보이게
	scale = base_scale
	_label.size = Vector2(200, 24)
	_label.position = Vector2(-100, -12)
	if strong:
		_vel = Vector2(randf_range(-20, 20), -90)
		scale = base_scale * 0.6
	if slow:
		_vel = Vector2(0, -28)
		_life = 1.3


func _process(delta: float) -> void:
	_t += delta
	position += _vel * delta
	if not slow:
		_vel.y += 160.0 * delta   # 살짝 떠올랐다가 떨어지는 느낌
	# 처음엔 커졌다가 원래 크기로 (톡 튀는 느낌)
	scale = scale.lerp(base_scale, 18.0 * delta)
	modulate.a = clampf(1.0 - (_t - _life * 0.6) / (_life * 0.4), 0.0, 1.0)
	if _t >= _life:
		queue_free()
