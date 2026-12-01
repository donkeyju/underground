extends Control
## 왼쪽 화면에 나타나는 가상 조이스틱이에요.
## 화면 왼쪽 아무 곳이나 터치하면 그 자리에 조이스틱이 생겨요 (플로팅 조이스틱).
## 손가락을 끌면 그 방향이 output 값(길이 0~1)으로 나와요. 플레이어가 이 값을 읽어 움직여요.

var output := Vector2.ZERO

const RADIUS := 34.0         # 조이스틱이 움직일 수 있는 반경
const DEAD_ZONE := 0.15      # 아주 살짝 건드린 건 무시
const AREA := 0.45           # 화면 왼쪽 45%가 조이스틱 영역

var _touch_index := -1       # 지금 조이스틱을 잡고 있는 손가락 번호 (-1 = 없음)
var _base := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var local := make_input_local(event) as InputEventScreenTouch
		if event.pressed and _touch_index == -1 and local.position.x < size.x * AREA and local.position.y > size.y * 0.15:
			_touch_index = event.index
			_base = local.position
			_knob = local.position
			_update_output()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			output = Vector2.ZERO
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var local := make_input_local(event) as InputEventScreenDrag
		_knob = local.position
		# 손가락이 반경 밖으로 나가면 받침대가 따라와요
		var v := _knob - _base
		if v.length() > RADIUS:
			_base = _knob - v.normalized() * RADIUS
		_update_output()
		queue_redraw()


func _update_output() -> void:
	var v := (_knob - _base) / RADIUS
	if v.length() < DEAD_ZONE:
		output = Vector2.ZERO
	else:
		output = v.limit_length(1.0)


func _draw() -> void:
	var active := _touch_index != -1
	var base := _base if active else Vector2(size.x * 0.13, size.y * 0.74)
	var knob := _knob if active else base
	var a := 0.55 if active else 0.25
	draw_circle(base, RADIUS + 6, Color(0, 0, 0, a * 0.5))
	draw_arc(base, RADIUS + 6, 0, TAU, 32, Color(1, 1, 1, a), 2.0)
	draw_circle(knob, 14, Color(1, 1, 1, a + 0.15))


## 화면(가방 등)이 열릴 때 조이스틱을 놓은 상태로 되돌려요
func reset() -> void:
	_touch_index = -1
	output = Vector2.ZERO
	queue_redraw()
