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
		1: sound._bamboo_grove()
		2: sound._ruined_temple()
		3: sound._snow_fortress()
		4: sound._fog_canyon()
		5: sound._water_cave()
		6: sound._rift()
		_: sound._practice()
	return sound


## 수련장: 대숲과 같은 바람을 더 작게, 산새는 드물게
func _practice() -> void:
	_bed(&"bed_grove", -24.0)
	_event(&"amb_bird_a", 8.0, 18.0, -27.0, 0.9, 1.15)
	_event(&"amb_bird_b", 12.0, 26.0, -29.0, 0.9, 1.1)
	_space(0.3, 0.6, 0.05)


## 변방 마을과 대나무 숲: 댓잎 바람, 산새, 바람에 부딪는 대나무
func _bamboo_grove() -> void:
	_bed(&"bed_grove", -19.0)
	_event(&"amb_bird_a", 5.0, 12.0, -22.0, 0.9, 1.15)
	_event(&"amb_bird_b", 8.0, 18.0, -24.0, 0.9, 1.1)
	_event(&"amb_knock", 9.0, 22.0, -21.0, 0.85, 1.15)
	_space(0.35, 0.7, 0.06)


## 폐허 사원: 저녁 풀벌레와 처마 끝 풍경, 아주 가끔 멀리서 우는 쇠북
func _ruined_temple() -> void:
	_bed(&"bed_temple", -19.0)
	_event(&"amb_chime", 6.0, 14.0, -23.0, 0.99, 1.01)
	_event(&"amb_bell", 26.0, 48.0, -17.0, 0.995, 1.005)
	_event(&"amb_bird_b", 16.0, 30.0, -28.0, 0.85, 1.0)
	step = &"step_stone"
	_space(0.6, 0.45, 0.12)


## 산중 요새: 성벽을 훑는 바람, 펄럭이는 깃발, 삐걱이는 나무. 눈을 밟는다.
func _snow_fortress() -> void:
	_bed(&"bed_fortress", -18.0)
	_event(&"amb_flag", 6.0, 14.0, -21.0, 0.85, 1.15)
	_event(&"amb_creak", 12.0, 26.0, -22.0, 0.85, 1.1)
	step = &"step_snow"
	_space(0.65, 0.4, 0.14)


## 안개 협곡: 몰아치는 바람, 메아리치는 매, 굴러 떨어지는 돌
func _fog_canyon() -> void:
	_bed(&"bed_canyon", -18.5)
	_event(&"amb_hawk", 14.0, 30.0, -22.0, 0.9, 1.1)
	_event(&"amb_pebbles", 8.0, 18.0, -21.0, 0.85, 1.15)
	step = &"step_stone"
	_space(0.8, 0.3, 0.12)


## 지하 수맥: 물살 위로 메아리치는 물방울, 가끔 깊은 물소리와 땅 울림. 바닥이 젖어 있다.
func _water_cave() -> void:
	_bed(&"bed_cave", -19.5)
	_event(&"amb_drip", 1.2, 3.5, -20.0, 0.75, 1.35)
	_event(&"amb_plop", 7.0, 15.0, -21.0, 0.85, 1.15)
	_event(&"amb_rumble", 18.0, 36.0, -16.0, 0.85, 1.1)
	step = &"step_wet"
	_space(0.9, 0.25, 0.22)


## 균열: 웅웅거림 위로 하늘이 지지직 튀고, 거꾸로 감긴 종이 부풀어 오른다. 흑요석 바닥은 유리처럼 맑게 울린다.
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
