class_name AudioBuses
extends RefCounted
## 효과음과 음악의 크기를 따로 조절하려고 버스 두 개를 만든다. 둘 다 Master로 보낸다.
## 버스 배치 파일 대신 코드로 만들어, 어느 autoload가 먼저 깨어나도 같은 결과가 되게 한다.

const SFX: StringName = &"Sfx"
const MUSIC: StringName = &"Music"
## 구역 환경음. 효과음 크기 설정을 따르도록 효과음 버스로 보낸다. (버스는 앞쪽 버스로만 보낼 수 있어 효과음 버스 뒤에 만든다)
const AMBIENCE: StringName = &"Ambience"
## 공간의 울림에서 낮은 소리는 빼 둔다. 쿵 소리가 웅웅 뭉개지지 않게 한다.
const SPACE_HIPASS: float = 0.25
## 방이 클수록 울림이 늦게 돌아온다 (밀리초)
const SPACE_PREDELAY: Vector2 = Vector2(15.0, 60.0)
## 음악에 늘 거는 넓은 울림: (방 크기, 소리를 먹는 정도, 울림의 양). 합성한 악기 소리가 메마르게 들리지 않게 한다.
const HALL: Vector3 = Vector3(0.6, 0.45, 0.16)
const HALL_PREDELAY: float = 25.0
const HALL_HIPASS: float = 0.15
## 효과음과 음악이 한꺼번에 몰려 최대 크기를 넘으면 소리가 깨진다. 넘칠 때만 눌러 주는 리미터의 천장.
const CEILING_DB: float = -0.5


static func ensure() -> void:
	_ensure_bus(SFX, &"Master")
	_ensure_bus(MUSIC, &"Master")
	_ensure_bus(AMBIENCE, SFX)
	_ensure_limiter()
	_ensure_space()
	_ensure_hall()


static func _ensure_bus(bus_name: StringName, send: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var index: int = AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, send)


## 효과음에 거는 공간의 울림. 처음에는 꺼 두고 구역에 들어설 때 켠다.
## 웹의 소리 재생은 버스 효과를 쓰지 않으므로 거기서는 들리지 않는다.
static func _ensure_space() -> void:
	var bus: int = AudioServer.get_bus_index(SFX)
	if _space_index(bus) != -1:
		return
	var reverb := AudioEffectReverb.new()
	reverb.hipass = SPACE_HIPASS
	reverb.dry = 1.0
	reverb.wet = 0.0
	AudioServer.add_bus_effect(bus, reverb)
	AudioServer.set_bus_effect_enabled(bus, AudioServer.get_bus_effect_count(bus) - 1, false)


## 웹의 소리 재생은 버스 효과를 쓰지 않으므로 거기서는 들리지 않는다.
static func _ensure_hall() -> void:
	var bus: int = AudioServer.get_bus_index(MUSIC)
	if _space_index(bus) != -1:
		return
	var reverb := AudioEffectReverb.new()
	reverb.room_size = HALL.x
	reverb.damping = HALL.y
	reverb.wet = HALL.z
	reverb.dry = 1.0
	reverb.predelay_msec = HALL_PREDELAY
	reverb.hipass = HALL_HIPASS
	AudioServer.add_bus_effect(bus, reverb)


static func _space_index(bus: int) -> int:
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectReverb:
			return i
	return -1


## 울림을 바꾼다: (방 크기, 소리를 먹는 정도, 울림의 양). 울림의 양이 0이면 끈다.
static func set_space(space: Vector3) -> void:
	var bus: int = AudioServer.get_bus_index(SFX)
	var index: int = _space_index(bus)
	if index == -1:
		return
	var reverb := AudioServer.get_bus_effect(bus, index) as AudioEffectReverb
	reverb.room_size = space.x
	reverb.damping = space.y
	reverb.wet = space.z
	reverb.predelay_msec = lerpf(SPACE_PREDELAY.x, SPACE_PREDELAY.y, space.x)
	AudioServer.set_bus_effect_enabled(bus, index, space.z > 0.0)


## 웹의 소리 재생은 버스 효과를 쓰지 않으므로 거기서는 아무 일도 하지 않는다.
static func _ensure_limiter() -> void:
	var master: int = AudioServer.get_bus_index(&"Master")
	for i in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = CEILING_DB
	AudioServer.add_bus_effect(master, limiter)


## 0~top 단계를 버스 크기로. 0이면 소리를 끈다.
static func set_level(bus_name: StringName, level: int, top: int, offset_db: float = 0.0) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, level <= 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 1) / float(top)) + offset_db)
