extends Node
## 그림 비교 스크린샷 (개발용)
var main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.dialogue.auto_advance = true
	_run()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run() -> void:
	await _wait(0.5)
	var cps: Array = main.dev_checkpoints()
	main.dev_load_checkpoint(cps[1])
	await _wait(1.0)
	main = get_child(get_child_count() - 1)
	main.dev_god = true
	var p: Vector2 = main.player.position
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for i in 3:
		var r = main.spawn_minion(p + Vector2(40 + i * 22, -10 + i * 14), "rat")
		if r: r.set_process(false); r.set_physics_process(false)
	var m = main.spawn_minion(p + Vector2(-50, 16), "mole")
	if m: m.set_process(false); m.set_physics_process(false)
	await _wait(0.6)
	get_viewport().get_texture().get_image().save_png("/tmp/art_rats.png")
	get_tree().quit()
