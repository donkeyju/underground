extends Node2D
## '푸른 우물' 컷신 스토리보드 렌더러. 실행할 때 -- --shot N 으로 장면 번호(1~7)를 넘겨요.
## 실제 게임에는 포함되지 않는 시연용 장면이에요.

const ART := "res://samples/storyboard/"
const VW := 480
const VH := 270
const WELL := Vector2(320, 190)   # 우물 고리 가운데

var _keep: Array = []
var shot := 1


func _tex(name: String) -> Texture2D:
	var t := ImageTexture.create_from_image(Image.load_from_file(ART + name + ".png"))
	_keep.append(t)
	return t


func _sprite(parent: Node, name: String, pos: Vector2, anchor := Vector2(-1, -1), flip := false, z := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name)
	s.centered = false
	var size := s.texture.get_size()
	if anchor.x < 0:
		anchor = Vector2(floor(size.x / 2), size.y)
	s.offset = -anchor
	if flip:
		s.flip_h = true
		s.offset.x = -(size.x - anchor.x)
	s.position = pos
	s.z_index = z
	parent.add_child(s)
	return s


func _light(pos: Vector2, color: Color, energy: float, scale_: float) -> void:
	var l := PointLight2D.new()
	var t := ImageTexture.create_from_image(Image.load_from_file("res://samples/art/light_radial.png"))
	_keep.append(t)
	l.texture = t
	l.position = pos
	l.color = color
	l.energy = energy
	l.texture_scale = scale_
	add_child(l)


func _bubble(pos: Vector2, text: String, w: float, col: Color) -> void:
	var b := Node2D.new()
	b.position = pos
	b.z_index = 40
	add_child(b)
	b.draw.connect(func():
		b.draw_rect(Rect2(-w / 2 - 1, -11, w + 2, 20), Color("1a1216"))
		b.draw_rect(Rect2(-w / 2, -10, w, 18), Color("f4ecd8"))
		b.draw_colored_polygon(PackedVector2Array([Vector2(-5, 9), Vector2(5, 9), Vector2(0, 15)]), Color("1a1216"))
		b.draw_colored_polygon(PackedVector2Array([Vector2(-4, 8), Vector2(4, 8), Vector2(0, 13)]), Color("f4ecd8")))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", col)
	l.position = Vector2(-w / 2, -10)
	l.size = Vector2(w, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)


func _particles(pos: Vector2, amount: int, radius: float, col: Color, up: float) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.gravity = Vector2(0, -up)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.spread = 30.0
	p.direction = Vector2.UP
	p.color = col
	p.z_index = 30
	add_child(p)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--shot")
	if i >= 0 and i + 1 < args.size():
		shot = int(args[i + 1])

	var win := get_window()
	win.content_scale_size = Vector2i(VW, VH)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var night := CanvasModulate.new()
	night.color = Color(0.3, 0.32, 0.5)
	add_child(night)

	_sprite(self, "ground", Vector2.ZERO, Vector2.ZERO)
	_sprite(self, "houses", Vector2(0, 4), Vector2.ZERO)

	var world := Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	var lit := shot >= 2
	_sprite(world, "well_on" if lit else "well_off", WELL + Vector2(0, 16), Vector2(38, 70))
	_sprite(world, "lamp_on", Vector2(176, 150)); _sprite(world, "lamp_on", Vector2(470, 150))
	_sprite(world, "lamp_off" if shot == 1 else "lamp_on", Vector2(560, 236))
	_sprite(world, "lamp_on", Vector2(98, 250))
	_light(Vector2(176, 104), Color(1, 0.75, 0.42), 1.1, 1.0)
	_light(Vector2(470, 104), Color(1, 0.75, 0.42), 1.1, 1.0)
	_light(Vector2(98, 204), Color(1, 0.75, 0.42), 1.0, 0.9)
	if shot != 1:
		_light(Vector2(560, 190), Color(1, 0.75, 0.42), 1.0, 0.9)
	# 집 창문 불빛
	for p in [Vector2(42, 90), Vector2(284, 92), Vector2(444, 86), Vector2(534, 86)]:
		_light(p, Color(1, 0.8, 0.5), 0.5, 0.35)

	var cam := Camera2D.new()
	add_child(cam)

	match shot:
		1:  # 밤의 마을, 땅울림
			_sprite(world, "hero_walk", Vector2(150, 292), Vector2(28, 62))
			_light(Vector2(148, 290), Color(1, 0.75, 0.42), 1.0, 1.0)
			_light(WELL, Color(0.45, 1, 0.92), 0.35, 0.6)
			cam.position = Vector2(320, 190)
		2:  # 우물로 다가감, 청록빛이 스며 나옴
			_light(WELL + Vector2(0, -6), Color(0.45, 1, 0.92), 1.4, 1.2)
			_particles(WELL + Vector2(0, -2), 26, 18.0, Color(0.6, 1, 0.95, 0.9), 6.0)
			cam.position = WELL + Vector2(0, -10)
			cam.zoom = Vector2(1.7, 1.7)
		3:  # 빛기둥, 손 하나
			var col := _sprite(world, "light_column", WELL + Vector2(0, 2), Vector2(24, 260), false, 20)
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			col.material = mat
			_light(WELL + Vector2(0, -30), Color(0.45, 1, 0.92), 2.4, 2.2)
			_particles(WELL + Vector2(0, -20), 40, 22.0, Color(0.7, 1, 0.97, 1), 14.0)
			_sprite(world, "child_hands", WELL + Vector2(0, -12), Vector2(12, 12), false, 25).scale = Vector2(1.6, 1.6)
			cam.position = WELL + Vector2(0, -40)
			cam.zoom = Vector2(1.35, 1.35)
		4:  # 우물 테두리에 앉아 하늘을 올려다봄
			_sprite(world, "child_sit_up", WELL + Vector2(0, -6), Vector2(24, 46), false, 5)
			_light(WELL + Vector2(0, -4), Color(0.45, 1, 0.92), 1.2, 1.0)
			_light(WELL + Vector2(-2, -36), Color(0.45, 1, 0.92), 0.9, 0.35)
			_particles(WELL + Vector2(0, -6), 14, 18.0, Color(0.6, 1, 0.95, 0.7), 5.0)
			cam.position = WELL + Vector2(0, -26)
			cam.zoom = Vector2(2.0, 2.0)
		5, 6:  # 주인공이 다가감, 아이가 드릴 각인을 만짐 / 고대어 말풍선
			var hero_pos := Vector2(272, 252)
			_sprite(world, "hero_glow" if shot == 5 else "hero_stand", hero_pos, Vector2(28, 62))
			_light(hero_pos + Vector2(-6, -4), Color(1, 0.75, 0.42), 1.2, 1.2)
			if shot == 5:
				_sprite(world, "child_touch", hero_pos + Vector2(30, -2), Vector2(24, 46), true)
				_light(hero_pos + Vector2(18, -8), Color(0.45, 1, 0.92), 1.4, 0.45)
			else:
				_sprite(world, "child_stand", hero_pos + Vector2(32, -2), Vector2(24, 46))
				_bubble(hero_pos + Vector2(40, -58), "◈▽ ◇△ ▲◈▽", 112, Color("2a8a86"))
				_bubble(hero_pos + Vector2(-14, -84), "…?", 30, Color("3a2a20"))
			_light(hero_pos + Vector2(26, -36), Color(0.45, 1, 0.92), 0.7, 0.3)
			_light(WELL, Color(0.45, 1, 0.92), 0.9, 0.9)
			cam.position = hero_pos + Vector2(14, -34)
			cam.zoom = Vector2(1.8, 1.8)
		7:  # 동쪽을 가리킴, 멀리 청록빛
			var hero_pos := Vector2(272, 252)
			_sprite(world, "hero_stand", hero_pos, Vector2(28, 62))
			_light(hero_pos + Vector2(-6, -4), Color(1, 0.75, 0.42), 1.2, 1.2)
			_sprite(world, "child_point", hero_pos + Vector2(32, -2), Vector2(24, 46))
			_light(hero_pos + Vector2(30, -36), Color(0.45, 1, 0.92), 0.7, 0.3)
			_light(WELL, Color(0.45, 1, 0.92), 0.8, 0.9)
			_light(Vector2(632, 206), Color(0.45, 1, 0.92), 1.6, 0.8)   # 멀리 들판 쪽 빛
			_particles(Vector2(632, 206), 10, 6.0, Color(0.6, 1, 0.95, 0.9), 4.0)
			cam.position = Vector2(380, 214)
			cam.zoom = Vector2(1.3, 1.3)

	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/sb_%d.png" % shot)
	get_tree().quit()
