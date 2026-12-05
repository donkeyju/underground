extends "res://scripts/enemy.gd"
## 부품 도둑쥐. 빠르게 달려와서 톱니를 훔쳐 달아나요!
## 잡으면 훔쳐간 톱니를 돌려받고, 덤으로 톱니를 더 떨어뜨려요.

enum State { ROAM, FLEE, HURT, DEAD }

const SPEED := 95.0
const FLEE_SPEED := 115.0
const FLEE_TIME := 3.5
const STEAL_AMOUNT := 5
const DEATH_TIME := 0.35

var state := State.ROAM
var _t := 0.0


func body_radius() -> float:
	return 6.0


func _physics_process(delta: float) -> void:
	_common(delta)
	_t += delta
	var to_player: Vector2 = player.position - position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector2.RIGHT

	match state:
		State.ROAM:
			if aggro:
				velocity = dir * SPEED
				_face = signf(dir.x) if absf(dir.x) > 0.1 else _face
				if dist < body_radius() + 8.0:
					_steal()
			else:
				velocity = _wander(delta, SPEED)
		State.FLEE:
			var hole = _escape_hole()
			if hole != null:
				# 들판에서 톱니를 훔쳤으면 고철 더미 밑 굴로 도망쳐요 (끝까지 쫓아가면 입구가 드러남)
				var to_hole: Vector2 = hole - position
				velocity = to_hole.normalized() * FLEE_SPEED
				_face = signf(to_hole.x) if absf(to_hole.x) > 0.1 else _face
				if to_hole.length() < 10.0:
					main.on_rat_escaped(self)
					return
			else:
				velocity = -dir * FLEE_SPEED
				_face = -signf(dir.x) if absf(dir.x) > 0.1 else _face
				if _t >= FLEE_TIME:
					_set_state(State.ROAM)
		State.HURT:
			velocity = Vector2.ZERO
			if _t >= 0.15:
				_set_state(State.FLEE)
		State.DEAD:
			velocity = Vector2.ZERO
			if _t >= DEATH_TIME:
				queue_free()
	_move()


func _escape_hole():
	if stolen_gears <= 0 or not main.map_data.has("rat_hole"):
		return null
	return main.map_data["rat_hole"]


func _steal_amount() -> int:
	return STEAL_AMOUNT


func _steal() -> void:
	var n: int = mini(_steal_amount(), main.state.gears)
	if n > 0:
		main.state.add_gears(-n)
		stolen_gears += n
		main.spawn_text(player.position + Vector2(0, -30), "톱니 -%d 도둑맞음!" % n, Color("ffb0a0"))
	else:
		player.take_damage(damage, position)
	_set_state(State.FLEE)


func _set_state(s: State) -> void:
	state = s
	_t = 0.0


func _on_hurt(_strong: bool) -> void:
	_set_state(State.HURT)


func _die(dir: Vector2) -> void:
	super._die(dir)
	_set_state(State.DEAD)


func _blood_color() -> Color:
	return Color("6a6058")


const SPR = preload("res://assets/sprites/rat.png")
const SPR_AI = preload("res://assets/sprites/rat_ai.png")


func _draw() -> void:
	var alpha := 1.0 - _t / DEATH_TIME if state == State.DEAD else 1.0
	_oval(Vector2.ZERO, 8.0, 3.5, Color(0, 0, 0, 0.35 * alpha))
	var run := velocity.length() > 5.0
	var bob := absf(sin(_anim * 22.0)) * -1.5 if run else 0.0
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(_face, 1.0))
	if main.art_pixel:
		var frame := int(_anim * 12.0) % 2 if run else 0
		if state == State.DEAD:
			draw_set_transform(Vector2(0, -1), 0.0, Vector2(_face, -1.0))
		# AI로 그린 그림을 줄여 만든 쥐 (2배 촘촘한 그림을 절반 크기로 그려요 → 털 질감이 살아요)
		draw_texture_rect_region(SPR_AI, Rect2(-11, -12.5, 22, 12.8), Rect2(frame * 50, 0, 50, 29), _mod(alpha))
		draw_set_transform(Vector2(0, bob), 0.0, Vector2(_face, 1.0))
		if stolen_gears > 0:
			draw_circle(Vector2(-4, -10), 4.0, _c(Color("8a6a3a"), alpha))
			draw_circle(Vector2(-4, -12), 1.5, _c(Color("e0c050"), alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_draw_status(-18.0, 14.0)
		return
	# 꼬리
	draw_polyline(PackedVector2Array([Vector2(-6, -4), Vector2(-11, -6 + sin(_anim * 10.0) * 2), Vector2(-15, -3)]), _c(Color("c89a9a"), alpha), 1.2)
	# 훔친 톱니 보따리
	if stolen_gears > 0:
		draw_circle(Vector2(-4, -10), 4.0, _c(Color("8a6a3a"), alpha))
		draw_circle(Vector2(-4, -12), 1.5, _c(Color("e0c050"), alpha))
	_oval(Vector2(0, -5), 7.5, 5.5, Color(0.08, 0.08, 0.08, alpha))
	_oval(Vector2(0, -5), 6.5, 4.5, _c(Color("7a7480"), alpha))
	_oval(Vector2(5, -6), 3.5, 3.0, _c(Color("7a7480"), alpha))       # 머리
	draw_circle(Vector2(3, -10), 2.0, _c(Color("c89a9a"), alpha))      # 귀
	draw_circle(Vector2(8.5, -6), 1.0, _c(Color("ff9eb0"), alpha))     # 코
	if state == State.DEAD:
		draw_line(Vector2(5, -8), Vector2(7, -6), Color(0, 0, 0, alpha), 1.0)
	else:
		draw_rect(Rect2(5.5, -7.5, 1.2, 1.2), Color(0, 0, 0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_status(-18.0, 14.0)
