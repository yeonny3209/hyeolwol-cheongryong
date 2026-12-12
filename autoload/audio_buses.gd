class_name AudioBuses
extends RefCounted
## 효과음과 음악의 크기를 따로 조절하려고 버스 두 개를 만든다. 둘 다 Master로 보낸다.
## 버스 배치 파일 대신 코드로 만들어, 어느 autoload가 먼저 깨어나도 같은 결과가 되게 한다.

const SFX: StringName = &"Sfx"
const MUSIC: StringName = &"Music"
## 효과음과 음악이 한꺼번에 몰려 최대 크기를 넘으면 소리가 깨진다. 넘칠 때만 눌러 주는 리미터의 천장.
const CEILING_DB: float = -0.5


static func ensure() -> void:
	for bus_name: StringName in [SFX, MUSIC]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		var index: int = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
	_ensure_limiter()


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
