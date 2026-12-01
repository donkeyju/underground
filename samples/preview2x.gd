extends Node2D
## 2배 크기 기준 미리보기: 폐허 들판 해질녘, 576x324
## 실제 게임에는 포함되지 않는 시연용 장면이에요.

const ART := "res://samples/preview2x/"
const W := 576
const H := 324
var _keep: Array = []   # 텍스처가 그리는 도중 사라지지 않게 붙잡아 둠


func _tex(name: String) -> Texture2D:
	var t := ImageTexture.create_from_image(Image.load_from_file(ART + name + ".png"))
	_keep.append(t)
	return t


func _tex2(path: String) -> Texture2D:
	var t := ImageTexture.create_from_image(Image.load_from_file(path))
	_keep.append(t)
	return t


## feet: 화면에서 발이 놓일 곳, anchor: 그림 안에서 발의 위치 (없으면 아래 가운데)
func _sprite(parent: Node, name: String, feet: Vector2, anchor := Vector2(-1, -1), flip := false, region := Rect2()) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name)
	s.centered = false
	var size := s.texture.get_size()
	if region.size != Vector2.ZERO:
		s.region_enabled = true
		s.region_rect = region
		size = region.size
	if anchor.x < 0:
		anchor = Vector2(floor(size.x / 2), size.y)
	s.offset = -anchor
	s.position = feet
	s.flip_h = flip
	parent.add_child(s)
	return s


func _light(pos: Vector2, color: Color, energy: float, scale_: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = _tex2("res://samples/art/light_radial.png")
	l.position = pos
	l.color = color
	l.energy = energy
	l.texture_scale = scale_
	add_child(l)
	return l


func _ready() -> void:
	var win := get_window()
	win.content_scale_size = Vector2i(W, H)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var dusk := CanvasModulate.new()
	dusk.color = Color(0.64, 0.6, 0.72)
	add_child(dusk)

	for n in ["ground", "cliff"]:
		var s := Sprite2D.new()
		s.texture = _tex(n)
		s.centered = false
		add_child(s)

	var world := Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	_sprite(world, "pillar", Vector2(118, 158))
	_sprite(world, "glyph_stone", Vector2(330, 150))
	_sprite(world, "mush_big", Vector2(300, 154)); _sprite(world, "mush", Vector2(362, 152)); _sprite(world, "mush", Vector2(352, 160))
	_sprite(world, "mush", Vector2(96, 166)); _sprite(world, "mush_big", Vector2(540, 300))
	_sprite(world, "rock_big", Vector2(524, 128)); _sprite(world, "rock_small", Vector2(36, 304)); _sprite(world, "rock_small", Vector2(200, 120))
	_sprite(world, "watch", Vector2(292, 266))
	_sprite(world, "gear", Vector2(420, 290))

	_sprite(world, "hero", Vector2(250, 236), Vector2(26, 60))
	_sprite(world, "child", Vector2(206, 226), Vector2(18, 39))
	_sprite(world, "mole_windup", Vector2(372, 244), Vector2(36, 44))
	_sprite(world, "mole", Vector2(452, 256), Vector2(36, 44), false, Rect2(0, 0, 72, 30))   # 굴에서 반쯤 나옴
	_sprite(world, "rat_left", Vector2(478, 196))
	_sprite(world, "rat_left", Vector2(520, 278))

	# 아이의 말풍선 (알 수 없는 고대어)
	var bubble := Node2D.new()
	bubble.position = Vector2(206, 176)
	bubble.z_index = 20
	add_child(bubble)
	var bl := Label.new()
	bl.text = "◈▽ ◇△…"
	bl.add_theme_font_size_override("font_size", 11)
	bl.add_theme_color_override("font_color", Color("2a8a86"))
	bl.position = Vector2(-39, -10)
	bl.size = Vector2(78, 16)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.draw.connect(func():
		bubble.draw_rect(Rect2(-40, -10, 80, 18), Color("1a1216"))
		bubble.draw_rect(Rect2(-39, -9, 78, 16), Color("f4ecd8"))
		bubble.draw_colored_polygon(PackedVector2Array([Vector2(-4, 8), Vector2(4, 8), Vector2(0, 13)]), Color("1a1216"))
		bubble.draw_colored_polygon(PackedVector2Array([Vector2(-3, 7), Vector2(3, 7), Vector2(0, 11)]), Color("f4ecd8")))
	bubble.add_child(bl)

	# 공격 준비 표시
	var mark := Node2D.new()
	mark.position = Vector2(372, 206)
	mark.z_index = 20
	mark.draw.connect(func():
		mark.draw_rect(Rect2(-2, -12, 4, 8), Color("1a1216"))
		mark.draw_rect(Rect2(-1, -11, 2, 6), Color("ff4030"))
		mark.draw_rect(Rect2(-2, -3, 4, 4), Color("1a1216"))
		mark.draw_rect(Rect2(-1, -2, 2, 2), Color("ff4030")))
	add_child(mark)

	# 빛
	_light(Vector2(248, 232), Color(1.0, 0.75, 0.42), 1.3, 1.9)     # 주인공 랜턴
	_light(Vector2(330, 122), Color(0.45, 1.0, 0.92), 1.3, 1.6)     # 비석
	_light(Vector2(130, 128), Color(0.45, 1.0, 0.92), 0.8, 0.7)     # 기둥 문양
	_light(Vector2(201, 208), Color(0.45, 1.0, 0.92), 0.9, 0.35)    # 아이 이마
	_light(Vector2(352, 150), Color(0.4, 1.0, 0.9), 0.6, 0.6)       # 버섯
	_light(Vector2(540, 292), Color(0.4, 1.0, 0.9), 0.6, 0.5)
	_light(Vector2(292, 258), Color(1.0, 0.85, 0.45), 0.9, 0.3)     # 회중시계
	_light(Vector2(478, 186), Color(0.45, 1.0, 0.92), 0.4, 0.25)    # 쥐 눈
	for p in [Vector2(250, 220), Vector2(330, 130)]:
		var dust := CPUParticles2D.new()
		dust.position = p
		dust.amount = 16
		dust.lifetime = 4.0
		dust.preprocess = 4.0
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 40.0
		dust.gravity = Vector2(0, -2)
		dust.initial_velocity_min = 1.0
		dust.initial_velocity_max = 4.0
		dust.spread = 180.0
		dust.color = Color(0.8, 1, 0.95, 0.8)
		add_child(dust)

	# ── 화면 UI (어둠 영향 없음) ──
	var ui := CanvasLayer.new()
	ui.visible = not OS.get_cmdline_user_args().has("--noui")
	add_child(ui)
	var hud := Node2D.new()
	var gear_tex := _tex("gear")
	hud.draw.connect(func():
		# 체력바
		hud.draw_rect(Rect2(8, 8, 104, 10), Color("1a1216"))
		hud.draw_rect(Rect2(9, 9, 102, 8), Color("3a1a1a"))
		hud.draw_rect(Rect2(9, 9, 78, 8), Color("d84a3a"))
		hud.draw_rect(Rect2(9, 9, 78, 3), Color("f08060"))
		hud.draw_texture(gear_tex, Vector2(9, 22))
		# 목표 표시
		hud.draw_rect(Rect2(8, 36, 178, 30), Color(0.08, 0.06, 0.07, 0.75))
		hud.draw_rect(Rect2(8, 36, 2, 30), Color("7af0e0"))
		# 조작 버튼 (흐리게)
		hud.draw_arc(Vector2(64, 270), 30, 0, TAU, 32, Color(1, 1, 1, 0.35), 2.0)
		hud.draw_circle(Vector2(64, 270), 12, Color(1, 1, 1, 0.3))
		hud.draw_circle(Vector2(532, 280), 26, Color(0.85, 0.45, 0.2, 0.55))
		hud.draw_circle(Vector2(478, 296), 16, Color(0.3, 0.6, 0.85, 0.55))
		hud.draw_circle(Vector2(496, 240), 16, Color(0.75, 0.6, 0.2, 0.55))
		hud.draw_circle(Vector2(452, 262), 13, Color(0.75, 0.3, 0.35, 0.55))
		hud.draw_circle(Vector2(556, 30), 13, Color(0.45, 0.35, 0.25, 0.6)))
	ui.add_child(hud)
	for t in [["128", Vector2(20, 19), Color("f0d070")], ["78/104", Vector2(116, 5), Color.WHITE],
			["◆ 아이를 따라 비석을 찾아라", Vector2(14, 37), Color("7af0e0")], ["   찾은 비석 1 / 3", Vector2(14, 50), Color("f0e6d8")],
			["공격", Vector2(520, 273), Color.WHITE], ["가방", Vector2(544, 23), Color.WHITE]]:
		var l := Label.new()
		l.text = t[0]
		l.position = t[1]
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", t[2])
		l.add_theme_color_override("font_outline_color", Color("1a1216"))
		l.add_theme_constant_override("outline_size", 3)
		ui.add_child(l)
	var zone := Label.new()
	zone.text = "폐허 들판"
	zone.position = Vector2(236, 82)
	zone.size = Vector2(104, 20)
	zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone.add_theme_font_size_override("font_size", 22)
	zone.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 0.9))
	zone.add_theme_color_override("font_outline_color", Color("1a1216"))
	zone.add_theme_constant_override("outline_size", 4)
	ui.add_child(zone)

	await get_tree().create_timer(1.5).timeout
	var out := "/tmp/preview2x_noui.png" if not ui.visible else "/tmp/preview2x.png"
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
