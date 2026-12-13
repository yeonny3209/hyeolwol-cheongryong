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
## 보스 곡 장구 (16칸 위치, 소리, 세기). 휘모리처럼 몰아치며 채편이 뒷박을 쪼갠다.
const BOSS_JANGGU: Array = [
	[0, &"jg_deong", 0.8], [3, &"jg_deok", 0.45], [4, &"jg_kung", 0.5], [7, &"jg_deok", 0.4],
	[8, &"jg_deong", 0.7], [10, &"jg_gideok", 0.5], [12, &"jg_kung", 0.55], [13, &"jg_deok", 0.35], [14, &"jg_roll", 0.45]]
const BOSS_JANGGU_GAIN: float = 0.5
const BOSS_WOOD_GAIN: float = 0.25
## 장구: 기덕의 꾸밈음이 본 소리보다 앞서는 시간, 더러러를 굴리는 채의 수와 간격
const GRACE: float = 0.05
const ROLL_HITS: int = 6
const ROLL_GAP: float = 0.042
## 가야금을 밀어 올리는 농현의 높이(반음)와, 대금 청이 떠는 세기
const PUSH_SEMITONES: float = 1.0
const CHEONG: float = 0.55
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
	# 구역의 바람과 물소리는 이제 환경음(Ambience)이 깐다. 음악 바람은 환경음이 없는 제목 화면에서만 쓴다.
	sounds[&"wind_bed"] = _layer(_overlap_ends(wind_bed(BED_TIME + BED_OVERLAP)))
	_add_janggu(sounds)
	sounds[&"gayageum_bend"] = SfxSynth._stream(gayageum(BASE_MID, 3.2, PUSH_SEMITONES))
	sounds[&"geomungo"] = SfxSynth._stream(geomungo(BASE_LOW, 2.6))
	sounds[&"boss_loop"] = _layer(boss_loop(sounds))
	return sounds


## 장구: 덩(양손), 쿵(왼손 궁편), 덕(오른손 채편), 기덕(꾸밈음 붙은 덕), 더러러(채를 굴림)
static func _add_janggu(sounds: Dictionary) -> void:
	var kung: PackedFloat32Array = _normal(janggu_kung())
	var deok: PackedFloat32Array = _normal(janggu_deok())
	sounds[&"jg_kung"] = SfxSynth._stream(kung)
	sounds[&"jg_deok"] = SfxSynth._stream(deok)
	sounds[&"jg_deong"] = SfxSynth._stream(SfxSynth._mix([[kung, 0.0, 1.0], [deok, 0.0, 0.8]]))
	sounds[&"jg_gideok"] = SfxSynth._stream(SfxSynth._mix([[deok, 0.0, 0.45], [deok, GRACE, 1.0]]))
	var roll: Array = []
	for k in ROLL_HITS:
		roll.append([deok, k * ROLL_GAP, lerpf(0.45, 0.8, float(k) / (ROLL_HITS - 1))])
	sounds[&"jg_roll"] = SfxSynth._stream(SfxSynth._mix(roll))


## 조각을 몇 초마다 새로 시작하는지. 조각 길이에서 꼬리를 뺀 길이다.
static func layer_period(layer: StringName) -> float:
	return boss_loop_time() if layer == &"boss_loop" else BED_TIME


static func boss_loop_time() -> float:
	return BOSS_BARS * STEPS_PER_BAR * 60.0 / BOSS_BPM / 4.0


# --- 악기 ---

## 가야금: 줄을 뜯은 뒤 왼손으로 줄을 눌러 흔드는 농현이 조금 늦게 들어온다.
## push가 있으면 뜯고 나서 줄을 그만큼(반음) 밀어 올렸다가 놓는다. 같은 음이 되풀이돼도 숨을 쉬는 것처럼 들린다.
static func gayageum(freq: float, duration: float, push: float = 0.0) -> PackedFloat32Array:
	var dry: PackedFloat32Array = SfxSynth.pluck(freq, duration * 1.1 + 0.1, 0.9975)
	var out: PackedFloat32Array = SfxSynth._buffer(duration)
	var read: float = 0.0
	var warm: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var depth: float = 0.011 * clampf((t - 0.28) / 0.5, 0.0, 1.0)
		# 줄을 미는 만큼 빨리 읽어 음이 올라간다
		read += (1.0 + depth * sin(TAU * 5.4 * t)) * pow(2.0, push * _push_shape(t) / 12.0)
		var at: int = mini(int(read), dry.size() - 2)
		var value: float = lerpf(dry[at], dry[at + 1], read - floorf(read))
		# 줄 소리의 날카로운 끝을 둥글게 다듬는다
		warm += (value - warm) * 0.55
		out[i] = warm
	return SfxSynth._fade(out)


## 밀어 올리는 모양: 뜯고 잠깐 뒤에 부드럽게 올라가 머물렀다가 제자리로 내려온다 (0~1)
static func _push_shape(t: float) -> float:
	return smoothstep(0.18, 0.32, t) * (1.0 - smoothstep(0.6, 0.85, t))


## 거문고: 술대로 줄을 내리쳐 낮고 굵게 울린다. 술대가 몸통을 치는 소리가 함께 난다.
static func geomungo(freq: float, duration: float) -> PackedFloat32Array:
	var string: PackedFloat32Array = SfxSynth.pluck(freq, duration, 0.9985)
	var body := PackedFloat32Array()
	body.resize(string.size())
	var warm: float = 0.0
	for i in string.size():
		# 굵은 줄이라 높은 소리가 일찍 죽는다
		warm += (string[i] - warm) * 0.3
		body[i] = warm
	return SfxSynth._fade(SfxSynth._mix([[body, 0.0, 1.0], [SfxSynth.drum(220.0, 120.0, 0.09, 40.0, 0.5), 0.0, 0.35]]))


## 장구 궁편(왼쪽, 쿵): 손바닥이나 궁굴채로 친 낮고 둥근 울림
static func janggu_kung() -> PackedFloat32Array:
	return SfxSynth._mix([[SfxSynth.drum(130.0, 72.0, 0.45, 8.0, 0.06), 0.0, 1.0], [SfxSynth.burst(0.03, 90.0), 0.0, 0.15]])


## 장구 채편(오른쪽, 덕): 가는 대나무 채가 팽팽한 가죽을 때리는 마르고 높은 소리
static func janggu_deok() -> PackedFloat32Array:
	var out: PackedFloat32Array = SfxSynth._buffer(0.16)
	var phase: float = 0.0
	var stick: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		phase += TAU * (520.0 + 260.0 * exp(-t * 60.0)) / RATE
		stick += (SfxSynth._rng.randf_range(-1.0, 1.0) - stick) * 0.7
		out[i] = sin(phase) * exp(-t * 28.0) * 0.8 + sin(phase * 2.3) * exp(-t * 45.0) * 0.25 + stick * exp(-t * 90.0) * 0.9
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
		var swell: float = _swell(t, duration, 0.14, 0.4)
		# 청(갈대막)이 떨며 내는 거친 배음: 소리가 부풀수록 세게 떤다. 대금이 피리처럼 맑기만 하지 않은 까닭이다.
		var buzz: float = tanh(tone * 2.5) - tone * 0.55
		out[i] = (tone * (1.0 + 0.18 * breath) + buzz * CHEONG * swell + breath * 0.28) * swell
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


## 보스 곡의 북, 장구, 낮은 가야금 8마디. 마지막 마디의 울림은 꼬리로 남아 다음 조각의 처음과 겹친다.
## 장구 소리는 먼저 만들어 둔 것(sounds)을 그대로 쓴다.
static func boss_loop(sounds: Dictionary) -> PackedFloat32Array:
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
			_add_at(out, wood, start + int(hit[0]) * step_time, float(hit[1]) * BOSS_WOOD_GAIN)
		for hit: Array in BOSS_JANGGU:
			_add_at(out, _samples(sounds[hit[1]]), start + int(hit[0]) * step_time, float(hit[2]) * BOSS_JANGGU_GAIN)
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


## 만들어 둔 16비트 소리를 다시 -1~1 표본으로 (보스 고리에 장구를 섞을 때)
static func _samples(stream: AudioStreamWAV) -> PackedFloat32Array:
	var count: int = stream.data.size() / 2
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		out[i] = stream.data.decode_s16(i * 2) / 32767.0
	return out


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
