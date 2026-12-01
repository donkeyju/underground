extends RefCounted
## 소리를 코드로 직접 만들어요. (소리 파일 없이, 숫자로 파형을 계산해서 만든 소리)
## 지금은 오르골 자장가 하나뿐이에요.

const RATE := 16000   # 1초에 16000개의 점으로 소리를 표현 (작고 가볍게)

static var _lullaby: AudioStreamWAV = null


## 오르골 자장가. 할머니가 흥얼거리던 그 노래 — 늘 같은 소절에서 멈춰요.
## (2층 이후에 '그 다음 소절'을 들려줄 때는 full = true)
static func lullaby(full := false) -> AudioStreamWAV:
	if _lullaby != null and not full:
		return _lullaby
	# 음 높이(미디 번호)와 길이(박). 0 = 쉼표
	var notes := [
		[76, 1.0], [72, 1.0], [74, 1.0], [76, 2.0],
		[74, 1.0], [71, 1.0], [69, 2.0],
		[72, 1.0], [74, 1.0], [76, 1.0], [79, 2.0],
		[76, 1.0], [74, 2.5],   # ← 여기서 멈춤 (이어지는 소절이 없다)
	]
	if full:
		notes += [[72, 1.0], [71, 1.0], [69, 3.0]]
	var beat := 0.42
	var total := 0.0
	for n in notes:
		total += n[1] * beat
	total += 1.6   # 마지막 음이 사라질 시간
	var count := int(total * RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	buf.fill(0.0)
	var start := 0.0
	for n in notes:
		if n[0] > 0:
			_add_note(buf, start, 440.0 * pow(2.0, (n[0] - 69) / 12.0))
		start += n[1] * beat
	# 16비트 소리 데이터로 바꾸기
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if not full:
		_lullaby = wav
	return wav


static func lullaby_length() -> float:
	var w := lullaby()
	return w.data.size() / 2.0 / RATE


## 오르골 음 하나: 맑은 기본음 + 위쪽 배음, '띵' 하고 천천히 사라져요
static func _add_note(buf: PackedFloat32Array, t0: float, freq: float) -> void:
	var i0 := int(t0 * RATE)
	var length := int(1.5 * RATE)
	for k in length:
		var i := i0 + k
		if i >= buf.size():
			break
		var tt := float(k) / RATE
		var env := exp(-tt * 3.2) * minf(1.0, tt * 400.0)
		var w := TAU * freq * tt
		buf[i] += env * 0.22 * (sin(w) + 0.35 * sin(w * 2.0) + 0.12 * sin(w * 4.01))
