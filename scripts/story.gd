extends Node
## 이야기 감독: 1층의 장면(컷신)을 순서대로 펼쳐요.
## - '지금 목표'는 진행 표시(state.flags)를 보고 그때그때 계산해요 → 저장·불러오기를 해도 꼬이지 않아요
## - 장면은 '장소'에 붙어 있어요 (맵 이름 + 그 맵의 특별한 것 위치). 위치를 옮겨도 장면은 따라가요
## - 대사 원칙: 설명하지 않는다, 감정을 말하지 않는다, 한 마디 이하 (00 문서 13장)
##
## 장면 함수 안의 await = "이게 끝날 때까지 기다렸다가 다음 줄로" 라는 뜻이에요.

const GLYPHS := "◈▽ ◇△ ▲◈▽"
const Nuri = preload("res://scripts/nuri.gd")
const Sfx = preload("res://scripts/sfx.gd")

var main
var st                      # main.state (줄여 쓰기)
var nuri = null             # 따라다니는 누리
var well_glow := 0.0        # 우물 빛 세기 (special.gd가 읽어요)
var silhouette_alpha := 0.0 # 성벽 위 그림자
var _busy := false          # 장면 진행 중
var _knights_spawned := false
var _npcs := {}             # 이 맵에 이야기로 세운 사람들
var _well_knights: Array = []
var _recapped := false
var _mem_count := -1
var _mem_check := 0.0
var jars_lit := 0.0         # 모리 가게의 병이 빛나는 정도 (등불 설명 장면)
var _gate_msg := 0.0
const WELL := Vector2(460, 336)   # 우물 앞쪽 (등불로 비출 자리)
const DEEP_GATE := Vector2(340, 280)


func _ready() -> void:
	st = main.state


# ───────── 지금 목표 ─────────

func objective() -> String:
	if not st.flag("prologue_done"):
		return ""
	if not st.flag("mori_lantern"):
		return "등불이 왜 빛났을까 — 모리 영감의 가게"
	if not st.flag("yeon_done"):
		return "우물을 조사하는 사람 — 우물가"
	if not st.flag("herb_quest"):
		return "약초꾼의 부탁 — 동쪽 문"
	if not st.flag("basket"):
		return "약초 바구니 — 들판 서쪽"
	if not st.flag("watch_done"):
		return "누리가 멈춘 곳 — 등불로 비추기" if st.flag("watch_found") else "누리가 앞장선다 — 따라가기"
	if not st.flag("stones_done"):
		return "누리가 따라 하는 글자 — 비석 (%d/3)" % _stone_count()
	if not st.flag("crack_seen"):
		return "◇△ = 아래 — 땅의 금"
	if st.weapon_level < 1:
		return "금을 뚫을 도끼 — 버려진 공방" if st.flag("smith_sealed") else "금을 뚫을 도끼 — 할머니의 작업대"
	if not st.flag("cart_fixed"):
		if main.map_id == "tunnel" and st.flag("rails_seen"):
			return "끊긴 철로 — 광차 부품 (%d/3)" % mini(st.items.get("cart_part", 0), 3)
		return "아래로 — 균열 속 땅굴"
	# 1층 확장: 동(두더지 여왕) + 북·남·서 세 장 → 등불 2단계 → 우물 → 우물 아래
	var chap := _chapter_objective()
	if chap != "":
		return chap
	if st.lantern_level < 2:
		return "부품이 모였다 — 버려진 공방에서 등불 손보기"
	if not st.flag("well_open"):
		return "자장가의 끝 — 우물을 등불로 비추기"
	if not st.flag("swallower_done"):
		return "봉인이 풀렸다 — 우물 아래"
	if not st.flag("epilogue_start"):
		return "마을로"
	if not st.flag("letter_read"):
		return "할머니 집 앞" if not st.flag("letter_seen") else "편지를 등불로 비추기"
	return "아래로"


## 세 장(과 동쪽 여왕) 중 진행 중인 것의 목표
func _chapter_objective() -> String:
	match main.map_id:
		"tunnel", "nest":
			if not st.flag("crystal_done"):
				return "여왕이 삼킨 결정 — 등불로 비추기" if st.queen_defeated else "땅꺼짐의 원인 — 여왕의 둥지"
		"gate_road":
			if not st.flag("archive_done"):
				return "연이 숨긴 기록 — 성벽 아래" if not st.flag("drain_door") else "연이 숨긴 기록 — 배수로 안으로"
		"archive":
			if not st.flag("archive_done"):
				return "연이 숨긴 기록 — 명부"
			if not st.flag("lens_taken"):
				return "연의 책상 위"
		"junk_hill":
			if not st.flag("jar_found"):
				return "먹히기 전에 — 쥐가 물어 간 기억"
		"graveyard":
			if not st.flag("namebird_done"):
				return "할머니가 밤마다 가는 곳 — 묘지 안쪽"
			if not st.flag("grave_done"):
				return "할머니가 밤마다 가는 곳 — 이름 없는 묘비"
	if st.flag("jar_found") and not (st.flag("jar_returned") or st.flag("jar_sold")):
		return "기억을 팔까 — 모리 영감" if st.flag("jar_to_mori") else "기억을 돌려줄까 — 빈 요람 앞의 여자"
	if (st.flag("jar_returned") or st.flag("jar_sold")) and not st.flag("ring_got"):
		return "모리 영감"
	if st.flag("cradle_seen") and not st.flag("mori_quest"):
		return "그 여자의 기억 — 모리 영감"
	var rem: Array = []
	if not st.flag("crystal_done"):
		rem.append("동")
	if not st.flag("lens_taken"):
		rem.append("북")
	if not st.flag("grave_done"):
		rem.append("남")
	if not st.flag("ring_got"):
		rem.append("서")
	if rem.is_empty():
		return ""
	return "등불을 완성할 부품 — 남은 길: " + "·".join(rem) if rem.size() < 4 else "남은 길: " + "·".join(rem)


func _stone_count() -> int:
	var n := 0
	for s in ["stone1", "stone2", "stone3"]:
		if st.flag(s):
			n += 1
	return n


# ───────── 맵에 들어올 때 ─────────

func on_map_loaded(id: String) -> void:
	_npcs.clear()
	_knights_spawned = false
	silhouette_alpha = 0.0
	well_glow = 0.0
	# 누리 (프롤로그 뒤로는 늘 함께)
	nuri = null
	if st.flag("prologue_done"):
		_spawn_nuri(main.player.position + Vector2(-18, 4))
	_chapter_title(id)
	if not _recapped:
		_recapped = true
		if st.flag("prologue_done") and not (id == "village" and (st.flag("swallower_done") and not st.flag("epilogue_done"))):
			_recap()
	match id:
		"village":
			if st.flag("prologue_done"):
				_npc("board", "포고문", Vector2(540, 300))
			_well_knights.clear()
			if st.flag("proclamation") and not st.flag("well_open"):
				_well_knights.append(_npc("knight", "", Vector2(432, 372), false))
				_well_knights.append(_npc("knight", "", Vector2(488, 372), false))
			if st.flag("prologue_done"):
				_npc("woman", "", Vector2(662, 514), true)
			if st.flag("well_open"):
				well_glow = 0.6
				_npc("wellgate", "우물", Vector2(460, 352))
			if st.flag("proclamation") and not st.flag("yeon_done"):
				_npc("yeon", "연", Vector2(522, 352))
			if st.flag("proclamation"):
				_npc("herbalist", "약초꾼", Vector2(880, 272))
			if not st.flag("prologue_done"):
				_prologue()
			elif st.flag("swallower_done") and not st.flag("epilogue_done"):
				_epilogue_start()
			elif st.flag("archive_done") and not st.flag("yeon_gone"):
				_yeon_gone()
		"tunnel":
			_npc("cart", "광차", Vector2(585, 340))
			if st.flag("cart_fixed"):
				_npc("cart_east", "광차", Vector2(775, 340))
		"nest":
			if st.queen_defeated and not st.flag("crystal_done"):
				_spawn_crystal(Vector2(470, 290))
		"sunken_house":
			st.set_flag("house_seen")
		"well_bottom":
			if st.flag("swallower_done"):
				main.add_special("deepgate", DEEP_GATE)


# ───────── 매 프레임: 장소에 닿으면 장면 시작 ─────────

func _process(_delta: float) -> void:
	_gate_msg = maxf(_gate_msg - _delta, 0.0)
	_mem_check -= _delta
	if _mem_check <= 0.0:
		_mem_check = 0.5
		var n := memories().size()
		if main.cutscene or main.flash.title_busy():
			return   # 장면·장 제목이 끝난 뒤에 알려요
		if _mem_count >= 0 and n > _mem_count:
			main.hud.show_message("◆ 기억 수첩에 새 기억", 1.8)
			main.sound.play("memory")
		_mem_count = n
	if _busy or main.cutscene or main._transitioning or main.ui.is_open():
		return
	main.objective = objective()
	var p: Vector2 = main.player.position
	match main.map_id:
		"field":
			_field_triggers(p)
		"tunnel":
			_tunnel_triggers(p)
		"nest":
			if st.queen_defeated and not st.flag("crystal_done") and _crystal != null and main.is_lit(_crystal.position):
				_crystal_song()
		"archive":
			if not st.flag("archive_done") and p.distance_to(Vector2(150, 190)) < 46.0:
				_archive()
		"graveyard":
			if st.flag("namebird_done") and not st.flag("grave_done") and main.is_lit(Vector2(450, 668)):
				_keeper_grave()
		"well_bottom":
			if st.flag("swallower_done") and p.distance_to(DEEP_GATE) < 34.0 and _gate_msg <= 0.0:
				_gate_msg = 4.0
				main.hud.show_message("2층 '잊힌 마을'은 다음 업데이트에서", 3.0)
		"village":
			if st.flag("prologue_done") and not st.flag("cradle_seen") and p.distance_to(Vector2(662, 514)) < 56.0:
				_cradle()
				return
			if st.flag("crystal_done") and st.lantern_level >= 2 and not st.flag("well_open") and main.is_lit(WELL):
				_well_open()
				return
			if st.flag("epilogue_start") and not st.flag("letter_read"):
				var lp := Vector2(235, 232)
				if p.distance_to(lp) < 30.0:
					if main.is_lit(lp):
						_letter_read()
					elif not st.flag("letter_seen"):
						_letter_first()
			if st.flag("epilogue_done") and silhouette_alpha > 0.0 and p.y < 200.0:
				silhouette_alpha = maxf(silhouette_alpha - 0.02, 0.0)   # 다가가면 사라짐
	# 누리 앞장서기: 회중시계로
	if nuri != null:
		nuri.lead_to = Vector2(470, 380) if main.map_id == "field" and st.flag("basket") and not st.flag("watch_found") else null


func _field_triggers(p: Vector2) -> void:
	if st.flag("herb_quest") and not st.flag("basket") and p.distance_to(Vector2(124, 436)) < 26.0:
		st.set_flag("basket")
		main.hud.show_message("약초 바구니", 1.4)
	if st.flag("prologue_done") and not st.flag("watch_found") and p.distance_to(Vector2(470, 372)) < 60.0:
		_watch_found()
		return
	elif st.flag("watch_seen") and not st.flag("watch_done"):
		_watch_read()
		return
	# 비석
	for s in [["stone1", Vector2(330, 120), ""], ["stone2", Vector2(880, 650), ""], ["stone3", Vector2(1180, 170), "stone3_seen"]]:
		if st.flag(s[0]) or (s[2] != "" and not st.flag(s[2])):
			continue
		if p.distance_to(s[1]) < 40.0:
			_stone(s[0], s[1])
			return


func _tunnel_triggers(p: Vector2) -> void:
	if st.flag("bot_glyph") and not st.flag("bot_glyph_done"):
		_say_once("bot_glyph_done", ["아무도 없는 곳을 지키던 기계.", "몸체에 우물과 같은 문양."])
	elif st.flag("record_seen") and not st.flag("record_done"):
		_say_once("record_done", ["왕실 기록 한 장.", "'땅꺼짐의 날' 아래, 한 줄이 깨끗하게 비어 있다."])
	elif not st.flag("rails_seen") and p.x > 540.0 and absf(p.y - 340.0) < 120.0:
		_say_once("rails_seen", ["철로가 끊겨 있다.", "기울어진 광차. 바퀴와 축이 없다."])
	elif st.flag("cart_fixed") and not st.flag("knights_done") and not _knights_spawned and p.x > 940.0:
		_knights()
	elif _knights_spawned and get_tree().get_nodes_in_group("knights").is_empty():
		_knights_spawned = false
		_say_once("knights_done", ["쓰러진 기사들은 연기처럼 흩어졌다."])


# ───────── 말을 걸었을 때 (main.interact가 먼저 물어봐요) ─────────

func on_talk(npc) -> bool:
	match npc.npc_id:
		"yeon":
			_yeon()
			return true
		"herbalist":
			_herbalist()
			return true
		"cart", "cart_east":
			_cart(npc)
			return true
		"chief":
			_chief()
			return true
		"woman":
			_woman()
			return true
		"wellgate":
			main.change_map("well_bottom", "in")
			return true
		"shop":
			if st.flag("prologue_done") and not st.flag("mori_lantern"):
				_mori_lantern()
				return true
			return _mori()
		"board":
			_board()
			return true
	return false


# ───────── 장면들 ─────────

func _prologue() -> void:
	_begin()
	main.set_night(true)
	main.hand = "lantern"
	var p = main.player
	p.position = Vector2(460, 470)
	p.facing = Vector2(0, -1)
	await _wait(0.8)
	main.play_lullaby()
	await _say(["잠이 오지 않는 밤이면, 이 노래를 흥얼거린다.", "어디서 배웠는지는 모른다. 부모의 얼굴도.", "늘, 여기까지다."])
	main._music.stop()
	await _wait(0.6)
	main.shake(5.0)
	await _say(["땅이 울렸다."])
	main.cinematic_zoom(1.3, 0.0, Vector2(460, 330))
	var tw := create_tween()
	tw.tween_property(self, "well_glow", 1.0, 1.4)
	await _wait(1.0)
	await _say(["우물 속에서 청록빛이 스며 나온다."])
	await _wait(0.4)
	await _say(["작은 손이 우물 가장자리를 붙잡는다."])
	_spawn_nuri(Vector2(460, 300))
	nuri.hold = true
	nuri.alpha = 0.0
	var tw2: Tween = nuri.create_tween()
	tw2.tween_property(nuri, "alpha", 1.0, 0.8)
	tw2.parallel().tween_property(nuri, "position", Vector2(460, 345), 1.2)
	await _tw(tw2)
	await _walk(Vector2(460, 392))
	nuri.point_dir = Vector2(0.6, 0.4)
	await _wait(0.4)
	main.spawn_burst(p.position + Vector2(-6, -34), Color("6ff0dc"), 16, 70.0)
	await _say(["등불이 청록으로 빛났다.", "나를 향해."])
	await _say([{"who": "누리", "text": GLYPHS, "glyph": true}])
	nuri.point_dir = Vector2.ZERO
	await _fade(true)
	# 할머니 집 (밤)
	var tw3 := create_tween()
	tw3.tween_property(self, "well_glow", 0.0, 0.1)
	p.position = Vector2(262, 262)
	p.facing = Vector2(-1, 0)
	nuri.position = Vector2(284, 266)
	main.cinematic_zoom(1.4, 0.0, Vector2(256, 250))
	await _fade(false)
	await _say(["할머니는 누리의 두건 문양 앞에서 한참 멈춰 있었다.", "말없이 수프 두 그릇을 내놓는다.", "식탁엔 컵이 하나 더 놓여 있다."])
	main.play_lullaby()
	await _say(["할머니가 자장가를 흥얼거린다.", "내가 늘 멈추던, 바로 그 소절에서 멈춘다."])
	main._music.stop()
	await _fade(true)
	# 아침: 포고령
	main.set_night(false)
	main.hand = "axe"
	p.position = Vector2(460, 428)
	p.facing = Vector2(0, -1)
	nuri.position = Vector2(440, 436)
	var haram = _npc("haram", "하람", Vector2(460, 376), false)
	var k1 = _npc("knight", "", Vector2(424, 366), false)
	var k2 = _npc("knight", "", Vector2(496, 366), false)
	main.cinematic_zoom(1.0, 0.0, Vector2(460, 404))
	await _fade(false)
	main.hud.show_message("아침", 1.4)
	await _wait(1.2)
	await _say([{"who": "하람", "text": "우물에서 나온 것은 왕실이 거둔다."}, {"who": "하람", "text": "오늘부터 우물 출입을 금한다."}, {"who": "하람", "text": "잊을 것은 잊어라. 그것이 모두를 위한 일이다."}])
	nuri.position = p.position + Vector2(-12, 6)   # 주인공 뒤로 숨음
	st.set_flag("proclamation")
	await _wait(0.6)
	var tw4: Tween = haram.create_tween()
	tw4.tween_property(haram, "position", Vector2(460, 120), 2.2)
	tw4.parallel().tween_property(haram, "alpha", 0.0, 2.2)
	k1.position = Vector2(432, 372)
	k2.position = Vector2(488, 372)
	await _tw(tw4)
	haram.queue_free()
	_npc("yeon", "연", Vector2(522, 352))
	_npc("herbalist", "약초꾼", Vector2(880, 272))
	nuri.hold = false
	st.set_flag("prologue_done")
	_npc("board", "포고문", Vector2(540, 300))
	_end()
	main.flash.show_title("1층 — 지표 마을", "아래에서, 누군가 나를 기억한다")


func _yeon() -> void:
	_begin()
	var y = _npcs.get("yeon")
	_frame(main.player.position, y.position)
	await _say(["연이 우물 돌을 탁본하고 있다.", "탁본 종이를 말없이 건넨다.", "지워진 이름 두 칸. 그 옆에 아주 작게 — 우물지기.", {"who": "연", "text": "…기록에는, 없어요."}])
	st.set_flag("yeon_done")
	# 연은 천천히 멀어지며 사라져요 (트윈을 연에게 붙여서, 맵을 떠나면 같이 사라지게)
	var tw: Tween = y.create_tween()
	tw.tween_property(y, "position", y.position + Vector2(60, -140), 2.0)
	tw.parallel().tween_property(y, "alpha", 0.0, 2.0)
	tw.tween_callback(y.queue_free)
	_end()


func _herbalist() -> void:
	_begin()
	var h = _npcs.get("herbalist")
	_frame(main.player.position, h.position)
	if not st.flag("herb_quest"):
		await _say([{"who": "약초꾼", "text": "들판 약초밭에 바구니를 두고 왔어요."}])
		st.set_flag("herb_quest")
	elif not st.flag("basket"):
		await _say([{"who": "약초꾼", "text": "들판 서쪽이에요."}])
	elif not st.flag("stones_done"):
		await _say([{"who": "약초꾼", "text": "…고마워요."}])
		st.set_flag("herb_returned")
	else:
		# 왕의 방해: 주인공을 기억하지 못함 (설명 없음)
		await _say([{"who": "약초꾼", "text": "…누구시죠?"}, "약초꾼은 처음 보는 사람을 보듯 고개를 갸웃한다."])
		st.set_flag("herb_forgot")
	_end()


func _chief() -> void:
	_begin()
	_frame(main.player.position, main.nearby_npc.position)
	var lines: Array = []
	if st.flag("epilogue_done"):
		lines.append({"who": "촌장", "text": "…땅이 조용해졌군."})
	else:
		if st.flag("yeon_gone"):
			lines.append({"who": "촌장", "text": "…연? 그런 이름은 처음 듣네."})
		if st.flag("stones_done") and not st.flag("grave_done"):
			lines.append({"who": "촌장", "text": "할멈 말인가? 해 지면 남쪽으로 가더군. 늘."})
		if lines.is_empty():
			lines.append({"who": "촌장", "text": "…우물 얘기는 하지 마시게."})
	await _say(lines)
	_end()
	main.ui.open("chief")   # 기록 지우기 버튼은 촌장 화면에


func _watch_found() -> void:
	_begin()
	st.set_flag("watch_found")
	nuri.alert = true
	_frame(main.player.position, Vector2(470, 372))
	await _say(["누리가 멈춰 섰다.", "풀숲에 무언가 묻혀 있다."])
	nuri.alert = false
	_end()
	main.hud.show_message("오른쪽 '등불' 버튼으로 바꿔 들기", 2.6)


func _watch_read() -> void:
	_begin()
	_frame(main.player.position, Vector2(470, 372))
	await _say(["회중시계.", "뚜껑 안쪽에, 어린아이 둘이 그린 낙서."])
	st.set_flag("watch_done")
	_end()


func _stone(id: String, pos: Vector2) -> void:
	_begin()
	st.set_flag(id)
	_frame(main.player.position, pos)
	if _stone_count() < 3:
		await _say([{"who": "누리", "text": "◇△", "glyph": true}])
	else:
		await _say([{"who": "누리", "text": "◇△", "glyph": true}, "누리가 발밑의 땅을 가리킨다."])
		nuri.point_dir = Vector2(0.3, 1.0)
		await _say([{"who": "", "text": "◇△ — 아래", "glyph": true}])
		nuri.point_dir = Vector2.ZERO
		st.set_flag("stones_done")
		# 땅의 금이 빛나기 시작 → 카메라로 보여주기
		main.cinematic_zoom(1.1, 0.0, Vector2(640, 640))
		await _wait(1.8)
	_end()


func _cart(npc) -> void:
	if not st.flag("cart_fixed"):
		var have: int = st.items.get("cart_part", 0)
		if have < 3:
			main.hud.show_message("부품이 모자라다 (%d/3)" % have, 1.8)
			return
		_begin()
		_frame(main.player.position, npc.position)
		await _say(["경비봇에서 떼어 낸 부품을 끼운다.", "광차가 삐걱이며 레일 위에 올라선다."])
		st.items["cart_part"] = 0
		st.set_flag("cart_fixed")
		_end()
	await _ride(npc)


## 광차 타기: 끊긴 철로를 건너요
func _ride(npc) -> void:
	_begin()
	var p = main.player
	var going_east: bool = npc.npc_id == "cart"
	var from: Vector2 = npc.position
	var to := Vector2(775, 340) if going_east else Vector2(585, 340)
	p.collision_mask = 0
	p.position = from + Vector2(0, -2)
	main.cinematic_zoom(1.15, 0.0, (from + to) / 2.0)
	var tw: Tween = npc.create_tween()
	tw.tween_property(npc, "position", to, 1.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(p, "position", to + Vector2(0, -2), 1.6).set_trans(Tween.TRANS_SINE)
	for i in 6:
		main.shake(1.5)
		await _wait(0.25)
	await _tw(tw)
	npc.position = from   # 광차는 제자리로 (반대편에도 광차가 하나 있어요)
	p.position = to + (Vector2(30, 0) if going_east else Vector2(-30, 0))
	p.collision_mask = 4
	if not _npcs.has("cart_east"):
		_npc("cart_east", "광차", Vector2(775, 340))
	_end()


func _knights() -> void:
	_begin()
	_knights_spawned = true
	var p = main.player
	_frame(p.position, p.position + Vector2(80, 0))
	for off in [Vector2(70, -40), Vector2(90, 10), Vector2(70, 50)]:
		main.spawn_knight(p.position + off)
	await _say(["가면 쓴 기사들이 길을 막는다."])
	_end()


var _crystal = null

func _spawn_crystal(pos: Vector2) -> void:
	_crystal = main.add_special("crystal", pos)


func on_queen_defeated(pos: Vector2, first_time: bool) -> void:
	if not first_time or st.flag("crystal_done"):
		main.hud.show_message("여왕을 다시 쓰러뜨렸다!")
		return
	_crystal_appear(pos)


func on_boss_defeated(kind: String, pos: Vector2) -> void:
	match kind:
		"namebird":
			_namebird_down()
		"swallower":
			_final(pos)


func _namebird_down() -> void:
	_begin()
	await _wait(0.6)
	await _say(["이름 먹는 새가 쓰러지자,", "묘비의 이름들이 잠깐 또렷해졌다가, 다시 흐려진다."])
	_end()


func _crystal_appear(pos: Vector2) -> void:
	_begin()
	await _wait(1.2)
	_spawn_crystal(pos)
	main.spawn_burst(pos + Vector2(0, -20), Color("6ff0dc"), 24, 120.0)
	_frame(main.player.position, pos)
	await _say(["여왕의 몸에서 거대한 결정이 굴러 나왔다."])
	_end()


func _crystal_song() -> void:
	_begin()
	var pos: Vector2 = _crystal.position
	_frame(main.player.position, pos)
	main._music.stream = Sfx.lullaby(true)
	main._music.play()
	await _wait(1.5)
	await _say(["그 자장가다.", "늘 멈추던 소절 — 그 다음이 흘러나온다."])
	await main.flash.show_flash("hum")
	await _say([{"who": "", "text": "이 노래를 끝까지 아는 사람이, 아래에 있다.", "inner": true}])
	nuri.hold = true
	var tw: Tween = nuri.create_tween()
	tw.tween_property(nuri, "position", pos + Vector2(-18, 6), 1.0)
	await _tw(tw)
	await _say([{"who": "누리", "text": "◈▽ [color=#ffffff]◇△[/color] ▲◈▽", "glyph": true}])
	nuri.point_dir = Vector2(-1.0, -0.6)
	await _wait(0.6)
	await _say(["누리가 위를 가리킨다.", "마을 쪽. 우물이 있는 쪽."])
	nuri.point_dir = Vector2.ZERO
	nuri.hold = false
	st.set_flag("crystal_done")
	_crystal.queue_free()
	_crystal = null
	_end()


func _epilogue_start() -> void:
	_begin()
	main.set_night(true)
	var p = main.player
	main.cinematic_zoom(1.2, 0.0, Vector2(460, 330))
	await _wait(0.8)
	await _say(["땅꺼짐이 멈췄다.", "사람들은 누가 그 일을 했는지 말하다가, 멈춘다."])
	st.set_flag("epilogue_start")
	_end()
	p.facing = Vector2(-1, -0.5)


func _letter_first() -> void:
	_begin()
	st.set_flag("letter_seen")
	_frame(main.player.position, Vector2(235, 232))
	await _say(["할머니 집 문 앞에 편지가 놓여 있다.", "봉인만 찍혀 있고, 종이는 비어 있다."])
	_end()


func _letter_read() -> void:
	_begin()
	st.set_flag("letter_seen")
	_frame(main.player.position, Vector2(235, 232))
	await _say(["반쪽이 깎인 두 개의 등불 문장.", {"who": "", "text": "묻어두시오.", "glyph": true}, "글씨는 떠올랐다가, 사라졌다."])
	st.set_flag("letter_read")
	await _say(["할머니가 말없이 등불의 그을음을 닦아준다.", "문 앞에 한참 서 있다가, 들어간다."])
	# 성벽 위의 그림자
	main.cinematic_zoom(1.3, 0.0, Vector2(540, 90))
	var tw := create_tween()
	tw.tween_property(self, "silhouette_alpha", 1.0, 1.5)
	await _tw(tw)
	await _wait(1.8)
	st.set_flag("epilogue_done")
	main.hud.show_message("1층 끝 — 2층 '잊힌 마을'은 다음 업데이트에서", 3.5)
	_end()


# ───────── 서쪽: 모리 영감의 장 ─────────

func _cradle() -> void:
	_begin()
	st.set_flag("cradle_seen")
	_frame(main.player.position, Vector2(680, 512))
	await _say(["빈 요람 앞에 한 여자가 서 있다.", "요람을 흔들다가, 멈춘다.", "누구를 재우려 했는지 모르는 얼굴이다."])
	_end()


func _woman() -> void:
	_begin()
	_frame(main.player.position, Vector2(662, 514))
	if st.flag("jar_found") and not (st.flag("jar_returned") or st.flag("jar_sold") or st.flag("jar_to_mori")):
		var pick: int = await main.dialogue.show_choice("병 속의 결정이 희미하게 빛난다.", ["여자에게 돌려준다", "모리 영감에게 가져간다"])
		if pick == 0:
			st.items["memory_jar"] = maxi(st.items["memory_jar"] - 1, 0)
			st.set_flag("jar_returned")
			await _say(["여자가 결정을 손에 쥔다.", "이름은 끝내 나오지 않는다.", "대신, 자장가를 흥얼거린다."])
		else:
			st.set_flag("jar_to_mori")
			await _say(["결정을 다시 품에 넣는다."])
	elif st.flag("jar_returned"):
		await _say(["여자는 요람 곁에 앉아 있다."])
	else:
		await _say(["여자는 빈 요람만 바라본다."])
	_end()


## 고물상 모리 영감: 이야기 장면이 있으면 그걸, 없으면 평소 가게 (false)
func _mori() -> bool:
	var line := []
	if st.flag("cradle_seen") and not st.flag("mori_quest"):
		st.set_flag("mori_quest")
		line = [{"who": "모리 영감", "text": "그 집 기억? 내가 샀지. 값은 제대로 쳐줬어."}, {"who": "모리 영감", "text": "창고 쥐들이 물어 가긴 했지만."}]
	elif st.flag("jar_to_mori") and not st.flag("jar_sold"):
		st.items["memory_jar"] = maxi(st.items["memory_jar"] - 1, 0)
		st.add_gears(250)
		st.set_flag("jar_sold")
		st.add_item("ring", 1)
		st.set_flag("ring_got")
		line = [{"who": "모리 영감", "text": "좋은 물건이군."}, "톱니 250개를 받았다.", {"who": "모리 영감", "text": "이것도 가져가. 쓸 데가 있을 거야."}, "청동 고리를 받았다."]
	elif st.flag("jar_returned") and not st.flag("ring_got"):
		st.add_item("ring", 1)
		st.set_flag("ring_got")
		line = [{"who": "모리 영감", "text": "…돌려줬다고? 손해 보는 장사를 하는군."}, {"who": "모리 영감", "text": "이것도 가져가. 쓸 데가 있을 거야."}, "청동 고리를 받았다."]
	if line.is_empty():
		return false
	_talk_lines(line)
	return true


func _talk_lines(lines: Array) -> void:
	_begin()
	_frame(main.player.position, main.nearby_npc.position if main.nearby_npc else main.player.position)
	await _say(lines)
	_end()


# ───────── 북쪽: 연의 장 ─────────

func _archive() -> void:
	_begin()
	st.set_flag("archive_done")
	_frame(main.player.position, Vector2(150, 190))
	await _say(["바닥에 펼쳐진 명부.", "'우물지기' 칸이 모두 비어 있다.", "빈칸마다 — 왕실 봉인이 찍혀 있다."])
	await main.flash.show_flash("rubbing")
	await _say([{"who": "", "text": "…지운 거였어.", "inner": true}, "책상 위에는 쓰다 만 종이와, 꺼진 촛대."])
	_end()


func _yeon_gone() -> void:
	_begin()
	main.cinematic_zoom(1.3, 0.0, Vector2(500, 380))
	await _wait(0.8)
	await _say(["우물가에 연이 없다.", "탁본 종이만 바닥에 남아 있다."])
	st.set_flag("yeon_gone")
	_end()


# ───────── 남쪽: 할머니의 장 ─────────

func _keeper_grave() -> void:
	_begin()
	st.set_flag("grave_seen")
	var gp := Vector2(450, 668)
	_frame(main.player.position, gp)
	await _say(["이름 없는 묘비.", "등불 빛 안에서, 우물과 같은 문양이 떠오른다."])
	var g = _npc("smith", "", gp + Vector2(-70, -60), false)
	g.alpha = 0.0
	var tw: Tween = g.create_tween()
	tw.tween_property(g, "alpha", 1.0, 0.8)
	tw.parallel().tween_property(g, "position", gp + Vector2(-34, -14), 1.4)
	await _tw(tw)
	await _say(["할머니가 와 있다.", "매일 밤, 이 등불의 심지를 갈아 온 것이다."])
	await main.flash.show_flash("cups")
	await _say(["말없이, 작은 등불에서 심지를 꺼내 건넨다.", "그리고 새 심지를 끼운다."])
	st.add_item("wick", 1)
	st.set_flag("grave_done")
	main.hud.show_message("+오래된 심지", 1.6)
	var tw2: Tween = g.create_tween()
	tw2.tween_property(g, "position", gp + Vector2(-60, -160), 2.4)
	tw2.parallel().tween_property(g, "alpha", 0.0, 2.4)
	tw2.tween_callback(g.queue_free)
	_end()


# ───────── 우물 → 우물 아래 ─────────

func _well_open() -> void:
	_begin()
	st.set_flag("well_open")
	_frame(main.player.position, WELL)
	main._music.stream = Sfx.lullaby(true)
	main._music.play()
	var tw := create_tween()
	tw.tween_property(self, "well_glow", 1.0, 1.5)
	await _say(["등불에서 자장가가 흘러나온다.", "할머니가 늘 멈추던 소절, 그 다음까지."])
	for k in _well_knights:
		if is_instance_valid(k):
			var kt: Tween = k.create_tween()
			kt.tween_property(k, "position", k.position + Vector2(0, -160), 2.5)
			kt.parallel().tween_property(k, "alpha", 0.0, 2.5)
			kt.tween_callback(k.queue_free)
	await _say(["우물을 지키던 기사들이, 왜 거기 서 있었는지 잊은 듯 자리를 떠난다.", "봉쇄 줄이 저절로 풀려 떨어진다."])
	_npc("wellgate", "우물", Vector2(460, 352))
	nuri.point_dir = Vector2(0.4, -0.6)
	await _wait(0.8)
	nuri.point_dir = Vector2.ZERO
	_end()


func _final(pos: Vector2) -> void:
	_begin()
	await _wait(0.4)
	main._music.stream = Sfx.lullaby(true)
	main._music.play()
	await _say(["삼킨 것이 무너진다.", "청록 알갱이들이 위로, 위로 떠오른다."])
	main.add_special("deepgate", DEEP_GATE)
	main.spawn_burst(DEEP_GATE, Color("6ff0dc"), 30, 160.0)
	_frame(main.player.position, DEEP_GATE)
	nuri.hold = true
	var tw: Tween = nuri.create_tween()
	tw.tween_property(nuri, "position", DEEP_GATE + Vector2(-30, -6), 1.2)
	await _tw(tw)
	nuri.point_dir = Vector2(0.4, 1.0)
	await _say(["바닥이 열렸다.", "누리가 그 아래를 들여다본다.", {"who": "누리", "text": GLYPHS, "glyph": true}])
	nuri.point_dir = Vector2.ZERO
	nuri.hold = false
	_end()


# ───────── 이야기 전달 장치 (09 문서) ─────────

func _mori_lantern() -> void:
	_begin()
	while main.flash.title_busy():
		await _wait(0.1)
	st.set_flag("mori_lantern")
	var shop := Vector2(724, 236)
	_frame(main.player.position, shop)
	main.hand = "lantern"
	var tw := create_tween()
	tw.tween_property(self, "jars_lit", 1.0, 0.8)
	await _say(["등불을 들자, 진열대의 병 몇 개만 청록으로 빛난다.", {"who": "모리 영감", "text": "빛나는 건 아직 누가 기억하는 물건이야. 그래서 비싸지."}, {"who": "모리 영감", "text": "안 빛나는 건 — 다 끝난 거고."}])
	await main.flash.show_flash("glow")
	await _say([{"who": "모리 영감", "text": "…사람이 빛나는 건, 글쎄. 본 적 없군."}, {"who": "", "text": "…누가, 나를?", "inner": true}])
	var tw2 := create_tween()
	tw2.tween_property(self, "jars_lit", 0.0, 0.8)
	main.hand = "axe"
	_end()


## 우물 북쪽 게시판: 왕의 포고가 진행할수록 늘어나요
func notices() -> Array:
	var n: Array = ["우물에서 나온 것은 왕실이 거둔다."]
	if st.flag("crack_seen"):
		n.append("허가 없는 무기 개조를 금한다.")
	if st.flag("archive_done") or st.flag("crystal_done"):
		n.append("기록에 없는 것은, 없었던 것이다.")
	if st.flag("well_open"):
		n.append("우물에 다가가는 자는, 잊힐 것이다.")
	return n


func _board() -> void:
	_begin()
	_frame(main.player.position, Vector2(540, 290))
	var lines: Array = ["왕실 포고문이 붙어 있다."]
	for t in notices():
		lines.append({"who": "포고", "text": t})
	await _say(lines)
	_end()


func _chapter_title(id: String) -> void:
	var titles := {
		"gate_road": ["연의 장", "지워진 이름"],
		"junk_hill": ["모리의 장", "사고파는 기억"],
		"graveyard": ["할머니의 장", "끝까지 기억하는 사람"],
		"well_bottom": ["우물 아래", "삼킨 것"],
	}
	if titles.has(id) and not st.flag("title_" + id):
		st.set_flag("title_" + id)
		main.flash.show_title(titles[id][0], titles[id][1])


## 저장된 게임을 다시 켰을 때: 지난 이야기
func _recap() -> void:
	_begin()
	await _wait(0.6)
	var lines: Array = []
	for l in summary():
		lines.append({"who": "지난 이야기", "text": l})
	await _say(lines)
	_end()


## 지금까지의 이야기 (3줄) — 기억 수첩 맨 위, 지난 이야기
func summary() -> Array:
	var a := "나는 부모를 모른다. 남은 건 끝까지 못 부르는 자장가 한 소절."
	var b := "우물에서 올라온 아이 앞에서, 내 등불이 빛났다."
	if st.flag("archive_done"):
		b = "마을의 기억은 잊힌 게 아니었다. 왕이 지우고 있었다."
	elif st.flag("mori_lantern"):
		b = "등불은 누가 기억하는 것에만 빛난다. 아래에서 누군가 나를 기억한다."
	var c := "누리가 가리키는 곳은 늘 '아래'다."
	if st.flag("swallower_done"):
		c = "우물 아래의 바닥이 열렸다. 이제, 아래로."
	elif st.flag("crystal_done"):
		c = "결정 속 자장가는 끝까지 이어졌다. 그 끝을 아는 누군가가 아래에 있다."
	return [a, b, c]


## 기억 수첩 카드: {title, text, insight(회수되면 → 이제 알겠다)}
func memories() -> Array:
	var m: Array = []
	if not st.flag("prologue_done"):
		return m
	m.append({"title": "자장가 한 소절", "text": "어디서 배웠는지 모른다. 부모의 얼굴도. 늘 같은 곳에서 멈춘다.",
		"insight": "아래의 누군가는 이 노래를 끝까지 안다." if st.flag("crystal_done") else ""})
	m.append({"title": "할머니의 집", "text": "컵이 하나 더. 작은 침대 둘. 내가 멈추던 그 소절에서 멈추는 흥얼거림.",
		"insight": "할머니는 모두가 잊은 누군가를 혼자 기억해 왔다." if st.flag("grave_done") else ""})
	m.append({"title": "하람의 말", "text": "잊을 것은 잊어라. 그것이 모두를 위한 일이다.",
		"insight": "왕은 잊게 하는 쪽이다." if st.flag("archive_done") else ""})
	if st.flag("mori_lantern"):
		m.append({"title": "등불", "text": "누리 앞에서 등불이 빛났다. 빛나는 건 아직 누가 기억하는 것.", "insight": "아래에서 누군가 나를 기억하고 있다."})
	if st.flag("yeon_done"):
		m.append({"title": "탁본", "text": "우물 돌의 지워진 이름 두 칸. 그 옆에 아주 작게 — 우물지기.",
			"insight": "지워진 게 아니라, 왕이 지운 것이었다." if st.flag("archive_done") else ""})
	if st.flag("watch_done"):
		m.append({"title": "회중시계", "text": "뚜껑 안쪽, 어린아이 둘이 그린 낙서.", "insight": ""})
	if st.flag("stones_done"):
		m.append({"title": "비석", "text": "누리가 따라 하던 글자. ◇△ — 아래.", "insight": ""})
	if st.flag("herb_forgot"):
		m.append({"title": "약초꾼", "text": "…누구시죠? 방금까지 나를 알던 사람.",
			"insight": "이것도 누군가 지운 것이다." if st.flag("archive_done") else ""})
	if st.flag("house_seen"):
		m.append({"title": "가라앉은 집", "text": "문틀에 나란히 새겨진 키 눈금 두 줄. 이름 자리는 긁혀 있다.", "insight": ""})
	if st.flag("record_done"):
		m.append({"title": "기록 한 장", "text": "'땅꺼짐의 날' 아래, 한 줄이 깨끗하게 비어 있다.", "insight": ""})
	if st.flag("crystal_done"):
		m.append({"title": "결정 속 자장가", "text": "늘 멈추던 소절 — 그 다음까지 흘러나왔다.", "insight": "이 노래를 끝까지 아는 사람이, 아래에 있다."})
	if st.flag("archive_done"):
		m.append({"title": "명부", "text": "'우물지기' 칸이 모두 비어 있고, 빈칸마다 왕실 봉인.", "insight": "지운 거였다."})
	if st.flag("yeon_gone"):
		m.append({"title": "연", "text": "우물가엔 탁본 종이만. 아무도 연을 기억하지 못한다.", "insight": ""})
	if st.flag("cradle_seen"):
		var tail := ""
		if st.flag("jar_returned"):
			tail = " 결정을 돌려주자, 자장가를 흥얼거렸다."
		elif st.flag("jar_sold"):
			tail = " 결정은 모리 영감의 진열대로 갔다."
		m.append({"title": "빈 요람", "text": "누구를 재우려 했는지 모르는 얼굴." + tail, "insight": ""})
	if st.flag("grave_done"):
		m.append({"title": "이름 없는 묘비", "text": "등불 빛 안에서만 보이는 우물 문양. 할머니가 매일 밤 갈아 온 심지.", "insight": ""})
	# '둘' — 1층에선 의문만
	var twos: Array = ["컵 둘", "침대 둘"]
	if st.flag("watch_done"):
		twos.append("아이 둘의 낙서")
	if st.flag("house_seen"):
		twos.append("키 눈금 두 줄")
	if st.flag("yeon_done"):
		twos.append("지워진 이름 두 칸")
	if twos.size() >= 3:
		m.append({"title": "둘", "text": ". ".join(twos) + ".", "insight": "왜 자꾸 둘일까." })
	if st.flag("swallower_done"):
		m.append({"title": "우물 아래", "text": "열린 바닥. 누리가 내려다본다.", "insight": ""})
	if st.flag("letter_read"):
		m.append({"title": "빈 편지", "text": "묻어두시오.", "insight": ""})
	return m


# ───────── 도우미 ─────────

func _say_once(flag_id: String, lines: Array) -> void:
	_begin()
	await _say(lines)
	st.set_flag(flag_id)
	_end()


func _begin() -> void:
	_busy = true
	main.set_cutscene(true)


func _end() -> void:
	main.end_cinematic()
	main.set_cutscene(false)
	_busy = false
	main.objective = objective()


func _say(lines: Array) -> void:
	await main.dialogue.show_lines(lines)


## 트윈이 아직 돌고 있을 때만 끝나길 기다려요 (이미 끝났으면 바로 넘어감 — 안 그러면 영원히 기다려요)
func _tw(tw: Tween) -> void:
	if tw != null and tw.is_valid() and tw.is_running():
		await tw.finished


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## 두 위치가 화면 위쪽 2/3 가운데에 오도록 카메라를 맞춰요 (아래 1/3은 대화창)
func _frame(a: Vector2, b: Vector2) -> void:
	main.cinematic_zoom(1.35, 0.0, (a + b) / 2.0 + Vector2(0, 14))


## 주인공을 그 위치까지 걷게 해요
func _walk(to: Vector2) -> void:
	var p = main.player
	var guard := 0.0
	while p.position.distance_to(to) > 6.0 and guard < 4.0:
		p.auto_dir = (to - p.position).normalized()
		guard += get_process_delta_time()
		await get_tree().process_frame
	p.auto_dir = Vector2.ZERO


func _fade(to_black: bool) -> void:
	var tw := create_tween()
	tw.tween_property(main._fade, "color:a", 1.0 if to_black else 0.0, 0.5)
	await _tw(tw)


func _spawn_nuri(pos: Vector2) -> void:
	nuri = Nuri.new()
	nuri.main = main
	nuri.position = pos
	main.world.add_child(nuri)


func _npc(id: String, nm: String, pos: Vector2, talkable := true):
	var n = main.add_npc(id, nm, pos, talkable)
	if talkable or not _npcs.has(id):
		_npcs[id] = n
	return n
