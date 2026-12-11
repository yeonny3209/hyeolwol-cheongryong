class_name SfxSynth
extends RefCounted
## 효과음을 코드로 합성한다. 외부 음원 없이 동양 악기 느낌(GDD 10장)을 낸다.
## 가야금은 줄을 뜯는 소리(Karplus-Strong), 대금은 숨 섞인 관악, 북은 음이 떨어지는 사인파,
## 해금은 활로 켜는 소리로 흉내 낸다. 음계는 D 펜타토닉(레 미 솔 라 시)이다.

const RATE: int = 22050
const FADE_TAIL: float = 0.006  # 끝을 부드럽게 줄여 딱 소리가 나지 않게 한다

const D3: float = 146.83
const A3: float = 220.0
const D4: float = 293.66
const E4: float = 329.63
const G4: float = 392.0
const A4: float = 440.0
const D5: float = 587.33

static var _rng := RandomNumberGenerator.new()


## 모든 효과음을 만들어 이름별로 돌려준다. 시작할 때 한 번만 부른다.
static func build_all() -> Dictionary:
	_rng.seed = 20260101
	var sounds: Dictionary = {}
	_build_basic(sounds)
	_build_skills(sounds)
	_build_world(sounds)
	return sounds


static func _build_basic(sounds: Dictionary) -> void:
	sounds[&"swing_0"] = _stream(whoosh(0.16, 900.0, 2600.0, 2.5))
	sounds[&"swing_1"] = _stream(whoosh(0.16, 1100.0, 3000.0, 2.5))
	sounds[&"swing_2"] = _stream(_mix([[whoosh(0.26, 500.0, 2200.0, 2.0), 0.0, 1.0], [drum(110.0, 60.0, 0.2, 14.0, 0.1), 0.1, 0.5]]))
	sounds[&"hit_0"] = _stream(_hit(150.0, 520.0))
	sounds[&"hit_1"] = _stream(_hit(135.0, 580.0))
	sounds[&"hit_heavy"] = _stream(_mix([
		[drum(100.0, 40.0, 0.4, 9.0, 0.15), 0.0, 1.0], [burst(0.12, 30.0), 0.0, 0.6],
		[clang(330.0, 0.5), 0.0, 0.3], [pluck(D3, 0.6, 0.998), 0.0, 0.4]]))


static func _hit(body: float, ring: float) -> PackedFloat32Array:
	return _mix([[burst(0.07, 45.0), 0.0, 0.8], [drum(body, 70.0, 0.14, 22.0, 0.0), 0.0, 1.0], [clang(ring, 0.18), 0.0, 0.15]])


static func _build_skills(sounds: Dictionary) -> void:
	sounds[&"q"] = _stream(_mix([[whoosh(0.22, 600.0, 3800.0, 3.0, 0.5), 0.0, 1.0], [pluck(A4, 0.25, 0.99), 0.02, 0.5]]))
	sounds[&"shatter"] = _stream(_mix([[clang(1250.0, 0.25), 0.0, 0.5], [burst(0.06, 60.0), 0.0, 0.5], [pluck(880.0, 0.2, 0.985), 0.0, 0.4]]))
	sounds[&"shift"] = _stream(_mix([[flute(G4, 262.0, 0.5, 0.35), 0.0, 1.0], [whoosh(0.3, 2500.0, 800.0, 4.0, 0.2), 0.0, 0.3]]))
	sounds[&"shift_mark"] = _stream(_mix([[pluck(E4, 0.4, 0.994), 0.0, 1.0], [clang(1760.0, 0.2), 0.0, 0.15]]))
	sounds[&"brand_cast"] = _stream(_mix([
		[whoosh(0.2, 3000.0, 500.0, 3.0, 0.2), 0.0, 0.5], [drum(180.0, 60.0, 0.3, 10.0, 0.05), 0.12, 0.8],
		[pluck(D3, 0.8, 0.998), 0.12, 0.9]]))
	sounds[&"brand_burst"] = _stream(_mix([
		[drum(80.0, 30.0, 0.8, 5.0, 0.2), 0.0, 1.0], [burst(0.25, 12.0), 0.0, 0.6],
		[pluck(A3, 0.8, 0.997), 0.03, 0.5], [pluck(D4, 0.8, 0.997), 0.06, 0.4]]))
	sounds[&"stance"] = _stream(_mix([[flute(196.0, 196.0, 0.4, 0.5), 0.0, 0.5], [whoosh(0.3, 400.0, 1500.0, 3.0, 0.6), 0.0, 0.3]]))
	sounds[&"counter"] = _stream(_mix([
		[whoosh(0.18, 3500.0, 900.0, 3.5, 0.15), 0.0, 1.0], [clang(700.0, 0.5), 0.05, 0.6],
		[pluck(D4, 0.5, 0.995), 0.06, 0.5], [pluck(A4, 0.5, 0.995), 0.12, 0.4]]))
	# 세상이 뒤집히는 순간의 묵직한 한 번과, 정적이 끝나며 터지는 큰 북
	sounds[&"moon_impact"] = _stream(drum(60.0, 30.0, 0.5, 6.0, 0.0))
	sounds[&"moon_release"] = _stream(_mix([
		[drum(90.0, 28.0, 1.2, 3.2, 0.3), 0.0, 1.0], [burst(0.9, 4.0), 0.0, 0.5],
		[whoosh(0.6, 200.0, 4500.0, 1.5, 0.1), 0.0, 0.6], [pluck(D3, 1.0, 0.998), 0.02, 0.6],
		[pluck(A3, 1.0, 0.998), 0.06, 0.5], [pluck(D4, 1.0, 0.998), 0.10, 0.5],
		[pluck(A4, 1.0, 0.998), 0.14, 0.4], [pluck(D5, 1.0, 0.998), 0.18, 0.35]]))
	sounds[&"awake_end"] = _stream(_mix([[flute(E4, 175.0, 0.9, 0.3), 0.0, 1.0], [clang(440.0, 0.8), 0.0, 0.2]]))


static func _build_world(sounds: Dictionary) -> void:
	sounds[&"jump"] = _stream(whoosh(0.1, 500.0, 1400.0, 3.0, 0.4))
	sounds[&"double_jump"] = _stream(_mix([[whoosh(0.18, 700.0, 2600.0, 3.0, 0.3), 0.0, 1.0], [pluck(D5, 0.2, 0.985), 0.03, 0.4]]))
	sounds[&"dash"] = _stream(_mix([[whoosh(0.18, 1800.0, 500.0, 2.0, 0.25), 0.0, 1.0], [drum(140.0, 80.0, 0.1, 30.0, 0.0), 0.0, 0.3]]))
	sounds[&"hurt"] = _stream(_mix([
		[drum(130.0, 50.0, 0.25, 14.0, 0.2), 0.0, 1.0], [bowed(420.0, 230.0, 0.3), 0.0, 0.6], [burst(0.08, 40.0), 0.0, 0.4]]))
	sounds[&"enemy_shoot"] = _stream(_mix([[pluck(196.0, 0.3, 0.99), 0.0, 1.0], [whoosh(0.12, 2200.0, 900.0, 3.0, 0.3), 0.0, 0.5]]))
	sounds[&"enemy_slash"] = _stream(_mix([[whoosh(0.2, 1500.0, 3200.0, 4.0, 0.4), 0.0, 1.0], [clang(950.0, 0.25), 0.0, 0.25]]))


# --- 악기와 효과 ---

## 가야금: 줄을 뜯으면 처음엔 밝다가 점점 둥글게 잦아든다.
static func pluck(freq: float, duration: float, damping: float = 0.996) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var period: int = maxi(int(RATE / freq), 2)
	var ring := PackedFloat32Array()
	ring.resize(period)
	for i in period:
		ring[i] = _rng.randf_range(-1.0, 1.0)
	var index: int = 0
	for i in out.size():
		var next: int = (index + 1) % period
		var value: float = ring[index]
		out[i] = value
		ring[index] = (value + ring[next]) * 0.5 * damping
		index = next
	return _fade(out)


## 북: 때린 순간 높았다가 빠르게 낮은 음으로 떨어진다. noise는 가죽 마찰음의 양이다.
static func drum(f_start: float, f_end: float, duration: float, decay: float, noise: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var phase: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		phase += TAU * (f_end + (f_start - f_end) * exp(-t * 18.0)) / RATE
		out[i] = sin(phase) * exp(-t * decay) + _rng.randf_range(-1.0, 1.0) * noise * exp(-t * decay * 3.0)
	return _fade(out)


## 바람을 가르는 소리. 잡음을 지나가는 높이가 바뀌는 필터로 걸러 만든다.
static func whoosh(duration: float, f_from: float, f_to: float, q: float, peak_at: float = 0.35) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var low: float = 0.0
	var band: float = 0.0
	for i in out.size():
		var k: float = float(i) / out.size()
		var g: float = 2.0 * sin(PI * lerpf(f_from, f_to, k) / RATE)
		var high: float = _rng.randf_range(-1.0, 1.0) - low - band / q
		band += g * high
		low += g * band
		var env: float = k / peak_at if k < peak_at else pow(1.0 - (k - peak_at) / (1.0 - peak_at), 2.0)
		out[i] = band * env
	return _fade(out)


## 짧은 잡음 덩어리. decay가 클수록 빨리 사라진다.
static func burst(duration: float, decay: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var smooth: float = 0.0
	for i in out.size():
		smooth = lerpf(smooth, _rng.randf_range(-1.0, 1.0), 0.55)
		out[i] = smooth * exp(-float(i) / RATE * decay)
	return _fade(out)


## 쇠가 울리는 소리. 배음이 정수배가 아니라 쇳소리가 난다.
static func clang(freq: float, duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var ratios: Array[float] = [1.0, 2.76, 5.4, 8.93]
	for i in out.size():
		var t: float = float(i) / RATE
		var value: float = 0.0
		for r in ratios.size():
			value += sin(TAU * freq * ratios[r] * t) * exp(-t * (6.0 + 9.0 * r)) / (r + 1.0)
		out[i] = value
	return _fade(out)


## 대금: 맑은 관악에 숨소리가 섞이고 음이 f0에서 f1로 미끄러진다.
static func flute(f0: float, f1: float, duration: float, breath: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var phase: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var k: float = t / duration
		var vibrato: float = 1.0 + 0.012 * sin(TAU * 5.2 * t) * minf(t * 4.0, 1.0)
		phase += TAU * lerpf(f0, f1, k) * vibrato / RATE
		var tone: float = sin(phase) + 0.3 * sin(2.0 * phase) + 0.1 * sin(3.0 * phase)
		var env: float = minf(t / 0.06, 1.0) * pow(1.0 - k, 1.5)
		out[i] = (tone + _rng.randf_range(-1.0, 1.0) * breath) * env
	return _fade(out)


## 해금: 활로 켜는 거친 소리. 톱니파에 떨림을 준다.
static func bowed(f0: float, f1: float, duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var phase: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var k: float = t / duration
		phase += TAU * lerpf(f0, f1, k) * (1.0 + 0.02 * sin(TAU * 6.0 * t)) / RATE
		var saw: float = 0.0
		for h in range(1, 7):
			saw += sin(phase * h) / h
		out[i] = saw * minf(t / 0.02, 1.0) * (1.0 - k)
	return _fade(out)


# --- 도구 ---

static func _buffer(duration: float) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	buffer.resize(maxi(int(duration * RATE), 1))
	return buffer


static func _fade(samples: PackedFloat32Array) -> PackedFloat32Array:
	var count: int = mini(int(FADE_TAIL * RATE), samples.size())
	for i in count:
		samples[samples.size() - 1 - i] *= float(i) / count
	return samples


## 부분 소리들을 [소리, 시작 시각(초), 크기] 목록으로 받아 하나로 겹친다.
static func _mix(parts: Array) -> PackedFloat32Array:
	var length: int = 0
	var peaks: Array[float] = []
	for part: Array in parts:
		var samples: PackedFloat32Array = part[0]
		length = maxi(length, int(float(part[1]) * RATE) + samples.size())
		# 부분마다 크기를 맞춰 놓아야 크기 비율이 의도대로 섞인다
		var top: float = 0.0001
		for s in samples:
			top = maxf(top, absf(s))
		peaks.append(top)
	var out := PackedFloat32Array()
	out.resize(length)
	for p in parts.size():
		var samples: PackedFloat32Array = parts[p][0]
		var start: int = int(float(parts[p][1]) * RATE)
		var gain: float = float(parts[p][2]) / peaks[p]
		for i in samples.size():
			out[start + i] += samples[i] * gain
	return out


## 가장 큰 소리가 터지지 않을 만큼에 맞추고 16비트 소리로 바꾼다. 크기는 Sfx가 소리별로 정한다.
static func _stream(samples: PackedFloat32Array, peak: float = 0.9) -> AudioStreamWAV:
	var top: float = 0.0001
	for s in samples:
		top = maxf(top, absf(s))
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, clampi(int(samples[i] / top * peak * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream
