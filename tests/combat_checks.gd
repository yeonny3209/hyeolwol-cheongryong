extends Node2D
## godot --headless --path . --fixed-fps 60 res://tests/combat_checks.tscn
## 슬롯 선택 화면을 거치지 않는다. 실험은 항상 별도 폴더와 빈 진행 상태에서 한다.

const SUITES := ["impact_checks", "concept_checks", "encounter_checks", "motion_checks", "reaction_checks", "sound_checks", "contact_checks",
	"health_checks", "health_hud_checks", "shop_checks", "opponent_checks"]
const TEST_DIR := "user://_test/combat"
const PLAYER: PackedScene = preload("res://characters/player.tscn")
const DUMMY: PackedScene = preload("res://enemies/training_dummy.tscn")
const STEP := 1.0 / 60.0

var _failed: int = 0
var _checks: int = 0
var _stops: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))
	SaveManager.directory = TEST_DIR
	Settings.directory = TEST_DIR
	Settings.assist = false
	Settings.combat_debug = Settings.CombatDebugMode.OFF
	_run.call_deferred()


func _run() -> void:
	await _input_checks()
	await _player_checks()
	print("PLAYER_CHECKS count=%d failures=%d" % [_checks, _failed])
	for suite: String in SUITES:
		var script := load("res://tests/%s.gd" % suite) as Script
		if script == null or not script.can_instantiate():
			_check(false, suite)
			continue
		var test: Node = script.new()
		add_child(test)
		var errors: int = await test.run()
		print("%s failures=%d" % [suite, errors])
		_failed += errors
		test.queue_free()
		await get_tree().process_frame
	await _room_checks()
	# 배속 실행으로 연속 생성한 방의 소리를 모두 멈추고 오디오 서버에 반환한다.
	Music.stop(0.0)
	Ambience.stop(0.0)
	for voice in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		voice.stop()
	for voice in get_tree().root.find_children("*", "AudioStreamPlayer2D", true, false):
		voice.stop()
	for i in 4:
		await get_tree().process_frame
		OS.delay_msec(12)
	print("COMBAT_CHECKS failures=%d" % _failed)
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error(detail)


func _count_stops(active: bool) -> void:
	if active:
		_stops += 1


func _input_checks() -> void:
	# 상태를 직접 바꾸지 않고 물리 프레임에 전달된 입력으로 막기 해제를 검증한다.
	GameState.concept = GameState.CONCEPT_HYEOLWOL
	var host := Node2D.new()
	add_child(host)
	var floor_block := TestBlock.new()
	floor_block.position = Vector2(0.0, 250.0)
	floor_block.size = Vector2(640.0, 40.0)
	floor_block.collision_layer = 4
	host.add_child(floor_block)
	var expected := {&"attack": Player.State.ATTACK, &"jump": Player.State.AIR, &"dash": Player.State.DASH}
	for action: StringName in expected:
		var p := PLAYER.instantiate() as Player
		p.position = Vector2(200.0, 250.0)
		host.add_child(p)
		await get_tree().physics_frame
		await get_tree().physics_frame
		# action_press는 입력을 다음 물리 틱에 보낸다. 그 틱의 처리가 끝난 뒤 상태를 읽는다.
		await get_tree().process_frame
		Input.action_press(&"guard")
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(p.state == Player.State.GUARD, "누른 막기 · " + String(action))
		await get_tree().process_frame
		Input.action_press(action)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(p.state == expected[action] and p.guard_cooldown_fraction() > 0.0, "막기에서 즉시 전환 · " + String(action))
		Input.action_release(action)
		Input.action_release(&"guard")
		p.queue_free()
		await get_tree().process_frame
	host.queue_free()
	await get_tree().process_frame
	Settings.combat_debug = Settings.CombatDebugMode.TIMING
	Settings.save_file()
	Settings.combat_debug = Settings.CombatDebugMode.OFF
	Settings.load_file()
	_check(Settings.combat_debug == Settings.CombatDebugMode.TIMING, "전투 디버그 설정 복원")
	Settings.combat_debug = Settings.CombatDebugMode.OFF
	Settings.save_file()


func _player_checks() -> void:
	var host := Node2D.new()
	add_child(host)
	GameState.concept = GameState.CONCEPT_HYEOLWOL
	var floor_block := TestBlock.new()
	floor_block.position = Vector2(0.0, 250.0)
	floor_block.size = Vector2(640.0, 40.0)
	floor_block.collision_layer = 4
	host.add_child(floor_block)
	var p := PLAYER.instantiate() as Player
	p.position = Vector2(200.0, 250.0)
	host.add_child(p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(p.is_on_floor(), "시험용 바닥")
	_check(not p.has_node("CombatDebug"), "기본은 디버그 끔")
	Settings.combat_debug = Settings.CombatDebugMode.ALL
	Settings.changed.emit()
	var debug := p.get_node("CombatDebug")
	_check(debug != null, "전투 디버그 켜기")
	# 공격 도중 너무 일찍 누른 후속타가 판정 끝까지 무한히 살아 있지 않아야 한다.
	p._start_attack()
	p._attack_buffer_left = p.tuning.INPUT_BUFFER_TIME
	p._update_combo_timers(p.tuning.INPUT_BUFFER_TIME + STEP)
	p._finish_attack_step()
	_check(p.state != Player.State.ATTACK, "만료된 후속타")
	p._start_attack()
	p._attack_buffer_left = p.tuning.INPUT_BUFFER_TIME
	p._finish_attack_step()
	_check(p.state == Player.State.ATTACK and p.attack_index() == 2, "유효한 후속타")
	p._dash_buffer_left = p.tuning.INPUT_BUFFER_TIME
	_check(not p._can_start_dash() and p.is_skill_locked(), "판정 전 취소 금지")
	p._attack_hit_done = true
	_check(p._can_start_dash() and not p.is_skill_locked(), "판정 뒤 대시와 스킬")
	p._dash_buffer_left = 0.0
	p._jump_buffer_left = p.tuning.INPUT_BUFFER_TIME
	await get_tree().physics_frame
	_check(p.state == Player.State.AIR and p.velocity.y < 0.0, "점프로 뒤 경직 끊기")
	p.position.y = 250.0
	p.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	var target := DUMMY.instantiate() as Enemy
	target.position = p.position + Vector2.LEFT * 120.0
	host.add_child(target)
	target.mark.add(2, p.tuning.HW_MARK_MAX)
	var hp: float = target.hp
	GameState.hit_stop_changed.connect(_count_stops)
	p._start_guard()
	_check(not p.take_hit(target, p.tuning.ENEMY_ATTACK_DAMAGE, false, target.global_position), "후방 발사자 반격")
	_check(is_equal_approx(hp - target.hp, p.tuning.BASE_DAMAGE * p.tuning.PARRY_DAMAGE_MULT), "반격 피해")
	_check(target.mark.count == 2 and not target.debuff.active, "반격 자원 불변")
	_check(is_equal_approx(p.invulnerable_left, p.tuning.PARRY_INVULN), "반격 무적")
	GameState.hit_stop(p.tuning.HIT_STOP_TIME)
	_check(_stops == 1, "동시 정지 중복 금지")
	_check(is_equal_approx(float(debug.get("_total")), hp - target.hp), "실효 피해 표시")
	p._end_guard()
	_check(p.guard_cooldown_fraction() == 0.0, "성공 뒤 대기 없음")
	p._start_guard()
	p._end_guard()
	_check(is_equal_approx(p.guard_cooldown_fraction(), 1.0), "빈 막기 대기")
	p._update_timers(p.tuning.GUARD_COOLDOWN)
	_check(p.guard_cooldown_fraction() == 0.0, "막기 대기 해제")
	# 놓은 막기 입력은 남은 버퍼로 뒤늦게 다시 켜지지 않는다.
	p._guard_buffer_left = p.tuning.INPUT_BUFFER_TIME
	p._buffer_inputs()
	_check(not p._can_start_guard(), "놓은 막기의 자동 발동 금지")
	p._start_guard()
	_check(p.take_hit(target, p.tuning.ENEMY_ATTACK_DAMAGE, true), "적색 경고 막기 불가")
	_check(not p.take_hit(target) and p.health == p.max_health - 8, "연속 피격 무효")
	p.enter_skill(p.position, p.facing, p.tuning.HW_Q_RECOVERY_TIME, p.tuning.HW_Q_INVULN_TIME)
	_check(p.invulnerable_left == p.tuning.PLAYER_HIT_INVULN, "이동이 피격 무적을 줄이지 않음")
	for i in roundi(p.tuning.HW_Q_RECOVERY_TIME / STEP):
		p._process_skill(STEP)
	_check(not p.is_skill_locked(), "Q 후딜 끝")
	for mode in [Settings.CombatDebugMode.SHAPES, Settings.CombatDebugMode.TIMING, Settings.CombatDebugMode.DAMAGE, Settings.CombatDebugMode.ALL]:
		Settings.combat_debug = mode
		Settings.changed.emit()
		await get_tree().process_frame
	Settings.combat_debug = Settings.CombatDebugMode.OFF
	Settings.changed.emit()
	_check(not p.has_node("CombatDebug"), "디버그 제거")
	GameState.hit_stop_changed.disconnect(_count_stops)
	host.queue_free()
	await get_tree().process_frame


func _room_checks() -> void:
	# 모든 진행 방의 씬 참조를 확인한 뒤 각 보스방을 실제로 트리에 붙인다.
	SaveManager.data = null
	Settings.combat_debug = Settings.CombatDebugMode.ALL
	var count: int = 0
	for zone in range(GameState.FINAL_ZONE + 1):
		var dir := "res://rooms/zone_%d" % zone
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".tscn"):
				continue
			var packed := load(dir.path_join(file)) as PackedScene
			_check(packed != null, file)
			count += 1
	_check(count == 63, "프롤로그와 본편 방 %d개" % count)
	for concept in [GameState.CONCEPT_HYEOLWOL, GameState.CONCEPT_CHEONGRYONG]:
		GameState.concept = concept
		for key: String in ["1_09", "2_09", "3_09", "4_09", "5_09", "6_08", "6_10"]:
			var path := "res://rooms/zone_%s/z%s.tscn" % [key.left(1), key]
			var room := (load(path) as PackedScene).instantiate() as Room
			add_child(room)
			await get_tree().physics_frame
			await get_tree().process_frame
			_check(room.player != null and room.player.has_node("CombatDebug"), path)
			await _boss_checks(room)
			room.queue_free()
			await get_tree().process_frame
	print("ROOM_CHECKS rooms=%d boss_rooms=7 concepts=2 phases=30" % count)


func _boss_checks(room: Room) -> void:
	# 전투 시작 신호로 장치를 만든 뒤 각 체력 경계를 강제로 넘겨 전환 상태를 검사한다.
	var boss := room.get_node("Boss") as Boss
	var data := boss.boss_data()
	var player := room.player
	boss.start_fight()
	await get_tree().process_frame
	_check(boss.stage == 1 and boss.fighting and not boss.moves.is_empty(), data.display_name + " 전투 시작")
	var target: Enemy = boss
	match boss.mechanic():
		BossData.CLONES:
			for move in boss.moves:
				if move.kind == MonsterMove.Kind.MIRAGE:
					boss._move = move
					boss._do_mirage()
					break
			_check(boss.has_mirage(), "소랑 안개 분신")
			boss.take_damage(1.0, player)
			_check(not boss.has_mirage(), "진짜 소랑을 맞히면 분신 해제")
		BossData.WHIRLPOOL:
			_check(boss.opening_cue() == boss.eye(), "청연 머리 신호")
		BossData.FLAG:
			boss.take_damage(boss.max_hp, player)
			_check(boss._flag_guards() and boss.hp == boss.max_hp, "염무 본체 방어")
			target = boss._flag
		BossData.STANCE:
			boss._switch_stance(2)
			_check(boss.moves == data.alt_moves, "묵설 청룡 자세")
		BossData.CHAINS:
			_check(boss._chains.size() == Boss.CHAIN_SPOTS.size(), "천관 사슬 수")
			for i in boss.tuning.BOSS_CHAIN_HITS:
				boss._chains[0].take_damage(1.0, player)
			var cut: bool = GameState.concept == GameState.CONCEPT_HYEOLWOL
			_check(boss.exposed() and (boss._kneel_left > 0.0) == cut, "천관 사슬과 취약")
			await get_tree().process_frame
	var before := target.hp
	target.take_burst(target.max_hp, player)
	_check(is_equal_approx(before - target.hp, target.max_hp * boss.tuning.BOSS_BURST_CAP), data.display_name + " 폭발 상한")
	target.hp = target.max_hp * data.phase2_ratio * 0.99
	boss.check_stages()
	_check(boss.stage == 2 and boss.moves == data.phase2_moves, data.display_name + " 2단계")
	await get_tree().process_frame
	if boss.mechanic() == BossData.SKY:
		_check(room.has_node("MasterHolding"), "천공 2단계 설송")
		boss._sky_floor = player.global_position.y
		boss.position.y = boss._sky_floor - boss._hover_height() - 40.0
		boss._recover(STEP)
		_check(boss._drive.y > 0.0 and boss._drive.y <= boss.data.chase_speed, "천공이 회수 중 2단계 고도로 복귀")
		target.hp = target.max_hp * data.phase3_ratio * 0.99
		boss.check_stages()
		_check(boss.stage == 3 and boss.moves == data.phase3_moves, "천공 3단계")
		await get_tree().process_frame
