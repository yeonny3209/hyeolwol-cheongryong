class_name MusicSynth
extends RefCounted
## 배경 음악에 쓰는 악기 소리와 깔림 소리를 코드로 합성한다 (GDD 10장: 가야금, 대금, 해금, 북 중심, 구역마다 1곡과 보스 1곡).
## 곡 자체는 여기서 만들지 않는다. Music이 MusicScore의 악보를 보고 이 소리들을 그때그때 높이를 바꿔 울린다.
## 그래서 소리 파일은 작고, 같은 구역에 오래 있어도 똑같은 가락이 되풀이되지 않는다.
## 보스 곡의 북과 낮은 가야금만은 박이 흔들리면 안 되므로 여덟 마디를 한 덩어리로 미리 만든다.
## 깔림 소리와 보스 고리는 반복 재생하지 않고, Music이 꼬리가 달린 조각을 정해진 간격마다 겹쳐 이어 붙인다.
## 웹 브라우저의 소리 재생은 반복 재생을 끝날 때마다 다시 시작해 이음매에 틈이 생기기 때문이다.
## 음악용 임시 소리다. GDD 12장대로 나중에 사거나 만든 음악으로 바꾼다.

const RATE: int = SfxSynth.RATE
## 악기 소리를 녹음한 높이. 악보의 음 높이는 이것을 기준으로 바꾼다.
const BASE_LOW: float = 146.83  # D3
const BASE_MID: float = 293.66  # D4
const BASE_HIGH: float = 587.33  # D5
## 깔림 소리 조각을 새로 시작하는 간격과, 조각 끝에 붙어 다음 조각과 겹치며 스며드는 꼬리의 길이
const BED_TIME: float = 8.0
const BED_OVERLAP: float = 1.0
## 보스 고리 조각 끝에 붙는 울림 꼬리 (징과 북이 잦아드는 시간). 다음 조각의 처음과 겹친다.
const BOSS_TAIL: float = 3.0
const LAYER_PEAK: float = 0.8
## 보스 곡: 박 빠르기, 마디 수, 한 마디 16칸
const BOSS_BPM: float = 132.0
const BOSS_BARS: int = 8
const STEPS_PER_BAR: int = 16
## 보스 곡 낮은 가야금 가락 (D3에서 반음 단위). 두 마디씩 D, C, F, A를 딛는다. 모두 D 단조 5음 안의 음이다.
const BOSS_BASS: Array = [
	[0, 0, 7, 0, 5, 0, 7, 10], [0, 0, 7, 0, 5, 0, 7, 10],
	[-2, -2, 5, -2, 3, -2, 5, 7], [-2, -2, 5, -2, 3, -2, 5, 7],
	[3, 3, 10, 3, 7, 3, 10, 12], [3, 3, 10, 3, 7, 3, 10, 12],
	[-5, -5, 3, -5, 0, -5, 3, 5], [-5, -5, 3, -5, 0, -5, 3, 7],
]
## 보스 곡 북 (16칸 위치, 세기). 낮은 북은 몰아치고, 목탁은 뒷박을 친다.
const BOSS_BUK: Array = [[0, 1.0], [6, 0.7], [8, 0.85], [11, 0.6], [14, 0.45]]
const BOSS_WOOD: Array = [[4, 0.55], [12, 0.55], [2, 0.22], [10, 0.22], [15, 0.3]]
const SEED: int = 20261212


## 음악 소리를 모두 만들어 이름별로 돌려준다. 오래 걸리므로 MusicBank가 코드가 바뀌었을 때만 부른다.
static func build_all() -> Dictionary:
	SfxSynth._rng.seed = SEED
	var sounds: Dictionary = {}
	sounds[&"gayageum"] = SfxSynth._stream(gayageum(BASE_MID, 3.2))
	sounds[&"daegeum_s"] = SfxSynth._stream(daegeum(BASE_HIGH, 1.1))
	sounds[&"daegeum_m"] = SfxSynth._stream(daegeum(BASE_HIGH, 2.2))
	sounds[&"daegeum_l"] = SfxSynth._stream(daegeum(BASE_HIGH, 3.8))
	sounds[&"haegeum"] = SfxSynth._stream(haegeum(BASE_MID, 2.8))
	sounds[&"buk"] = SfxSynth._stream(SfxSynth.drum(150.0, 55.0, 0.9, 5.5, 0.12))
	sounds[&"buk_soft"] = SfxSynth._stream(SfxSynth.drum(110.0, 58.0, 0.8, 6.5, 0.04))
	sounds[&"moktak"] = SfxSynth._stream(SfxSynth.drum(980.0, 760.0, 0.18, 26.0, 0.05))
	sounds[&"jing"] = SfxSynth._stream(jing(98.0, 5.5))
	sounds[&"wind_bed"] = _layer(_overlap_ends(wind_bed(BED_TIME + BED_OVERLAP)))
	sounds[&"water_bed"] = _layer(_overlap_ends(water_bed(BED_TIME + BED_OVERLAP)))
	sounds[&"rift_bed"] = _layer(_overlap_ends(rift_bed(BED_TIME + BED_OVERLAP)))
	sounds[&"boss_loop"] = _layer(boss_loop())
	return sounds


## 조각을 몇 초마다 새로 시작하는지. 조각 길이에서 꼬리를 뺀 길이다.
static func layer_period(layer: StringName) -> float:
	return boss_loop_time() if layer == &"boss_loop" else BED_TIME


static func boss_loop_time() -> float:
	return BOSS_BARS * STEPS_PER_BAR * 60.0 / BOSS_BPM / 4.0


# --- 악기 ---

## 가야금: 줄을 뜯은 뒤 왼손으로 줄을 눌러 흔드는 농현이 조금 늦게 들어온다.
static func gayageum(freq: float, duration: float) -> PackedFloat32Array:
	var dry: PackedFloat32Array = SfxSynth.pluck(freq, duration + 0.1, 0.9975)
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var read: float = 0.0
	var warm: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var depth: float = 0.011 * clampf((t - 0.28) / 0.5, 0.0, 1.0)
		read += 1.0 + depth * sin(TAU * 5.4 * t)
		var at: int = mini(int(read), dry.size() - 2)
		var value: float = lerpf(dry[at], dry[at + 1], read - floorf(read))
		# 줄 소리의 날카로운 끝을 둥글게 다듬는다
		warm += (value - warm) * 0.55
		out[i] = warm
	return SfxSynth._fade(out)


## 대금: 숨이 섞인 맑은 관악. 소리가 부풀었다 잦아들고, 길게 끌수록 떨림(농음)이 깊어진다.
static func daegeum(freq: float, duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var phase: float = 0.0
	var breath: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var depth: float = 0.003 + 0.012 * clampf((t - 0.35) / 1.2, 0.0, 1.0)
		phase += TAU * freq * (1.0 + depth * sin(TAU * 4.8 * t)) / RATE
		var tone: float = sin(phase) + 0.24 * sin(2.0 * phase) + 0.11 * sin(3.0 * phase) + 0.04 * sin(5.0 * phase)
		breath += (SfxSynth._rng.randf_range(-1.0, 1.0) - breath) * 0.3
		# 청(갈대막)이 떨리는 거친 기운을 숨결 크기만큼 섞는다
		out[i] = (tone * (1.0 + 0.18 * breath) + breath * 0.28) * _swell(t, duration, 0.14, 0.4)
	return SfxSynth._fade(out)


## 해금: 활을 대는 순간 살짝 아래에서 미끄러져 올라가는, 콧소리 섞인 거친 소리.
static func haegeum(freq: float, duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var phase: float = 0.0
	var soft: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var slide: float = 1.0 - 0.035 * exp(-t / 0.07)
		var vibrato: float = 1.0 + 0.013 * sin(TAU * 5.6 * t) * clampf((t - 0.2) / 0.4, 0.0, 1.0)
		phase += TAU * freq * slide * vibrato / RATE
		var saw: float = 0.0
		for h in range(1, 9):
			# 3, 4배음을 조금 키워 해금의 콧소리를 낸다
			var nasal: float = 1.5 if h == 3 or h == 4 else 1.0
			saw += sin(phase * h) * nasal / h
		soft += (saw - soft) * 0.32
		out[i] = soft * _swell(t, duration, 0.09, 0.35)
	return SfxSynth._fade(out)


## 징: 낮게 웅 울리며 오래 남는다. 가까운 두 음이 맞부딪쳐 울림이 너울진다.
static func jing(freq: float, duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var ratios: Array[float] = [1.0, 1.006, 2.01, 2.74, 3.93]
	var gains: Array[float] = [1.0, 0.8, 0.45, 0.3, 0.16]
	var decays: Array[float] = [0.55, 0.6, 1.0, 1.5, 2.4]
	var mallet: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var bend: float = 1.0 + 0.025 * exp(-t * 3.0)
		var value: float = 0.0
		for p in ratios.size():
			value += sin(TAU * freq * ratios[p] * bend * t) * gains[p] * exp(-t * decays[p])
		mallet += (SfxSynth._rng.randf_range(-1.0, 1.0) - mallet) * 0.2
		out[i] = value * minf(t / 0.012, 1.0) + mallet * exp(-t * 40.0) * 0.6
	return SfxSynth._fade(out)


# --- 깔림 소리 ---

## 바람: 두 겹의 걸러 낸 잡음이 천천히 일렁인다.
static func wind_bed(duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var layers: Array = [[0.0, 0.0, 380.0, 0.11, 0.0], [0.0, 0.0, 900.0, 0.07, 2.1]]
	for i in out.size():
		var t: float = float(i) / RATE
		var value: float = 0.0
		for layer: Array in layers:
			var center: float = float(layer[2]) * (1.0 + 0.45 * sin(TAU * float(layer[3]) * t + float(layer[4])))
			var g: float = 2.0 * sin(PI * center / RATE)
			var high: float = SfxSynth._rng.randf_range(-1.0, 1.0) - float(layer[0]) - float(layer[1]) * 1.6
			layer[1] = float(layer[1]) + g * high
			layer[0] = float(layer[0]) + g * float(layer[1])
			value += float(layer[1]) * (0.6 + 0.4 * sin(TAU * float(layer[3]) * 1.7 * t + float(layer[4])))
		out[i] = value
	return out


## 물길: 낮게 흐르는 물소리 위로 물방울이 드문드문 떨어진다.
static func water_bed(duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var low: float = 0.0
	var lower: float = 0.0
	for i in out.size():
		low += (SfxSynth._rng.randf_range(-1.0, 1.0) - low) * 0.06
		lower += (low - lower) * 0.06
		out[i] = lower * 5.0
	var drops: PackedFloat32Array = SfxSynth.trickle(duration, 3.0, 700.0, 1500.0)
	for i in mini(drops.size(), out.size()):
		out[i] += drops[i] * 0.5
	return out


## 균열: 낮은 두 음(D, A)이 느리게 맥놀이하고, 그 밑으로 땅울림이 깔린다.
static func rift_bed(duration: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var rumble: float = 0.0
	var tones: Array[float] = [73.42, 73.9, 110.0]
	for i in out.size():
		var t: float = float(i) / RATE
		var value: float = 0.0
		for f in tones:
			value += sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)
		rumble += (SfxSynth._rng.randf_range(-1.0, 1.0) - rumble) * 0.02
		out[i] = value * (0.75 + 0.25 * sin(TAU * 0.13 * t)) * 0.3 + rumble * 4.0
	return out


## 보스 곡의 북과 낮은 가야금 8마디. 마지막 마디의 울림은 꼬리로 남아 다음 조각의 처음과 겹친다.
static func boss_loop() -> PackedFloat32Array:
	var step_time: float = 60.0 / BOSS_BPM / 4.0
	var out: PackedFloat32Array = SfxSynth._buffer(boss_loop_time() + BOSS_TAIL)
	var buk: PackedFloat32Array = _normal(SfxSynth.drum(140.0, 52.0, 0.8, 6.0, 0.14))
	var wood: PackedFloat32Array = _normal(SfxSynth.drum(980.0, 760.0, 0.16, 28.0, 0.05))
	var gong: PackedFloat32Array = _normal(jing(98.0, 3.0))
	for bar in BOSS_BARS:
		var start: float = bar * STEPS_PER_BAR * step_time
		for hit: Array in BOSS_BUK:
			_add_at(out, buk, start + int(hit[0]) * step_time, float(hit[1]) * 0.9)
		for hit: Array in BOSS_WOOD:
			_add_at(out, wood, start + int(hit[0]) * step_time, float(hit[1]) * 0.35)
		if bar % 4 == 0:
			_add_at(out, gong, start, 0.45)
		var notes: Array = BOSS_BASS[bar]
		for n in notes.size():
			var freq: float = BASE_LOW * pow(2.0, float(notes[n]) / 12.0)
			var pluck: PackedFloat32Array = _normal(SfxSynth.pluck(freq, 0.5, 0.993))
			_add_at(out, pluck, start + n * 2 * step_time, 0.5 if n % 2 == 0 else 0.36)
	return SfxSynth._fade(out)


# --- 도구 ---

## 부풀었다 잦아드는 소리 모양. 처음 attack초에 부드럽게 커지고 마지막 release 비율 동안 줄어든다.
static func _swell(t: float, duration: float, attack: float, release: float) -> float:
	var rise: float = sin(minf(t / attack, 1.0) * PI * 0.5)
	var tail_start: float = duration * (1.0 - release)
	var fall: float = 1.0 if t < tail_start else cos(clampf((t - tail_start) / (duration - tail_start), 0.0, 1.0) * PI * 0.5)
	return rise * rise * fall * (1.0 - 0.15 * t / duration)


static func _normal(samples: PackedFloat32Array) -> PackedFloat32Array:
	var top: float = 0.0001
	for s in samples:
		top = maxf(top, absf(s))
	for i in samples.size():
		samples[i] /= top
	return samples


static func _add_at(out: PackedFloat32Array, part: PackedFloat32Array, at: float, gain: float) -> void:
	var start: int = int(at * RATE)
	for i in mini(part.size(), out.size() - start):
		out[start + i] += part[i] * gain


## 조각의 처음과 끝 BED_OVERLAP초를 서서히 들이고 내보낸다. 겹치는 두 조각의 힘의 합이 고르게 이어지는 모양(사인, 코사인)이다.
static func _overlap_ends(samples: PackedFloat32Array) -> PackedFloat32Array:
	var edge: int = int(BED_OVERLAP * RATE)
	var last: int = samples.size() - 1
	for i in edge:
		var gain: float = sin(float(i) / edge * PI * 0.5)
		samples[i] *= gain
		samples[last - i] *= gain
	return samples


static func _layer(samples: PackedFloat32Array) -> AudioStreamWAV:
	return SfxSynth._stream(samples, LAYER_PEAK)
