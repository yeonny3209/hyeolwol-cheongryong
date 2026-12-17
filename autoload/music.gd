extends Node

## 배경 음악 (GDD 10장). MusicScore의 악보를 읽어 MusicSynth의 악기 소리를 박에 맞춰 울린다.
## 곡을 바꿀 때는 앞 곡을 천천히 줄이며 다음 곡을 들인다. 대화, 알림, 일시정지로 게임이 멈추면 조금 줄인다.
## 크기는 설정의 음악 크기(Settings.music)를 따른다. 게임이 멈춰도 음악은 흐른다.

const VOICES: int = 18
const SILENT_DB: float = -60.0
## 전체 음악을 효과음보다 한 발 뒤로 물린다
const MUSIC_DB: float = -4.0
## 게임이 멈춘 동안(대화, 알림, 일시정지) 줄이는 양과 그 빠르기(dB/초)
const DUCK_DB: float = -6.0
const DUCK_RATE: float = 18.0
## 손이 닿는 찰나에만 배경 악기를 살짝 물린다. 여러 적의 피해를 합산하지 않는다.
const CONTACT_DIP_DB: float = 2.8
const CONTACT_RELEASE: float = 0.16
## 정해진 길이보다 긴 소리를 줄여 끄는 시간
const NOTE_RELEASE: float = 0.25
## 깔림 소리 조각이 곡을 바꾸며 겹치는 것까지 한꺼번에 울릴 수 있는 수
const LAYERS: int = 6
## 조각이 이만큼보다 늦게 시작되면(화면이 크게 멈칫함) 늦은 만큼 건너뛰고 들어가 박을 맞춘다.
## 조금 늦은 것은 처음부터 친다. 앞을 잘라 먹으면 첫 북소리가 뭉개진다.
const LATE_SEEK: float = 0.05
## 떨림 없이 같은 높이로 치면 기계처럼 들려 조금씩 흔든다
const DRUM_JITTER: float = 0.03
const PHRASE_START_MOVE: int = 1
const STRONG_ACCENT_DB: float = 2.5
const WEAK_ACCENT_DB: float = -2.5
const ECHO_DELAY: int = 3
const ECHO_DB: float = -8.0
const FINAL_NOTE_MIN: int = 6
const WALK: Array[int] = [-2, -1, -1, 1, 1, 2, 0, 3, -3]
## 새 가락이 앞 가락의 모양을 다시 부를 확률과, 그때 시작 높이를 옮기는 폭(도수). 0이 많아 같은 높이로 받는 일이 잦다.
const MOTIF_CHANCE: float = 0.45
const MOTIF_SHIFT: Array[int] = [0, 0, 1, -1, 2, -2]

## 선율과 악기 선택은 적 공격 추첨과 다른 난수열을 쓴다.
var _score_rng := RandomNumberGenerator.new()
var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
## 소리마다 걸린 크기 바꾸기. 같은 소리에 새로 걸 때 앞의 것을 끊어 서로 다투지 않게 한다.
var _fades: Dictionary = {}
var _owners: Array[int] = []
var _next_voice: int = 0
## 깔림 소리(바람, 물길, 균열)와 보스 북 고리. 반복 재생 대신 꼬리가 달린 조각을 정해진 간격마다 겹쳐 이어 붙인다.
## 웹 브라우저의 소리 재생은 반복 재생을 끝날 때마다 다시 시작해 이음매에 틈이 생기기 때문이다.
var _layers: Array[AudioStreamPlayer] = []
var _layer_owners: Array[int] = []
var _next_layer: int = 0
## 곡이 시작된 뒤 흐른 시간과, 다음 조각을 시작할 시간
var _layer_time: float = 0.0
var _layer_due: float = 0.0
## 첫 조각을 들이는 시간. 다음 조각부터는 조각 끝의 겹침이 알아서 이어 준다.
var _layer_fade: float = 0.0
## 시작한 조각 수. 시험과 문제 찾기에 쓴다.
var layers_started: int = 0
var _track: StringName = &""
var _score: Dictionary = {}
## 곡을 바꿀 때마다 하나씩 늘어난다. 앞 곡에서 울린 소리를 가려 줄인다.
var _generation: int = 0
var _beat: float = 0.0
var _step: int = 0
var _states: Array[Dictionary] = []
var _duck: float = 0.0
var _contact_dip: float = 0.0
## 마지막으로 버스에 넣은 (음악 크기 단계, dB). 같으면 다시 넣지 않는다. 웹에서는 넣을 때마다 브라우저를 부른다.
var _applied: Vector2 = Vector2(-1.0, 0.0)
## 울린 음의 수. 시험과 문제 찾기에 쓴다.
var notes_played: int = 0
## 웹 브라우저는 사람이 처음 누르기 전까지 소리를 막아 두었다가, 누르는 순간 그동안 쌓인 음을 한꺼번에 낸다.
## 그래서 웹에서는 첫 입력 전에 음을 치지 않는다. 깔림 소리는 늦게 시작해도 괜찮아 그대로 둔다.
var _unlocked: bool = not OS.has_feature("web")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.hit_stop_changed.connect(_on_stop)
	_streams = MusicBank.open()
	AudioBuses.ensure()
	for i in VOICES:
		_voices.append(_new_player())
		_owners.append(-1)
	for i in LAYERS:
		_layers.append(_new_player())
		_layer_owners.append(-1)


func _new_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = AudioBuses.MUSIC
	add_child(player)
	return player


## 지금 흐르는 곡 이름. 없으면 빈 이름이다.
func current() -> StringName:
	return _track


## 곡을 바꾼다. 이미 그 곡이면 그대로 둔다.
func play(track: StringName, fade: float = 2.0) -> void:
	if track == _track or not MusicScore.TRACKS.has(track):
		return
	_release_all(fade)
	_track = track
	_score = MusicScore.TRACKS[track]
	_beat = 0.0
	_step = 0
	_states.clear()
	for part in _score["parts"]:
		_states.append({})
	_layer_time = 0.0
	_layer_due = 0.0
	_layer_fade = _score.get("layer_fade", fade)


## 악보와 상관없이 소리 하나를 음악 쪽에서 울린다 (구역 제목의 징 같은 것)
func strike(inst: StringName, db: float, degree: int = 0) -> void:
	_note(inst, degree, db)


func stop(fade: float = 2.0) -> void:
	if _track == &"":
		return
	_release_all(fade)
	_track = &""
	_score = {}


func _input(event: InputEvent) -> void:
	if not _unlocked and event.is_pressed():
		_unlocked = true


func _process(delta: float) -> void:
	_update_volume(delta)
	if _track == &"":
		return
	_advance_clock(delta)
	_advance_layer(delta)
	var target: int = floori(_beat * 2.0)
	if target > _step:
		# 화면이 멈칫해 밀린 음은 늦게 치면 엉뚱하게 겹쳐 들리므로 건너뛰고 지금 박만 친다
		_step = target
	if _step == target:
		_play_step(_step)
		_step += 1


func _on_stop(active: bool) -> void:
	if active and not get_tree().paused:
		_contact_dip = CONTACT_DIP_DB * float(Settings.volume) / Settings.VOLUME_MAX


func _update_volume(delta: float) -> void:
	var want: float = DUCK_DB if get_tree().paused else 0.0
	_duck = move_toward(_duck, want, DUCK_RATE * delta)
	_contact_dip = move_toward(_contact_dip, 0.0, CONTACT_DIP_DB * delta / CONTACT_RELEASE)
	var level := Vector2(Settings.music, MUSIC_DB + minf(_duck, -_contact_dip))
	if level.is_equal_approx(_applied):
		return
	_applied = level
	AudioBuses.set_level(AudioBuses.MUSIC, Settings.music, Settings.VOLUME_MAX, level.y)


## 박은 지난 시간으로 센다. 화면이 멈칫해도 그 시간이 delta에 들어 있어 미리 만든 북 고리와 어긋나지 않는다.
## 고리의 재생 위치는 쓰지 않는다. 웹의 소리 재생은 재생 위치를 제대로 알려 주지 않을 수 있다.
func _advance_clock(delta: float) -> void:
	_beat += delta * float(_score["bpm"]) / 60.0


func _eighth() -> float:
	return 30.0 / float(_score["bpm"])


# --- 악보 읽기 ---

func _play_step(step: int) -> void:
	var parts: Array = _score["parts"]
	for p in parts.size():
		var part: Dictionary = parts[p]
		match String(part["kind"]):
			"pluck":
				_pluck(part, _states[p], step)
			"melody":
				_melody(part, _states[p], step)
			"drone":
				_drone(part, _states[p], step)
			"pulse":
				_pulse(part, step)
			"bell":
				_bell(part, step)
			"jangdan":
				_jangdan(part, step)


## 한 마디의 8분음 칸 수와 한 박의 칸 수. 굿거리와 세마치는 한 박이 셋으로 나뉜다.
func _bar() -> int:
	return int(_score.get("eighths", MusicScore.EIGHTHS_PER_BAR))


func _beat_len() -> int:
	return int(_score.get("beat", 2))


func _pluck(part: Dictionary, state: Dictionary, step: int) -> void:
	if state.get("echo_step", -1) == step:
		_note(part["inst"], state["echo_degree"], float(part["db"]) + ECHO_DB)
	var bar: int = step / _bar()
	var in_bar: int = step % _bar()
	var cycle: int = int(part["on_bars"]) + int(part["off_bars"])
	if step % int(part["every"]) != 0 or bar % cycle >= int(part["on_bars"]) or _score_rng.randf() > float(part["chance"]):
		return
	var degree: int = _walk(state.get("degree", (int(part["low"]) + int(part["high"])) / 2), part, in_bar == 0)
	state["degree"] = degree
	var accent: float = STRONG_ACCENT_DB if in_bar == 0 else (0.0 if in_bar % _beat_len() == 0 else WEAK_ACCENT_DB)
	var inst: StringName = part["inst"]
	if _score_rng.randf() < float(part.get("bend", 0.0)):
		inst = StringName(String(inst) + MusicScore.BEND_SUFFIX)
	_note(inst, degree, float(part["db"]) + accent)
	if part.get("echo", false):
		state["echo_step"] = step + ECHO_DELAY
		state["echo_degree"] = degree


## 가락: 박 위에서 시작해 몇 음을 걷고, 마지막 음은 길게 으뜸음이나 딸림음에 내려앉은 뒤 쉰다.
## 앞 가락의 모양(시작음에서 떨어진 높이와 길이)을 기억해 두었다가, 가끔 시작 높이만 옮겨 다시 부른다(메기고 받기).
## 마지막 음은 옮긴 자리에서도 으뜸음이나 딸림음에 내려앉도록 다시 맞춘다. 그래서 가락이 흩어지지 않고 귀에 남는다.
func _melody(part: Dictionary, state: Dictionary, step: int) -> void:
	if state.get("busy_until", 0) > step:
		return
	if state.get("rest", 0) > 0:
		state["rest"] = int(state["rest"]) - 1
		return
	if state.get("left", 0) <= 0:
		if step % _beat_len() != 0:
			return
		_begin_phrase(part, state)
	var low: int = part["low"]
	var high: int = part["high"]
	var index: int = int(state["index"])
	state["index"] = index + 1
	state["left"] = int(state["left"]) - 1
	var last: bool = int(state["left"]) <= 0
	var replay: Array = state["replay"]
	var degree: int
	var length: int
	if index < replay.size():
		degree = clampi(int(state["start"]) + int(replay[index][0]), low, high)
		length = int(replay[index][1])
	else:
		degree = _walk(state["degree"], part, false)
		length = int(part["lengths"][_score_rng.randi_range(0, part["lengths"].size() - 1)])
	if last:
		degree = _cadence(degree, low, high)
		length = maxi(length, FINAL_NOTE_MIN)
	state["degree"] = degree
	(state["shape"] as Array).append([degree - int(state["start"]), length])
	_note(part["inst"], degree, part["db"], length * _eighth())
	state["busy_until"] = step + length
	if last:
		state["last_shape"] = state["shape"]
		var rest: Array = part["rest_bars"]
		state["rest"] = _score_rng.randi_range(int(rest[0]), int(rest[1])) * _bar()


## 새 가락을 연다. 앞 가락이 있으면 MOTIF_CHANCE만큼 그 모양을 다시 쓰고 시작 높이를 조금 옮긴다.
func _begin_phrase(part: Dictionary, state: Dictionary) -> void:
	var low: int = part["low"]
	var high: int = part["high"]
	var previous: Array = state.get("last_shape", [])
	state["index"] = 0
	state["shape"] = []
	if not previous.is_empty() and _score_rng.randf() < MOTIF_CHANCE:
		state["replay"] = previous
		state["left"] = previous.size()
		state["start"] = clampi(int(state["start"]) + MOTIF_SHIFT[_score_rng.randi_range(0, MOTIF_SHIFT.size() - 1)], low, high)
	else:
		state["replay"] = []
		var range_notes: Array = part["notes"]
		state["left"] = _score_rng.randi_range(int(range_notes[0]), int(range_notes[1]))
		state["start"] = clampi((low + high) / 2 + _score_rng.randi_range(-PHRASE_START_MOVE, PHRASE_START_MOVE), low, high)
	state["degree"] = state["start"]


func _drone(part: Dictionary, state: Dictionary, step: int) -> void:
	var every: int = int(part["every_beats"]) * _beat_len()
	if step % every != 0:
		return
	var degrees: Array = part["degrees"]
	var turn: int = state.get("turn", 0)
	state["turn"] = turn + 1
	# 다음 음이 들어오기 조금 전까지 끌어 이어지게 한다
	_note(part["inst"], int(degrees[turn % degrees.size()]), part["db"], every * _eighth() + NOTE_RELEASE)


func _pulse(part: Dictionary, step: int) -> void:
	var in_bar: int = step % _bar()
	for hit: Array in part["hits"]:
		if int(hit[0]) == in_bar and _score_rng.randf() <= float(part["chance"]):
			_note(part["inst"], int(part.get("degree", 0)), float(part["db"]) + float(hit[1]))


func _bell(part: Dictionary, step: int) -> void:
	var bar: int = step / _bar()
	if step % _bar() == 0 and bar % int(part["every_bars"]) == 0 and _score_rng.randf() <= float(part["chance"]):
		_note(part["inst"], 0, part["db"])


## 장구 장단: 마디마다 같은 자리를 치되, 첫 박이 아닌 소리는 가끔 빼서 사람이 치는 것처럼 숨을 둔다.
func _jangdan(part: Dictionary, step: int) -> void:
	var in_bar: int = step % _bar()
	for stroke: Array in part["strokes"]:
		if int(stroke[0]) != in_bar:
			continue
		if in_bar != 0 and _score_rng.randf() < float(part.get("drop", 0.0)):
			continue
		_note(stroke[1], 0, float(part["db"]) + float(stroke[2]))


## 가까운 음으로 걸어 간다. 센박에서는 반쯤 으뜸음이나 딸림음을 디딘다.
func _walk(degree: int, part: Dictionary, strong: bool) -> int:
	var low: int = part["low"]
	var high: int = part["high"]
	var next: int = clampi(degree + WALK[_score_rng.randi_range(0, WALK.size() - 1)], low, high)
	if strong and _score_rng.randf() < 0.5:
		next = _cadence(next, low, high)
	return next


func _cadence(degree: int, low: int, high: int) -> int:
	for distance in MusicScore.DEGREES_PER_OCTAVE:
		for candidate in [degree - distance, degree + distance]:
			if candidate >= low and candidate <= high and MusicScore.is_rest_note(candidate):
				return candidate
	return degree


# --- 소리 내기 ---

## inst를 degree 높이로 울린다. length가 있으면 그 길이에서 줄여 끈다.
func _note(inst: StringName, degree: int, db: float, length: float = -1.0) -> void:
	if not _unlocked:
		return
	var pitch: float = _score_rng.randf_range(1.0 - DRUM_JITTER, 1.0 + DRUM_JITTER)
	if MusicScore.PITCHED.has(inst):
		var scale: Array[int] = _score.get("scale", MusicScore.BRIGHT)
		var offset: int = MusicScore.semitones(scale, degree) - int(MusicScore.PITCHED[inst])
		pitch = pow(2.0, offset / 12.0)
	var stream: AudioStream = _pick_stream(inst, pitch, length)
	if stream == null:
		return
	var index: int = _pick_voice()
	var voice: AudioStreamPlayer = _voices[index]
	_owners[index] = _generation
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = db
	voice.play()
	notes_played += 1
	if length > 0.0 and length < stream.get_length() / pitch:
		_release(index, length, NOTE_RELEASE)


## 대금은 길이가 다른 세 소리 가운데 음 길이를 채우는 가장 짧은 것을 쓴다.
func _pick_stream(inst: StringName, pitch: float, length: float) -> AudioStream:
	if inst != &"daegeum":
		return _streams.get(inst)
	var chosen: AudioStream = null
	for take in MusicScore.DAEGEUM_TAKES:
		chosen = _streams.get(take)
		if chosen != null and chosen.get_length() / pitch >= length:
			break
	return chosen


func _pick_voice() -> int:
	for i in VOICES:
		var index: int = (_next_voice + i) % VOICES
		if not _voices[index].playing:
			_next_voice = (index + 1) % VOICES
			_cancel_fade(_voices[index])
			return index
	var stolen: int = _next_voice
	_next_voice = (_next_voice + 1) % VOICES
	_cancel_fade(_voices[stolen])
	return stolen


func _cancel_fade(player: AudioStreamPlayer) -> void:
	var old: Tween = _fades.get(player)
	if old != null and old.is_valid():
		old.kill()
	_fades.erase(player)


func _fade_on(player: AudioStreamPlayer) -> Tween:
	_cancel_fade(player)
	var tween: Tween = create_tween()
	_fades[player] = tween
	return tween


func _release(index: int, after: float, fade: float) -> void:
	var voice: AudioStreamPlayer = _voices[index]
	var tween: Tween = _fade_on(voice)
	tween.tween_interval(after)
	tween.tween_property(voice, "volume_db", SILENT_DB, fade)
	tween.tween_callback(voice.stop)


## 곡을 바꾸거나 멈출 때: 앞 곡의 음과 깔림 소리 조각을 천천히 줄인다.
func _release_all(fade: float) -> void:
	for index in VOICES:
		if _voices[index].playing and _owners[index] == _generation:
			_release(index, 0.0, fade)
	for index in LAYERS:
		if _layers[index].playing and _layer_owners[index] == _generation:
			_fade_out(_layers[index], fade)
	_generation += 1


func _fade_out(player: AudioStreamPlayer, fade: float) -> void:
	if not player.playing:
		return
	var tween: Tween = _fade_on(player)
	tween.tween_property(player, "volume_db", SILENT_DB, maxf(fade, 0.05))
	tween.tween_callback(player.stop)


# --- 깔림 소리 조각 ---

## 다음 조각을 시작할 때가 되면 새 조각을 겹쳐 시작한다. 반 프레임 일찍 시작해도 되게 해 이르고 늦은 것이 고르게 나뉘게 한다.
func _advance_layer(delta: float) -> void:
	var layer: StringName = _score.get("layer", &"")
	if layer == &"" or not _streams.has(layer):
		return
	_layer_time += delta
	if _layer_time + delta * 0.5 < _layer_due:
		return
	var period: float = MusicSynth.layer_period(layer)
	if _layer_time - _layer_due > period:
		# 웹에서 탭을 오래 가려 두었다 돌아온 때 따위: 밀린 조각은 버리고 지금 자리에서 다시 맞춘다
		_layer_due += floorf((_layer_time - _layer_due) / period) * period
	var late: float = _layer_time - _layer_due
	_start_layer(_streams[layer], float(_score["layer_db"]), late if late > LATE_SEEK else 0.0)
	_layer_due += period
	_layer_fade = 0.0


func _start_layer(stream: AudioStream, db: float, from: float) -> void:
	var index: int = _pick_layer()
	var player: AudioStreamPlayer = _layers[index]
	_layer_owners[index] = _generation
	_cancel_fade(player)
	player.stream = stream
	player.volume_db = db
	if _layer_fade > 0.0:
		player.volume_db = SILENT_DB
		_fade_on(player).tween_property(player, "volume_db", db, _layer_fade)
	player.play(from)
	layers_started += 1


func _pick_layer() -> int:
	for i in LAYERS:
		var index: int = (_next_layer + i) % LAYERS
		if not _layers[index].playing:
			_next_layer = (index + 1) % LAYERS
			return index
	var stolen: int = _next_layer
	_next_layer = (_next_layer + 1) % LAYERS
	return stolen
