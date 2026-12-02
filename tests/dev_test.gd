extends Node
## 개발자 모드 확인용: 바로가기를 하나씩 불러와서 화면을 찍어 봐요
## 실행: godot res://tests/dev_test.tscn -- --dev   (결과: /tmp/devshots)

var main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save_dev.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	DirAccess.make_dir_recursive_absolute("/tmp/devshots")
	main.dialogue.auto_advance = true
	_run()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run() -> void:
	await _wait(1.0)
	print("DEV=", main.dev, " buttons=", main.buttons.has("dev"))
	main._open_ui("dev")
	await _wait(0.5)
	get_viewport().get_texture().get_image().save_png("/tmp/devshots/00_panel.png")
	await _wait(0.2)
	get_viewport().get_texture().get_image().save_png("/tmp/devshots/00b_panel_done.png")
	main.ui.close()
	var cps: Array = main.dev_checkpoints()
	print("CPS ", cps.size())
	var i := 0
	for cp in cps:
		i += 1
		main.dev_load_checkpoint(cp)
		await _wait(1.5)
		main = get_child(get_child_count() - 1)
		get_viewport().get_texture().get_image().save_png("/tmp/devshots/%02d.png" % i)
		print("LOADED ", cp["label"], " map=", main.map_id, " obj=", main.objective, " gears=", main.state.gears)
	main.dev_goto_map("graveyard")
	await _wait(1.0)
	main = get_child(get_child_count() - 1)
	print("GOTO map=", main.map_id)
	print("DEVDONE")
	get_tree().quit()
