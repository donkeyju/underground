extends Node2D
## 작화 샘플 장면: 픽셀아트 스프라이트 + Godot 2D 조명으로 만든 '녹슨 땅굴'
## 실제 게임에는 포함되지 않는 시연용 장면이에요.

const ART := "res://samples/art/"
const W := 384
const H := 216

var _t := 0.0
var _windup_mark: Node2D


func _tex(name: String) -> Texture2D:
	var img := Image.load_from_file(ART + name + ".png")
	return ImageTexture.create_from_image(img)


## 발밑 기준으로 스프라이트 놓기 (y 정렬용)
func _sprite(parent: Node, name: String, feet: Vector2, flip := false, region := Rect2()) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name)
	s.centered = false
	var size := s.texture.get_size()
	if region.size != Vector2.ZERO:
		s.region_enabled = true
		s.region_rect = region
		size = region.size
	s.offset = Vector2(-floor(size.x / 2), -size.y)
	s.position = feet
	s.flip_h = flip
	parent.add_child(s)
	return s


func _light(pos: Vector2, color: Color, energy: float, scale_: float, tex := "light_radial") -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = _tex(tex)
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

	# 어둠: 전체를 어둡게 깔고, 빛이 닿는 곳만 밝게
	var dark := CanvasModulate.new()
	dark.color = Color(0.2, 0.18, 0.27)
	add_child(dark)

	var ground := Sprite2D.new()
	ground.texture = _tex("ground")
	ground.centered = false
	add_child(ground)
	var cliff := Sprite2D.new()
	cliff.texture = _tex("cliff")
	cliff.centered = false
	add_child(cliff)

	var world := Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	# 소품
	_sprite(world, "glyph_stone", Vector2(196, 86))
	_sprite(world, "mush_teal", Vector2(181, 90)); _sprite(world, "mush_teal", Vector2(212, 92)); _sprite(world, "mush_teal", Vector2(218, 88))
	_sprite(world, "mush_red", Vector2(352, 98)); _sprite(world, "mush_red", Vector2(30, 206))
	_sprite(world, "lantern_post", Vector2(54, 124))
	_sprite(world, "lantern_post", Vector2(316, 112), true)
	_sprite(world, "rock1", Vector2(22, 96)); _sprite(world, "rock2", Vector2(368, 212))
	_sprite(world, "scrap", Vector2(98, 102))
	_sprite(world, "crate", Vector2(16, 144)); _sprite(world, "crate", Vector2(28, 150))
	_sprite(world, "cart", Vector2(252, 160))
	_sprite(world, "bot", Vector2(342, 134))
	_sprite(world, "gear", Vector2(170, 190)); _sprite(world, "gear", Vector2(176, 193))
	_sprite(world, "core_fire", Vector2(268, 203))

	# 캐릭터
	_sprite(world, "miner", Vector2(132, 180))
	_sprite(world, "mole_windup", Vector2(198, 184))
	_sprite(world, "mole", Vector2(236, 206))
	_sprite(world, "mole", Vector2(300, 186), false, Rect2(0, 0, 17, 9))   # 굴에서 반쯤 나온 두더지

	_windup_mark = Node2D.new()
	_windup_mark.position = Vector2(198, 166)
	_windup_mark.draw.connect(func():
		_windup_mark.draw_rect(Rect2(-1, -9, 2, 5), Color("ff4030"))
		_windup_mark.draw_rect(Rect2(-1, -3, 2, 2), Color("ff4030")))
	_windup_mark.z_index = 10
	add_child(_windup_mark)

	# 빛
	_light(Vector2(52, 96), Color(1.0, 0.72, 0.4), 1.5, 1.6)                 # 왼쪽 등불
	_light(Vector2(318, 84), Color(1.0, 0.72, 0.4), 1.3, 1.4)                # 오른쪽 등불
	var head := _light(Vector2(141, 160), Color(1.0, 0.95, 0.78), 2.4, 1.15, "light_cone")   # 헤드램프
	head.offset = Vector2.ZERO   # 원뿔 꼭짓점이 텍스처 가운데라 그대로 두면 램프에서 시작
	_light(Vector2(134, 168), Color(1.0, 0.9, 0.75), 0.8, 0.75)              # 캐릭터 주변
	_light(Vector2(196, 74), Color(0.45, 1.0, 0.92), 1.2, 0.9)               # 고대어 비석
	_light(Vector2(212, 86), Color(0.4, 1.0, 0.9), 0.6, 0.4)                 # 버섯
	_light(Vector2(268, 199), Color(1.0, 0.5, 0.2), 1.3, 0.55)               # 화염 핵
	_light(Vector2(343, 114), Color(1.0, 0.25, 0.15), 1.2, 0.3)              # 경비봇 눈
	_light(Vector2(266, 140), Color(0.4, 1.0, 0.8), 0.5, 0.3)                # 광차 광석
	_light(Vector2(173, 187), Color(1.0, 0.85, 0.4), 0.6, 0.25)              # 톱니 반짝

	# 떠다니는 먼지
	for p in [Vector2(52, 100), Vector2(318, 90), Vector2(175, 160)]:
		var dust := CPUParticles2D.new()
		dust.position = p
		dust.amount = 18
		dust.lifetime = 4.0
		dust.preprocess = 4.0
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 30.0
		dust.gravity = Vector2(0, -2)
		dust.initial_velocity_min = 1.0
		dust.initial_velocity_max = 4.0
		dust.spread = 180.0
		dust.color = Color(1, 0.92, 0.75, 0.8)
		dust.scale_amount_min = 1.0
		dust.scale_amount_max = 1.0
		add_child(dust)

	# 화면 UI (어둠의 영향을 안 받게 따로 층)
	var ui := CanvasLayer.new()
	add_child(ui)
	var hud := Node2D.new()
	var gear_tex := _tex("gear")   # 그리는 동안 텍스처가 사라지지 않게 붙잡아 둬요
	hud.set_meta("tex", gear_tex)
	hud.draw.connect(func():
		hud.draw_rect(Rect2(5, 5, 64, 8), Color("1a1216"))
		hud.draw_rect(Rect2(6, 6, 62, 6), Color("3a1a1a"))
		hud.draw_rect(Rect2(6, 6, 46, 6), Color("d84a3a"))
		hud.draw_rect(Rect2(6, 6, 46, 2), Color("f08060"))
		hud.draw_texture(gear_tex, Vector2(5, 16)))
	ui.add_child(hud)
	var lbl := Label.new()
	lbl.text = "128"
	lbl.position = Vector2(16, 13)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("f0d070"))
	lbl.add_theme_color_override("font_outline_color", Color("1a1216"))
	lbl.add_theme_constant_override("outline_size", 2)
	ui.add_child(lbl)
	var zone := Label.new()
	zone.text = "녹슨 땅굴"
	zone.position = Vector2(150, 102)
	zone.size = Vector2(84, 14)
	zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone.add_theme_font_size_override("font_size", 11)
	zone.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 0.0))
	ui.add_child(zone)


func _process(delta: float) -> void:
	_t += delta
	_windup_mark.queue_redraw()
	if _t > 1.5 and _t < 1.6:
		get_viewport().get_texture().get_image().save_png("/tmp/art_sample.png")
		get_tree().quit()
