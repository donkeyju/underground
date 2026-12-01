extends Node
const Pickup = preload("res://scripts/pickup.gd")
## 자동 테스트: 봇이 파밍 → 강화 → 보스전까지 대신 플레이하면서 오류를 확인하고 스크린샷을 찍어요.
## (게임에는 포함되지 않는 개발용 파일)

var main
var t := 0.0
var phase := "farm"
var _log_t := 0.0
var _shots := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	DirAccess.make_dir_recursive_absolute("/tmp/shots")


func _shot(name: String) -> void:
	if _shots.has(name):
		return
	_shots[name] = true
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)
	print("shot ", name)


func _process(delta: float) -> void:
	t += delta
	var p = main.player
	var st = main.state

	if t > 1.0 and not _shots.has("00_village"):
		_shot("00_village")
		main.change_map("field", "west")
	if t > 2.5 and not _shots.has("01_field"):
		_shot("01_field")

	match phase:
		"farm":
			_fight(p, 300.0)
			if t > 24.0:
				print("FARM RESULT gears=%d scrap=%d bag=%d potion=%d cores=%d/%d memory=%d glass=%d rat_hole=%s" % [st.gears, st.items["scrap"], st.bag.size(), st.items["potion"], st.items["core_fire"], st.items["core_elec"], st.items["memory"], st.items["glass"], st.flag("rat_hole")])
				p.attack_held = false
				main.joystick.output = Vector2.ZERO
				if main.map_id != "field":
					main.load_map("field", "west")
				p.position = Vector2(640, 640)
				phase = "gate"
				_log_t = 0.0
		"gate":
			# 무기 +0으로 균열에 들어가면 밀려나야 해요
			if _log_t < 0.6:
				main.joystick.output = Vector2(0, 1)
			elif _log_t < 0.7:
				main.joystick.output = Vector2.ZERO
				_shot("01b_crack_blocked")
				print("GATE weapon=%d map=%s y=%.0f crack_seen=%s state=%s vel=%s joy=%s trans=%s" % [st.weapon_level, main.map_id, p.position.y, st.flag("crack_seen"), p.state, p.velocity, main.joystick.output, main._transitioning])
			else:
				phase = "upgrade"
		"upgrade":
			p.attack_held = false
			main.joystick.output = Vector2.ZERO
			st.add_gears(2000)
			st.add_item("scrap", 300)
			st.add_item("core_fire", 1)
			st.add_item("core_elec", 1)
			for slot in ["helmet", "suit", "gloves", "boots"]:
				st.bag.append(st.make_equipment(slot, 2))
			for eq in st.bag.duplicate():
				if eq["grade"] == 2 and st.equipped[eq["slot"]] == null:
					st.equip(eq)
			main._open_ui("bag")
			phase = "bag_shot"
			_log_t = 0.0
		"bag_shot":
			if _log_t > 0.5:
				_shot("02_bag")
				if not st.bag.is_empty() and main.ui._selected == null:
					main.ui._on_doll_slot("helmet")
			if _log_t > 0.8:
				_shot("03_bag_selected")
				main.ui.close()
				main._open_ui("smith")
				phase = "smith_shot"
				_log_t = 0.0
		"smith_shot":
			if _log_t > 0.5 and not _shots.has("04_smith"):
				_shot("04_smith")
				for i in 5:
					st.enhance_weapon()
				for slot in st.equipped:
					if st.equipped[slot] != null:
						st.enhance_equipment(st.equipped[slot])
						st.enhance_equipment(st.equipped[slot])
				st.insert_core("core_fire")
				st.insert_core("core_elec")
				print("ENHANCED weapon=+%d attr=%s atk=%.2f hp=%d def=%d" % [st.weapon_level, st.weapon_attr(), st.attack_mult(), st.max_hp(), st.defense()])
			if _log_t > 0.8:
				_shot("05_smith_after")
				main.ui.close()
				# 버려진 공방 (들판)
				main.load_map("field", "west")
				p.position = Vector2(600, 250)
				phase = "forge"
				_log_t = 0.0
		"forge":
			if _log_t > 0.25 and not _shots.has("05a_workshop"):
				_shot("05a_workshop")
				main._open_ui("forge")
			if _log_t > 0.4 and not _shots.has("05b_forge_gear"):
				_shot("05b_forge_gear")
				main.ui._tab = "lantern"
				main.ui._rebuild()
			if _log_t > 0.7 and not _shots.has("05c_forge_lantern"):
				_shot("05c_forge_lantern")
				st.add_item("memory", 50)
				st.add_item("glass", 2)
				st.add_item("wick", 1)
				st.add_item("queen_shard", 1)
				print("LANTERN upgrade1=%s upgrade2=%s level=%d" % [st.upgrade_lantern(), st.upgrade_lantern(), st.lantern_level])
			if _log_t > 1.0:
				_shot("05d_forge_lantern_max")
				main.ui.close()
				# 가라앉은 집 문 찾기: 문 앞에서 등불 들기
				p.position = Vector2(1150, 684)
				p.facing = Vector2(0, -1)
				phase = "hidden"
				_log_t = 0.0
		"hidden":
			main.lantern_held = _log_t < 1.4
			if _log_t > 0.3 and not _shots.has("10_lantern_field"):
				_shot("10_lantern_field")
			if _log_t > 1.6:
				print("HIDDEN sunken_door=%s charge=%.1f" % [st.flag("sunken_door"), main.lantern_charge])
				_shot("11_door_found")
				main.joystick.output = Vector2(0, -1)
				phase = "house_enter"
				_log_t = 0.0
		"house_enter":
			if main.map_id == "sunken_house":
				main.joystick.output = Vector2.ZERO
				if _log_t > 0.8:
					_shot("12_house_dark")
					p.position = Vector2(268, 184)
					p.facing = Vector2(0, -1)
					phase = "house"
					_log_t = 0.0
			elif _log_t > 3.0:
				print("HOUSE NOT ENTERED pos=%s" % p.position)
				main.load_map("sunken_house", "in")
		"house":
			main.lantern_held = _log_t < 2.0
			if _log_t > 1.2 and not _shots.has("13_house_musicbox"):
				_shot("13_house_musicbox")
				print("MUSIC playing=%s wick_taken=%s wick=%d" % [main._music.playing, st.flag("house_wick"), st.items["wick"]])
			if _log_t > 2.2:
				st.set_flag("rat_hole")
				main.change_map("field", "house")
				phase = "den_go"
				_log_t = 0.0
		"den_go":
			if _log_t > 1.0:
				main.load_map("rat_den", "in")
				phase = "den"
				_log_t = 0.0
		"den":
			_fight(p, 300.0)
			if _log_t > 0.6 and not _shots.has("14_rat_den"):
				_shot("14_rat_den")
			if _log_t > 8.0:
				var kings := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "ratking")
				print("DEN after 8s gears=%d kings_alive=%d" % [st.gears, kings.size()])
				p.attack_held = false
				main.joystick.output = Vector2.ZERO
				main._open_ui("shop")
				phase = "shop_shot"
				_log_t = 0.0
		"shop_shot":
			if _log_t > 0.5:
				_shot("06_shop")
				main.ui.close()
				p.hp = p.max_hp()
				main.load_map("field", "crack")
				main.joystick.output = Vector2(0, 1)
				phase = "tunnel"
				_log_t = 0.0
		"tunnel":
			if main.map_id == "tunnel" and _log_t > 1.2:
				main.joystick.output = Vector2(1, 0)
				_shot("06b_tunnel")
			if main.map_id == "tunnel" and _log_t > 1.6:
				main.joystick.output = Vector2.ZERO
				main.lantern_held = true
			if _log_t > 2.0:
				_shot("06c_tunnel_lantern")
				main.lantern_held = false
				print("TUNNEL via crack map=%s overlay vis=%s size=%s dark=%s mat=%s" % [main.map_id, main._overlay.visible, main._overlay.size, main._overlay.dark, main._overlay.material])
				main.load_map("nest", "west")
				phase = "boss"
		"boss":
			_fight(p, 600.0)
			if main.queen != null and main.queen.phase == 2:
				_shot("07_boss_phase2")
			elif main.queen != null and main.queen.state != main.queen.State.SLEEP:
				if t > 34.0:
					_shot("08_boss_phase1")
			if main.ui.is_open() and main.ui._current == "clear":
				_shot("09_clear")
				print("QUEEN DEFEATED at t=%.1f" % t)
				main.ui.close()
				phase = "done"
				_log_t = 0.0
			if t > 110.0:
				print("BOSS NOT DEFEATED. queen hp=%s" % (str(main.queen.hp) if main.queen else "none"))
				phase = "done"
		"done":
			if _log_t > 1.0:
				print("DONE gears=%d defeated=%s" % [st.gears, st.queen_defeated])
				get_tree().quit()

	_log_t += delta
	if phase in ["farm", "boss", "den"] and fmod(t, 4.0) < delta:
		var qhp: String = str(main.queen.hp) if main.queen else "-"
		print("t=%.1f phase=%s hp=%d gears=%d enemies=%d queen=%s" % [t, phase, p.hp, st.gears, get_tree().get_nodes_in_group("enemies").size(), qhp])


func _fight(p, rng: float) -> void:
	if p.hp < p.max_hp() * 0.4:
		p.try_potion()
	var target = p._nearest_enemy(rng)
	# 근처에 적이 없으면 떨어진 아이템 주으러 가기
	if phase in ["farm", "den"] and (target == null or p.position.distance_to(target.position) > 120.0):
		var best = null
		var bd := 160.0
		for c in main.world.get_children():
			if c is Pickup and c.position.distance_to(p.position) < bd:
				bd = c.position.distance_to(p.position)
				best = c
		if best:
			main.joystick.output = (best.position - p.position).normalized()
			p.attack_held = false
			return
	if phase == "boss" and main.queen != null and not main.queen.dead:
		target = main.queen
		# 여왕이 땅속에 있을 땐 피해 다니기
		if main.queen.state == main.queen.State.SLEEP:
			main.joystick.output = (main.queen.position - p.position).normalized()
			p.attack_held = false
			return
		if not main.queen.can_be_hit():
			var away: Vector2 = (p.position - main.queen.position).normalized()
			main.joystick.output = away.rotated(PI / 2)
			p.attack_held = false
			return
	if target:
		var d: Vector2 = target.position - p.position
		main.joystick.output = d.normalized() if d.length() > 26.0 else Vector2.ZERO
		p.attack_held = d.length() < 60.0
		if fmod(t, 5.0) < get_process_delta_time():
			p.try_skill()
	else:
		p.attack_held = false
		main.joystick.output = Vector2(1, 0) if phase == "boss" else Vector2(1, 0.2 * sin(t)).normalized()
