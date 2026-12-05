extends Control
## 게임 위에 뜨는 화면들: 가방, 작업대(할머니), 버려진 공방, 고물상, 촌장
## 화면 오른쪽 절반만 덮고, 왼쪽 절반에는 멈춘 게임 화면이 보여요.
## 화면이 열려 있는 동안에는 게임이 멈춰요 (get_tree().paused).

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const EquipDoll = preload("res://scripts/equip_doll.gd")
const Maps = preload("res://scripts/maps.gd")

const GLYPHS := "◈▽ ◇△ ▲◈▽"   # 아이의 첫 고대어 (아직 해석 불가)

var main
var _current := ""
var _selected = null          # 가방에서 고른 장비
var _selected_equipped := false
var _reset_armed := false
var _tab := "gear"            # 버려진 공방 메뉴: "gear"(무기·장비) / "lantern"(등불)
var _bag_tab := "equip"       # 가방 메뉴: "equip"(장비창) / "items"(가방 속)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = _make_theme()
	main.state.changed.connect(func():
		if visible:
			_rebuild())


func is_open() -> bool:
	return visible


func open(which: String) -> void:
	_current = which
	_selected = null
	_doll_slot = ""
	_hint = ""
	_reset_armed = false
	# 땅굴 균열을 본 뒤 할머니 작업대를 처음 열면: 왕실 봉인
	if which == "smith" and main.state.flag("crack_seen"):
		main.state.set_flag("smith_sealed")
	visible = true
	get_tree().paused = true
	main.sound.play("ui_open")
	_rebuild()


func close() -> void:
	if visible:
		main.sound.play("ui_close")
	visible = false
	_current = ""
	get_tree().paused = false
	main.state.save()
	main.end_cinematic()
	for c in get_children():
		c.queue_free()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("bag") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


# ───────── 화면 틀 ─────────

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()

	# 왼쪽 절반: 살짝만 어둡게 (게임 화면이 보이게). 누르면 닫혀요
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.anchor_right = 0.5
	dim.anchor_bottom = 1.0
	dim.gui_input.connect(func(ev):
		if ev is InputEventScreenTouch and ev.pressed:
			close())
	add_child(dim)

	# 오른쪽 절반: 메뉴
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 4
	panel.offset_right = -6
	panel.offset_top = 6
	panel.offset_bottom = -6
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 17)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_button("닫기", close, Vector2(54, 26)))

	match _current:
		"bag":
			title.text = "가방"
			_build_bag(box)
		"smith":
			title.text = "할머니의 작업대"
			_build_grandma(box)
		"forge":
			title.text = "버려진 공방"
			_build_forge(box)
		"shop":
			title.text = "고물상"
			_build_shop(box)
		"chief":
			title.text = "촌장"
			_build_chief(box)
		"clear":
			title.text = "1층 클리어!"
			_build_clear(box)
		"dev":
			title.text = "개발자 모드"
			_build_dev(box)


# ───────── 가방 ─────────

var _doll_slot := ""      # 장비창에서 고른 칸
var _hint := ""


func _build_bag(box: VBoxContainer) -> void:
	var st = main.state
	# 가방 안의 두 칸: 장비창 / 가방 속
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for tb in [["equip", "장비"], ["items", "가방 속 (%d/%d)" % [st.bag.size(), GameState.BAG_SIZE]], ["memory", "기억"]]:
		var key: String = tb[0]
		var b := _button(tb[1], func():
			_bag_tab = key
			_rebuild(), Vector2(0, 24))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _bag_tab == key:
			b.add_theme_stylebox_override("normal", _box(Color("6a5a3e"), Color("ffd27a")))
		tabs.add_child(b)

	if _bag_tab == "memory":
		# 기억 수첩: 기억한 것들 (이야기 진행의 열쇠도 여기)
		var mems: Array = main.story.memories()
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 5)
		scroll.add_child(list)
		if mems.is_empty():
			list.add_child(_label("아직 기억한 것이 없다.", Color("9a8a7a")))
		else:
			# 맨 위: 지금까지의 이야기 (3줄)
			list.add_child(_label("지금까지의 이야기", Color("ffd27a")))
			for line in main.story.summary():
				var sl := _label(line, Color("f0e6d0"))
				sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				sl.custom_minimum_size = Vector2(260, 0)
				list.add_child(sl)
			list.add_child(HSeparator.new())
		# 나중에 알게 된 것(→)이 있는 카드가 위로
		var sorted: Array = mems.filter(func(mm): return mm["insight"] != "") + mems.filter(func(mm): return mm["insight"] == "")
		for mm in sorted:
			list.add_child(_label("◆ " + mm["title"], Color("6ff0dc")))
			var d := _label(mm["text"], Color("d8ccb8"))
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(260, 0)
			list.add_child(d)
			if mm["insight"] != "":
				var ins := _label("→ " + mm["insight"], Color("bfe8ff"))
				ins.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ins.custom_minimum_size = Vector2(260, 0)
				list.add_child(ins)
		return
	if _bag_tab == "equip":
		var doll := EquipDoll.new()
		doll.state = st
		doll.selected = _doll_slot
		doll.slot_pressed.connect(_on_doll_slot)
		doll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(doll)
		box.add_child(_label("체력 %d · 방어 %d · 공격 ×%.2f · 이동 +%d%%" % [st.max_hp(), st.defense(), st.attack_mult(), int(round((st.speed_mult() - 1.0) * 100))], Color("c8b8a0")))
		box.add_child(_label(_attr_desc(st.weapon_attr()), Color("9a8a7a")))
	else:
		box.add_child(_label("톱니 %d · 고철 %d · 통조림 %d" % [st.gears, st.items["scrap"], st.items["potion"]], Color("e0c050")))
		var lp := _label("등불 %d단계 · 기억 조각 %d · 돋보기 유리 %d · 심지 %d · 청동 고리 %d · 결정 파편 %d" % [st.lantern_level, st.items["memory"], st.items["glass"], st.items["wick"], st.items["ring"], st.items["queen_shard"]], Color("6ff0dc"))
		lp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(lp)
		if st.items.get("cart_part", 0) > 0 and not st.flag("cart_fixed"):
			box.add_child(_label("광차 부품 %d" % st.items["cart_part"], Color("c0a070")))
		var core_have := HBoxContainer.new()
		for cid in ["core_fire", "core_elec"]:
			var n: int = st.items[cid]
			var b := _button("%s %d 끼우기" % [Data.ITEMS[cid]["name"], n], func(): st.insert_core(cid), Vector2(0, 24))
			b.add_theme_color_override("font_color", Data.ITEMS[cid]["color"])
			b.disabled = n <= 0 or not st.cores.has("")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			core_have.add_child(b)
		box.add_child(core_have)
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(grid)
		if st.bag.is_empty():
			grid.add_child(_label("비어 있어요.", Color("9a8a7a")))
		for eq in st.bag:
			var cell := IconCell.new()
			cell.kind = eq["slot"]
			cell.col = Data.GRADES[eq["grade"]]["color"]
			cell.title = GameState.equip_name(eq)
			cell.sub = _stat_text(eq)
			cell.custom_minimum_size = Vector2(0, 34)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.focus_mode = Control.FOCUS_NONE
			cell.pressed.connect(func(): _select(eq, false))
			if _selected == eq:
				cell.add_theme_stylebox_override("normal", _box(Color("6a5a3e"), Color("ffd27a")))
			elif _doll_slot == eq["slot"]:
				cell.add_theme_stylebox_override("normal", _box(Color("4a3a2e"), Color("a08a5a")))
			grid.add_child(cell)

	# 고른 것 자세히 보기 (아래쪽)
	var detail := HBoxContainer.new()
	detail.add_theme_constant_override("separation", 6)
	box.add_child(detail)
	if _selected == null:
		var msg := _hint if _hint != "" else ("칸을 누르면 장비를 보거나 뺄 수 있어요" if _bag_tab == "equip" else "장비를 누르면 끼우거나 팔 수 있어요")
		var hl := _label(msg, Color("9a8a7a"))
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_child(hl)
		return
	var eq: Dictionary = _selected
	var info := _label("%s · %s" % [GameState.equip_name(eq), _compare_text(eq)], Data.GRADES[eq["grade"]]["color"])
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(info)
	if _selected_equipped:
		detail.add_child(_button("해제", func():
			st.unequip(eq["slot"])
			_selected = null, Vector2(48, 28)))
	else:
		detail.add_child(_button("장착", func():
			st.equip(eq)
			_selected = null, Vector2(48, 28)))
		detail.add_child(_button("판매 +%d" % GameState.equip_sell_price(eq), func():
			st.sell(eq)
			_selected = null, Vector2(66, 28)))


## 장비창의 칸을 눌렀을 때
func _on_doll_slot(slot: String) -> void:
	var st = main.state
	_doll_slot = slot
	_selected = null
	_hint = ""
	match slot:
		"weapon":
			_hint = "%s +%d — 평생 쓰는 무기" % [Data.WEAPON_NAME, st.weapon_level]
		"core0", "core1":
			var i := int(slot.substr(4))
			if st.cores[i] != "":
				_hint = "%s을(를) 빼서 가방에 넣었어요" % Data.ITEMS[st.cores[i]]["name"]
				st.remove_core(i)
				return
			_hint = "빈 핵 칸이에요. '가방 속'의 끼우기 버튼으로 넣으세요"
		_:
			var eq = st.equipped[slot]
			if eq != null:
				_selected = eq
				_selected_equipped = true
			else:
				_hint = "%s 칸이 비어 있어요. '가방 속'에서 골라 장착하세요" % Data.EQUIP_SLOTS[slot]["name"]
	_rebuild()


func _select(eq: Dictionary, equipped: bool) -> void:
	_selected = eq
	_selected_equipped = equipped
	_doll_slot = eq["slot"]
	_hint = ""
	_rebuild()


func _stat_text(eq: Dictionary) -> String:
	return "%s %d" % [Data.EQUIP_SLOTS[eq["slot"]]["stat_name"], GameState.equip_stat(eq)]


func _compare_text(eq: Dictionary) -> String:
	var mine: int = GameState.equip_stat(eq)
	var cur = main.state.equipped[eq["slot"]]
	var s := _stat_text(eq)
	if _selected_equipped or cur == null:
		return s
	var diff: int = mine - GameState.equip_stat(cur)
	if diff == 0:
		return "%s (같음)" % s
	return "%s (%s%d)" % [s, "▲" if diff > 0 else "▼", absi(diff)]


func _attr_desc(attr: String) -> String:
	match attr:
		"fire": return "속성: 화염 — 맞은 적이 불타요"
		"elec": return "속성: 전기 — 옆의 적에게 튀어요"
		"overload": return "속성: 과부하 — 화상+연쇄, 3타째에 폭발!"
	return "속성: 없음 — 핵 부품을 끼워보세요"


# ───────── 작업대 (강화) ─────────

## 마을 할머니 작업대: 땅굴 균열을 본 뒤로는 왕실 봉인이 붙어 있어요
func _build_grandma(box: VBoxContainer) -> void:
	var st = main.state
	if st.flag("smith_sealed"):
		box.add_child(_talk("작업대에 왕실 봉인이 붙어 있다."))
		var seal := _label("「허가 없는 무기 개조 금지」", Color("d8b0a0"))
		seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(seal)
		box.add_child(_talk("할머니는 아무 말 없이 들판 쪽을 바라본다."))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(spacer)
		return
	box.add_child(_talk("할머니가 말없이 작업대를 내어준다."))
	_build_smith(box)


## 버려진 공방: 처음엔 폐허. 마을 작업대가 봉인되면 누군가 불을 켜 두고 공구 꾸러미를 놓아둬요
func _build_forge(box: VBoxContainer) -> void:
	var st = main.state
	if not st.flag("smith_sealed"):
		box.add_child(_talk("반쯤 가라앉은 옛 공방. 작업대엔 먼지가 쌓였고, 안쪽 벽에 녹슨 등불 틀이 걸려 있다."))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(spacer)
		return
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for tb in [["gear", "무기·장비 강화"], ["lantern", "등불"]]:
		var key: String = tb[0]
		var b := _button(tb[1], func():
			_tab = key
			_rebuild(), Vector2(0, 24))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _tab == key:
			b.add_theme_stylebox_override("normal", _box(Color("6a5a3e"), Color("ffd27a")))
		tabs.add_child(b)
	if _tab == "lantern":
		_build_lantern(box)
	else:
		_build_smith(box)


func _build_lantern(box: VBoxContainer) -> void:
	var st = main.state
	var teal := Color("6ff0dc")
	var info: Dictionary = st.lantern_info()
	box.add_child(_label("기억의 등불 %d단계 — %s" % [st.lantern_level, info["name"]], teal))
	var d := _talk(info["desc"])
	d.add_theme_color_override("font_color", Color("c8e8e0"))
	box.add_child(d)
	var cost: Dictionary = st.lantern_cost()
	if cost.is_empty():
		box.add_child(_label("지금은 더 손볼 수 없다. 더 깊은 곳의 무언가가 필요하다.", Color("9a8a7a")))
		return
	var next: Dictionary = Data.LANTERN_LEVELS[st.lantern_level + 1]
	box.add_child(_label("다음: %d단계 — %s" % [st.lantern_level + 1, next["name"]], teal))
	var nd := _talk(next["desc"])
	nd.add_theme_color_override("font_color", Color("9ac8c0"))
	box.add_child(nd)
	var parts := []
	for k in cost:
		var have: int = st.gears if k == "gears" else st.items.get(k, 0)
		var nm: String = "톱니" if k == "gears" else Data.ITEMS[k]["name"]
		parts.append("%s %d/%d%s" % [nm, have, cost[k], "" if have >= cost[k] else " (부족)"])
	box.add_child(_label("필요: " + " · ".join(parts), Color("c8b8a0")))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var b := _button("등불 손보기", func():
		if st.upgrade_lantern():
			main.sound.play("upgrade")
			main.sound.play("reveal")
			main.spawn_burst(main.player.position + Vector2(0, -20), teal, 18, 90.0), Vector2(0, 30))
	b.disabled = not st.can_upgrade_lantern()
	box.add_child(b)


func _build_smith(box: VBoxContainer) -> void:
	var st = main.state
	box.add_child(_label("가진 것: 톱니 %d · 고철 %d" % [st.gears, st.items["scrap"]], Color("e0c050")))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)

	# 무기
	var lv: int = st.weapon_level
	if lv >= Data.WEAPON_MAX_LEVEL:
		list.add_child(_enhance_row("%s +%d (최대)" % [Data.WEAPON_NAME, lv], [], Callable(), Color("ffd27a")))
	else:
		var now_m := 1.0 + Data.WEAPON_LEVEL_BONUS * lv
		var next_m := 1.0 + Data.WEAPON_LEVEL_BONUS * (lv + 1)
		list.add_child(_enhance_row("%s +%d → +%d  (무기 공격 ×%.2f → ×%.2f)" % [Data.WEAPON_NAME, lv, lv + 1, now_m, next_m],
			st.weapon_enhance_cost(), func(): _do_enhance(st.enhance_weapon()), Color("ffd27a")))

	# 장착한 장비
	var any := false
	for slot in Data.EQUIP_SLOT_ORDER:
		var eq = st.equipped[slot]
		if eq == null:
			continue
		any = true
		var col: Color = Data.GRADES[eq["grade"]]["color"]
		if eq["level"] >= Data.EQUIP_MAX_LEVEL:
			list.add_child(_enhance_row("%s (최대)" % GameState.equip_name(eq), [], Callable(), col))
			continue
		var next: Dictionary = eq.duplicate()
		next["level"] += 1
		var stat_name: String = Data.EQUIP_SLOTS[slot]["stat_name"]
		list.add_child(_enhance_row("%s → +%d  (%s %d → %d)" % [GameState.equip_name(eq), eq["level"] + 1, stat_name, GameState.equip_stat(eq), GameState.equip_stat(next)],
			Data.equip_enhance_cost(eq["level"]), func(): _do_enhance(st.enhance_equipment(eq)), col))
	if not any:
		list.add_child(_label("장착한 장비가 없어요. 가방에서 장비를 끼우면 여기서 강화할 수 있어요.", Color("9a8a7a")))
	box.add_child(_label("핵 부품은 가방에서 무기에 끼울 수 있어요.", Color("9a8a7a")))


func _enhance_row(text: String, cost: Array, on_press: Callable, col: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l := _label(text, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	if cost.is_empty():
		return row
	var cl := _label("고철 %d · 톱니 %d" % [cost[0], cost[1]], Color("c8b8a0"))
	row.add_child(cl)
	var b := _button("강화", on_press, Vector2(56, 28))
	b.disabled = not main.state.can_afford(cost)
	row.add_child(b)
	return row


func _do_enhance(ok: bool) -> void:
	if ok:
		main.sound.play("anvil")
		main.sound.play("upgrade")
		main.spawn_burst(main.player.position + Vector2(0, -12), Color("ffd27a"), 14, 120.0)


# ───────── 고물상 ─────────

func _build_shop(box: VBoxContainer) -> void:
	var st = main.state
	box.add_child(_talk("모리 영감: 사는 거야, 파는 거야?"))
	box.add_child(_label("가진 것: 톱니 %d · 버섯 통조림 %d개" % [st.gears, st.items["potion"]], Color("e0c050")))
	var b := _button("버섯 통조림 사기  (%d 톱니, 체력 +%d)" % [Data.POTION_PRICE, Data.POTION_HEAL], func(): st.buy_potion(), Vector2(0, 32))
	b.disabled = st.gears < Data.POTION_PRICE
	box.add_child(b)

	var normals: Array = st.bag.filter(func(e): return e["grade"] == 0 and e["level"] == 0)
	var total := 0
	for e in normals:
		total += GameState.equip_sell_price(e)
	var sb := _button("가방 속 일반 등급 장비 %d개 모두 팔기  (+%d 톱니)" % [normals.size(), total], func():
		for e in normals:
			st.sell(e), Vector2(0, 32))
	sb.disabled = normals.is_empty()
	box.add_child(sb)
	box.add_child(_label("장비는 가방에서 하나씩 팔 수도 있어요.", Color("9a8a7a")))


# ───────── 개발자 모드 ─────────

func _build_dev(box: VBoxContainer) -> void:
	var st = main.state
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)

	list.add_child(_dev_btn("그림: " + ("픽셀아트 (새 그림)" if main.art_pixel else "도형 (예전)") + "  ← 눌러서 비교", func(): main.dev_toggle_art()))
	list.add_child(_label("바로가기 (그 시점의 진행·장비로)", Color("ffd27a")))
	var g := _dev_grid(list)
	for cp in main.dev_checkpoints():
		var c: Dictionary = cp
		g.add_child(_dev_btn(c["label"], func(): main.dev_load_checkpoint(c)))

	list.add_child(_label("맵 이동 (진행은 그대로)", Color("ffd27a")))
	g = _dev_grid(list)
	for id in Maps.MAPS:
		var mid: String = id
		g.add_child(_dev_btn(Maps.MAPS[id]["name"], func(): main.dev_goto_map(mid)))

	list.add_child(_label("치트", Color("ffd27a")))
	g = _dev_grid(list)
	g.add_child(_dev_btn("무적: " + ("켬" if main.dev_god else "끔"), func():
		main.dev_god = not main.dev_god
		_rebuild()))
	g.add_child(_dev_btn("한 방: " + ("켬" if main.dev_onehit else "끔"), func():
		main.dev_onehit = not main.dev_onehit
		_rebuild()))
	g.add_child(_dev_btn("대화 자동 넘김: " + ("켬" if main.dialogue.auto_advance else "끔"), func():
		main.dialogue.auto_advance = not main.dialogue.auto_advance
		_rebuild()))
	g.add_child(_dev_btn("체력 가득", func():
		main.player.hp = main.player.max_hp()))
	g.add_child(_dev_btn("톱니 +1000", func():
		st.add_gears(1000)
		_rebuild()))
	g.add_child(_dev_btn("재료 채우기", func():
		st.add_item("scrap", 300)
		st.add_item("memory", 40)
		for k in ["glass", "wick", "ring", "queen_shard"]:
			if st.items.get(k, 0) < 1:
				st.add_item(k, 1)
		_rebuild()))
	g.add_child(_dev_btn("무기 +1 (지금 %d)" % st.weapon_level, func():
		st.weapon_level = mini(st.weapon_level + 1, 5)
		st.changed.emit()
		_rebuild()))
	g.add_child(_dev_btn("등불 +1 (지금 %d)" % st.lantern_level, func():
		st.lantern_level = mini(st.lantern_level + 1, 3)
		st.changed.emit()
		_rebuild()))
	list.add_child(HSeparator.new())
	var rb := _dev_btn("정말 지울까요? 한 번 더" if _reset_armed else "개발용 기록 지우고 처음부터", _on_reset)
	list.add_child(rb)
	var note := _label("개발자 모드는 따로 저장돼요. 원래 주소로 들어가면 진짜 진행 기록 그대로예요.", Color("9a8a7a"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(200, 0)
	list.add_child(note)


func _dev_grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	parent.add_child(g)
	return g


func _dev_btn(text: String, on_press: Callable) -> Button:
	var b := _button(text, on_press, Vector2(0, 26))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 11)
	return b


# ───────── 촌장 ─────────

func _build_chief(box: VBoxContainer) -> void:
	box.add_child(_talk("촌장은 문을 반쯤 닫은 채 서 있다."))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var rb := _button("정말 지울까요? 한 번 더 누르면 처음부터" if _reset_armed else "기록 지우고 처음부터", _on_reset, Vector2(0, 26))
	rb.add_theme_color_override("font_color", Color("ff9a8a") if _reset_armed else Color("9a8a7a"))
	box.add_child(rb)


func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		_rebuild()
		return
	main.state.reset_save()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


# ───────── 1층 클리어 ─────────

func _build_clear(box: VBoxContainer) -> void:
	box.add_child(_talk("여왕의 몸속에서 빛나는 유물이 굴러 나왔다. 표면에 낯선 기호가 새겨져 있다."))
	var g := _label(GLYPHS, Color("7af0e0"))
	g.add_theme_font_size_override("font_size", 22)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(g)
	box.add_child(_label("(아직 무슨 뜻인지 알 수 없다. 해독 수첩에 기록되었다)", Color("9a8a7a")))
	box.add_child(_talk("땅 꺼짐이 멈췄다. 여왕이 판 땅굴은 더 깊은 아래로 이어져 있다…  2층은 다음 업데이트에서!"))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(_button("계속 파밍하기", close, Vector2(0, 32)))


# ───────── 도우미 ─────────

func _label(text: String, col := Color("f0e6d8")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	return l


func _talk(text: String) -> Label:
	var l := _label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	return l


func _button(text: String, on_press: Callable, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): main.sound.play("click"))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 11
	var panel := _box(Color("2a1f19"), Color("8a6a4a"))
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(5)
	panel.content_margin_left = 12
	panel.content_margin_right = 12
	panel.content_margin_top = 8
	panel.content_margin_bottom = 8
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("normal", "Button", _box(Color("4a3a2e"), Color("6a5440")))
	t.set_stylebox("hover", "Button", _box(Color("5a4a3a"), Color("8a6a4a")))
	t.set_stylebox("pressed", "Button", _box(Color("3a2e24"), Color("ffd27a")))
	t.set_stylebox("disabled", "Button", _box(Color("2f2620"), Color("3f3428")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color("f0e6d8"))
	t.set_color("font_disabled_color", "Button", Color("6a5e52"))
	t.set_color("font_color", "Label", Color("f0e6d8"))
	return t


## 가방 칸: 아이콘 + 이름 + 능력치를 그려요
class IconCell extends Button:
	const Icon = preload("res://scripts/item_icon.gd")
	var kind := ""
	var col := Color.WHITE
	var title := ""
	var sub := ""

	func _draw() -> void:
		var font := get_theme_default_font()
		Icon.draw(self, kind, Vector2(15, size.y / 2), 1.0, col)
		draw_string(font, Vector2(30, size.y / 2 - 3), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 32, 11, col)
		draw_string(font, Vector2(30, size.y / 2 + 11), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - 32, 11, Color("c8b8a0"))
