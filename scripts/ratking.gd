extends "res://scripts/rat.gd"
## 늙은 쥐왕 (쥐굴의 정예 몬스터). 도둑쥐와 똑같이 움직이지만 덩치가 크고 단단해요.
## 한 번에 톱니를 많이 훔치고, 잡으면 쥐들이 모아 둔 것을 잔뜩 떨어뜨려요.

func _setup() -> void:
	scale = Vector2(1.8, 1.8)   # 그림과 충돌 크기를 함께 키워요


func _steal_amount() -> int:
	return 15


func _knock_resist() -> float:
	return 0.3


func _draw() -> void:
	super._draw()
	if state == State.DEAD:
		return
	# 고철로 만든 왕관
	var run := velocity.length() > 5.0
	var bob := absf(sin(_anim * 22.0)) * -1.5 if run else 0.0
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(_face, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(2, -9), Vector2(3, -13), Vector2(4.5, -10.5), Vector2(6, -14), Vector2(7, -10), Vector2(8.5, -12.5), Vector2(9, -8.5)]), _c(Color("e0c050")))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
