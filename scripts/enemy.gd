extends CharacterBody2D
## 모든 몬스터의 공통 부분이에요. (부모 스크립트)
## 새끼 두더지, 도둑쥐, 경비봇, 여왕은 이 스크립트를 '물려받아서(extends)'
## 각자 다른 행동만 따로 적어요. 체력, 맞기, 속성 상성, 화상, 죽기 같은 건 여기 한 번만 적으면 돼요.

const Data = preload("res://scripts/data.gd")

# main.gd가 넣어주는 값
var main
var player
var bounds: Rect2
var kind := "mole"
var home := Vector2.ZERO        # 태어난 굴 위치
var spawn_point = null          # 어느 굴 소속인지 (다시 태어날 때 사용)

var max_hp := 30
var hp := 30
var damage := 8
var weak := ""                  # 약점 속성
var resist := ""                # 내성 속성
var dead := false
var stolen_gears := 0           # 도둑쥐가 훔친 톱니

const AGGRO_RANGE := 130.0      # 이 거리 안에 들어오면 플레이어를 쫓아와요
const LEASH := 300.0            # 굴에서 이만큼 멀어지면 포기하고 돌아가요

var aggro := false
var _flash := 0.0
var _knock := Vector2.ZERO
var _anim := 0.0
var _burn_ticks := 0
var _burn_timer := 0.0
var _face := 1.0
var _wander_target := Vector2.ZERO
var _wander_timer := 0.0


func _ready() -> void:
	add_to_group("enemies")
	_anim = randf() * 10.0
	var m: Dictionary = Data.MONSTERS[kind]
	max_hp = m["hp"]
	damage = m["damage"]
	weak = m["weak"]
	resist = m["resist"]
	_setup()
	hp = max_hp
	collision_layer = 2
	collision_mask = 2 | 4   # 몬스터끼리 + 지형물에 부딪혀요
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = body_radius()
	shape.shape = circle
	add_child(shape)
	_wander_target = home


## 자식 스크립트가 덮어써서 체력 등을 바꿀 수 있는 자리
func _setup() -> void:
	pass


func body_radius() -> float:
	return 7.0


func can_be_hit() -> bool:
	return not dead and _hittable()


func _hittable() -> bool:
	return true


func _knock_resist() -> float:
	return 1.0   # 1 = 잘 밀림, 0 = 안 밀림


# ───────── 맞기 ─────────

## 플레이어에게 맞았을 때. attr = 공격 속성 ("", "fire", "elec", "overload")
func take_hit(base_dmg: float, dir: Vector2, knock: float, strong: bool, attr := "") -> int:
	if not can_be_hit():
		return 0
	var mult := 1.0
	var col := Color("ffe08a") if strong else Color.WHITE
	if attr == "overload":
		# 과부하는 화염+전기 둘 다라서, 약점이 둘 중 하나면 약점 판정
		if weak != "":
			mult = Data.WEAK_MULT
			col = Color("ffb040")
	elif attr != "" and attr == weak:
		mult = Data.WEAK_MULT
		col = Data.ATTR_INFO[attr]["color"]
	elif attr != "" and attr == resist:
		mult = Data.RESIST_MULT
		col = Color("9a9a9a")
	var dmg := maxi(1, int(round(base_dmg * mult)))
	hp -= dmg
	_flash = 0.1
	aggro = true
	main.spawn_damage_number(position, dmg, strong or mult > 1.0, col)
	main.sound.hit(kind, strong)
	main.spawn_burst(position + Vector2(0, -8), _blood_color(), 10 if strong else 5, 110.0)
	_knock = dir * knock * _knock_resist()
	if hp <= 0:
		_die(dir)
	else:
		_on_hurt(strong)
	return dmg


func apply_burn() -> void:
	if dead:
		return
	_burn_ticks = Data.BURN_TICKS
	_burn_timer = 0.5


func _on_hurt(_strong: bool) -> void:
	pass


func _blood_color() -> Color:
	return Color("7a5236")


func _die(dir: Vector2) -> void:
	dead = true
	remove_from_group("enemies")
	_knock = dir * 200.0
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	main.spawn_burst(position + Vector2(0, -6), _blood_color().lightened(0.2), 16, 150.0)
	main.sound.play("kill", 0.0, 1.25 if kind in ["rat", "crow"] else 1.0)
	main.on_enemy_killed(self)


# ───────── 매 프레임 공통 처리 ─────────

func _common(delta: float) -> void:
	_anim += delta
	_flash = maxf(_flash - delta, 0.0)
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	# 화상: 0.5초마다 피해
	if _burn_ticks > 0 and not dead:
		_burn_timer -= delta
		if _burn_timer <= 0.0:
			_burn_timer = 0.5
			_burn_ticks -= 1
			var bd := Data.BURN_DAMAGE * (2 if weak == "fire" else 1)
			hp -= bd
			main.spawn_damage_number(position, bd, false, Color("ff7a2a"))
			main.spawn_burst(position + Vector2(0, -10), Color("ff8a3a"), 3, 50.0)
			if hp <= 0:
				_die(Vector2.ZERO)

	_update_aggro(delta)


## 플레이어를 쫓아갈지 판단 (여왕은 따로 덮어써요)
func _update_aggro(_delta: float) -> void:
	if not dead and player.hp > 0:
		var d := position.distance_to(player.position)
		var player_safe: bool = main.is_safe_zone(player.position)
		if not aggro and d < AGGRO_RANGE and not player_safe:
			aggro = true
		if aggro and (player_safe or d > LEASH or position.distance_to(home) > LEASH * 1.3):
			aggro = false
			hp = max_hp   # 포기하면 체력 회복
	elif player.hp <= 0:
		aggro = false


## 굴 주변을 어슬렁거리기
func _wander(delta: float, speed: float) -> Vector2:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.5, 3.5)
		_wander_target = home + Vector2(randf_range(-50, 50), randf_range(-30, 30))
	var to := _wander_target - position
	if to.length() < 6.0:
		return Vector2.ZERO
	if absf(to.x) > 1.0:
		_face = signf(to.x)
	return to.normalized() * speed * 0.4


## 등불 3단계 '쫓는 빛' 안에 있는지
func _in_lantern() -> bool:
	return not dead and main.state.lantern_level >= 3 and main.is_lit(position)


func _move() -> void:
	if _in_lantern():
		velocity *= Data.LANTERN_SLOW
	velocity += _knock
	move_and_slide()
	position = position.clamp(bounds.position + Vector2(14, 14), bounds.end - Vector2(14, 14))
	queue_redraw()


# ───────── 그리기 도우미 ─────────

## 픽셀아트 그림의 색 바꾸기: 맞으면 하얗게, 불붙으면 주황빛, 죽을 땐 흐려지게
func _mod(alpha := 1.0) -> Color:
	var m := Color(8, 8, 8, alpha) if _flash > 0.0 else Color(1, 1, 1, alpha)
	if _burn_ticks > 0 and _flash <= 0.0:
		m = Color(1.4, 0.85, 0.6, alpha)
	return m


func _c(col: Color, alpha := 1.0) -> Color:
	var out := Color.WHITE if _flash > 0.0 else col
	if _burn_ticks > 0 and _flash <= 0.0:
		out = out.lerp(Color("ff6a2a"), 0.25 + 0.15 * sin(_anim * 20.0))
	out.a *= alpha
	return out


func _oval(center: Vector2, rx: float, ry: float, color: Color) -> void:
	if rx <= 0.1 or ry <= 0.1:
		return
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


## 머리 위 체력바 + 약점/내성 아이콘
func _draw_status(top_y: float, width: float) -> void:
	if dead:
		return
	if hp < max_hp:
		draw_rect(Rect2(-width / 2, top_y, width, 2), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-width / 2, top_y, width * float(hp) / max_hp, 2), Color("e05040"))
	var x := -width / 2
	if weak != "":
		_attr_icon(Vector2(x - 6, top_y + 1), weak, false)
	if resist != "":
		_attr_icon(Vector2(x - 14, top_y + 1), resist, true)


func _attr_icon(p: Vector2, attr: String, is_resist: bool) -> void:
	var col: Color = Data.ATTR_INFO[attr]["color"]
	if is_resist:
		col = col.darkened(0.55)
	draw_circle(p, 3.5, Color(0, 0, 0, 0.7))
	if attr == "fire":
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(2.2, 1.5), p + Vector2(-2.2, 1.5)]), col)
	else:
		draw_polyline(PackedVector2Array([p + Vector2(1, -3), p + Vector2(-1.5, 0), p + Vector2(1.5, 0), p + Vector2(-1, 3)]), col, 1.2)
	if is_resist:
		draw_line(p + Vector2(-3, -3), p + Vector2(3, 3), Color("d04040"), 1.0)
