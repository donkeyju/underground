extends Node
## 소리 담당 (main.sound)
## - 효과음: play("이름") 한 줄로 울려요. 같은 이름에 소리가 여러 개면 그중 하나를 골라서, 매번 조금씩 다르게 들려요.
## - 환경음: 맵마다 바람·동굴·밤 소리를 끝없이 반복 (set_ambient)
## - 보스 음악: 보스가 깨어나면 북소리 (boss_music)
##
## 소리 파일
## - assets/sfx/kenney : Kenney "RPG Audio" (CC0 = 마음대로 써도 되는 무료 소리)
## - assets/sfx/synth  : tools/make_sfx.py 로 직접 합성한 소리

const K := "res://assets/sfx/kenney/"
const S := "res://assets/sfx/synth/"

## 이름 → [파일들, 기본 크기(dB), 높낮이 흔들림]
## 크기: 0이 원래 크기, -6이면 절반쯤, -12면 1/4쯤
const SOUNDS := {
	"step":      [["footstep00", "footstep01", "footstep02", "footstep03", "footstep04", "footstep05", "footstep06", "footstep07", "footstep08", "footstep09"], -17.0, 0.08],
	"swing":     [["@whoosh1", "@whoosh2"], -9.0, 0.10],
	"swing_big": [["@whoosh_big"], -6.0, 0.05],
	"hit_metal": [["metalPot1", "metalPot2", "metalPot3"], -11.0, 0.12],
	"hit_flesh": [["chop"], -5.0, 0.12],
	"kill":      [["@crunch1", "@crunch2"], -6.0, 0.10],
	"kill_big":  [["@crunch_big"], -2.0, 0.0],
	"hurt":      [["@thud"], -3.0, 0.08],
	"boom":      [["@boom"], -3.0, 0.05],
	"roar":      [["@roar"], -2.0, 0.0],
	"spin":      [["@spin"], -8.0, 0.06],
	"dodge":     [["cloth1", "cloth2"], -8.0, 0.10],
	"coins":     [["handleCoins2"], -10.0, 0.10],
	"coins_big": [["handleCoins"], -8.0, 0.05],
	"item":      [["handleSmallLeather", "dropLeather"], -8.0, 0.08],
	"equip":     [["clothBelt2"], -8.0, 0.05],
	"special":   [["@memory"], -6.0, 0.0],
	"potion":    [["cloth2"], -6.0, 0.05],
	"lantern":   [["metalClick"], -6.0, 0.05],
	"axe":       [["drawKnife3"], -4.0, 0.05],
	"reveal":    [["@reveal"], -5.0, 0.0],
	"memory":    [["@memory", "bookFlip2"], -6.0, 0.0],
	"page":      [["bookFlip1", "bookFlip3"], -10.0, 0.05],
	"ui_open":   [["clothBelt"], -10.0, 0.06],
	"ui_close":  [["bookClose"], -12.0, 0.06],
	"click":     [["metalLatch"], -14.0, 0.08],
	"upgrade":   [["@upgrade"], -5.0, 0.0],
	"anvil":     [["metalPot3"], -8.0, 0.04],
	"door":      [["doorOpen_1"], -8.0, 0.04],
	"creak":     [["creak1", "creak3"], -10.0, 0.06],
}

## 맵 → 환경음
const CAVE_MAPS := ["tunnel", "nest", "rat_den", "sunken_house", "archive", "well_bottom"]

var _streams := {}          # 이름 → [AudioStream, ...]
var _pool: Array = []        # 동시에 여러 소리가 나도록 미리 만들어 둔 재생기들
var _next := 0
var _last := {}             # 이름 → 마지막으로 울린 시각 (같은 소리가 한 번에 겹쳐 쾅 하지 않게)
var _amb: AudioStreamPlayer
var _amb_name := ""
var _boss: AudioStreamPlayer
var duck := 0.0             # 0~1: 자장가가 나올 때 환경음을 줄여요


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # 메뉴가 열려 게임이 멈춰도 버튼 소리는 나야 해요
	for key in SOUNDS:
		var arr: Array = []
		for f in SOUNDS[key][0]:
			var path: String = (S + f.substr(1) + ".wav") if f.begins_with("@") else (K + f + ".ogg")
			arr.append(load(path))
		_streams[key] = arr
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_amb = AudioStreamPlayer.new()
	add_child(_amb)
	_boss = AudioStreamPlayer.new()
	add_child(_boss)


## 효과음 하나 울리기. vol = 기본 크기에서 더하거나 뺄 값(dB), pitch = 높낮이(1이 원래)
func play(name: String, vol := 0.0, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -1000)) < 45:
		return   # 같은 소리는 0.045초 안에 두 번 안 울려요 (여러 마리를 동시에 때릴 때)
	_last[name] = now
	var info: Array = SOUNDS[name]
	var arr: Array = _streams[name]
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = arr[randi() % arr.size()]
	p.volume_db = info[1] + vol
	p.pitch_scale = pitch * (1.0 + randf_range(-info[2], info[2]))
	p.play()


## 몬스터를 때렸을 때: 고철 몬스터는 쨍, 살아 있는 건 퍽
func hit(kind: String, strong: bool) -> void:
	if kind in ["mole", "bot", "queen", "knight"]:
		play("hit_metal", 3.0 if strong else 0.0, 0.85 if strong else 1.15)
	else:
		play("hit_flesh", 2.0 if strong else 0.0, 0.8 if kind in ["swallower", "ratking"] else 1.0)


## 맵에 맞는 환경음 (night = 밤 마을)
func set_ambient(map_id: String, night := false) -> void:
	var name := "amb_wind"
	if map_id in CAVE_MAPS:
		name = "amb_cave"
	elif night or map_id == "graveyard":
		name = "amb_night"
	if name == _amb_name and _amb.playing:
		return
	_amb_name = name
	var s: AudioStreamOggVorbis = load(S + name + ".ogg")
	s.loop = true
	_amb.stream = s
	_amb.volume_db = -40.0
	_amb.play()


func boss_music(on: bool) -> void:
	if on:
		if _boss.playing:
			return
		var s: AudioStreamOggVorbis = load(S + "boss_loop.ogg")
		s.loop = true
		_boss.stream = s
		_boss.volume_db = -30.0
		_boss.play()
	_boss_on = on


var _boss_on := false


func _process(delta: float) -> void:
	# 환경음: 천천히 커지고, 자장가·보스전 중에는 작게
	var amb_target := -14.0 - duck * 14.0 - (8.0 if _boss_on else 0.0)
	_amb.volume_db = move_toward(_amb.volume_db, amb_target, 20.0 * delta)
	if _boss.playing:
		var target := -8.0 if _boss_on else -60.0
		_boss.volume_db = move_toward(_boss.volume_db, target, (30.0 if _boss_on else 25.0) * delta)
		if not _boss_on and _boss.volume_db <= -59.0:
			_boss.stop()
