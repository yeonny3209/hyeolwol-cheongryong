extends Node
## 효과음 재생기. 소리는 SfxSynth가 합성해 SfxBank에 담아 둔 것을 이름으로 꺼내 쓴다.
## 연출이 겹치는 구간(R, 5연속 Q)에서도 소리가 뭉개지지 않게 목소리 수와 같은 소리의 간격을 제한한다.

const VOICES: int = 14
const MASTER_DB: float = -4.0
## 같은 소리가 이 시간 안에 다시 나면 건너뛴다. 표식이 한꺼번에 터질 때 귀가 아프지 않게 한다.
const MIN_GAP_MSEC: int = 30
const PITCH_JITTER: float = 0.035
const LEVEL_JITTER_DB: float = 0.65
const CONTACT_WINDOW_MSEC: int = 78
## 검풍은 실제 타격에 앞서 시작되므로 가장 긴 3타 준비 동작까지 같은 소리로 묶는다.
const SWING_WINDOW_MSEC: int = 150
const BED_RELEASE_DB_PER_SEC: float = 56.0
const Q_STRINGS: Array[StringName] = [
	&"q_note", &"q_press", &"q_rim", &"q_harmonic", &"q_low", &"q_bow", &"q_peak",
]
const SURFACES: Dictionary = {
	&"paper": &"cut_paper", &"wood": &"cut_wood", &"shell": &"cut_shell",
	&"metal": &"cut_metal", &"water": &"cut_water", &"mist": &"cut_mist",
	&"spirit": &"cut_mist", &"stone": &"cut_stone", &"flesh": &"cut_flesh",
	&"cloth": &"cut_cloth", &"ice": &"cut_ice",
}
## AttackTelegraph의 동작 ID마다 다른 시작음을 둔다. 붕괴음은 기존 RedWarning이 담당한다.
const INTENTS: Dictionary = {
	MonsterMove.Kind.SLASH: &"wind_slash", MonsterMove.Kind.THRUST: &"wind_thrust",
	MonsterMove.Kind.CHARGE: &"wind_charge", MonsterMove.Kind.POUNCE: &"wind_pounce",
	MonsterMove.Kind.DIVE: &"wind_dive", MonsterMove.Kind.SHOOT: &"wind_shoot",
	MonsterMove.Kind.RING: &"wind_ring", MonsterMove.Kind.LOB: &"wind_lob",
	MonsterMove.Kind.SLAM: &"wind_slam", MonsterMove.Kind.BLINK: &"wind_blink",
	MonsterMove.Kind.ERUPT: &"wind_erupt", MonsterMove.Kind.SPLASH: &"wind_splash",
	MonsterMove.Kind.RAIN: &"wind_rain", MonsterMove.Kind.SUMMON: &"wind_summon",
	MonsterMove.Kind.BEAM: &"wind_beam", MonsterMove.Kind.SWEEP: &"wind_sweep",
	MonsterMove.Kind.MIRAGE: &"wind_mirage", MonsterMove.Kind.PULL: &"wind_pull",
}
const REPEAT_GAP: Dictionary = {
	&"kill": 100, &"blade_end": 80, &"brand_burst": 75, &"cr_burst": 75,
	&"shatter": 58, &"cr_apply": 58, &"cr_hit": 48,
	&"cr_drop_hit": 58, &"cr_wave_hit": 52, &"mark_set": 75, &"cr_bind": 110,
	&"hanui": 300, &"cut_resist": 72,
}
## 막기·예고와 음계는 높이가 바뀌지 않게 하고 연속 타격보다 우선한다.
const CUES: Array[StringName] = [
	&"parry", &"guard_ready", &"boss_down", &"cr_ready", &"cr_full", &"cr_reset", &"cr_fall_warn",
	&"flag_broken", &"chain_freed", &"chain_healed", &"stance_red", &"stance_blue", &"hanui",
]
enum Layer { OTHER, BED, AIR, ACCENT, IMPACT, BURST, SIGNAL, WARNING, DANGER }
const LAYERS: Dictionary = {
	&"cr_wave": Layer.BED, &"cr_fall": Layer.BED, &"cr_roar": Layer.BED,
	&"cr_transform": Layer.BED, &"cr_awaken": Layer.BED, &"cr_fall_end": Layer.BED,
	&"cr_awaken_end": Layer.BED, &"cr_form_end": Layer.BED, &"awake_end": Layer.BED,
	&"moon_impact": Layer.BED, &"moon_release": Layer.BED, &"brand_cast": Layer.BED,
	&"cr_q": Layer.BED, &"cr_q_up": Layer.BED, &"cr_q_dragon": Layer.BED,
	&"stance": Layer.AIR, &"guard_lift": Layer.AIR, &"veil_open": Layer.AIR, &"veil_fold": Layer.AIR,
	&"shift": Layer.AIR, &"shift_mark": Layer.AIR, &"mark_set": Layer.AIR, &"cr_bind": Layer.AIR,
	&"plain_swing_0": Layer.AIR, &"plain_swing_1": Layer.AIR, &"plain_swing_2": Layer.AIR,
	&"swing_0": Layer.AIR, &"swing_1": Layer.AIR, &"swing_2": Layer.AIR,
	&"cr_swing_0": Layer.AIR, &"cr_swing_1": Layer.AIR, &"q": Layer.AIR,
	&"cr_apply": Layer.AIR, &"shatter": Layer.AIR,
	&"blade_end": Layer.ACCENT, &"kill": Layer.ACCENT, &"q_last": Layer.ACCENT,
	&"hit_0": Layer.IMPACT, &"hit_1": Layer.IMPACT, &"cr_hit": Layer.IMPACT, &"hit_heavy": Layer.IMPACT,
	&"brand_burst": Layer.BURST, &"cr_burst": Layer.BURST, &"counter": Layer.BURST,
	&"cr_wave_hit": Layer.IMPACT, &"cr_drop_hit": Layer.IMPACT, &"cut_resist": Layer.IMPACT,
	&"hurt": Layer.BURST, &"guard_break": Layer.BURST,
	&"bell": Layer.WARNING, &"spike_warn": Layer.WARNING, &"fall_warn": Layer.WARNING,
	&"mirage_left": Layer.WARNING, &"mirage_right": Layer.WARNING, &"warn_red": Layer.DANGER,
}


class Voice extends AudioStreamPlayer:
	var layer: Layer
	var started_msec: int
	var dry_db: float
	var restore_msec: int
	var key: StringName

## 소리별 크기(dB). 합성한 소리는 모두 같은 크기로 맞춰져 있어 여기서 상대 크기를 정한다.
const LEVEL_DB: Dictionary = {
	&"plain_swing_0": -10.5, &"plain_swing_1": -10.0, &"plain_swing_2": -9.0,
	&"q_press": -7.0, &"q_rim": -6.5, &"q_harmonic": -7.0, &"q_low": -6.0, &"q_bow": -6.0, &"q_peak": -5.0,
	&"cut_flesh": -10.0, &"cut_paper": -9.0, &"cut_wood": -9.5, &"cut_shell": -9.5,
	&"cut_water": -9.0, &"cut_mist": -9.0, &"cut_metal": -9.5, &"cut_cloth": -9.0,
	&"cut_stone": -9.0, &"cut_ice": -10.0, &"cut_resist": -5.0,
	&"guard_lift": -10.0, &"guard_break": -3.5, &"veil_open": -7.0, &"veil_fold": -11.0,
	&"mark_set": -11.0, &"cr_q_up": -5.0, &"cr_wave_hit": -5.0, &"cr_drop_hit": -6.0,
	&"cr_fall_end": -10.0, &"cr_bind": -7.5, &"hanui": -7.5,
	&"flag_broken": -5.5, &"chain_freed": -5.5, &"chain_healed": -5.5,
	&"mirage_left": -3.0, &"mirage_right": -3.0, &"stance_red": -6.0, &"stance_blue": -6.0,
	&"swing_0": -10.5, &"swing_1": -10.0, &"swing_2": -9.0,
	&"q_note": -7.0, &"q_last": -7.0, &"cr_full": -8.0, &"cr_ready": -5.0,
	&"parry": -1.5, &"guard_ready": -12.0, &"bell": -5.0, &"blade_end": -8.5, &"kill": -7.0,
	&"spike_warn": -14.0, &"fall_warn": -11.0,
	&"hit_0": -4.5, &"hit_1": -4.0, &"hit_heavy": -2.5,
	&"q": -8.0, &"shatter": -9.0, &"shift": -6.0, &"shift_mark": -8.0,
	&"brand_cast": -4.0, &"brand_burst": -2.0, &"stance": -9.0, &"counter": -3.0,
	&"moon_impact": -3.0, &"moon_release": 0.0, &"awake_end": -5.0,
	&"jump": -14.0, &"double_jump": -10.0, &"dash": -9.0, &"hurt": -3.0,
	&"enemy_shoot": -8.0, &"enemy_slash": -9.0,
	&"cr_swing_0": -10.0, &"cr_swing_1": -9.0, &"cr_hit": -4.0, &"cr_apply": -13.0, &"cr_burst": -3.0,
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
var _voices: Array[Voice] = []
var _variation := RandomNumberGenerator.new()
var _last_msec: Dictionary = {}
var _calls: int = 0
var _played: int = 0
var _stolen: int = 0
var _ducked: int = 0
var _last_played: StringName
var _last_missed: StringName
var _peak_db: float = -200.0
var _at_ceiling: bool = false
var _limiting: int = 0


func _ready() -> void:
	_streams = SfxBank.open()
	AudioBuses.ensure()
	set_process(false)
	for i in VOICES:
		var voice := Voice.new()
		voice.bus = AudioBuses.SFX
		add_child(voice)
		_voices.append(voice)


## 음계는 혈월 연속 사용 규칙에서 받고 여기서는 줄을 뜯고 누르는 방법만 고른다.
func q_string(index: int, pitch: float) -> void:
	play(Q_STRINGS[clampi(index, 0, Q_STRINGS.size() - 1)], pitch)


## 같은 칼로 벤 대상이 달라질 때 검격 본음은 유지하고 재질 꼬리만 얹는다.
func contact(surface: StringName, resisted: bool = false) -> void:
	var sound: StringName = &"cut_resist" if resisted else SURFACES.get(surface, &"cut_flesh")
	_play(sound, 1.0, 0.0, Layer.IMPACT if resisted else Layer.ACCENT)


func intent(kind: int) -> void:
	if INTENTS.has(kind):
		_play(INTENTS[kind], 1.0, -6.0, Layer.WARNING)


func boss_theme(id: StringName, phase: int) -> void:
	var key := StringName(("end_" if phase == 0 else "theme_") + String(id))
	if not _streams.has(key):
		play(&"boss_down" if phase == 0 else &"boss_roar")
		return
	var pitch: float = 1.0 if phase < 2 else (1.12246 if phase == 2 else 1.33484)
	_play(key, pitch, 4.0 if phase == 0 else 2.5, Layer.SIGNAL)


## 이름에 맞는 소리를 낸다. pitch는 1.0이 원래 높이, offset_db는 그 자리에서 더하는 크기다.
func play(sound: StringName, pitch: float = 1.0, offset_db: float = 0.0) -> void:
	var layer: Layer = Layer.SIGNAL if sound in CUES or sound in Q_STRINGS else LAYERS.get(sound, Layer.OTHER)
	_play(sound, pitch, offset_db, layer)


func _play(sound: StringName, pitch: float, offset_db: float, layer: Layer) -> void:
	_calls += 1
	if not _streams.has(sound):
		_last_missed = sound
		push_warning("없는 효과음: %s" % sound)
		return
	var now: int = Time.get_ticks_msec()
	var gap: int = REPEAT_GAP.get(sound, MIN_GAP_MSEC)
	if now - int(_last_msec.get(sound, -gap)) < gap:
		_last_missed = sound
		return
	var voice: Voice = _pick_voice(layer)
	if voice == null:
		_last_missed = sound
		return
	if voice.playing:
		_stolen += 1
		_last_missed = voice.key
	_played += 1
	_last_played = sound
	_last_msec[sound] = now
	voice.key = sound
	voice.restore_msec = 0
	voice.started_msec = now
	voice.layer = layer
	voice.stream = _streams[sound]
	voice.dry_db = MASTER_DB + float(LEVEL_DB.get(sound, -6.0)) + offset_db
	# Q의 음계와 중요한 신호는 정확한 높이를 유지하고 효과음 난수는 전투의 난수와 분리한다.
	voice.pitch_scale = pitch
	if layer < Layer.SIGNAL:
		voice.pitch_scale *= _variation.randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
		voice.dry_db += _variation.randf_range(-LEVEL_JITTER_DB, LEVEL_JITTER_DB)
	voice.volume_db = voice.dry_db
	if layer != Layer.OTHER:
		_mix_contact(voice)
	voice.play()


## 먼저 난 검풍과 뒤늦게 들어온 표식음 모두 처리한다. 원래 크기를 기준으로 한 번만 낮춘다.
## 오래 울리는 기술음만 경고와 접촉 순간에 낮췄다가 천천히 되살린다.
func _mix_contact(incoming: Voice) -> void:
	for other in _voices:
		if other == incoming or not other.playing or other.layer == Layer.OTHER:
			continue
		var front: Voice = incoming if incoming.layer >= other.layer else other
		var back: Voice = other if front == incoming else incoming
		var cut: float = 0.0
		var age := incoming.started_msec - other.started_msec
		if back.layer == Layer.BED and front.layer >= Layer.IMPACT:
			var hold := 260 if front.layer >= Layer.WARNING else (135 if front.layer == Layer.SIGNAL else 78)
			if incoming.started_msec >= front.started_msec + hold:
				continue
			cut = 10.0 if front.layer >= Layer.WARNING else (6.5 if front.layer == Layer.SIGNAL else 4.5)
			back.restore_msec = maxi(back.restore_msec, front.started_msec + hold)
			set_process(true)
		elif age > (SWING_WINDOW_MSEC if back.layer == Layer.AIR else CONTACT_WINDOW_MSEC):
			continue
		elif back.layer == Layer.AIR and front.layer >= Layer.IMPACT:
			cut = 6.0
		elif back.layer == Layer.ACCENT and front.layer >= Layer.ACCENT:
			cut = 1.5 if front.layer == Layer.IMPACT else 3.0
		elif back.layer == Layer.IMPACT and front.layer >= Layer.IMPACT:
			cut = 3.0 if front.layer == Layer.BURST else 2.0
		elif front.layer >= Layer.WARNING and back.layer < Layer.WARNING:
			cut = 3.5 if front.layer == Layer.DANGER else 1.8
		if cut > 0.0 and back.volume_db > back.dry_db - cut:
			back.volume_db = back.dry_db - cut
			_ducked += 1


func _process(_delta: float) -> void:
	_restore_beds(Time.get_ticks_msec())


func _restore_beds(now: int) -> void:
	var pending := false
	for voice in _voices:
		if voice.restore_msec <= 0 or not voice.playing:
			continue
		if now > voice.restore_msec:
			var gain := BED_RELEASE_DB_PER_SEC * float(now - voice.restore_msec) * 0.001
			voice.volume_db = minf(voice.volume_db + gain, voice.dry_db)
			voice.restore_msec = 0 if is_equal_approx(voice.volume_db, voice.dry_db) else now
		pending = pending or voice.restore_msec > 0
	set_process(pending)


func stop_art() -> void:
	for voice in _voices:
		if voice.layer != Layer.OTHER:
			voice.stop()
			voice.restore_msec = 0
			_last_msec.erase(voice.key)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		stop_art()


## 디버그를 볼 때만 버스 미터를 읽는다. limiting은 출력이 천장에 접근한 횟수로 실제 감쇄량이 아니다.
func stats() -> Dictionary:
	var active := 0
	var sustained := 0
	for voice in _voices:
		if voice.playing:
			active += 1
			if voice.layer == Layer.BED:
				sustained += 1
	var db := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0))
	_peak_db = maxf(db, _peak_db)
	var full := db >= AudioBuses.CEILING_DB - 0.1
	if full and not _at_ceiling:
		_limiting += 1
	_at_ceiling = full
	return {"calls": _calls, "played": _played, "dropped": _calls - _played, "stolen": _stolen,
		"ducked": _ducked, "active": active, "long": sustained, "peak_db": _peak_db, "limiting": _limiting,
		"last": _last_played, "missed": _last_missed}


## 빈 목소리가 없으면 우선순위가 가장 낮고 오래된 것을 쓴다.
func _pick_voice(layer: Layer) -> Voice:
	var oldest: Voice = null
	for voice in _voices:
		if not voice.playing:
			return voice
		if voice.layer > layer:
			continue
		if oldest == null or voice.layer < oldest.layer or (voice.layer == oldest.layer and voice.started_msec < oldest.started_msec):
			oldest = voice
	return oldest
