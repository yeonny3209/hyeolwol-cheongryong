extends Node

## 구역마다 깔리는 바탕 소리(바람, 물살, 웅웅거림)와 가끔 들리는 소리(산새, 풍경, 물방울, 불티)를 낸다. (GDD 10장)
## 바탕 소리는 같은 고리를 높이를 달리한 두 겹으로 틀어 되풀이가 잘 들리지 않게 하고, 가끔 나는 소리는 화면 좌우 어딘가에서 들린다.
## 같은 구역 안에서 방을 옮기면 끊기지 않고, 구역이 바뀌면 천천히 엇갈려 바뀐다. 효과음 버스로 보내 효과음 크기 설정을 따른다.

const BED_VOICES: int = 6
const EVENT_VOICES: int = 4
const FADE: float = 2.5
## 멈춤 화면에서는 줄여서 깔아 둔다
const PAUSE_DUCK_DB: float = -8.0
const DUCK_RATE: float = 12.0
## 이보다 작으면 들리지 않는 것으로 보고 멈춘다
const QUIET: float = 0.001
## 바탕 소리 크기가 천천히 출렁이는 빠르기(Hz)와 폭(dB). 두 겹이 서로 다르게 출렁인다.
const DRIFT_RATE: Vector2 = Vector2(0.05, 0.08)
const DRIFT_DB: float = 1.5
## 가끔 나는 소리가 화면 가운데서 좌우로 떨어진 거리와 위아래 흩어짐(px)
const EVENT_SIDE: Vector2 = Vector2(90.0, 300.0)
const EVENT_HEIGHT: Vector2 = Vector2(-80.0, 20.0)
const EVENT_REACH: float = 2000.0
## 처음 들어선 구역에서 가끔 나는 소리가 한꺼번에 나지 않게, 첫 기다림은 간격의 이만큼부터 고른다
const FIRST_WAIT_SHARE: float = 0.3
## 소리 크기를 이만큼 넘게 바뀔 때만 실제로 바꾼다. 웹에서 프레임마다 소리 설정을 보내지 않게 한다.
const VOLUME_STEP_DB: float = 0.1


class BedVoice:
	var player: AudioStreamPlayer
	var base_db: float = 0.0
	var level: float = 0.0
	var goal: float = 0.0
	var speed: float = 1.0
	var drift_rate: float = 0.05
	var drift_phase: float = 0.0


## 환경음이 뽑는 재생 위치·간격은 전투의 난수 순서와 독립이다.
var _score_rng := RandomNumberGenerator.new()
var _streams: Dictionary = {}
var _beds: Array[BedVoice] = []
var _events: Array[AudioStreamPlayer2D] = []
var _next_event: int = 0
var _zone: int = -1
var _sound: ZoneSound = null
var _waits: Array[float] = []
var _clock: float = 0.0
var _duck: float = 0.0
## 지금까지 낸 가끔 소리의 수 (시험용)
var events_played: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_streams = AmbienceBank.open()
	AudioBuses.ensure()
	for i in BED_VOICES:
		var voice := BedVoice.new()
		voice.player = AudioStreamPlayer.new()
		voice.player.bus = AudioBuses.AMBIENCE
		add_child(voice.player)
		_beds.append(voice)
	for i in EVENT_VOICES:
		var player := AudioStreamPlayer2D.new()
		player.bus = AudioBuses.AMBIENCE
		player.max_distance = EVENT_REACH
		add_child(player)
		_events.append(player)


## 지금 깔린 구역 (-1이면 조용하다)
func current_zone() -> int:
	return _zone


## 구역의 소리를 깐다. 이미 그 구역이면 그대로 둔다.
func play_zone(zone: int, fade: float = FADE) -> void:
	if zone == _zone:
		return
	_fade_all(fade)
	_zone = zone
	_sound = ZoneSound.of(zone)
	_start_bed(_sound.bed, _sound.bed_db, 1.0, fade)
	_start_bed(_sound.bed, _sound.bed_db + _sound.echo_db, _sound.echo_pitch, fade)
	_waits.clear()
	for event in _sound.events:
		_waits.append(_score_rng.randf_range(event.gap.x * FIRST_WAIT_SHARE, event.gap.y))
	AudioBuses.set_space(_sound.space)


## 천천히 조용해진다. 메뉴와 쓰러짐에서 부른다.
func stop(fade: float = FADE) -> void:
	_fade_all(fade)
	_zone = -1
	_sound = null
	_waits.clear()
	AudioBuses.set_space(Vector3.ZERO)


func _fade_all(fade: float) -> void:
	for voice in _beds:
		voice.goal = 0.0
		voice.speed = 1.0 / maxf(fade, 0.01)


## 쉬고 있는 목소리에 바탕 소리를 걸고 고리의 아무 자리에서나 시작한다. 다 쓰는 중이면 가장 작은 것을 빼앗는다.
func _start_bed(name: StringName, db: float, pitch: float, fade: float) -> void:
	var stream := _streams.get(name) as AudioStream
	if stream == null:
		push_warning("없는 환경음: %s" % name)
		return
	var voice: BedVoice = _quietest()
	voice.player.stream = stream
	voice.player.pitch_scale = pitch
	voice.base_db = db
	voice.level = 0.0
	voice.goal = 1.0
	voice.speed = 1.0 / maxf(fade, 0.01)
	voice.drift_rate = _score_rng.randf_range(DRIFT_RATE.x, DRIFT_RATE.y)
	voice.drift_phase = _score_rng.randf() * TAU
	voice.player.volume_db = _volume(voice)
	voice.player.play(_score_rng.randf() * stream.get_length())


func _quietest() -> BedVoice:
	var best: BedVoice = _beds[0]
	for voice in _beds:
		if not voice.player.playing:
			return voice
		if voice.level < best.level:
			best = voice
	return best


func _process(delta: float) -> void:
	_clock += delta
	var paused: bool = get_tree().paused
	_duck = move_toward(_duck, PAUSE_DUCK_DB if paused else 0.0, DUCK_RATE * delta)
	for voice in _beds:
		_update_bed(voice, delta)
	if _sound != null and not paused:
		_update_events(delta)


func _update_bed(voice: BedVoice, delta: float) -> void:
	if not voice.player.playing:
		return
	voice.level = move_toward(voice.level, voice.goal, voice.speed * delta)
	if voice.goal <= 0.0 and voice.level <= QUIET:
		voice.player.stop()
		return
	var db: float = _volume(voice)
	if absf(db - voice.player.volume_db) > VOLUME_STEP_DB:
		voice.player.volume_db = db


func _volume(voice: BedVoice) -> float:
	var drift: float = sin(_clock * TAU * voice.drift_rate + voice.drift_phase) * DRIFT_DB
	return voice.base_db + linear_to_db(maxf(voice.level, QUIET)) + drift + _duck


func _update_events(delta: float) -> void:
	for i in _waits.size():
		_waits[i] -= delta
		if _waits[i] > 0.0:
			continue
		var event: ZoneSound.Event = _sound.events[i]
		_waits[i] = _score_rng.randf_range(event.gap.x, event.gap.y)
		_fire(event)


## 가끔 나는 소리는 화면 가운데에서 왼쪽이나 오른쪽으로 떨어진 곳에서 들려, 숲이나 동굴이 둘러싼 느낌을 준다.
func _fire(event: ZoneSound.Event) -> void:
	var stream := _streams.get(event.sound) as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer2D = _events[_next_event]
	_next_event = (_next_event + 1) % _events.size()
	var side: float = (-1.0 if _score_rng.randf() < 0.5 else 1.0) * _score_rng.randf_range(EVENT_SIDE.x, EVENT_SIDE.y)
	player.global_position = _screen_center() + Vector2(side, _score_rng.randf_range(EVENT_HEIGHT.x, EVENT_HEIGHT.y))
	player.stream = stream
	player.volume_db = event.db
	player.pitch_scale = _score_rng.randf_range(event.pitch.x, event.pitch.y)
	player.play()
	events_played += 1


func _screen_center() -> Vector2:
	var viewport: Viewport = get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * (viewport.get_visible_rect().size * 0.5)
