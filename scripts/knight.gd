extends "res://scripts/mole.gd"
## 망각의 기사: 흰 가면을 쓴 왕의 기사. 땅굴에서 길을 막아요.
## 움직임은 새끼 두더지와 같아요 (다가와서 빨간 ! 뒤 창으로 찌르기). 쓰러지면 연기처럼 흩어져요.


func _setup() -> void:
	speed = randf_range(66.0, 78.0)


func _ready() -> void:
	super._ready()
	_set_state(State.ROAM)   # 땅에서 솟아나지 않고 바로 걸어와요
	main.spawn_burst(position + Vector2(0, -10), Color("8a8a96"), 10, 60.0)


func body_radius() -> float:
	return 8.0


func _knock_resist() -> float:
	return 0.6


func _blood_color() -> Color:
	return Color("9a9aa6")   # 피 대신 잿빛 연기


func _draw() -> void:
	var alpha := 1.0 - _t / DEATH_TIME if state == State.DEAD else 1.0
	_oval(Vector2.ZERO, 9.0, 4.5, Color(0, 0, 0, 0.35 * alpha))
	var shake := Vector2(randf_range(-1, 1), 0) if state == State.WINDUP else Vector2.ZERO
	var moving := velocity.length() > 5.0 and state == State.ROAM
	var bob := absf(sin(_anim * 10.0)) * -1.2 if moving else 0.0
	draw_set_transform(shake + Vector2(0, bob), 0.0, Vector2(_face, 1.0))
	var armor := Color("5a5e66")
	if state == State.WINDUP:
		armor = armor.lerp(Color("903030"), _t / WINDUP_TIME * 0.6)
	draw_rect(Rect2(-4, -6, 3, 6), _c(Color("3a3e46"), alpha))
	draw_rect(Rect2(1, -6, 3, 6), _c(Color("3a3e46"), alpha))
	draw_rect(Rect2(-6, -18, 12, 13), _c(armor, alpha))
	draw_rect(Rect2(-6, -10, 12, 2), _c(Color("3a3e46"), alpha))
	draw_circle(Vector2(0, -23), 5.0, _c(Color("4a4e56"), alpha))
	draw_circle(Vector2(1, -23), 3.4, _c(Color("e8e6e0"), alpha))   # 흰 가면
	draw_rect(Rect2(0, -24, 1, 1), Color(0, 0, 0, alpha))
	draw_rect(Rect2(2.5, -24, 1, 1), Color(0, 0, 0, alpha))
	# 창
	var reach := 6.0 if state == State.LUNGE else 0.0
	draw_line(Vector2(4, -12), Vector2(16 + reach, -12), _c(Color("8a8e96"), alpha), 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(16 + reach, -14), Vector2(21 + reach, -12), Vector2(16 + reach, -10)]), _c(Color("c8ccd4"), alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == State.WINDUP:
		draw_rect(Rect2(-1.5, -38, 3, 7), Color("ff4030"))
		draw_rect(Rect2(-1.5, -29, 3, 3), Color("ff4030"))
	_draw_status(-34.0, 16.0)
