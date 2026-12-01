extends Node
## 자동 테스트: 봇이 대신 플레이하면서 오류가 없는지 확인하고 스크린샷을 찍어요.
## (게임에는 포함되지 않는 개발용 파일)

var main
var t := 0.0
var _next_shot := 0
const SHOTS := [2.5, 7.0, 12.0, 18.0]
var _log_t := 0.0


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	DirAccess.make_dir_recursive_absolute("/tmp/shots")


func _process(delta: float) -> void:
	t += delta
	var p = main.player
	var target = p._nearest_enemy(400.0)
	if target:
		var d: Vector2 = target.position - p.position
		main.joystick.output = d.normalized() if d.length() > 30.0 else Vector2.ZERO
		p.attack_held = d.length() < 60.0
		# 적이 공격 준비 중이면 회피
		if target.state == target.State.WINDUP and target._t > 0.3 and d.length() < 50.0:
			main.joystick.output = -d.normalized()
			p.try_dodge()
		if t > 6.0 and fmod(t, 6.0) < delta:
			p.try_skill()
	else:
		main.joystick.output = Vector2.ZERO
		p.attack_held = false

	_log_t += delta
	if _log_t > 2.0:
		_log_t = 0.0
		print("t=%.1f wave=%d kills=%d hp=%d enemies=%d" % [t, main.wave, main.kills, p.hp, get_tree().get_nodes_in_group("enemies").size()])

	if _next_shot < SHOTS.size() and t >= SHOTS[_next_shot]:
		var img := get_viewport().get_texture().get_image()
		img.save_png("/tmp/shots/shot_%d.png" % _next_shot)
		_next_shot += 1

	if t > 22.0:
		print("DONE wave=%d kills=%d hp=%d" % [main.wave, main.kills, p.hp])
		get_tree().quit()
