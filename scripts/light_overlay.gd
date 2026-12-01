extends ColorRect
## 화면 전체를 덮는 '어둠과 빛' 막이에요.
## - 어두운 맵(땅굴·둥지·가라앉은 집)에서는 화면을 어둡게 덮고,
##   헤드램프(보는 방향 부채꼴)·발밑 빛·고정 불빛 자리만 뚫어서 보여줘요. → '실제로 있는 것'만 보임
## - 등불을 들면 플레이어 주변에 청록 원이 생겨요. → 이 원 안에서만 '숨은 것'이 떠올라요 (판정은 main.gd)
## 계산은 셰이더(그래픽 카드에서 도는 작은 프로그램)가 해서 가벼워요.

const SHADER := """
shader_type canvas_item;
uniform vec2 rect_size;
uniform float dark = 0.0;
uniform vec3 dark_col = vec3(0.025, 0.02, 0.035);
uniform vec2 player_pos;
uniform vec2 face_dir = vec2(1.0, 0.0);
uniform float zoom = 2.15;
uniform float head_len = 100.0;
uniform float lantern_r = 0.0;
uniform vec4 lights[8];
uniform int light_count = 0;

void fragment() {
	vec2 p = UV * rect_size;
	vec2 sq = vec2(1.0, 1.6);              // 쿼터뷰라서 위아래로 납작한 원
	vec2 d = (p - player_pos) / zoom * sq;
	float dist = length(d);
	float vis = 1.0 - smoothstep(16.0, 40.0, dist);      // 발밑 빛
	vec2 f = normalize(face_dir * sq + vec2(0.0001));
	float c = dot(d / max(dist, 0.001), f);
	float cone = smoothstep(0.70, 0.92, c) * (1.0 - smoothstep(head_len * 0.5, head_len, dist));
	vis = max(vis, cone * 0.95);                          // 헤드램프
	for (int i = 0; i < 8; i++) {
		if (i >= light_count) { break; }
		vec2 ld = (p - lights[i].xy) / zoom * sq;
		vis = max(vis, (1.0 - smoothstep(lights[i].z * 0.35, lights[i].z, length(ld))) * lights[i].w);
	}
	float lan = 0.0;
	if (lantern_r > 0.0) {
		lan = 1.0 - smoothstep(lantern_r * 0.8, lantern_r, dist);
		vis = max(vis, lan);
	}
	float a = dark * (1.0 - vis);
	float edge = lan * (1.0 - lan) * 4.0;
	float tint = lan * 0.13 + edge * 0.22;                // 등불의 청록빛
	vec3 teal = vec3(0.35, 0.95, 0.85);
	float out_a = a + tint * (1.0 - a);
	vec3 col = (dark_col * a + teal * tint * (1.0 - a)) / max(out_a, 0.0001);
	COLOR = vec4(col, out_a);
}
"""

var main
var _mat: ShaderMaterial
var dark := 0.0
var lights: Array = []        # [[월드 위치, 반지름, 세기], ...]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	material = _mat
	color = Color.WHITE


func _process(_delta: float) -> void:
	var lantern_r: float = main.lantern_radius() if main.lantern_up else 0.0
	visible = dark > 0.0 or lantern_r > 0.0
	if not visible:
		return
	if size.x < 1.0:
		size = get_viewport_rect().size   # 혹시 크기가 안 잡혔으면 화면 크기로
	var ct: Transform2D = get_viewport().get_canvas_transform()
	var zoom: float = ct.get_scale().x
	var p = main.player
	_mat.set_shader_parameter("rect_size", size)
	_mat.set_shader_parameter("dark", dark)
	_mat.set_shader_parameter("zoom", zoom)
	_mat.set_shader_parameter("player_pos", ct * (p.position + Vector2(0, -10)))
	_mat.set_shader_parameter("face_dir", p.facing)
	_mat.set_shader_parameter("head_len", main.headlamp_length())
	_mat.set_shader_parameter("lantern_r", lantern_r)
	var arr: Array = []
	for l in lights:
		var sp: Vector2 = ct * (l[0] as Vector2)
		arr.append(Vector4(sp.x, sp.y, l[1], l[2]))
		if arr.size() >= 8:
			break
	var n := arr.size()
	while arr.size() < 8:
		arr.append(Vector4.ZERO)
	_mat.set_shader_parameter("lights", arr)
	_mat.set_shader_parameter("light_count", n)
