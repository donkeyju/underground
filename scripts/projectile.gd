extends Node2D
## 여왕이 뱉는 고철 덩어리. 날아가다가 플레이어에 닿으면 피해를 줘요.

var main
var player
var damage := 10
var velocity := Vector2.ZERO
var life := 1.8
var _t := 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	position += velocity * delta
	if player.position.distance_to(position + Vector2(0, 10)) < 11.0:
		player.take_damage(damage, position)
		main.spawn_burst(position, Color("8a8f98"), 6, 90.0)
		queue_free()
		return
	if _t >= life:
		main.spawn_burst(position, Color("8a8f98"), 4, 60.0)
		queue_free()
	queue_redraw()


func _draw() -> void:
	# 바닥 그림자 (날아가는 높이감)
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		pts.append(Vector2(cos(a) * 4, 10 + sin(a) * 2))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, _t * 12.0, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -3), Vector2(1, -5), Vector2(5, -1), Vector2(2, 4), Vector2(-4, 3)]), Color("8a8f98"))
	draw_line(Vector2(-3, -1), Vector2(3, 1), Color("5a5e66"), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
