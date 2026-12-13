extends Node
## 효과음 재생기. 소리는 SfxSynth가 합성해 SfxBank에 담아 둔 것을 이름으로 꺼내 쓴다.
## 연출이 겹치는 구간(R, 5연속 Q)에서도 소리가 뭉개지지 않게 목소리 수와 같은 소리의 간격을 제한한다.

const VOICES: int = 14
const MASTER_DB: float = -4.0
## 같은 소리가 이 시간 안에 다시 나면 건너뛴다. 표식이 한꺼번에 터질 때 귀가 아프지 않게 한다.
const MIN_GAP_MSEC: int = 30
const PITCH_JITTER: float = 0.05  # 같은 소리가 기계처럼 들리지 않게 조금씩 흔든다

## 소리별 크기(dB). 합성한 소리는 모두 같은 크기로 맞춰져 있어 여기서 상대 크기를 정한다.
const LEVEL_DB: Dictionary = {
	&"swing_0": -9.0, &"swing_1": -9.0, &"swing_2": -7.0,
	&"hit_0": -5.0, &"hit_1": -5.0, &"hit_heavy": -2.0,
	&"q": -6.0, &"shatter": -9.0, &"shift": -6.0, &"shift_mark": -8.0,
	&"brand_cast": -4.0, &"brand_burst": -2.0, &"stance": -9.0, &"counter": -3.0,
	&"moon_impact": -3.0, &"moon_release": 0.0, &"awake_end": -5.0,
	&"jump": -14.0, &"double_jump": -10.0, &"dash": -9.0, &"hurt": -3.0,
	&"enemy_shoot": -8.0, &"enemy_slash": -9.0,
	&"cr_swing_0": -9.0, &"cr_swing_1": -8.5, &"cr_hit": -5.0, &"cr_apply": -13.0, &"cr_burst": -4.5,
	&"cr_q": -5.0, &"cr_q_dragon": -3.5, &"cr_wave": -7.0, &"cr_roar": -1.5, &"cr_fall_warn": -11.0, &"cr_fall": -4.5,
	&"cr_reset": -5.0, &"cr_awaken": 0.0, &"cr_awaken_end": -6.0, &"cr_transform": 0.0, &"cr_form_end": -6.0,
	&"mon_charge": -8.0, &"mon_land": -8.0, &"mon_wave": -9.0, &"mon_burst": -7.0, &"mon_blink": -8.0,
	&"mon_cry": -12.0, &"mon_roar": -7.0, &"mon_spit": -9.0, &"mon_magic": -9.0,
	&"boss_roar": -2.0, &"boss_down": 0.0, &"warn_red": -4.0,
	&"orb": -8.0, &"rest": -6.0, &"gate": -4.0, &"unlock": -3.0, &"text": -20.0,
	&"ui_move": -16.0, &"ui_ok": -12.0, &"ui_back": -14.0, &"heart_up": -4.0,
	&"pot_break": -9.0, &"wall_knock": -6.0, &"wall_crumble": -3.0, &"secret": -6.0,
	&"step_soft": -18.0, &"step_stone": -18.0, &"step_snow": -17.0, &"step_wet": -17.0, &"step_glass": -19.0,
	&"land": -13.0, &"splash_in": -7.0, &"splash_out": -11.0, &"swim": -12.0,
}

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_msec: Dictionary = {}


func _ready() -> void:
	_streams = SfxBank.open()
	AudioBuses.ensure()
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = AudioBuses.SFX
		add_child(voice)
		_voices.append(voice)


## 이름에 맞는 소리를 낸다. pitch는 1.0이 원래 높이, offset_db는 그 자리에서 더하는 크기다.
func play(sound: StringName, pitch: float = 1.0, offset_db: float = 0.0) -> void:
	if not _streams.has(sound):
		push_warning("없는 효과음: %s" % sound)
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_msec.get(sound, -MIN_GAP_MSEC)) < MIN_GAP_MSEC:
		return
	_last_msec[sound] = now
	var voice: AudioStreamPlayer = _pick_voice()
	voice.stream = _streams[sound]
	voice.volume_db = MASTER_DB + float(LEVEL_DB.get(sound, -6.0)) + offset_db
	voice.pitch_scale = pitch * randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	voice.play()


## 쉬는 목소리를 먼저 쓰고, 다 쓰는 중이면 가장 오래된 것을 가져온다.
func _pick_voice() -> AudioStreamPlayer:
	for voice in _voices:
		if not voice.playing:
			return voice
	var stolen: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	return stolen
