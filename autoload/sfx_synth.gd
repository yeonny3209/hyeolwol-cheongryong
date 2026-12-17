class_name SfxSynth
extends RefCounted
## 효과음을 코드로 합성한다. 외부 음원 없이 동양 악기 느낌(GDD 10장)을 낸다.
## 가야금은 줄을 뜯는 소리(Karplus-Strong), 대금은 숨 섞인 관악, 북은 음이 떨어지는 사인파,
## 해금은 활로 켜는 소리로 흉내 낸다. 음계는 D 펜타토닉(레 미 솔 라 시)이다.
## 청룡은 여기에 물방울, 쏟아지는 물, 용의 울음을 더해 혈월의 줄과 쇳소리와 구분한다.

const RATE: int = 22050
const FADE_TAIL: float = 0.006  # 끝을 부드럽게 줄여 딱 소리가 나지 않게 한다

const D3: float = 146.83
const A3: float = 220.0
const C4: float = 261.63
const D4: float = 293.66
const E4: float = 329.63
const G4: float = 392.0
const A4: float = 440.0
const D5: float = 587.33
const E5: float = 659.26
const G5: float = 783.99
const A5: float = 880.0
const D6: float = 1174.66

static var _rng := RandomNumberGenerator.new()


## 모든 효과음을 만들어 이름별로 돌려준다. 오래 걸리므로 SfxBank가 코드가 바뀌었을 때만 부른다.
static func build_all() -> Dictionary:
	_rng.seed = 20260101
	var sounds: Dictionary = {}
	_build_basic(sounds)
	_build_skills(sounds)
	_build_world(sounds)
	_build_azure_small(sounds)
	_build_azure_water(sounds)
	_build_azure_dragon(sounds)
	_build_monsters(sounds)
	_build_journey(sounds)
	# 뒤에 붙여야 앞의 소리들이 쓰는 난수가 그대로라 이미 있던 소리가 바뀌지 않는다
	_build_steps(sounds)
	_build_combat(sounds)
	_rng.seed = 20261217
	_build_surfaces(sounds)
	_build_sword(sounds)
	_build_blood(sounds)
	_build_deep_water(sounds)
	_build_intents(sounds)
	_build_bosses(sounds)
	return sounds


## 전투의 짧은 신호들. 재사용 가능음은 타격음과 겹쳐도 구별되게 울림을 잘라 낸다.
static func _build_combat(sounds: Dictionary) -> void:
	sounds[&"q_note"] = _stream(_mix([
		[pluck(C4, 0.36, 0.993), 0.0, 1.0], [pluck(C4 * 2.0, 0.16, 0.987), 0.006, 0.26]]))
	sounds[&"q_last"] = _stream(_mix([
		[drum(132.0, 58.0, 0.34, 12.0, 0.08), 0.0, 1.0], [pluck(C4, 0.34, 0.992), 0.036, 0.5]]))
	sounds[&"cr_full"] = _stream(_mix([
		[flute(A4, A4, 0.32, 0.23), 0.0, 0.85], [drip(A5, 0.15, 0.14), 0.0, 0.48]]))
	sounds[&"cr_ready"] = _stream(_mix([
		[drum(100.0, 42.0, 0.68, 6.0, 0.12), 0.0, 1.0], [flute(D4, A4, 0.56, 0.19), 0.08, 0.45]]))
	# 검이 먼저 맞부딪히고 짧은 북 뒤에 라·레의 여운만 남는다.
	# 저역은 반사시키지 않아 방의 잔향이 꺼지는 웹에서도 소리가 번지지 않는다.
	var steel: PackedFloat32Array = clang(D6, 0.56)
	sounds[&"parry"] = _stream(_mix([
		[_contact(A3, 1840.0), 0.0, 0.82], [steel, 0.001, 0.85],
		[drum(196.0, 86.0, 0.19, 23.0, 0.06), 0.005, 0.72],
		[pluck(A4, 0.27, 0.994), 0.021, 0.46], [clang(A5, 0.46), 0.029, 0.28],
		[steel, 0.063, 0.15], [steel, 0.112, 0.065]]))
	sounds[&"guard_ready"] = _stream(_mix([
		[pluck(G5, 0.08, 0.85), 0.0, 0.9], [burst(0.04, 94.0), 0.0, 0.18]]))
	sounds[&"bell"] = _stream(_mix([
		[clang(D4, 1.15), 0.0, 0.74], [clang(A4, 0.84), 0.015, 0.29],
		[drum(184.0, D3, 0.7, 4.8, 0.03), 0.0, 0.94]]))
	sounds[&"spike_warn"] = _stream(_mix([
		[bowed(760.0, 450.0, 0.23), 0.0, 0.6], [clang(1290.0, 0.15), 0.04, 0.32]]))
	sounds[&"fall_warn"] = _stream(whoosh(0.44, 1050.0, 225.0, 1.3, 0.15))
	# 두 검술의 마지막 타에만 붙는 낮은 북. 기본 타격의 앞머리를 덮지 않게 늦춘다.
	sounds[&"blade_end"] = _stream(_mix([
		[drum(142.0, 58.0, 0.26, 13.0, 0.04), 0.016, 1.0],
		[pluck(D3, 0.28, 0.99), 0.029, 0.55], [clang(D5, 0.23), 0.022, 0.24]]))
	# 처치는 맞힌 칼의 음색을 유지하고 뒤에서 줄이 휘어 내려가며 흩어진다.
	sounds[&"kill"] = _stream(_mix([
		[burst(0.10, 44.0), 0.009, 0.62], [pluck(A3, 0.34, 0.995), 0.034, 0.78],
		[bowed(A3, D3, 0.26), 0.033, 0.52], [whoosh(0.32, 2300.0, 440.0, 1.7, 0.19), 0.03, 0.54],
		[pluck(D3, 0.39, 0.992), 0.091, 0.72]]))


static func _build_basic(sounds: Dictionary) -> void:
	# 허공에는 북을 넣지 않는다. 짧게 올리고 뒤집어 내린 다음 넓게 휘두른다.
	sounds[&"swing_0"] = _stream(whoosh(0.16, 1150.0, 3400.0, 2.8, 0.22))
	sounds[&"swing_1"] = _stream(whoosh(0.16, 3100.0, 750.0, 2.5, 0.21))
	sounds[&"swing_2"] = _stream(_mix([
		[whoosh(0.26, 740.0, 2900.0, 2.0, 0.23), 0.0, 1.0],
		[whoosh(0.2, 2700.0, 570.0, 2.3, 0.18), 0.047, 0.49]]))
	sounds[&"hit_0"] = _stream(_hit(172.0, D5))
	sounds[&"hit_1"] = _stream(_hit(202.0, A5))
	sounds[&"hit_heavy"] = _stream(_mix([
		[_contact(D3, 1210.0), 0.0, 1.0], [drum(162.0, 72.0, 0.4, 14.0, 0.075), 0.003, 0.84],
		[burst(0.12, 39.0), 0.001, 0.62], [clang(A4, 0.32), 0.007, 0.37],
		[pluck(D3, 0.38, 0.995), 0.027, 0.51]]))


static func _hit(body: float, ring: float) -> PackedFloat32Array:
	return _mix([
		[_contact(body, ring * 2.3), 0.0, 1.0], [burst(0.07, 57.0), 0.001, 0.55],
		[drum(body, 82.0, 0.14, 24.0, 0.035), 0.004, 0.83], [clang(ring, 0.15), 0.008, 0.26]])


## 처음 몇 ms의 날카로운 접촉과 바로 아래 북통의 짧은 공명.
## 작은 스피커에서도 충격이 들리게 음이 급히 떨어지는 동안 중역 배음을 남긴다.
static func _contact(body: float, edge: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.092)
	var phase: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		phase += TAU * body * (1.0 + 2.3 * exp(-t * 175.0)) / RATE
		var skin: float = sin(phase) + 0.44 * sin(phase * 2.17) + 0.27 * sin(phase * 3.54)
		var strike: float = sin(TAU * edge * t) + 0.55 * sin(TAU * edge * 2.61 * t)
		out[i] = minf(1.0, t * 3600.0) * (skin * exp(-t * 51.0) + strike * exp(-t * 280.0))
	return _fade(out)


static func _build_skills(sounds: Dictionary) -> void:
	sounds[&"q"] = _stream(_mix([[whoosh(0.22, 600.0, 3800.0, 3.0, 0.5), 0.0, 1.0], [pluck(A4, 0.25, 0.99), 0.02, 0.5]]))
	sounds[&"shatter"] = _stream(_mix([[clang(1250.0, 0.25), 0.0, 0.5], [burst(0.06, 60.0), 0.0, 0.5], [pluck(880.0, 0.2, 0.985), 0.0, 0.4]]))
	sounds[&"shift"] = _stream(_mix([[flute(G4, 262.0, 0.5, 0.35), 0.0, 1.0], [whoosh(0.3, 2500.0, 800.0, 4.0, 0.2), 0.0, 0.3]]))
	sounds[&"shift_mark"] = _stream(_mix([[pluck(E4, 0.4, 0.994), 0.0, 1.0], [clang(1760.0, 0.2), 0.0, 0.15]]))
	sounds[&"brand_cast"] = _stream(_mix([
		[whoosh(0.2, 3000.0, 500.0, 3.0, 0.2), 0.0, 0.5], [drum(180.0, 60.0, 0.3, 10.0, 0.05), 0.12, 0.8],
		[pluck(D3, 0.8, 0.998), 0.12, 0.9]]))
	sounds[&"brand_burst"] = _stream(_mix([
		[_contact(172.0, 1480.0), 0.0, 0.95],
		[drum(128.0, 42.0, 0.8, 7.5, 0.1), 0.005, 1.0], [burst(0.25, 18.0), 0.001, 0.55],
		[pluck(A3, 0.8, 0.997), 0.03, 0.5], [pluck(D4, 0.8, 0.997), 0.06, 0.4]]))
	sounds[&"stance"] = _stream(_mix([[flute(196.0, 196.0, 0.4, 0.5), 0.0, 0.5], [whoosh(0.3, 400.0, 1500.0, 3.0, 0.6), 0.0, 0.3]]))
	sounds[&"counter"] = _stream(_mix([
		[_contact(A3, 1550.0), 0.0, 0.94],
		[whoosh(0.18, 3500.0, 900.0, 3.5, 0.15), 0.0, 0.81], [clang(E5, 0.5), 0.034, 0.52],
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


## 청룡: 칼과 문양처럼 자주 나는 작은 소리들
static func _build_azure_small(sounds: Dictionary) -> void:
	sounds[&"cr_swing_0"] = _stream(_mix([[whoosh(0.20, 620.0, 2050.0, 1.6, 0.23), 0.0, 1.0], [trickle(0.20, 70.0, 900.0, 2200.0), 0.013, 0.26]]))
	sounds[&"cr_swing_1"] = _stream(_mix([[whoosh(0.20, 2200.0, 420.0, 1.8, 0.26), 0.0, 1.0], [trickle(0.22, 70.0, 1100.0, 2600.0), 0.024, 0.32]]))
	sounds[&"cr_hit"] = _stream(_mix([
		[_contact(184.0, 1030.0), 0.0, 0.98],
		[torrent(0.20, 3900.0, 720.0, 0.004), 0.0, 0.65], [drum(164.0, 68.0, 0.16, 22.0, 0.0), 0.004, 0.95],
		[drip(D5, 0.12, 1.15), 0.013, 0.51], [trickle(0.24, 60.0, 800.0, 2400.0), 0.029, 0.38]]))
	sounds[&"cr_apply"] = _stream(_mix([[drip(A5, 0.14, 0.5), 0.0, 1.0], [drip(D6, 0.20, 0.35), 0.07, 0.8]]))
	sounds[&"cr_burst"] = _stream(_mix([
		[_contact(155.0, 1175.0), 0.0, 1.0], [drip(A4, 0.22, 1.7), 0.016, 0.48],
		[drum(144.0, 49.0, 0.40, 11.0, 0.08), 0.005, 1.0], [torrent(0.42, 3400.0, 500.0, 0.012), 0.0, 0.74],
		[clang(1175.0, 0.30), 0.0, 0.22], [trickle(0.45, 70.0, 600.0, 2000.0), 0.05, 0.40], [pluck(A4, 0.4, 0.993), 0.0, 0.35]]))


## 청룡: 물이 뻗고, 밀려가고, 쏟아지는 소리들
static func _build_azure_water(sounds: Dictionary) -> void:
	sounds[&"cr_q"] = _stream(_mix([
		[whoosh(0.40, 380.0, 2500.0, 1.5, 0.12), 0.0, 1.0], [torrent(0.42, 2600.0, 900.0, 0.02), 0.0, 0.55],
		[flute(D4, A4, 0.34, 0.2), 0.0, 0.32], [drum(120.0, 50.0, 0.22, 13.0, 0.0), 0.0, 0.5], [trickle(0.40, 60.0, 700.0, 2300.0), 0.08, 0.30]]))
	sounds[&"cr_wave"] = _stream(_mix([
		[torrent(0.55, 900.0, 2200.0, 0.16), 0.0, 1.0], [whoosh(0.28, 500.0, 1900.0, 2.0, 0.3), 0.0, 0.55],
		[trickle(0.50, 55.0, 700.0, 1900.0), 0.06, 0.35], [pluck(E4, 0.3, 0.990), 0.0, 0.20]]))
	sounds[&"cr_fall_warn"] = _stream(_mix([
		[flute(A4, D5, 0.26, 0.45), 0.0, 0.45], [drip(D5, 0.10, 0.5), 0.0, 0.9], [drip(G5, 0.10, 0.5), 0.07, 0.9], [drip(D6, 0.12, 0.4), 0.14, 1.0]]))
	sounds[&"cr_fall"] = _stream(_mix([
		[torrent(1.20, 2400.0, 1300.0, 0.03, 0.75), 0.0, 1.0], [drum(92.0, 30.0, 0.70, 5.5, 0.2), 0.0, 1.0],
		[trickle(1.15, 60.0, 500.0, 1800.0), 0.05, 0.35]]))
	# 일곱 구슬이 차례로 스며들며 음이 계단처럼 올라간다
	var steps: Array = [[whoosh(0.50, 500.0, 2800.0, 2.0, 0.6), 0.0, 0.35], [clang(1175.0, 0.6), 0.25, 0.30], [pluck(D5, 0.7, 0.996), 0.25, 0.45]]
	var scale: Array[float] = [D4, E4, G4, A4, D5, E5, A5]
	for i in scale.size():
		steps.append([drip(scale[i], 0.20, 0.12), 0.036 * i, 0.9])
	sounds[&"cr_reset"] = _stream(_mix(steps))


## 청룡: 용이 나오는 큰 기술들
static func _build_azure_dragon(sounds: Dictionary) -> void:
	sounds[&"cr_q_dragon"] = _stream(_mix([
		[growl(96.0, 0.50, 1100.0), 0.0, 0.8], [whoosh(0.42, 300.0, 2400.0, 1.4, 0.12), 0.0, 0.9],
		[torrent(0.46, 2800.0, 800.0, 0.02), 0.02, 0.6], [drum(105.0, 42.0, 0.30, 10.0, 0.1), 0.0, 0.7]]))
	sounds[&"cr_roar"] = _stream(_mix([
		[growl(74.0, 1.15, 1250.0), 0.0, 1.0], [drum(86.0, 28.0, 1.0, 4.0, 0.2), 0.0, 0.9],
		[torrent(0.9, 1800.0, 500.0, 0.05), 0.0, 0.45], [bowed(148.0, 98.0, 0.9), 0.04, 0.22]]))
	sounds[&"cr_awaken"] = _stream(_mix([
		[drum(62.0, 28.0, 0.6, 5.0, 0.0), 0.0, 0.8], [drum(94.0, 27.0, 1.3, 3.0, 0.3), 0.10, 1.0],
		[growl(62.0, 1.50, 1000.0), 0.10, 0.75], [torrent(1.3, 900.0, 3000.0, 0.25), 0.08, 0.55],
		[pluck(D3, 1.1, 0.998), 0.12, 0.50], [pluck(A3, 1.1, 0.998), 0.17, 0.42], [pluck(D4, 1.0, 0.998), 0.22, 0.40],
		[flute(A4, D5, 1.1, 0.25), 0.24, 0.26]]))
	sounds[&"cr_awaken_end"] = _stream(_mix([
		[flute(A4, D4, 0.9, 0.35), 0.0, 1.0], [drip(D6, 0.16, 0.3), 0.04, 0.5], [drip(A5, 0.16, 0.3), 0.14, 0.45], [drip(E5, 0.18, 0.3), 0.26, 0.4]]))
	# 물기둥이 차오르는 앞부분과, 무적이 끝날 무렵 용이 깃드는 순간
	sounds[&"cr_transform"] = _stream(_mix([
		[torrent(0.42, 500.0, 3000.0, 0.34), 0.0, 0.55], [whoosh(0.40, 250.0, 2600.0, 1.6, 0.8), 0.0, 0.55],
		[drum(92.0, 27.0, 1.2, 3.2, 0.3), 0.34, 1.0], [growl(82.0, 1.35, 1350.0), 0.34, 0.95],
		[burst(0.5, 7.0), 0.34, 0.45], [pluck(D4, 0.9, 0.998), 0.36, 0.40], [pluck(A4, 0.9, 0.998), 0.42, 0.34]]))
	sounds[&"cr_form_end"] = _stream(_mix([
		[growl(70.0, 0.90, 600.0), 0.0, 0.55], [flute(D5, G4, 0.9, 0.35), 0.05, 0.55], [trickle(0.8, 50.0, 500.0, 1600.0), 0.1, 0.35]]))


## 적: 돌진과 내려앉기, 땅울림, 솟구침, 사라짐, 울부짖음
static func _build_monsters(sounds: Dictionary) -> void:
	sounds[&"mon_charge"] = _stream(_mix([[growl(110.0, 0.35, 900.0), 0.0, 0.7], [whoosh(0.3, 400.0, 1600.0, 2.0, 0.4), 0.05, 0.6]]))
	sounds[&"mon_land"] = _stream(_mix([[drum(90.0, 40.0, 0.25, 12.0, 0.25), 0.0, 1.0], [burst(0.08, 30.0), 0.0, 0.4]]))
	sounds[&"mon_wave"] = _stream(_mix([[drum(70.0, 35.0, 0.45, 6.0, 0.4), 0.0, 1.0], [burst(0.3, 9.0), 0.0, 0.45]]))
	sounds[&"mon_burst"] = _stream(_mix([[burst(0.25, 14.0), 0.0, 0.8], [drum(120.0, 45.0, 0.3, 10.0, 0.2), 0.0, 0.9], [clang(520.0, 0.2), 0.0, 0.2]]))
	sounds[&"mon_blink"] = _stream(_mix([[flute(A4, D4, 0.25, 0.6), 0.0, 0.8], [whoosh(0.22, 3000.0, 700.0, 4.0, 0.2), 0.0, 0.5]]))
	sounds[&"mon_cry"] = _stream(_mix([[bowed(990.0, 620.0, 0.28), 0.0, 0.9], [whoosh(0.2, 1800.0, 2600.0, 3.0, 0.3), 0.0, 0.3]]))
	sounds[&"mon_roar"] = _stream(_mix([[growl(92.0, 0.6, 1000.0), 0.0, 1.0], [drum(80.0, 40.0, 0.4, 7.0, 0.1), 0.0, 0.5]]))
	sounds[&"mon_spit"] = _stream(_mix([[drip(420.0, 0.15, 1.6), 0.0, 1.0], [torrent(0.18, 1800.0, 900.0, 0.02), 0.0, 0.5]]))
	sounds[&"mon_magic"] = _stream(_mix([[flute(E5, A4, 0.3, 0.4), 0.0, 0.8], [clang(1320.0, 0.3), 0.0, 0.3], [pluck(E5, 0.3, 0.99), 0.0, 0.3]]))
	sounds[&"boss_roar"] = _stream(_mix([[growl(64.0, 1.3, 1100.0), 0.0, 1.0], [drum(70.0, 28.0, 1.0, 3.5, 0.3), 0.0, 0.9], [burst(0.8, 5.0), 0.05, 0.35]]))
	sounds[&"boss_down"] = _stream(_mix([
		[drum(70.0, 25.0, 1.4, 2.6, 0.3), 0.0, 1.0], [burst(1.0, 3.5), 0.0, 0.5], [pluck(D3, 1.4, 0.999), 0.1, 0.6],
		[pluck(A3, 1.4, 0.999), 0.25, 0.5], [pluck(D4, 1.4, 0.999), 0.4, 0.5], [flute(D5, A4, 1.2, 0.3), 0.3, 0.3]]))
	sounds[&"warn_red"] = _stream(_mix([[bowed(220.0, 207.0, 0.7), 0.0, 1.0], [drum(55.0, 40.0, 0.6, 4.0, 0.2), 0.0, 0.8]]))


## 길에서 만나는 소리: 회복 구슬, 쉼터, 문, 해금, 대사, 메뉴
static func _build_journey(sounds: Dictionary) -> void:
	sounds[&"orb"] = _stream(_mix([[drip(E5, 0.16, 0.6), 0.0, 1.0], [drip(A5, 0.18, 0.5), 0.06, 0.9]]))
	sounds[&"rest"] = _stream(_mix([[flute(D4, D4, 1.2, 0.35), 0.0, 0.7], [pluck(D4, 1.0, 0.998), 0.0, 0.5], [pluck(A4, 1.0, 0.998), 0.2, 0.45], [pluck(D5, 1.0, 0.998), 0.4, 0.4]]))
	sounds[&"gate"] = _stream(_mix([[drum(60.0, 35.0, 0.9, 3.0, 0.5), 0.0, 1.0], [burst(0.7, 4.0), 0.0, 0.5], [clang(260.0, 0.6), 0.1, 0.25]]))
	var fanfare: Array = [[flute(D5, D5, 1.2, 0.25), 0.3, 0.4], [drum(90.0, 40.0, 0.6, 5.0, 0.1), 0.0, 0.6]]
	var rise: Array[float] = [D4, E4, G4, A4, D5]
	for i in rise.size():
		fanfare.append([pluck(rise[i], 1.0, 0.998), 0.07 * i, 0.6])
	sounds[&"unlock"] = _stream(_mix(fanfare))
	sounds[&"text"] = _stream(pluck(A5, 0.05, 0.97))
	sounds[&"ui_move"] = _stream(pluck(D5, 0.08, 0.98))
	sounds[&"ui_ok"] = _stream(_mix([[pluck(A4, 0.25, 0.99), 0.0, 1.0], [pluck(D5, 0.25, 0.99), 0.04, 0.8]]))
	sounds[&"ui_back"] = _stream(_mix([[pluck(D5, 0.2, 0.99), 0.0, 1.0], [pluck(A4, 0.2, 0.99), 0.04, 0.8]]))
	# 항아리 깨짐: 짧은 사기 울림 몇 개와 흙 부서지는 소리
	sounds[&"pot_break"] = _stream(_mix([[burst(0.12, 28.0), 0.0, 0.8], [clang(1480.0, 0.12), 0.0, 0.35], [clang(2210.0, 0.09), 0.03, 0.25], [drum(180.0, 120.0, 0.08, 30.0, 0.3), 0.0, 0.6]]))
	# 금 간 벽을 벨 때: 속이 빈 듯 둔하게 울린다
	sounds[&"wall_knock"] = _stream(_mix([[drum(120.0, 80.0, 0.3, 10.0, 0.4), 0.0, 1.0], [burst(0.1, 30.0), 0.0, 0.4]]))
	sounds[&"wall_crumble"] = _stream(_mix([[drum(70.0, 40.0, 0.7, 4.0, 0.6), 0.0, 1.0], [burst(0.9, 4.5), 0.0, 0.7], [burst(0.3, 12.0), 0.25, 0.4]]))
	# 숨은 곳을 찾았을 때 올라가는 가야금 다섯 음
	var found: Array = []
	var notes: Array[float] = [A4, D5, E5, G5, A5]
	for i in notes.size():
		found.append([pluck(notes[i], 0.8, 0.997), 0.09 * i, 0.55])
	sounds[&"secret"] = _stream(_mix(found))
	sounds[&"heart_up"] = _stream(_mix([[drum(80.0, 60.0, 0.5, 5.0, 0.0), 0.0, 0.8], [pluck(D4, 1.0, 0.998), 0.0, 0.6], [pluck(A4, 1.0, 0.998), 0.12, 0.6], [pluck(D5, 1.0, 0.998), 0.24, 0.6]]))


## 발소리와 물소리: 구역마다 땅이 달라 디딜 때 소리도 다르다 (ZoneSound.step)
static func _build_steps(sounds: Dictionary) -> void:
	# 흙과 풀: 둔하게 디디고 풀잎이 스친다
	sounds[&"step_soft"] = _stream(_mix([[drum(92.0, 58.0, 0.07, 45.0, 0.25), 0.0, 1.0], [whoosh(0.07, 1400.0, 2600.0, 1.5, 0.2), 0.0, 0.35]]))
	# 돌바닥: 짧고 단단한 딸깍
	sounds[&"step_stone"] = _stream(_mix([[burst(0.035, 110.0), 0.0, 0.8], [drum(170.0, 120.0, 0.045, 70.0, 0.0), 0.0, 0.7], [clang(1900.0, 0.04), 0.0, 0.12]]))
	# 눈: 잘게 부서지는 뽀드득
	sounds[&"step_snow"] = _stream(_crunch(0.09, 9))
	# 젖은 동굴 바닥: 찰박
	sounds[&"step_wet"] = _stream(_mix([[trickle(0.09, 110.0, 900.0, 2300.0), 0.0, 0.6], [drum(110.0, 70.0, 0.06, 50.0, 0.4), 0.0, 0.8], [burst(0.05, 70.0), 0.0, 0.4]]))
	# 흑요석과 떠 있는 바위: 유리처럼 맑게 튄다
	sounds[&"step_glass"] = _stream(_mix([[burst(0.02, 160.0), 0.0, 0.6], [drum(180.0, 125.0, 0.04, 80.0, 0.0), 0.0, 0.6], [clang(1500.0, 0.07), 0.0, 0.25]]))
	# 높이서 떨어져 내려앉는 쿵
	sounds[&"land"] = _stream(_mix([[drum(85.0, 45.0, 0.2, 15.0, 0.35), 0.0, 1.0], [burst(0.1, 30.0), 0.0, 0.5]]))
	sounds[&"splash_in"] = _stream(_mix([[torrent(0.45, 2600.0, 700.0, 0.01), 0.0, 1.0], [drum(120.0, 50.0, 0.15, 14.0, 0.3), 0.0, 0.6], [trickle(0.5, 60.0, 700.0, 2000.0), 0.03, 0.5]]))
	sounds[&"splash_out"] = _stream(_mix([[torrent(0.25, 1800.0, 2600.0, 0.02), 0.0, 0.7], [trickle(0.35, 50.0, 900.0, 2400.0), 0.0, 0.6]]))
	sounds[&"swim"] = _stream(_mix([[whoosh(0.22, 500.0, 1300.0, 1.5, 0.3), 0.0, 0.7], [trickle(0.25, 45.0, 700.0, 1900.0), 0.02, 0.5]]))


## 눈 밟는 소리: 아주 짧은 잡음 알갱이가 잇달아 터진다. 너무 높으면 쉿 소리가 되므로 가운데 높이만 남긴다.
static func _crunch(duration: float, grains: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	for g in grains:
		var start: int = int(_rng.randf() * 0.75 * out.size())
		var length: int = _rng.randi_range(40, 140)
		var gain: float = _rng.randf_range(0.3, 1.0)
		var smooth: float = 0.0
		var slow: float = 0.0
		for i in mini(length, out.size() - start):
			smooth += (_rng.randf_range(-1.0, 1.0) - smooth) * 0.45
			slow += (smooth - slow) * 0.12
			out[start + i] += (smooth - slow) * exp(-float(i) / length * 4.0) * gain
	return _fade(out)


## 기존 음색의 난수 순서를 보존한다. 녹음으로 치면 기존 소리는 원음이고
## 아래 소리들은 겹쳐 올리는 트랙이다. 실제 플레이는 완성된 파일 하나만 꺼내 쓴다.
static func _layer(sounds: Dictionary, key: StringName, parts: Array) -> void:
	var source := sounds[key] as AudioStreamWAV
	var original := PackedFloat32Array()
	var bytes := source.data
	original.resize(bytes.size() >> 1)
	for i in original.size():
		original[i] = float(bytes.decode_s16(i * 2)) / 32768.0
	parts.append([original, 0.0, 1.0])
	sounds[key] = _stream(_mix(parts))


## 줄을 누르는 동안 잠깐 높아졌다가 개방현의 음으로 돌아온다.
## 높은 부분음은 먼저 꺼지고 배음 간격이 조금씩 벌어져 짧은 음도 손가락의 움직임이 들린다.
static func _string_harmonics(freq: float, duration: float, bend: float = 0.0) -> PackedFloat32Array:
	var out := _buffer(duration)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var press := 1.0 + bend * sin(PI * minf(t / 0.115, 1.0))
		phase += TAU * freq * press / RATE
		var body := sin(phase) + 0.48 * sin(phase * 2.002) * exp(-9.0 * t)
		var edge := (sin(phase * 3.01) + 0.42 * sin(phase * 5.023)) * exp(-28.0 * t)
		out[i] = (body + 0.57 * edge) * minf(t * 2300.0, 1.0) * exp(-3.9 * t / duration)
	return _fade(out)


## 검이 닿는 면이 단단할수록 첫 펄스 뒤의 공명이 길다.
## 소리의 저역은 본 타격에서 내므로 재질마다 같은 북이 몇 겹씩 울리지 않는다.
static func _build_surfaces(sounds: Dictionary) -> void:
	sounds[&"cut_paper"] = _stream(_mix([
		[whoosh(0.084, 3650, 1400, 1.5, 0.18), 0.002, 0.86],
		[_crunch(0.112, 18), 0.009, 0.74], [burst(0.054, 46), 0.051, 0.4]]))
	sounds[&"cut_wood"] = _stream(_mix([
		[drum(555, 329, 0.12, 36, 0.1), 0.002, 1.0], [pluck(E5, 0.1, 0.88), 0.007, 0.75],
		[_crunch(0.129, 10), 0.022, 0.36], [drum(680, 490, 0.08, 45, 0.13), 0.046, 0.43]]))
	sounds[&"cut_shell"] = _stream(_mix([
		[clang(808, 0.087), 0.005, 0.85], [_crunch(0.081, 14), 0.006, 0.94],
		[drum(420, 240, 0.09, 24, 0.12), 0.0, 0.7], [clang(1370, 0.085), 0.038, 0.5]]))
	sounds[&"cut_metal"] = _stream(_mix([
		[clang(751, 0.32), 0.004, 0.87], [clang(1278, 0.23), 0.008, 0.62],
		[whoosh(0.13, 1420, 3500, 3.4, 0.08), 0.0, 0.38]]))
	sounds[&"cut_water"] = _stream(_mix([
		[torrent(0.19, 2700, 760, 0.008), 0.0, 0.88], [drip(460, 0.11, 1.16), 0.005, 0.65],
		[trickle(0.25, 78, 770, 2700), 0.012, 0.85]]))
	sounds[&"cut_mist"] = _stream(_mix([
		[whoosh(0.28, 2370, 370, 1.85, 0.085), 0.0, 1.0], [flute(E5, D4, 0.24, 0.7), 0.0, 0.63]]))
	sounds[&"cut_stone"] = _stream(_mix([
		[_crunch(0.119, 17), 0.0, 0.76], [drum(302, 174, 0.16, 28, 0.15), 0.005, 0.85],
		[drum(586, 325, 0.08, 28, 0.18), 0.019, 0.56], [_crunch(0.13, 7), 0.06, 0.35]]))
	sounds[&"cut_flesh"] = _stream(_mix([
		[drum(287, 98, 0.094, 36, 0.15), 0.001, 0.84], [burst(0.072, 30), 0.008, 0.64],
		[whoosh(0.108, 1850, 650, 1.45, 0.17), 0.012, 0.65]]))
	sounds[&"cut_cloth"] = _stream(_mix([
		[whoosh(0.127, 3220, 620, 1.2, 0.12), 0.003, 0.86],
		[whoosh(0.116, 2520, 550, 1.25, 0.16), 0.046, 0.47], [_crunch(0.078, 16), 0.013, 0.59]]))
	sounds[&"cut_ice"] = _stream(_mix([
		[clang(1162, 0.22), 0, 0.8], [clang(1458, 0.16), 0.023, 0.57], [_crunch(0.09, 10), 0.043, 0.47]]))
	# 무효는 금속이 옆으로 미끄러지는 마찰음. 막기 성공과 같은 맑은 끝음이나 저음이 없다.
	sounds[&"cut_resist"] = _stream(_mix([
		[clang(1387, 0.082), 0, 0.72], [clang(1124, 0.072), 0.006, 0.69],
		[whoosh(0.16, 2550, 760, 3.8, 0.08), 0.004, 0.94], [burst(0.075, 42), 0.022, 0.51]]))


static func _build_sword(sounds: Dictionary) -> void:
	# 비급 전은 베옷 소매와 날이 스치는 공기. 혈월은 현, 청룡은 낮게 깔린 물살로 바뀐다.
	for i in 3:
		var sleeve := whoosh(0.092 + 0.016 * i, 1660, 570, 1.5, 0.17)
		var edge := whoosh(0.148 + 0.027 * i, 2440 if i == 1 else 535, 470 if i == 1 else 2520, 2.6, 0.36)
		sounds[StringName("plain_swing_%d" % i)] = _stream(_mix([
			[sleeve, 0, 0.58], [edge, 0.008, 1.0]]))
		_layer(sounds, StringName("swing_%d" % i), [
			[sleeve, 0, 0.47], [_string_harmonics([A4, E5, D4][i], 0.113, -0.08), 0.013, 0.29]])
		if i < 2:
			_layer(sounds, StringName("cr_swing_%d" % i), [
				[sleeve, 0, 0.38], [torrent(0.22, 380, 1150, 0.018), 0.004, 0.71]])
	# 몸통 충격 직전 칼등의 짧은 떨림. 2타만 거꾸로 걸어 올려 첫 박과 헤어진다.
	_layer(sounds, &"hit_0", [[_string_harmonics(A3, 0.124), 0.006, 0.47], [burst(0.048, 102), 0.0, 0.35]])
	_layer(sounds, &"hit_1", [[_string_harmonics(D4, 0.132, 0.12), 0.009, 0.48], [drum(213, 90, 0.14, 27, 0.03), 0.0, 0.52]])
	_layer(sounds, &"hit_heavy", [[_string_harmonics(D3, 0.29, -0.17), 0.024, 0.42], [_crunch(0.072, 15), 0.004, 0.5]])
	_layer(sounds, &"cr_hit", [[drip(D4, 0.124, 0.82), 0.015, 0.46], [torrent(0.166, 355, 2310, 0.01), 0.006, 0.44]])
	_layer(sounds, &"kill", [[_string_harmonics(A3, 0.205, -0.085), 0.042, 0.63]])
	sounds[&"guard_lift"] = _stream(_mix([
		[whoosh(0.108, 600, 1970, 2.1, 0.2), 0, 0.75], [clang(D5, 0.114), 0.029, 0.83],
		[drum(285, 170, 0.09, 25, 0.01), 0.018, 0.51]]))
	sounds[&"guard_break"] = _stream(_mix([
		[clang(510, 0.16), 0, 0.76], [clang(448, 0.125), 0.011, 0.74],
		[_crunch(0.126, 18), 0.018, 0.88], [bowed(E4, 124, 0.28), 0.02, 0.63]]))
	_layer(sounds, &"parry", [[_string_harmonics(A4, 0.27), 0.022, 0.34], [whoosh(0.105, 1240, 3580, 4.2, 0.06), 0.023, 0.5]])
	_layer(sounds, &"guard_ready", [[_string_harmonics(D5, 0.108), 0.042, 0.67]])
	_layer(sounds, &"dash", [[whoosh(0.14, 780, 2440, 1.4, 0.19), 0.014, 0.69]])
	_layer(sounds, &"hurt", [[_contact(129, 720), 0.0, 0.68], [whoosh(0.157, 560, 280, 1.8, 0.04), 0.025, 0.42]])


static func _build_blood(sounds: Dictionary) -> void:
	# Q 이동음에는 음정을 넣지 않는다. 실제 표식 소비 시에만 오른손의 뜯는 소리가 붙는다.
	sounds[&"q"] = _stream(_mix([
		[whoosh(0.173, 620, 3700, 2.6, 0.26), 0, 1.0], [whoosh(0.142, 3120, 480, 3.9, 0.11), 0.032, 0.53]]))
	_layer(sounds, &"q_note", [[_string_harmonics(C4, 0.32), 0.002, 0.9]])
	sounds[&"q_press"] = _stream(_mix([
		[_string_harmonics(C4, 0.36, 0.071), 0.001, 1.0], [pluck(C4, 0.24, 0.988), 0.0, 0.57]]))
	sounds[&"q_rim"] = _stream(_mix([
		[_string_harmonics(C4, 0.38), 0.006, 1.0], [drum(550, 384, 0.087, 41, 0.08), 0.002, 0.64],
		[burst(0.039, 91), 0.0, 0.53]]))
	sounds[&"q_harmonic"] = _stream(_mix([
		[_string_harmonics(C4, 0.23), 0.0, 1.0], [_string_harmonics(C4 * 2.0, 0.153), 0.015, 0.73],
		[whoosh(0.081, 3160, 750, 2.1, 0.11), 0.05, 0.37]]))
	sounds[&"q_low"] = _stream(_mix([
		[pluck(C4, 0.34, 0.995), 0, 0.66], [_string_harmonics(C4, 0.36), 0.002, 1.0],
		[drum(99, 58, 0.42, 10, 0.05), 0.019, 0.8]]))
	sounds[&"q_bow"] = _stream(_mix([
		[_string_harmonics(C4, 0.33), 0, 1.0], [bowed(C4 * 2.0, C4 * 1.97, 0.182), 0.027, 0.54],
		[whoosh(0.16, 1450, 2270, 3.8, 0.12), 0.0, 0.38]]))
	sounds[&"q_peak"] = _stream(_mix([
		[_string_harmonics(C4, 0.286), 0.0, 0.85], [pluck(C4 * 0.5, 0.45, 0.979), 0.01, 0.42],
		[_string_harmonics(C4 * 0.25, 0.624, -0.054), 0.022, 1.0]]))
	sounds[&"q_last"] = _stream(_mix([
		[drum(166, 58, 0.33, 13, 0.046), 0.009, 1.0], [_string_harmonics(D3, 0.32, -0.16), 0.038, 0.77]]))
	sounds[&"veil_open"] = _stream(_mix([
		[whoosh(0.27, 2140, 440, 1.3, 0.48), 0, 0.88], [flute(302, 352, 0.21, 0.88), 0.008, 0.5]]))
	sounds[&"veil_fold"] = _stream(_mix([
		[whoosh(0.128, 1640, 740, 1.4, 0.13), 0, 0.91], [_crunch(0.114, 16), 0.0, 0.57]]))
	sounds[&"mark_set"] = _stream(_mix([
		[_string_harmonics(E4, 0.103, 0.14), 0, 0.65], [drum(473, 214, 0.084, 43, 0.06), 0, 0.85]]))
	_layer(sounds, &"shatter", [[_string_harmonics(G4, 0.118, -0.16), 0.004, 0.78]])
	_layer(sounds, &"shift", [[whoosh(0.144, 3680, 620, 1.32, 0.12), 0.046, 0.72], [_crunch(0.114, 19), 0.04, 0.21]])
	_layer(sounds, &"shift_mark", [[drum(402, 186, 0.099, 44, 0.1), 0.0, 0.78]])
	_layer(sounds, &"brand_cast", [[drum(340, 188, 0.12, 43, 0.13), 0.0, 0.66], [_crunch(0.122, 20), 0.126, 0.46]])
	_layer(sounds, &"brand_burst", [[_string_harmonics(A3, 0.48, -0.21), 0.016, 0.78], [_crunch(0.104, 26), 0.014, 0.58]])
	_layer(sounds, &"counter", [[whoosh(0.16, 3310, 1220, 1.3, 0.17), 0.003, 0.8], [_string_harmonics(D4, 0.305), 0.062, 0.85]])
	_layer(sounds, &"moon_impact", [[drum(228, 76, 0.246, 15, 0.065), 0.002, 0.62], [_string_harmonics(D3, 0.19), 0.012, 0.39]])
	_layer(sounds, &"moon_release", [[_contact(168, 1080), 0.0, 0.84], [drum(184, 77, 0.47, 11, 0.08), 0.041, 0.74],
		[_string_harmonics(D3, 0.87, 0.072), 0.169, 0.42]])
	_layer(sounds, &"awake_end", [[_string_harmonics(D3, 0.31, -0.11), 0.03, 0.54]])


static func _build_deep_water(sounds: Dictionary) -> void:
	_layer(sounds, &"cr_apply", [[torrent(0.092, 530, 2040, 0.021), 0.008, 0.44]])
	_layer(sounds, &"cr_burst", [[drip(D5, 0.134, -0.64), 0.0, 0.53], [drum(173, 67, 0.233, 13, 0), 0.021, 0.55]])
	# 청기 가득은 열린 고음, 초기화는 계단 뒤의 닫힘, 변신 준비는 숨을 들이마시는 낮은 화음.
	_layer(sounds, &"cr_full", [[flute(E5, E5, 0.26, 0.08), 0.049, 0.48]])
	_layer(sounds, &"cr_reset", [[drum(210, 103, 0.19, 21, 0.01), 0.248, 0.73], [drip(A4, 0.096, -0.34), 0.255, 0.49]])
	_layer(sounds, &"cr_ready", [[whoosh(0.49, 360, 1590, 1.5, 0.62), 0.034, 0.49], [flute(D3, D4, 0.51, 0.15), 0.021, 0.59]])
	_layer(sounds, &"cr_q", [[drip(193, 0.139, 1.61), 0, 0.65], [torrent(0.149, 3870, 1010, 0.009), 0.007, 0.94]])
	sounds[&"cr_q_up"] = _stream(_mix([
		[drip(193, 0.138, 1.57), 0, 0.68], [whoosh(0.286, 290, 2920, 2.6, 0.48), 0, 1.0],
		[flute(A3, D5, 0.25, 0.42), 0.024, 0.66], [torrent(0.256, 870, 3180, 0.014), 0.002, 0.61],
		[trickle(0.315, 56, 1010, 1920), 0.106, 0.43]]))
	_layer(sounds, &"cr_q_dragon", [[drip(153, 0.12, 1.12), 0, 0.82], [drip(310, 0.122, 2.0), 0.033, 0.62],
		[drip(463, 0.132, 1.52), 0.064, 0.43]])
	_layer(sounds, &"cr_wave", [[torrent(0.373, 740, 1650, 0.11, 0.14), 0.119, 0.62],
		[drip(390, 0.19, 0.8), 0.041, 0.4], [trickle(0.36, 60, 700, 1930), 0.165, 0.52]])
	sounds[&"cr_wave_hit"] = _stream(_mix([
		[_contact(178, 1280), 0, 1.0], [torrent(0.15, 3670, 450, 0.005), 0, 0.89],
		[drip(410, 0.138, 1.02), 0.017, 0.55], [drum(175, 73, 0.204, 18, 0.06), 0.01, 0.81],
		[trickle(0.24, 88, 620, 2010), 0.036, 0.68]]))
	_layer(sounds, &"cr_roar", [[whoosh(0.42, 3370, 380, 2.3, 0.46), 0.0, 0.65],
		[torrent(0.37, 1600, 470, 0.23), 0.035, 0.64], [drum(260, 84, 0.165, 19, 0.03), 0.225, 0.47]])
	sounds[&"cr_bind"] = _stream(_mix([
		[torrent(0.134, 1650, 480, 0.05), 0, 0.76], [drip(A4, 0.12, -0.67), 0.041, 0.68],
		[drip(E5, 0.102, -0.68), 0.066, 0.49], [drum(163, 82, 0.18, 20, 0.03), 0.089, 0.82]]))
	_layer(sounds, &"cr_fall_warn", [[whoosh(0.252, 3010, 477, 2.1, 0.64), 0, 0.46]])
	_layer(sounds, &"cr_fall", [[torrent(0.497, 3690, 470, 0.018, 0.087), 0, 0.69],
		[drum(184, 69, 0.36, 14, 0.1), 0.015, 0.76]])
	# 빠른 연타 사이로 물방울의 첫 면만 솟고 남는 물소리는 폭포 한 줄기가 맡는다.
	sounds[&"cr_drop_hit"] = _stream(_mix([
		[_contact(187, 1370), 0, 0.94], [drip(397, 0.073, 0.59), 0.005, 0.62],
		[torrent(0.075, 2830, 510, 0.005), 0.003, 0.75], [burst(0.055, 52), 0.004, 0.36]]))
	sounds[&"cr_fall_end"] = _stream(_mix([
		[trickle(0.32, 67, 610, 1900), 0.0, 0.68], [drip(A4, 0.19, 0.39), 0.048, 0.61],
		[drip(A3, 0.23, 0.54), 0.15, 0.71]]))
	# R은 역류를 따라 점점 높게. T는 같은 높이에서 출발해 들숨과 날숨이 이어진다.
	_layer(sounds, &"cr_awaken", [[whoosh(0.47, 460, 3600, 2.3, 0.79), 0, 0.71],
		[trickle(0.249, 105, 480, 980), 0.0, 0.51], [trickle(0.39, 96, 1270, 2960), 0.23, 0.49],
		[flute(D5, A5, 0.62, 0.19), 0.307, 0.39]])
	_layer(sounds, &"cr_awaken_end", [[whoosh(0.34, 2450, 580, 1.64, 0.15), 0.038, 0.48]])
	_layer(sounds, &"cr_transform", [[flute(A3, A3, 0.49, 0.46), 0.021, 0.55], [flute(D4, A3, 0.91, 0.55), 0.354, 0.61],
		[drum(162, 78, 0.36, 12, 0.014), 0.344, 0.79], [whoosh(0.91, 1810, 640, 2.1, 0.146), 0.35, 0.49]])
	_layer(sounds, &"cr_form_end", [[flute(A3, D3, 0.59, 0.65), 0.01, 0.74]])


## 예고는 먼저 어디에서 오는지가 들린다. 지면은 북, 궤적은 관, 근접은 현과 쇠의 마찰이다.
## 발동음보다 짧게 만들고 처치나 패링과 같은 큰 충격음은 쓰지 않는다.
static func _build_intents(sounds: Dictionary) -> void:
	sounds[&"wind_slash"] = _stream(_mix([
		[clang(865, 0.18), 0.01, 0.66], [whoosh(0.23, 520, 2380, 2.8, 0.27), 0.0, 0.97]]))
	sounds[&"wind_thrust"] = _stream(_mix([
		[_string_harmonics(G5, 0.144, 0.12), 0.009, 0.68], [whoosh(0.143, 1220, 3410, 4.6, 0.24), 0.0, 0.89]]))
	sounds[&"wind_charge"] = _stream(_mix([
		[drum(156, 116, 0.14, 22, 0.12), 0, 0.77], [drum(171, 122, 0.14, 20, 0.08), 0.089, 0.9],
		[whoosh(0.221, 320, 1450, 1.3, 0.43), 0, 0.54]]))
	sounds[&"wind_pounce"] = _stream(_mix([
		[drum(257, 149, 0.177, 12, 0.09), 0.0, 0.92], [growl(123, 0.27, 935), 0, 0.77]]))
	sounds[&"wind_dive"] = _stream(_mix([
		[flute(A5, A4, 0.25, 0.63), 0.0, 0.79], [whoosh(0.228, 3160, 740, 2.7, 0.27), 0, 0.85]]))
	sounds[&"wind_shoot"] = _stream(_mix([
		[pluck(A4, 0.19, 0.96), 0, 0.65], [_string_harmonics(E4, 0.212, 0.13), 0.012, 0.8],
		[whoosh(0.135, 960, 2100, 2.3, 0.58), 0.027, 0.33]]))
	sounds[&"wind_ring"] = _stream(_mix([
		[flute(G4, A4, 0.25, 0.35), 0, 0.78], [clang(A5, 0.225), 0, 0.59],
		[clang(G5, 0.168), 0.065, 0.42]]))
	sounds[&"wind_lob"] = _stream(_mix([
		[flute(D4, A5, 0.211, 0.51), 0.0, 0.91], [drum(390, 248, 0.145, 34, 0.06), 0, 0.77]]))
	sounds[&"wind_slam"] = _stream(_mix([
		[drum(180, 78, 0.271, 12, 0.064), 0.0, 0.88], [bowed(A3, 165, 0.213), 0.014, 0.46],
		[_crunch(0.165, 16), 0.027, 0.49]]))
	sounds[&"wind_blink"] = _stream(_mix([
		[whoosh(0.178, 560, 3490, 3.25, 0.68), 0, 0.88], [flute(E5, D5, 0.208, 0.5), 0, 0.78]]))
	sounds[&"wind_erupt"] = _stream(_mix([
		[_crunch(0.204, 33), 0.0, 0.67], [drum(258, 165, 0.198, 18, 0.04), 0.03, 0.94],
		[bowed(184, 510, 0.222), 0.017, 0.5]]))
	sounds[&"wind_splash"] = _stream(_mix([
		[trickle(0.18, 71, 470, 1310), 0.01, 0.68], [drip(343, 0.13, 1.51), 0.024, 0.77],
		[torrent(0.24, 380, 1250, 0.06), 0.0, 0.81]]))
	sounds[&"wind_rain"] = _stream(_mix([
		[drip(G5, 0.12, -0.6), 0, 0.81], [drip(D5, 0.13, -0.51), 0.058, 0.89],
		[drip(G4, 0.13, -0.41), 0.116, 0.83], [whoosh(0.216, 2500, 590, 3.2, 0.44), 0, 0.49]]))
	sounds[&"wind_summon"] = _stream(_mix([
		[flute(D4, D4, 0.265, 0.26), 0.0, 0.74], [flute(A4, A4, 0.176, 0.29), 0.105, 0.79],
		[drum(292, 191, 0.157, 19, 0.03), 0.0, 0.53]]))
	sounds[&"wind_beam"] = _stream(_mix([
		[bowed(A3, A4, 0.264), 0.0, 0.67], [whoosh(0.295, 620, 2720, 4.7, 0.69), 0.0, 0.75],
		[clang(1390, 0.154), 0.12, 0.39]]))
	sounds[&"wind_sweep"] = _stream(_mix([
		[drum(152, 75, 0.21, 18, 0.04), 0, 0.87], [whoosh(0.24, 550, 1610, 1.93, 0.32), 0.022, 0.65],
		[drum(178, 82, 0.155, 20, 0.04), 0.104, 0.76]]))
	sounds[&"wind_mirage"] = _stream(_mix([
		[flute(A4, D4, 0.256, 0.86), 0, 0.63], [flute(A4 * 1.033, D4, 0.256, 0.81), 0.04, 0.54],
		[whoosh(0.243, 2700, 325, 1.4, 0.37), 0.0, 0.68]]))
	sounds[&"wind_pull"] = _stream(_mix([
		[whoosh(0.323, 2580, 320, 2.13, 0.59), 0.0, 0.85], [flute(195, 342, 0.281, 0.75), 0, 0.82]]))
	_layer(sounds, &"warn_red", [[bowed(306, 197, 0.67), 0, 0.49], [drum(350, 132, 0.189, 24, 0.15), 0, 0.81],
		[drum(350, 132, 0.189, 24, 0.15), 0.153, 0.68], [drum(350, 132, 0.189, 24, 0.15), 0.261, 0.71]])


## 본체가 있는 쪽으로 기운 스테레오 음원. 두 채널 모두 위상이 같아 모노에서도 칼의 떨림이 살아 있다.
static func _side(samples: PackedFloat32Array, left: bool) -> AudioStreamWAV:
	var stereo := PackedFloat32Array()
	stereo.resize(samples.size() * 2)
	var lead: int = 0 if left else 1
	for i in samples.size():
		stereo[2 * i + lead] = samples[i]
		stereo[2 * i + 1 - lead] = samples[i] * 0.28
	var wav := _stream(stereo)
	wav.stereo = true
	return wav


static func _build_bosses(sounds: Dictionary) -> void:
	var real := _mix([[clang(838, 0.44), 0.0, 0.87], [clang(852, 0.39), 0.002, 0.8],
		[whoosh(0.157, 990, 2940, 3.85, 0.15), 0.008, 0.65], [_string_harmonics(A4, 0.23), 0.07, 0.53]])
	sounds[&"mirage_left"] = _side(real, true)
	sounds[&"mirage_right"] = _side(real, false)
	sounds[&"hanui"] = _stream(_mix([
		[flute(A4, D5, 0.248, 0.42), 0, 0.78], [flute(E5, G5, 0.182, 0.33), 0.084, 0.71],
		[whoosh(0.211, 980, 2460, 1.55, 0.38), 0, 0.34]]))
	sounds[&"stance_red"] = _stream(_mix([
		[_string_harmonics(A3, 0.273), 0.0, 0.74], [_string_harmonics(D4, 0.222), 0.086, 0.85],
		[drum(331, 145, 0.148, 21, 0.07), 0.085, 0.72]]))
	sounds[&"stance_blue"] = _stream(_mix([
		[flute(D5, G4, 0.239, 0.41), 0.0, 0.75], [flute(A4, D4, 0.212, 0.39), 0.071, 0.91],
		[trickle(0.231, 49, 540, 1560), 0.015, 0.54]]))
	sounds[&"chain_freed"] = _stream(_mix([
		[clang(721, 0.34), 0.0, 0.8], [clang(506, 0.27), 0.066, 0.74],
		[clang(342, 0.176), 0.155, 0.6], [burst(0.143, 23), 0.026, 0.59]]))
	sounds[&"chain_healed"] = _stream(_mix([
		[drip(A3, 0.143, 0.1), 0.0, 0.7], [drip(D4, 0.211, 0.1), 0.074, 0.71], [drip(A4, 0.236, 0.1), 0.14, 0.75],
		[clang(A5, 0.23), 0.142, 0.6]]))
	sounds[&"flag_broken"] = _stream(_mix([
		[whoosh(0.17, 3520, 720, 1.4, 0.09), 0.0, 0.84], [_crunch(0.22, 32), 0, 0.79],
		[drum(315, 120, 0.19, 21, 0.08), 0.115, 0.67]]))
	# 입장과 전환에 쓴 소리의 일부를 처치 시점에 다시 한 번 짧게 들려준다.
	var motifs := {
		&"hanbaek": _mix([[clang(D4, 0.83), 0, 0.97], [clang(A4, 0.63), 0.032, 0.68], [clang(E5, 0.54), 0.05, 0.28]]),
		&"sorang": _mix([[real, 0.01, 0.69], [flute(A4, D5, 0.49, 0.41), 0.043, 0.72], [real, 0.19, 0.42]]),
		&"cheongyeon": _mix([[torrent(0.66, 540, 2300, 0.106), 0, 0.93], [drip(D4, 0.26, 0.68), 0.03, 0.62],
			[growl(85, 0.49, 1740), 0.064, 0.85], [trickle(0.54, 71, 530, 1470), 0.15, 0.51]]),
		&"yeommu": _mix([[drum(180, 64, 0.39, 11, 0.13), 0, 0.85], [drum(171, 72, 0.37, 12, 0.14), 0.144, 0.86],
			[clang(502, 0.27), 0.202, 0.55], [whoosh(0.284, 2940, 490, 1.5, 0.33), 0.224, 0.72]]),
		&"mukseol": _mix([[_string_harmonics(D4, 0.47), 0, 0.85], [flute(D5, A4, 0.48, 0.51), 0.083, 0.91],
			[_string_harmonics(A3, 0.352), 0.189, 0.87]]),
		&"cheongwan": _mix([[clang(694, 0.53), 0.002, 0.72], [clang(578, 0.493), 0.074, 0.66],
			[clang(465, 0.41), 0.153, 0.72], [bowed(A3, D3, 0.6), 0.084, 0.69]]),
		&"cheongong": _mix([[bowed(D3, D4, 0.65), 0.0, 0.77], [whoosh(0.69, 2660, 270, 2.1, 0.51), 0, 1.0],
			[growl(83, 0.56, 1490), 0.038, 0.87], [clang(G4, 0.44), 0.232, 0.39]]),
	}
	for id: StringName in motifs:
		var motif: PackedFloat32Array = motifs[id]
		sounds[StringName("theme_" + String(id))] = _stream(_mix([
			[motif, 0, 1.0], [drum(151, 52, 0.476, 9, 0.045), 0.006, 0.74],
			[whoosh(0.468, 380, 1410, 1.7, 0.22), 0.02, 0.26]]))
		sounds[StringName("end_" + String(id))] = _stream(_mix([
			[motif, 0.053, 0.79], [drum(131, 54, 0.62, 8, 0.14), 0.0, 0.94],
			[_string_harmonics(D4, 0.76, -0.061), 0.223, 0.46], [_string_harmonics(A3, 0.681), 0.357, 0.4],
			[flute(A4, D4, 0.82, 0.17), 0.37, 0.31], [pluck(D3, 0.71, 0.99), 0.473, 0.54]]))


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


## 물방울: 공기 방울이 물 위로 떠오르며 음이 위로 휘어 올라간다.
static func drip(freq: float, duration: float, rise: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var phase: float = 0.0
	for i in out.size():
		var k: float = float(i) / out.size()
		phase += TAU * freq * (1.0 + rise * k) / RATE
		out[i] = sin(phase) * minf(k * 40.0, 1.0) * exp(-k * 5.5)
	return _fade(out)


## 졸졸 흐르는 물: 크고 작은 방울이 앞쪽에 몰려 터진다. density는 1초에 터지는 방울 수다.
static func trickle(duration: float, density: float, f_low: float, f_high: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	for n in int(duration * density):
		var start: int = int(pow(_rng.randf(), 1.4) * 0.88 * out.size())
		var drop: PackedFloat32Array = drip(_rng.randf_range(f_low, f_high), _rng.randf_range(0.018, 0.05), _rng.randf_range(0.2, 1.0))
		var gain: float = _rng.randf_range(0.3, 1.0)
		for i in mini(drop.size(), out.size() - start):
			out[start + i] += drop[i] * gain
	return _fade(out)


## 쏟아지는 물: 걸러 낸 잡음이 출렁인다. hold까지는 크기를 유지하고 그 뒤로 잦아든다.
static func torrent(duration: float, f_from: float, f_to: float, attack: float, hold: float = 0.0) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var first: float = 0.0
	var second: float = 0.0
	var swell: float = 1.0
	for i in out.size():
		var t: float = float(i) / RATE
		var g: float = 1.0 - exp(-TAU * lerpf(f_from, f_to, t / duration) / RATE)
		first += (_rng.randf_range(-1.0, 1.0) - first) * g
		second += (first - second) * g
		if i % 400 == 0:
			swell = _rng.randf_range(0.7, 1.0)
		var ending: float = clampf((t - hold) / (duration - hold), 0.0, 1.0)
		out[i] = second * swell * minf(t / attack, 1.0) * (1.0 - ending) * (1.0 - ending)
	return _fade(out)


## 용의 울음: 낮은 목청이 거칠게 떨리고, 입을 벌렸다 다무는 만큼 울림(f_open)이 올라갔다 내려온다.
static func growl(pitch: float, duration: float, f_open: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(duration)
	var turn: float = 0.0
	var low: float = 0.0
	var band: float = 0.0
	var chest: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var k: float = t / duration
		var open: float = sin(PI * pow(k, 0.6))
		turn += pitch * (0.86 + 0.34 * open) / RATE
		# 한 옥타브 아래를 섞고 크기를 빠르게 떨어 목이 긁히는 소리를 낸다
		var throat: float = fposmod(turn, 1.0) + 0.8 * fposmod(turn * 0.5, 1.0) - 0.9
		var source: float = (throat + _rng.randf_range(-0.45, 0.45)) * (0.68 + 0.32 * sin(TAU * 31.0 * t + 3.0 * sin(TAU * 4.0 * t)))
		var g: float = 2.0 * sin(PI * lerpf(280.0, f_open, open) / RATE)
		band += g * (source - low - band * 0.34)
		low += g * band
		chest += (source - chest) * 0.05
		out[i] = (band * 1.3 + chest * 1.1) * minf(t / 0.045, 1.0) * pow(1.0 - k, 0.85)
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
