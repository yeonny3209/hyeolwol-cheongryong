class_name AmbienceSynth
extends RefCounted
## 구역마다 깔리는 바탕 소리(바람, 잎, 물살, 웅웅거림)와 가끔 들리는 소리(산새, 풍경, 쇠북, 물방울, 불티)를 코드로 합성한다.
## 외부 음원 없이 만든다(GDD 12장). 악기와 물방울 같은 작은 소리는 효과음 합성기(SfxSynth)의 것을 빌려 쓴다.
## 바탕 소리는 끝과 처음이 이어지는 고리라 끊김 없이 되풀이된다. 느린 출렁임은 모두 고리 길이에 딱 맞는 주기로 둔다.

const SEED: int = 20261213
## 바탕 소리는 높은 음이 적어 표본을 덜 써도 된다. 파일이 작아진다.
const BED_RATE: int = 16000
## 고리 하나의 길이(초). Ambience가 높이를 달리한 두 겹으로 틀어 되풀이가 잘 들리지 않는다.
const BED_TIME: float = 6.0
## 고리의 이음매를 감추려고 끝을 처음에 겹쳐 섞는 길이(초)
const SEAM: float = 0.5
## 바탕 소리끼리 크기를 맞추는 기준(제곱평균). 구역별 크기는 ZoneSound가 정한다.
const BED_RMS: float = 0.2
## 돌풍이 몰아칠 때 끝이 깎이지 않게, 크기를 맞추더라도 가장 큰 값은 이 아래로 둔다
const BED_PEAK: float = 0.95
const EVENT_RATE: int = SfxSynth.RATE
## 바람의 q가 이보다 높으면 휘파람처럼 우는 틈바람으로 본다
const HOWL_Q: float = 3.0

static var _rng := RandomNumberGenerator.new()


static func build_all() -> Dictionary:
	_rng.seed = SEED
	SfxSynth._rng.seed = SEED
	var sounds: Dictionary = {}
	_build_beds(sounds)
	_build_events(sounds)
	return sounds


# --- 바탕 소리 ---

## 부분 소리는 [소리, 크기, 드문드문한 소리인가]다. 드문드문한 소리(풀벌레, 불티, 물방울)는 가장 큰 값으로, 나머지는 평균 크기로 맞춘 뒤 섞는다.
static func _build_beds(sounds: Dictionary) -> void:
	# 새벽 대숲: 잔잔한 바람과 댓잎 스치는 소리
	sounds[&"bed_grove"] = _bed([[_wind(220.0, 700.0, 0.8, 0.6, 0.0), 0.7, false], [_rustle(1800.0, 14.0, 1.3), 0.35, false]])
	# 해 질 녘 사원: 따뜻한 바람, 마른 풀, 저녁 풀벌레
	sounds[&"bed_temple"] = _bed([[_wind(180.0, 520.0, 0.8, 0.5, 2.1), 0.7, false], [_crickets(5), 0.35, true], [_rustle(2600.0, 8.0, 0.4), 0.14, false]])
	# 눈 덮인 요새: 성벽을 훑는 바람과 휘파람처럼 우는 틈바람, 먼 횃불
	sounds[&"bed_fortress"] = _bed([[_wind(160.0, 480.0, 0.7, 0.7, 4.0), 0.6, false], [_wind(380.0, 900.0, 8.0, 0.85, 1.1), 0.35, false], [_crackle(3.0), 0.3, true]])
	# 안개 협곡: 바람이 태어나는 곳. 깊게 몰아치는 바람과 골짜기의 울음
	sounds[&"bed_canyon"] = _bed([[_wind(140.0, 420.0, 0.6, 0.9, 5.2), 0.8, false], [_wind(260.0, 760.0, 5.0, 0.9, 3.3), 0.32, false]])
	# 지하 수맥: 낮은 물살, 웅얼거리는 물소리, 보글거리는 물방울
	sounds[&"bed_cave"] = _bed([[_flow(), 0.6, false], [_babble(), 0.3, false], [_bubbles(26.0), 0.5, true]])
	# 균열: 맥놀이하는 낮은 웅웅거림 위로 갈라진 하늘의 바람과 불티
	sounds[&"bed_rift"] = _bed([[_wind(150.0, 500.0, 1.2, 0.6, 0.7), 0.4, false], [_crackle(7.0), 0.45, true]], _drone(), 0.45)


## 잡음 부분들을 섞어 고리로 닫고, 고리 길이에 맞춘 음(tonal)이 있으면 더해 하나의 되풀이 소리로 만든다.
static func _bed(parts: Array, tonal: PackedFloat32Array = PackedFloat32Array(), tonal_gain: float = 0.0) -> AudioStreamWAV:
	var noise: PackedFloat32Array = _raw()
	for part: Array in parts:
		var samples: PackedFloat32Array = part[0]
		var scaled: PackedFloat32Array = _by_peak(samples) if part[2] else _by_rms(samples)
		var gain: float = part[1]
		for i in noise.size():
			noise[i] += scaled[i] * gain
	var bed: PackedFloat32Array = _close_loop(noise)
	if not tonal.is_empty():
		var tone: PackedFloat32Array = _by_rms(tonal)
		for i in bed.size():
			bed[i] += tone[i] * tonal_gain
	return _bed_stream(_fit(bed))


## 바람: 걸러 낸 잡음이 돌풍 따라 커졌다 작아지고, 거르는 높이도 low_hz~high_hz를 오르내린다.
## q가 높을수록 휘파람처럼 울고, gust는 돌풍의 세기(0~1), phase는 돌풍 모양을 바꾸는 값이다.
static func _wind(low_hz: float, high_hz: float, q: float, gust: float, phase: float) -> PackedFloat32Array:
	var size: int = _loop_size()
	var out: PackedFloat32Array = _raw()
	var low: float = 0.0
	var band: float = 0.0
	for i in out.size():
		var swell: float = _swell(float(i) / size, phase)
		var g: float = 2.0 * sin(PI * lerpf(low_hz, high_hz, swell) / BED_RATE)
		var high: float = _rng.randf_range(-1.0, 1.0) - low - band / q
		band += g * high
		low += g * band
		# 휘파람(높은 q)은 띠 소리를, 보통 바람은 낮은 소리 위주로 써야 쉬익 하는 잡음이 아니라 바람처럼 들린다
		var tone: float = band if q >= HOWL_Q else low + band * 0.5
		out[i] = tone * (1.0 - gust + gust * swell)
	return out


## 잎이 스치는 소리: 높은 잡음이 잘게 떨리고 돌풍이 불 때 커진다. flutter_hz는 잎이 떨리는 빠르기다.
static func _rustle(cut_hz: float, flutter_hz: float, phase: float) -> PackedFloat32Array:
	var size: int = _loop_size()
	var out: PackedFloat32Array = _raw()
	var keep: float = exp(-TAU * cut_hz / BED_RATE)
	var high: float = 0.0
	var last_in: float = 0.0
	var shake: float = 0.0
	var shake_goal: float = 0.0
	var change_every: int = maxi(int(BED_RATE / flutter_hz), 1)
	for i in out.size():
		if i % change_every == 0:
			shake_goal = pow(_rng.randf(), 2.0)
		shake += (shake_goal - shake) * 0.004
		var white: float = _rng.randf_range(-1.0, 1.0)
		high = keep * (high + white - last_in)
		last_in = white
		var swell: float = _swell(float(i) / size, phase)
		out[i] = high * shake * (0.2 + swell * swell)
	return out


## 저녁 풀벌레: 몇 마리가 저마다의 빠르기로 짧게 운다. 가끔 쉬었다 다시 운다.
static func _crickets(count: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = _raw()
	var length: float = out.size() / float(BED_RATE)
	for c in count:
		var freq: float = _rng.randf_range(3600.0, 4600.0)
		var gap: float = _rng.randf_range(0.45, 0.9)
		var pulses: int = _rng.randi_range(2, 4)
		var gain: float = _rng.randf_range(0.3, 1.0)
		var t: float = _rng.randf() * gap
		while t < length:
			for p in pulses:
				_add_tone(out, t + p * 0.028, freq, 0.016, gain)
			t += gap * _rng.randf_range(0.9, 1.1)
			if _rng.randf() < 0.15:
				t += _rng.randf_range(1.0, 2.5)
	return out


## 타닥거리는 불티: 짧고 마른 딸깍 소리가 드문드문 터진다. density는 1초에 터지는 수다.
static func _crackle(density: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _raw()
	for n in int(out.size() / float(BED_RATE) * density):
		var start: int = _rng.randi_range(0, out.size() - 1)
		var length: int = _rng.randi_range(20, 90)
		var gain: float = pow(_rng.randf(), 1.5)
		var last: float = 0.0
		for i in mini(length, out.size() - start):
			var white: float = _rng.randf_range(-1.0, 1.0)
			# 바로 앞 값을 빼 높은 소리만 남긴다: 마른 나무가 튀는 소리
			out[start + i] += (white - last) * exp(-float(i) / length * 5.0) * gain
			last = white
	return out


## 낮은 물살: 두 번 걸러 낸 잡음이 천천히 출렁인다.
static func _flow() -> PackedFloat32Array:
	var size: int = _loop_size()
	var out: PackedFloat32Array = _raw()
	var g: float = 1.0 - exp(-TAU * 180.0 / BED_RATE)
	var first: float = 0.0
	var second: float = 0.0
	for i in out.size():
		first += (_rng.randf_range(-1.0, 1.0) - first) * g
		second += (first - second) * g
		out[i] = second * (0.8 + 0.2 * sin(TAU * 2.0 * float(i) / size))
	return out


## 웅얼거리는 물소리: 가운데 높이의 잡음이 불규칙하게 부풀었다 가라앉는다.
static func _babble() -> PackedFloat32Array:
	var out: PackedFloat32Array = _raw()
	var g: float = 2.0 * sin(PI * 900.0 / BED_RATE)
	var low: float = 0.0
	var band: float = 0.0
	var wobble: float = 0.0
	var wobble_goal: float = 0.0
	for i in out.size():
		if i % 400 == 0:
			wobble_goal = _rng.randf_range(0.3, 1.0)
		wobble += (wobble_goal - wobble) * 0.01
		var high: float = _rng.randf_range(-1.0, 1.0) - low - band * 0.5
		band += g * high
		low += g * band
		out[i] = band * wobble
	return out


## 보글거리는 작은 물방울. density는 1초에 떠오르는 방울 수다.
static func _bubbles(density: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _raw()
	for n in int(out.size() / float(BED_RATE) * density):
		var start: int = _rng.randi_range(0, out.size() - 1)
		_add_bubble(out, start, _rng.randf_range(500.0, 1700.0), _rng.randf_range(0.015, 0.045), _rng.randf_range(0.1, 1.0))
	return out


## 균열의 웅웅거림: 낮은 두 음이 맥놀이하며 고동친다. 모든 주파수가 고리 길이(6초)에 정수 번 맞아 이음매가 없다.
## 음악과 같은 레(D) 바탕이다: 레(73.33)와 0.5Hz 어긋난 짝이 맥놀이하고, 라와 위의 레가 얹힌다.
static func _drone() -> PackedFloat32Array:
	var size: int = _loop_size()
	var out := PackedFloat32Array()
	out.resize(size)
	# 작은 스피커는 낮은 음을 못 내므로 110~293의 배음이 웅웅거림을 실어 나른다
	var tones: Array[Vector2] = [
		Vector2(440.0 / BED_TIME, 1.0), Vector2(443.0 / BED_TIME, 0.8), Vector2(660.0 / BED_TIME, 0.45),
		Vector2(880.0 / BED_TIME, 0.5), Vector2(1320.0 / BED_TIME, 0.3), Vector2(1760.0 / BED_TIME, 0.15)]
	for i in size:
		var t: float = float(i) / BED_RATE
		var value: float = 0.0
		for tone in tones:
			value += sin(TAU * tone.x * t) * tone.y
		out[i] = value * (0.75 + 0.25 * sin(TAU * 3.0 * float(i) / size))
	return out


## 0~1을 오가는 느린 출렁임. 주기가 고리 길이에 딱 맞아 이음매에서 어긋나지 않는다.
static func _swell(k: float, phase: float) -> float:
	var value: float = 0.5 * sin(TAU * k + phase) + 0.3 * sin(TAU * 2.0 * k + phase * 1.7) + 0.2 * sin(TAU * 5.0 * k + phase * 2.3)
	return 0.5 + 0.5 * value


static func _add_tone(out: PackedFloat32Array, start: float, freq: float, length: float, gain: float) -> void:
	var from: int = int(start * BED_RATE)
	var count: int = int(length * BED_RATE)
	for i in mini(count, out.size() - from):
		out[from + i] += sin(TAU * freq * i / BED_RATE) * sin(PI * float(i) / count) * gain


static func _add_bubble(out: PackedFloat32Array, start: int, freq: float, length: float, gain: float) -> void:
	var count: int = int(length * BED_RATE)
	var phase: float = 0.0
	for i in mini(count, out.size() - start):
		var k: float = float(i) / count
		phase += TAU * freq * (1.0 + 0.8 * k) / BED_RATE
		out[start + i] += sin(phase) * minf(k * 30.0, 1.0) * exp(-k * 5.0) * gain


# --- 고리 만들기 ---

static func _loop_size() -> int:
	return int(BED_TIME * BED_RATE)


## 고리보다 SEAM만큼 길게 만든 소리
static func _raw() -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	buffer.resize(int((BED_TIME + SEAM) * BED_RATE))
	return buffer


## 넘치게 만든 끝부분을 처음에 겹쳐 섞는다. 끝 표본 바로 다음이 처음 표본이 되어 이음매가 이어진다.
## 서로 다른 잡음을 섞는 자리라 크기가 꺼지지 않게 사인과 코사인으로 섞는다.
static func _close_loop(raw: PackedFloat32Array) -> PackedFloat32Array:
	var size: int = _loop_size()
	var seam: int = raw.size() - size
	var out: PackedFloat32Array = raw.slice(0, size)
	for i in seam:
		var k: float = float(i) / seam * PI * 0.5
		out[i] = raw[i] * sin(k) + raw[size + i] * cos(k)
	return out


static func _by_rms(samples: PackedFloat32Array, target: float = 1.0) -> PackedFloat32Array:
	var total: float = 0.0
	for s in samples:
		total += s * s
	var rms: float = sqrt(total / maxf(samples.size(), 1.0))
	return _scaled(samples, target / maxf(rms, 0.000001))


## 평균 크기를 BED_RMS에 맞추되, 그러면 가장 큰 값이 BED_PEAK를 넘는 소리는 그만큼 덜 키운다.
static func _fit(samples: PackedFloat32Array) -> PackedFloat32Array:
	var total: float = 0.0
	var top: float = 0.000001
	for s in samples:
		total += s * s
		top = maxf(top, absf(s))
	var rms: float = sqrt(total / maxf(samples.size(), 1.0))
	return _scaled(samples, minf(BED_RMS / maxf(rms, 0.000001), BED_PEAK / top))


static func _by_peak(samples: PackedFloat32Array) -> PackedFloat32Array:
	var top: float = 0.000001
	for s in samples:
		top = maxf(top, absf(s))
	return _scaled(samples, 1.0 / top)


static func _scaled(samples: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = samples.duplicate()
	for i in out.size():
		out[i] *= gain
	return out


static func _bed_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, clampi(int(samples[i] * 32767.0), -32767, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = BED_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	return stream


# --- 가끔 들리는 소리 ---

static func _build_events(sounds: Dictionary) -> void:
	# 산새: 재잘거리는 짧은 소리와, 높낮이를 바꾸며 길게 부는 휘파람 소리
	sounds[&"amb_bird_a"] = _event(_bird([Vector4(3400, 4300, 0.045, 0.03), Vector4(4300, 3500, 0.05, 0.025), Vector4(3600, 4600, 0.04, 0.09), Vector4(3200, 4100, 0.05, 0.03), Vector4(4400, 3300, 0.06, 0.0)]))
	sounds[&"amb_bird_b"] = _event(_bird([Vector4(2300, 2600, 0.16, 0.05), Vector4(2900, 2150, 0.24, 0.0)]))
	# 바람에 대나무끼리 부딪는 소리: 속이 빈 나무가 두 번 똑똑
	sounds[&"amb_knock"] = _event(SfxSynth._mix([[_wood(640.0, 38.0, 0.25), 0.0, 1.0], [_wood(700.0, 42.0, 0.22), 0.16, 0.55]]))
	# 처마 끝 풍경과, 멀리서 맥놀이하며 길게 우는 쇠북
	sounds[&"amb_chime"] = _event(_wind_bell())
	sounds[&"amb_bell"] = _event(_temple_bell())
	# 요새: 바람에 펄럭이는 깃발과 삐걱이는 나무
	sounds[&"amb_flag"] = _event(_flag())
	sounds[&"amb_creak"] = _event(_creak())
	# 협곡: 멀리서 우는 매가 골짜기에 메아리치고, 작은 돌이 굴러 떨어진다
	sounds[&"amb_hawk"] = _event(_with_echo(_hawk(), [Vector2(0.38, 0.35), Vector2(0.76, 0.15)]))
	sounds[&"amb_pebbles"] = _event(_pebbles())
	# 동굴: 메아리치는 물방울, 깊은 물소리, 땅 울림
	sounds[&"amb_drip"] = _event(_with_echo(SfxSynth.drip(1100.0, 0.09, 1.1), [Vector2(0.12, 0.45), Vector2(0.25, 0.25), Vector2(0.39, 0.12)]))
	sounds[&"amb_plop"] = _event(_with_echo(SfxSynth._mix([[SfxSynth.drip(380.0, 0.16, 1.6), 0.0, 1.0], [SfxSynth.burst(0.03, 90.0), 0.0, 0.3]]), [Vector2(0.15, 0.4), Vector2(0.31, 0.2)]))
	sounds[&"amb_rumble"] = _event(_rumble())
	# 균열: 갈라진 하늘이 지지직 튀고, 거꾸로 감긴 종소리가 부풀어 오른다
	sounds[&"amb_crack"] = _event(_zap())
	sounds[&"amb_swell"] = _event(_reverse_bell())


static func _event(samples: PackedFloat32Array) -> AudioStreamWAV:
	return SfxSynth._stream(SfxSynth._fade(samples))


## 산새 한 마리: 짧은 소리가 높낮이를 바꾸며 몇 번 이어진다. 음 하나는 (시작 높이, 끝 높이, 길이, 뒤의 쉼)이다.
static func _bird(notes: Array[Vector4]) -> PackedFloat32Array:
	var total: float = 0.02
	for note in notes:
		total += note.z + note.w
	var out: PackedFloat32Array = SfxSynth._buffer(total)
	var at: float = 0.0
	for note in notes:
		var from: int = int(at * EVENT_RATE)
		var count: int = int(note.z * EVENT_RATE)
		var phase: float = 0.0
		for i in mini(count, out.size() - from):
			var k: float = float(i) / count
			phase += TAU * lerpf(note.x, note.y, k) / EVENT_RATE
			out[from + i] += (sin(phase) + 0.15 * sin(2.0 * phase)) * pow(sin(PI * k), 0.6)
		at += note.z + note.w
	return out


## 속이 빈 나무를 두드린 소리: 짧은 울림 두 개와 딱 하는 첫소리
static func _wood(freq: float, decay: float, duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	for i in out.size():
		var t: float = float(i) / EVENT_RATE
		var ring: float = sin(TAU * freq * t) + 0.5 * sin(TAU * freq * 2.4 * t) * exp(-t * decay)
		var click: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 400.0)
		out[i] = ring * exp(-t * decay) + click * 0.6
	return out


## 쇠의 울림. 배음은 (배수, 크기, 잦아드는 빠르기)다. 배수가 정수가 아니라 쇳소리가 난다.
static func _metal(base: float, partials: Array[Vector3], duration: float, attack: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	for i in out.size():
		var t: float = float(i) / EVENT_RATE
		var value: float = 0.0
		for p in partials:
			value += sin(TAU * base * p.x * t) * p.y * exp(-t * p.z)
		out[i] = value * minf(t / attack, 1.0)
	return out


## 처마 끝 풍경: 물고기 추가 흔들려 두세 번 치고 잦아든다.
static func _wind_bell() -> PackedFloat32Array:
	var partials: Array[Vector3] = [Vector3(1.0, 1.0, 2.2), Vector3(2.32, 0.5, 3.5), Vector3(4.25, 0.25, 6.0), Vector3(5.63, 0.12, 8.0)]
	var ring: PackedFloat32Array = _metal(1760.0, partials, 1.4, 0.002)
	return SfxSynth._mix([[ring, 0.0, 1.0], [ring, 0.34, 0.55], [ring, 0.62, 0.3]])


## 멀리서 우는 쇠북: 아주 가까운 두 음이 맥놀이를 내며(웅~ 웅~) 길게 울린다. 멀어서 치는 소리는 무디다.
## 진짜 범종은 더 낮지만, 작은 스피커에서도 들리도록 음계의 레(D3)에 두고 윗배음을 살린다.
static func _temple_bell() -> PackedFloat32Array:
	var partials: Array[Vector3] = [
		Vector3(0.5, 0.4, 0.35), Vector3(1.0, 1.0, 0.55), Vector3(1.006, 0.85, 0.55), Vector3(1.19, 0.55, 0.8),
		Vector3(1.5, 0.5, 0.9), Vector3(2.0, 0.8, 1.0), Vector3(2.52, 0.55, 1.3), Vector3(3.01, 0.4, 1.8), Vector3(4.07, 0.2, 2.5)]
	return _tail(_metal(SfxSynth.D3, partials, 4.5, 0.03), 1.2)


## 깃발: 바람에 잘게 펄럭이며 부풀었다 잦아든다.
static func _flag() -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(0.9)
	var g: float = 2.0 * sin(PI * 900.0 / EVENT_RATE)
	var low: float = 0.0
	var band: float = 0.0
	var flap: float = 0.0
	for i in out.size():
		var t: float = float(i) / EVENT_RATE
		var k: float = t / 0.9
		flap += TAU * _rng.randf_range(10.0, 16.0) / EVENT_RATE
		var high: float = _rng.randf_range(-1.0, 1.0) - low - band / 1.2
		band += g * high
		low += g * band
		out[i] = (band * 0.6 + low * 0.8) * pow(absf(sin(flap)), 2.0) * sin(PI * k)
	return out


## 삐걱이는 나무: 붙었다 미끄러지는 마찰이 점점 느려지며 나무를 울린다.
static func _creak() -> PackedFloat32Array:
	var duration: float = 0.7
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var t: float = 0.0
	while t < duration - 0.05:
		var from: int = int(t * EVENT_RATE)
		var gain: float = sin(PI * t / duration) * _rng.randf_range(0.7, 1.0)
		for i in mini(int(0.03 * EVENT_RATE), out.size() - from):
			var s: float = float(i) / EVENT_RATE
			out[from + i] += (sin(TAU * 380.0 * s) + 0.4 * sin(TAU * 950.0 * s)) * exp(-s * 60.0) * gain
		t += 1.0 / lerpf(26.0, 17.0, t / duration)
	return out


## 매의 울음: 높이서 미끄러져 내려오는 거친 소리
static func _hawk() -> PackedFloat32Array:
	var duration: float = 0.6
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var phase: float = 0.0
	for i in out.size():
		var t: float = float(i) / EVENT_RATE
		var k: float = t / duration
		phase += TAU * lerpf(2300.0, 1500.0, pow(k, 0.7)) / EVENT_RATE
		var rasp: float = 0.75 + 0.25 * sin(TAU * 90.0 * t)
		var tone: float = sin(phase) + 0.3 * sin(2.0 * phase) + _rng.randf_range(-0.12, 0.12)
		out[i] = tone * rasp * minf(t / 0.04, 1.0) * pow(1.0 - k, 0.8)
	return out


## 작은 돌들이 굴러 떨어진다: 처음엔 잦다가 점점 드문드문
static func _pebbles() -> PackedFloat32Array:
	var parts: Array = []
	var t: float = 0.0
	for n in _rng.randi_range(8, 13):
		parts.append([_wood(_rng.randf_range(1500.0, 2800.0), 90.0, 0.06), t, _rng.randf_range(0.3, 1.0)])
		t += _rng.randf_range(0.03, 0.09) * (1.0 + n * 0.25)
	return SfxSynth._mix(parts)


## 깊은 땅 울림: 아주 낮은 잡음이 천천히 부풀었다 가라앉는다.
static func _rumble() -> PackedFloat32Array:
	var duration: float = 2.5
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var g: float = 1.0 - exp(-TAU * 70.0 / EVENT_RATE)
	var first: float = 0.0
	var second: float = 0.0
	for i in out.size():
		var t: float = float(i) / EVENT_RATE
		var k: float = t / duration
		first += (_rng.randf_range(-1.0, 1.0) - first) * g
		second += (first - second) * g
		var swell: float = minf(k / 0.3, 1.0) * pow(1.0 - k, 1.5)
		out[i] = (second * 8.0 + 0.3 * sin(TAU * 45.0 * t)) * swell
	return out


## 갈라진 하늘이 지지직 튄다: 뚝 떨어지는 음과 쉬익 소리, 뒤따르는 잔불티
static func _zap() -> PackedFloat32Array:
	var duration: float = 0.6
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var phase: float = 0.0
	var last: float = 0.0
	for i in out.size():
		var t: float = float(i) / EVENT_RATE
		phase += TAU * lerpf(1300.0, 160.0, minf(t / 0.18, 1.0)) / EVENT_RATE
		var white: float = _rng.randf_range(-1.0, 1.0)
		out[i] = sin(phase) * exp(-t * 9.0) * 0.8 + (white - last) * exp(-t * 18.0) * 0.6
		last = white
	for n in 10:
		var from: int = int(_rng.randf_range(0.1, 0.55) * EVENT_RATE)
		var gain: float = _rng.randf_range(0.1, 0.4)
		for i in mini(60, out.size() - from):
			out[from + i] += _rng.randf_range(-1.0, 1.0) * exp(-i / 12.0) * gain
	return out


## 거꾸로 감긴 종소리: 아무것도 없다가 점점 부풀어 올라 툭 끊긴다.
static func _reverse_bell() -> PackedFloat32Array:
	var partials: Array[Vector3] = [Vector3(1.0, 1.0, 1.8), Vector3(1.5, 0.5, 2.4), Vector3(2.41, 0.4, 3.0), Vector3(3.9, 0.2, 4.5)]
	# 음악과 부딪치지 않게 레(D4)로 운다
	var ring: PackedFloat32Array = _metal(SfxSynth.D4, partials, 1.6, 0.002)
	ring.reverse()
	return ring


## 앞의 소리를 늦게, 작게, 조금 무디게 되풀이해 골짜기나 동굴의 메아리를 만든다. 메아리 하나는 (늦음(초), 크기)다.
static func _with_echo(samples: PackedFloat32Array, taps: Array[Vector2]) -> PackedFloat32Array:
	var longest: float = 0.0
	for tap in taps:
		longest = maxf(longest, tap.x)
	var out := PackedFloat32Array()
	out.resize(samples.size() + int(longest * EVENT_RATE))
	for i in samples.size():
		out[i] = samples[i]
	for tap in taps:
		var from: int = int(tap.x * EVENT_RATE)
		var soft: float = 0.0
		for i in samples.size():
			soft += (samples[i] - soft) * 0.35
			out[from + i] += soft * tap.y
	return out


## 끝을 tail초에 걸쳐 잦아들게 한다.
static func _tail(samples: PackedFloat32Array, tail: float) -> PackedFloat32Array:
	var count: int = mini(int(tail * EVENT_RATE), samples.size())
	for i in count:
		samples[samples.size() - 1 - i] *= float(i) / count
	return samples
