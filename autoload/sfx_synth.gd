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


## 청룡: 칼과 문양처럼 자주 나는 작은 소리들
static func _build_azure_small(sounds: Dictionary) -> void:
	sounds[&"cr_swing_0"] = _stream(_mix([[whoosh(0.20, 600.0, 2100.0, 2.0), 0.0, 1.0], [trickle(0.20, 70.0, 900.0, 2200.0), 0.02, 0.35]]))
	sounds[&"cr_swing_1"] = _stream(_mix([[whoosh(0.20, 900.0, 2700.0, 2.0), 0.0, 1.0], [trickle(0.22, 70.0, 1100.0, 2600.0), 0.02, 0.35]]))
	sounds[&"cr_hit"] = _stream(_mix([
		[torrent(0.20, 3200.0, 700.0, 0.02), 0.0, 0.9], [drum(140.0, 62.0, 0.16, 18.0, 0.0), 0.0, 1.0],
		[drip(620.0, 0.12, 1.1), 0.01, 0.45], [trickle(0.24, 60.0, 800.0, 2400.0), 0.03, 0.35]]))
	sounds[&"cr_apply"] = _stream(_mix([[drip(A5, 0.14, 0.5), 0.0, 1.0], [drip(D6, 0.20, 0.35), 0.07, 0.8]]))
	sounds[&"cr_burst"] = _stream(_mix([
		[drum(112.0, 40.0, 0.40, 9.0, 0.1), 0.0, 1.0], [torrent(0.42, 3400.0, 500.0, 0.02), 0.0, 0.8],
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
