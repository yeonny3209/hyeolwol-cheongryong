class_name ZoneSound
extends RefCounted
## 구역마다 들리는 소리: 깔리는 바탕 소리, 가끔 들리는 소리, 발소리, 효과음에 걸리는 공간의 울림. (GDD 10장)
## 그림 쪽 구역 분위기(ZoneMood)와 짝을 이룬다. 소리 자체는 AmbienceSynth와 SfxSynth가 만든다.

## 가끔 들리는 소리 하나: 다음까지 걸리는 시간(초)의 범위, 크기(dB), 높이 범위.
## 풍경, 쇠북, 거꾸로 감긴 종처럼 음이 있는 소리는 음악(D 바탕)과 부딪치지 않게 높이를 거의 흔들지 않는다.
class Event:
	var sound: StringName
	var gap: Vector2
	var db: float
	var pitch: Vector2

var zone: int = 0
var bed: StringName = &"bed_grove"
var bed_db: float = -12.0
## 같은 바탕 소리를 이 높이로 한 겹 더 깐다. 두 고리의 길이가 달라 되풀이가 잘 들리지 않는다.
var echo_pitch: float = 0.84
var echo_db: float = -6.0
var events: Array[Event] = []
## 달릴 때와 내려앉을 때 나는 발소리 (Sfx 이름)
var step: StringName = &"step_soft"
## 바탕 소리는 음악보다 7dB 넘게 작게 깔고(음악 평균 약 -24dB), 가끔 소리도 효과음보다 작게 둔다.
## 효과음에 거는 울림: (방 크기 0~1, 소리를 먹는 정도 0~1, 울림의 양 0~1). 열린 숲은 작게, 동굴은 크게.
var space: Vector3 = Vector3(0.3, 0.6, 0.05)

static var _cache: Dictionary = {}


static func of(zone_id: int) -> ZoneSound:
	if not _cache.has(zone_id):
		_cache[zone_id] = _make(zone_id)
	return _cache[zone_id]


static func _make(zone_id: int) -> ZoneSound:
	var sound := ZoneSound.new()
	sound.zone = zone_id
	match zone_id:
		0: sound._hermitage()
		1: sound._wind_bell_village()
		2: sound._bamboo_grove()
		3: sound._sunken_temple()
		4: sound._fortress()
		5: sound._snow_ruins()
		6: sound._rift()
		_: sound._practice()
	return sound


## 설송암: 새벽 산바람과 산새, 암자 처마의 풍경이 드물게 운다
func _hermitage() -> void:
	_bed(&"bed_grove", -23.0)
	_event(&"amb_bird_a", 6.0, 14.0, -23.0, 0.9, 1.15)
	_event(&"amb_bird_b", 10.0, 20.0, -25.0, 0.9, 1.1)
	_event(&"amb_chime", 14.0, 28.0, -25.0, 0.99, 1.01)
	_space(0.3, 0.6, 0.05)


## 풍령촌: 바람을 달래는 마을. 처마마다 풍경이 울고, 아주 가끔 종탑의 종이 멀리서 운다
func _wind_bell_village() -> void:
	_bed(&"bed_grove", -21.8)
	_event(&"amb_chime", 4.0, 10.0, -22.0, 0.99, 1.01)
	_event(&"amb_bell", 30.0, 54.0, -18.0, 0.995, 1.005)
	_event(&"amb_bird_a", 7.0, 16.0, -23.0, 0.9, 1.15)
	_space(0.35, 0.7, 0.06)


## 경호 수몰 사원: 물에 잠긴 법당의 물방울과 물소리, 가끔 물밑에서 우는 쇠북
func _sunken_temple() -> void:
	_bed(&"bed_cave", -20.6)
	_event(&"amb_drip", 1.5, 4.0, -21.0, 0.75, 1.35)
	_event(&"amb_plop", 7.0, 15.0, -21.0, 0.85, 1.15)
	_event(&"amb_bell", 28.0, 50.0, -19.0, 0.995, 1.005)
	step = &"step_wet"
	_space(0.8, 0.3, 0.2)


## 적월성: 성벽을 훑는 바람, 펄럭이는 군기, 삐걱이는 나무. 돌을 밟는다
func _fortress() -> void:
	_bed(&"bed_fortress", -18.0)
	_event(&"amb_flag", 5.0, 12.0, -21.0, 0.85, 1.15)
	_event(&"amb_creak", 12.0, 26.0, -22.0, 0.85, 1.1)
	step = &"step_stone"
	_space(0.65, 0.4, 0.14)


## 천수문 옛터: 몰아치는 눈바람, 메아리치는 매, 굴러 떨어지는 돌. 눈을 밟는다
func _snow_ruins() -> void:
	_bed(&"bed_canyon", -18.5)
	_event(&"amb_hawk", 16.0, 32.0, -23.0, 0.9, 1.1)
	_event(&"amb_pebbles", 9.0, 20.0, -21.0, 0.85, 1.15)
	step = &"step_snow"
	_space(0.8, 0.3, 0.12)


## 수련장: 대숲과 같은 바람을 더 작게, 산새는 드물게
func _practice() -> void:
	_bed(&"bed_grove", -24.0)
	_event(&"amb_bird_a", 8.0, 18.0, -27.0, 0.9, 1.15)
	_event(&"amb_bird_b", 12.0, 26.0, -29.0, 0.9, 1.1)
	_space(0.3, 0.6, 0.05)


## 월죽림: 밤 대숲. 댓잎 바람과 바람에 부딪는 대나무, 아주 드물게 밤새가 운다
func _bamboo_grove() -> void:
	_bed(&"bed_grove", -20.5)
	_event(&"amb_knock", 7.0, 18.0, -21.0, 0.85, 1.15)
	_event(&"amb_bird_b", 18.0, 36.0, -27.0, 0.8, 0.95)
	_space(0.35, 0.7, 0.06)


## 천문: 낡은 하늘의 웅웅거림 위로 하늘이 지지직 금 가고, 거꾸로 감긴 종이 부풀어 오른다. 구름 돌은 유리처럼 맑게 울린다.
func _rift() -> void:
	_bed(&"bed_rift", -18.5)
	# 웅웅거림은 넷째 음 아래로 겹쳐야 어울린다
	echo_pitch = 0.75
	_event(&"amb_crack", 5.0, 12.0, -20.0, 0.8, 1.2)
	_event(&"amb_swell", 12.0, 24.0, -20.0, 0.99, 1.01)
	_event(&"amb_rumble", 14.0, 28.0, -16.0, 0.8, 1.0)
	step = &"step_glass"
	_space(0.85, 0.5, 0.16)


func _bed(name: StringName, db: float) -> void:
	bed = name
	bed_db = db


func _event(sound: StringName, gap_min: float, gap_max: float, db: float, pitch_low: float, pitch_high: float) -> void:
	var event := Event.new()
	event.sound = sound
	event.gap = Vector2(gap_min, gap_max)
	event.db = db
	event.pitch = Vector2(pitch_low, pitch_high)
	events.append(event)


func _space(size: float, damping: float, wet: float) -> void:
	space = Vector3(size, damping, wet)
