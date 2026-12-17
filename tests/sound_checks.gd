extends Node
## 게임의 실제 뱅크에서 첫 접촉·잔향과 동시 재생을 검사한다.

var _failures: int = 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		push_error("전투음 검사 실패 · %s" % message)


func _peak(wav: AudioStreamWAV, start: float, end: float) -> float:
	var data: PackedByteArray = wav.data
	var peak: int = 0
	for i in range(int(start * wav.mix_rate), mini(int(end * wav.mix_rate), data.size() >> 1)):
		peak = maxi(peak, absi(data.decode_s16(2 * i)))
	return float(peak) / 32768.0


func run() -> int:
	var required := Sfx.LEVEL_DB.keys() + Sfx.INTENTS.values() + Sfx.SURFACES.values() + Sfx.Q_STRINGS
	for boss in [&"hanbaek", &"sorang", &"cheongyeon", &"yeommu", &"mukseol", &"cheongwan", &"cheongong"]:
		required.append(StringName("theme_" + String(boss)))
		required.append(StringName("end_" + String(boss)))
	for key in required:
		_check(Sfx._streams.has(key), "빠진 음원 %s" % key)
	if OS.has_feature("editor"):
		var saved := ResourceLoader.load(SfxBank.PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as SfxBank
		_check(saved != null and not saved._is_stale(), "내보낼 뱅크와 합성 코드의 지문")
		if saved:
			for key in Sfx._streams:
				var wav := Sfx._streams[key] as AudioStreamWAV
				_check(saved.streams.has(key) and saved.streams[key].data == wav.data, "캐시와 배포본 불일치 %s" % key)
	if _failures:
		return _failures
	var used := {}
	for key in required:
		var wav := Sfx._streams[key] as AudioStreamWAV
		var fingerprint := hash(wav.data)
		_check(not used.has(fingerprint) or used[fingerprint] == key, "서로 다른 효과에 같은 샘플 %s" % key)
		used[fingerprint] = key
		_check(wav.mix_rate == SfxSynth.RATE and wav.format == AudioStreamWAV.FORMAT_16_BITS, "소리 포맷 %s" % key)
	for key in [&"hit_0", &"hit_1", &"hit_heavy", &"parry", &"cr_hit", &"cr_burst", &"brand_burst", &"cr_drop_hit", &"cr_wave_hit", &"cut_resist"]:
		var wav := Sfx._streams[key] as AudioStreamWAV
		_check(_peak(wav, 0.0, 0.010) > 0.4, "접촉이 늦음 %s" % key)
	_check(_peak(Sfx._streams[&"parry"], 0.24, 0.38) > 0.02, "막기 잔향")
	_check(_peak(Sfx._streams[&"blade_end"], 0.0, 0.010) == 0.0, "막타 북이 검격을 덮음")
	_check((Sfx._streams[&"cr_drop_hit"] as AudioStreamWAV).get_length() < 0.1, "다단 접촉 잔향 겹침")
	_test_stereo()
	# 실게임에서 직전에 난 소리와 관계없이 같은 시점에 여러 대상이 맞는 상황을 재현한다.
	var mixer := preload("res://autoload/sfx.gd").new()
	add_child(mixer)
	mixer.play(&"swing_0")
	mixer.play(&"hit_0")
	mixer.play(&"kill")
	mixer.play(&"kill")
	mixer.play(&"parry")
	mixer.play(&"cr_apply")
	mixer.play(&"q_note", 1.25)
	var voices := mixer._voices
	_check(is_equal_approx(voices[0].volume_db, voices[0].dry_db - 6.0), "검풍 감쇠 중첩")
	_check(voices[3].stream == mixer._streams[&"parry"], "동시 처치음 중복")
	_check(voices[4].volume_db < voices[4].dry_db, "표식음 후행 시 감쇠")
	_check(is_equal_approx(voices[5].pitch_scale, 1.25), "Q 음계 유지")
	var stats := mixer.stats()
	_check(stats.calls == 7 and stats.played == 6 and stats.dropped == 1, "호출·생략 기록")
	mixer.stop_art()
	for i in Sfx.Q_STRINGS.size():
		var pitch := pow(2.0, float([0, 2, 4, 7, 9, 12, 14][i]) / 12.0)
		mixer.q_string(i, pitch)
		_check(voices[i].stream == mixer._streams[Sfx.Q_STRINGS[i]] and is_equal_approx(voices[i].pitch_scale, pitch), "Q 음색 및 음계 %s" % i)
	mixer.stop_art()
	mixer.play(&"cr_fall")
	mixer.play(&"cr_drop_hit")
	_check(voices[0].volume_db < voices[0].dry_db, "폭포 지속음이 접촉을 가림")
	mixer.play(&"warn_red")
	_check(voices[0].volume_db <= voices[0].dry_db - 9.9, "붕괴 경고 우선")
	mixer._restore_beds(voices[0].restore_msec + 400)
	_check(is_equal_approx(voices[0].volume_db, voices[0].dry_db) and not mixer.is_processing(), "지속음 복귀")
	for kind in Sfx.INTENTS:
		mixer.intent(kind)
	mixer.contact(&"paper")
	stats = mixer.stats()
	_check(voices[2].key == &"warn_red" and voices[2].playing, "다중 공격 때 위험 경고 유실")
	_check(stats.stolen > 0 and stats.active == Sfx.VOICES and stats.missed == &"cut_paper", "혼잡 시 음원 상한")
	mixer.stop_art()
	_check(mixer.stats().active == 0, "방 이동 후 잔음")
	mixer.contact(&"spirit")
	mixer.contact(&"metal", true)
	mixer.boss_theme(&"sorang", 2)
	mixer.boss_theme(&"sorang", 0)
	_check(voices[0].key == &"cut_mist" and voices[1].key == &"cut_resist", "영체와 무효 타격")
	_check(voices[2].key == &"theme_sorang" and voices[3].key == &"end_sorang", "보스 전환 및 처치")
	mixer.stop_art()
	mixer.queue_free()
	return _failures


func _test_stereo() -> void:
	for key in [&"mirage_left", &"mirage_right"]:
		var wav := Sfx._streams[key] as AudioStreamWAV
		var samples := wav.data
		var near := 0
		var far := 0
		var source := 0 if key == &"mirage_left" else 2
		for i in range(0, samples.size(), 4):
			near += absi(samples.decode_s16(i + source))
			far += absi(samples.decode_s16(i + 2 - source))
		_check(wav.stereo and near > 3 * far and far > 0, "소랑 본체 방향과 반대 채널 보존 %s" % key)
