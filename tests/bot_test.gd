extends Node
const Pickup = preload("res://scripts/pickup.gd")
## 자동 테스트: 봇이 1층 이야기를 처음부터 끝까지 대신 플레이하면서 오류를 확인하고 스크린샷을 찍어요.
## (게임에는 포함되지 않는 개발용 파일)

var main
var st
var p
var t := 0.0
var fighting := false
var fight_target = null       # 특정 대상 (여왕 등)
var _shots := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	st = main.state
	p = main.player
	main.dialogue.auto_advance = true
	_run()


func _shot(name: String) -> void:
	if _shots.has(name):
		return
	_shots[name] = true
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)
	print("shot ", name)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, timeout: float, label: String) -> bool:
	var t0 := t
	while not cond.call():
		if t - t0 > timeout:
			print("TIMEOUT: ", label, " map=", main.map_id, " pos=", p.position, " obj=", main.objective)
			return false
		await get_tree().process_frame
	print("OK: ", label, " (t=%.1f) obj=%s" % [t, main.objective])
	return true


func _idle() -> bool:
	return not main.cutscene and not main._transitioning


## 대화창이 떠 있을 때 스크린샷
func _shot_dialogue(name: String) -> void:
	await _until(func(): return main.dialogue.visible, 5.0, "dialogue " + name)
	await _wait(0.3)
	_shot(name)


func _talk_to(id: String, pos: Vector2) -> void:
	await _until(_idle, 20.0, "idle before " + id)
	p.position = pos
	await _wait(0.15)
	if main.nearby_npc == null or main.nearby_npc.npc_id != id:
		print("NOT NEAR ", id, " nearby=", main.nearby_npc.npc_id if main.nearby_npc else "none")
		return
	main.interact()


func _goto(map: String, entry: String, pos = null) -> void:
	await _until(_idle, 20.0, "idle before goto " + map)
	if main.map_id != map:
		main.load_map(map, entry)
		await _wait(0.1)
	if pos != null:
		p.position = pos
	await _wait(0.1)


func _set_hand(h: String) -> void:
	if main.hand != h:
		main.toggle_hand()


func _run() -> void:
	# 1) 프롤로그 (밤의 우물 → 할머니 → 아침 포고령)
	await _wait(2.6)
	_shot("00_prologue_night")
	await _shot_dialogue("01_prologue_dialogue")
	await _until(func(): return main.ui == null or st.flag("proclamation"), 40.0, "proclamation")
	_shot("02_proclamation")
	await _until(func(): return st.flag("prologue_done") and _idle(), 20.0, "prologue_done")
	_shot("03_after_prologue")

	# 2) 연
	await _talk_to("yeon", Vector2(500, 352))
	await _shot_dialogue("04_yeon")
	await _until(func(): return st.flag("yeon_done") and _idle(), 20.0, "yeon_done")

	# 3) 약초꾼 의뢰
	await _talk_to("herbalist", Vector2(860, 280))
	await _until(func(): return st.flag("herb_quest") and _idle(), 20.0, "herb_quest")

	# 4) 들판: 바구니 → 회중시계(등불 배우기) → 비석 3개
	await _goto("field", "west", Vector2(124, 440))
	await _until(func(): return st.flag("basket"), 5.0, "basket")
	p.position = Vector2(470, 420)
	await _until(func(): return st.flag("watch_found") and _idle(), 20.0, "watch_found")
	_set_hand("lantern")
	p.position = Vector2(470, 392)
	await _wait(0.5)
	_shot("05_watch_lantern")
	await _until(func(): return st.flag("watch_done") and _idle(), 20.0, "watch_done")
	for s in [["stone1", Vector2(330, 145)], ["stone2", Vector2(880, 675)], ["stone3", Vector2(1176, 190)]]:
		p.position = s[1]
		await _until(func(): return st.flag(s[0]) and _idle(), 20.0, s[0])
	await _until(func(): return st.flag("stones_done"), 2.0, "stones_done")
	_set_hand("axe")

	# 5) 잠깐 파밍
	fighting = true
	await _wait(10.0)
	fighting = false
	main.joystick.output = Vector2.ZERO
	p.attack_held = false
	print("FARM gears=%d scrap=%d memory=%d" % [st.gears, st.items["scrap"], st.items["memory"]])

	# 6) 균열: 무기 +0 이면 밀려남
	await _goto("field", "west", Vector2(640, 640))
	main.joystick.output = Vector2(0, 1)
	await _wait(0.6)
	main.joystick.output = Vector2.ZERO
	_shot("06_crack_blocked")
	print("GATE map=%s crack_seen=%s" % [main.map_id, st.flag("crack_seen")])

	# 7) 마을: 할머니 작업대 봉인, 약초꾼이 주인공을 잊음
	await _goto("village", "east")
	await _talk_to("smith", Vector2(262, 262))
	await _wait(0.6)
	_shot("07_smith_sealed")
	main.ui.close()
	await _talk_to("herbalist", Vector2(860, 280))
	await _shot_dialogue("08_herbalist_forgot")
	await _until(func(): return st.flag("herb_forgot") and _idle(), 20.0, "herb_forgot")

	# 8) 강화: 버려진 공방 (반쪽 메뉴)
	st.add_gears(3000)
	st.add_item("scrap", 300)
	st.add_item("core_fire", 1)
	st.add_item("core_elec", 1)
	for slot in ["helmet", "suit", "gloves", "boots"]:
		st.bag.append(st.make_equipment(slot, 2))
	for eq in st.bag.duplicate():
		if st.equipped[eq["slot"]] == null:
			st.equip(eq)
	st.insert_core("core_fire")
	st.insert_core("core_elec")
	for i in 3:
		st.bag.append(st.make_equipment(["helmet", "gloves", "boots"][i], i % 3))
	await _goto("field", "west")
	await _talk_to("forge", Vector2(600, 250))
	await _wait(0.6)
	_shot("09_forge_half")
	for i in 5:
		st.enhance_weapon()
	main.ui._tab = "lantern"
	main.ui._rebuild()
	await _wait(0.3)
	_shot("10_forge_lantern")
	main.ui.close()
	main._open_ui("bag")
	await _wait(0.5)
	_shot("11_bag_equip")
	main.ui._bag_tab = "items"
	main.ui._rebuild()
	await _wait(0.3)
	_shot("12_bag_items")
	main.ui.close()
	print("ENHANCED weapon=+%d attr=%s atk=%.2f" % [st.weapon_level, st.weapon_attr(), st.attack_mult()])

	# 9) 균열 아래로 → 땅굴
	await _goto("field", "west", Vector2(640, 630))
	main.joystick.output = Vector2(0, 1)
	await _until(func(): return main.map_id == "tunnel", 5.0, "enter tunnel")
	main.joystick.output = Vector2.ZERO
	await _wait(0.8)
	_shot("13_tunnel")
	# 잊힌 경비봇 문양 (등불)
	_set_hand("lantern")
	p.position = Vector2(150, 222)
	await _until(func(): return st.flag("bot_glyph_done") and _idle(), 20.0, "bot_glyph")
	# 끊긴 철로
	_set_hand("axe")
	p.position = Vector2(560, 340)
	await _until(func(): return st.flag("rails_seen") and _idle(), 20.0, "rails_seen")
	_shot("14_rails")
	fighting = true
	await _until(func(): return st.items.get("cart_part", 0) >= 3, 40.0, "cart parts from bots")
	fighting = false
	main.joystick.output = Vector2.ZERO
	p.attack_held = false
	if st.items.get("cart_part", 0) < 3:
		st.add_item("cart_part", 3)
	await _talk_to("cart", Vector2(560, 352))
	await _wait(0.8)
	_shot("15_cart_ride")
	await _until(func(): return st.flag("cart_fixed") and _idle() and p.position.x > 760, 20.0, "crossed chasm")
	# 기사단 습격
	p.position = Vector2(950, 340)
	await _until(func(): return main.cutscene, 5.0, "knights appear")
	await _wait(0.4)
	_shot("16_knights")
	await _until(_idle, 10.0, "knights intro done")
	fighting = true
	await _until(func(): return st.flag("knights_done"), 40.0, "knights_done")
	fighting = false

	# 10) 여왕
	p.hp = p.max_hp()
	await _goto("nest", "west")
	fight_target = main.queen
	fighting = true
	await _until(func(): return st.queen_defeated, 70.0, "queen defeated")
	fighting = false
	fight_target = null
	main.joystick.output = Vector2.ZERO
	p.attack_held = false
	await _until(func(): return main.story._crystal != null and _idle(), 20.0, "crystal appears")
	_set_hand("lantern")
	p.position = main.story._crystal.position + Vector2(-30, 20)
	await _wait(0.6)
	_shot("17_crystal")
	await _until(func(): return st.flag("crystal_done") and _idle(), 30.0, "crystal_done")
	_set_hand("axe")

	# 11) 에필로그
	await _goto("village", "east")
	await _until(func(): return st.flag("epilogue_start") and _idle(), 20.0, "epilogue_start")
	_shot("18_epilogue_night")
	p.position = Vector2(255, 250)
	await _until(func(): return st.flag("letter_seen") and _idle(), 20.0, "letter_seen")
	_set_hand("lantern")
	p.position = Vector2(240, 250)
	await _shot_dialogue("19_letter")
	await _until(func(): return st.flag("letter_read"), 20.0, "letter_read")
	await _until(func(): return main.story.silhouette_alpha > 0.9, 20.0, "silhouette")
	_shot("20_silhouette")
	await _until(func(): return st.flag("epilogue_done") and _idle(), 20.0, "epilogue_done")
	print("DONE obj=%s gears=%d" % [main.objective, st.gears])
	get_tree().quit()


func _process(delta: float) -> void:
	t += delta
	if t > 400.0:
		print("GLOBAL TIMEOUT")
		get_tree().quit()
	if fighting and _idle():
		_fight()


func _fight() -> void:
	if p.hp < p.max_hp() * 0.4:
		p.try_potion()
	var target = fight_target if fight_target != null and is_instance_valid(fight_target) and not fight_target.dead else p._nearest_enemy(500.0)
	if fight_target == main.queen and main.queen != null:
		if main.queen.state == main.queen.State.SLEEP:
			main.joystick.output = (main.queen.position - p.position).normalized()
			p.attack_held = false
			return
		if not main.queen.can_be_hit():
			main.joystick.output = (p.position - main.queen.position).normalized().rotated(PI / 2)
			p.attack_held = false
			return
	# 바로 옆에 떨어진 아이템이 있으면 먼저 줍기
	var near_pick = null
	for c in main.world.get_children():
		if c is Pickup and c.position.distance_to(p.position) < 90.0:
			near_pick = c
			break
	if near_pick != null and fight_target == null:
		p.attack_held = false
		main.joystick.output = (near_pick.position - p.position).normalized()
		return
	if target:
		var d: Vector2 = target.position - p.position
		main.joystick.output = d.normalized() if d.length() > 26.0 else Vector2.ZERO
		p.attack_held = d.length() < 60.0
		if fmod(t, 5.0) < get_process_delta_time():
			p.try_skill()
	else:
		# 주변에 적이 없으면 떨어진 아이템 줍기
		var best = null
		var bd := 200.0
		for c in main.world.get_children():
			if c is Pickup and c.position.distance_to(p.position) < bd:
				bd = c.position.distance_to(p.position)
				best = c
		p.attack_held = false
		main.joystick.output = (best.position - p.position).normalized() if best else Vector2(sin(t * 0.5), cos(t * 0.3)).normalized()
