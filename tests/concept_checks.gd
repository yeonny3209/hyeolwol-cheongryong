extends Node
## 자체 수련 장면에서 표식, 초기화 경계와 조준 예고를 확인한다. 저장 파일을 읽거나 쓰지 않는다.

const PLAYER: PackedScene = preload("res://characters/player.tscn")
const DUMMY: PackedScene = preload("res://enemies/training_dummy.tscn")

var _failures: int = 0
var _resets: Array[StringName] = []


func _check(valid: bool, detail: String) -> void:
	if not valid:
		push_error("컨셉 검사 실패 · %s" % detail)
		_failures += 1


func _record(skill: StringName) -> void:
	_resets.append(skill)


func run() -> int:
	await _selection_screen()
	var previous: StringName = GameState.concept
	var practice: bool = GameState.practice
	var pad: bool = InputRouter.using_pad
	GameState.practice = true
	InputRouter.using_pad = true
	GameState.cooldown_reset.connect(_record)
	await _blood_moon()
	await _brand_timing()
	await _azure()
	await _water_contacts()
	GameState.cooldown_reset.disconnect(_record)
	GameState.concept = previous
	GameState.practice = practice
	InputRouter.using_pad = pad
	return _failures


## 선택 화면의 두 초상화도 전투 캐릭터의 그리기 함수를 상속한다.
func _selection_screen() -> void:
	var scene := load("res://ui/concept_select/concept_select.tscn") as PackedScene
	var view := scene.instantiate()
	add_child(view)
	await get_tree().process_frame
	_check(view.find_children("*", "SubViewport", false, false).size() == 2, "혈월·청룡 선택 화면")
	view.queue_free()
	await get_tree().process_frame


func _spawn(arena: Node2D, concept: StringName) -> Player:
	GameState.concept = concept
	var hero := PLAYER.instantiate() as Player
	hero.position = Vector2(140, 170)
	arena.add_child(hero)
	hero.set_physics_process(false)
	hero.concept.set_physics_process(false)
	return hero


func _dummy(arena: Node2D, at: Vector2) -> Enemy:
	var target := DUMMY.instantiate() as Enemy
	target.position = at
	arena.add_child(target)
	target.set_physics_process(false)
	return target


func _blood_moon() -> void:
	var arena := Node2D.new()
	add_child(arena)
	var hero: Player = _spawn(arena, GameState.CONCEPT_HYEOLWOL)
	var hw := hero.concept as HyeolwolConcept
	var target: Enemy = _dummy(arena, hero.position + Vector2.RIGHT * hero.tuning.AIM_PAD_FORWARD)
	var other: Enemy = _dummy(arena, target.position + Vector2.RIGHT * hero.tuning.HW_SHIFT_MARK_RADIUS)
	await get_tree().physics_frame
	target.mark.add(1, hw.mark_max())
	other.mark.add(1, hw.mark_max())
	hw._update_preview(1.0)
	_check(hw._preview._target == target.position + Vector2(0, ConceptBase.BODY_CENTER_Y), "중립 패드 Q의 첫 적")
	_check(hw._brand_target() == target, "중립 패드 G의 가상 커서")
	_check(hw._preview._arrival == hero.position + Vector2.RIGHT * hero.tuning.HW_SHIFT_DISTANCE, "Shift 미리보기")
	hero.enter_skill(hero.position, hero.facing, hero.tuning.HW_Q_RECOVERY_TIME, hero.tuning.HW_Q_INVULN_TIME)
	hw._buffers[HyeolwolConcept.SKILL_G] = hero.tuning.INPUT_BUFFER_TIME
	hw._physics_process(0.0)
	_check(hw.buffered_skills().has(HyeolwolConcept.SKILL_G) and target.mark.count == 1, "후딜 중 낙인 선입력 대기")
	hw._update_buffers(hero.tuning.INPUT_BUFFER_TIME)
	_check(hw.buffered_skills().is_empty(), "낙인 선입력 만료")
	hero._process_skill(hero.tuning.HW_Q_RECOVERY_TIME)
	_resets.clear()
	hw._cast_moon_burst()
	_check(_resets == [&"skill_q"] and target.mark.count + other.mark.count == 0, "R 다중 표식은 Q 한 번 초기화")
	_check(hw.mark_max() == hero.tuning.HW_MARK_MAX_AWAKE, "각성 중 표식 최대")
	target.mark.add(hw.mark_max(), hw.mark_max())
	for i in hw.mark_max():
		var plan: Dictionary = hw._pick_q_plan()
		if plan.is_empty():
			_check(false, "표식이 있는 적이 화면에서 사라짐")
			break
		_check(hw._try_red_move() and hero.position == plan["arrival"], "Q 계획과 도착 일치")
		_check(hw._q_chain == i + 1 and hw._q_cooldown_left == 0.0, "실제 소모만 Q 연속 횟수에 반영")
	_check(target.mark.count == 0, "각성 마지막 표식")
	_check(hw._try_red_move() and hw._q_chain == 0 and hw._q_cooldown_left > 0.0, "무표식 Q는 쿨 시작")
	other.mark.add(hw.mark_max(), hw.mark_max())
	_resets.clear()
	hw._end_awakening()
	_check(other.mark.count == hero.tuning.HW_MARK_MAX and _resets.is_empty(), "각성 종료의 절단은 터뜨림이 아님")
	target.mark.add(1, hw.mark_max())
	target.hp = hero.tuning.BASE_DAMAGE * hero.tuning.HW_MARK_BONUS_MULT * 0.5
	var lost: Array[float] = []
	var record := func(enemy: Node2D, _attempted: float, applied: float) -> void:
		if enemy == target:
			lost.append(applied)
	GameState.combat_damage.connect(record)
	var before := target.hp
	var contacts := hero.contact_fx.contacts
	hw._q_cooldown_left = 0.0
	_check(hw._try_red_move() and target.is_dead and hw._q_cooldown_left == 0.0, "처치와 겹쳐도 표식 Q 초기화")
	GameState.combat_damage.disconnect(record)
	_check(lost == [before] and hero.contact_fx.contacts == contacts + 1, "표식 E가 먼저 처치하면 본 피해·접점을 중복시키지 않음")
	arena.queue_free()
	await get_tree().process_frame


func _brand_timing() -> void:
	var arena := Node2D.new()
	add_child(arena)
	var hero: Player = _spawn(arena, GameState.CONCEPT_HYEOLWOL)
	var hw := hero.concept as HyeolwolConcept
	var target := _dummy(arena, hero.position + Vector2.RIGHT * hero.tuning.AIM_PAD_FORWARD)
	await get_tree().physics_frame
	_check(hw._try_brand() and target.hp == target.max_hp, "낙인 부여는 직접 피해가 아님")
	hw._cast_moon_burst()
	var after_r := target.hp
	_check(after_r < target.max_hp and target.mark.count == 0, "낙인 선소모")
	target.mark.add(1, hw.mark_max())
	await get_tree().create_timer(hero.tuning.HW_G_DELAY + 0.04, false).timeout
	var tick := hero.tuning.BASE_DAMAGE * (hero.tuning.HW_G_BURST_MULT + hero.tuning.HW_MARK_BONUS_MULT)
	_check(is_equal_approx(after_r - target.hp, tick) and target.mark.count == 0, "G는 폭발 직전 한 칸만 합산")
	hw._g_cooldown_left = 0.0
	_check(hw._try_brand(), "두 번째 낙인")
	var old_hp := target.hp
	hero.change_concept(GameState.CONCEPT_CHEONGRYONG)
	hero.concept.set_physics_process(false)
	await get_tree().create_timer(hero.tuning.HW_G_DELAY + 0.04, false).timeout
	_check(target.hp == old_hp and get_tree().get_nodes_in_group(BrandSeal.GROUP).is_empty(), "비급 전환 시 예약 해제")
	hero.change_concept(GameState.CONCEPT_HYEOLWOL)
	hw = hero.concept as HyeolwolConcept
	hw.set_physics_process(false)
	_check(hw._try_brand(), "소멸 대상의 낙인")
	target.queue_free()
	await get_tree().create_timer(hero.tuning.HW_G_DELAY + 0.04, false).timeout
	_check(hero.contact_fx.contacts == 0, "사라진 대상에서 폭발 없음")
	arena.queue_free()
	await get_tree().process_frame


func _azure() -> void:
	var arena := Node2D.new()
	add_child(arena)
	var hero: Player = _spawn(arena, GameState.CONCEPT_CHEONGRYONG)
	var cr := hero.concept as CheongryongConcept
	await get_tree().physics_frame
	cr._update_preview(1.0)
	_check(cr._preview._pool == cr._waterfall_center(), "폭포 원 미리보기")
	cr._buffers[CheongryongConcept.SKILL_R] = hero.tuning.INPUT_BUFFER_TIME
	cr._try_cast(CheongryongConcept.SKILL_R)
	_check(cr.gauge.count == 1 and cr._dragon_qi.qi == 0, "일반 R은 용의 기운을 주지 않음")
	cr._update_awakening(hero.tuning.CR_R_AWAKE_TIME)
	cr._cooldowns[CheongryongConcept.SKILL_R] = 0.0
	_resets.clear()
	cr.gauge.gain(hero.tuning.CR_CHEONGGI_MAX)
	_check(_resets.is_empty() and cr._dragon_qi.qi == 0, "만충만으로 초기화 금지")
	cr._buffers[CheongryongConcept.SKILL_R] = hero.tuning.INPUT_BUFFER_TIME
	cr._try_cast(CheongryongConcept.SKILL_R)
	_check(_resets == CheongryongConcept.RESETTABLE and cr._cooldowns[CheongryongConcept.SKILL_R] > 0.0, "만충 R은 자신 제외 한 번씩만 초기화")
	_check(cr.gauge.count == 0 and cr._dragon_qi.qi == 1, "만충 R에서 패시브 몫만 적립")
	for i in range(1, hero.tuning.CR_DRAGON_QI_NEEDED):
		cr.gauge.gain(hero.tuning.CR_CHEONGGI_MAX)
		GameState.skill_used.emit(CheongryongConcept.SKILL_Q)
	cr._buffers[CheongryongConcept.TRANSFORM] = hero.tuning.INPUT_BUFFER_TIME
	cr._try_transform()
	_check(cr.is_dragon() and cr.is_awake(), "T와 R 중첩")
	cr.gauge.gain(1)
	cr._update_awakening(hero.tuning.CR_R_AWAKE_TIME)
	_check(cr.is_dragon() and not cr.is_awake(), "각성 종료 뒤 용 상태 유지")
	cr._dragon_qi.tick(hero.tuning.CR_DRAGON_FORM_TIME)
	_check(cr.gauge.count == 1 and cr._dragon_qi.qi == 0, "용 종료 시 청기 유지")
	arena.queue_free()
	await get_tree().process_frame


func _water_contacts() -> void:
	var arena := Node2D.new()
	add_child(arena)
	var hero := _spawn(arena, GameState.CONCEPT_CHEONGRYONG)
	var cr := hero.concept as CheongryongConcept
	var pos := hero.position + Vector2.RIGHT * hero.tuning.AIM_PAD_FORWARD
	var target := _dummy(arena, pos)
	var second := _dummy(arena, pos + Vector2.RIGHT * 60.0)
	var hud := SkillCooldownHud.new()
	hud.player_path = NodePath("../" + String(hero.name))
	arena.add_child(hud)
	await get_tree().physics_frame
	for concept: StringName in [GameState.CONCEPT_HYEOLWOL, GameState.CONCEPT_CHEONGRYONG]:
		for key: String in ["Q", "F", "G", "Shift", "R"]:
			hud._batch.clear()
			hud._draw_seal(Vector2.ZERO, key, ConceptLook.of(concept))
			_check(hud._batch.indices.size() > 0, "준비 문양 %s %s" % [concept, key])
	cr._buffers[cr.SKILL_Q] = hero.tuning.INPUT_BUFFER_TIME
	hud._process(0.0)
	_check(hud._queued({"label": "Q"}) and not hud._queued({"label": "R"}), "대기 중인 입력만 금색 테")
	cr._try_cast(cr.SKILL_Q)
	_check(target.hp < target.max_hp and second.hp == second.max_hp and hero.contact_fx.contacts == 1, "청룡 Q 첫 적만 적중")
	_check(is_equal_approx(hero.contact_fx._marks.back().point.x, pos.x - 12.0), "청룡 Q의 끝은 허수아비 앞면")
	cr._cast_awakening()
	_check(hud._reset_glow.keys() == [cr.SKILL_Q], "실제 대기하던 칸만 초기화 효과")
	var before := target.hp
	cr._cast_wave()
	var wave := get_tree().get_first_node_in_group(CheongryongFx.LINGER_GROUP) as WaterWave
	for obj in get_tree().get_nodes_in_group(CheongryongFx.LINGER_GROUP):
		if obj is WaterWave:
			wave = obj
	_check(wave != null and before == target.hp, "F는 이동 전 접촉 없음")
	if wave != null:
		wave.set_physics_process(false)
		wave._physics_process(0.05)
		_check(before == target.hp, "F의 앞선보다 빠른 접촉 금지")
		wave._physics_process(0.25)
		_check(target.hp < before and target.debuff.active and second.hp == second.max_hp, "일반 F는 첫 대상에서 사라짐")
	cr._cast_waterfall()
	var fall: Waterfall
	for obj in get_tree().get_nodes_in_group(CheongryongFx.LINGER_GROUP):
		if obj is Waterfall:
			fall = obj
	_check(fall != null, "폭포 인스턴스")
	if fall != null:
		fall.set_physics_process(false)
		var contacts := hero.contact_fx.contacts
		cr._update_awakening(hero.tuning.CR_R_AWAKE_TIME)
		fall._physics_process(hero.tuning.CR_SHIFT_WARNING * 0.9)
		_check(fall._ticks_done == 0 and hero.contact_fx.contacts == contacts, "폭포 예고 중 피해 없음")
		fall._physics_process(hero.tuning.CR_SHIFT_WARNING * 0.1)
		_check(fall._ticks_done == 1 and not target.debuff.active and cr._azure_qi.burst_enhanced, "폭포 첫 틱은 발동 당시의 각성 보존")
		fall._physics_process(hero.tuning.CR_SHIFT_TICK * hero.tuning.CR_SHIFT_TICK_COUNT)
		_check(hero.contact_fx.contacts - contacts == hero.tuning.CR_SHIFT_TICK_COUNT and not target.debuff.active, "폭포 접점 수와 첫 틱 한정 청기")
	hero.change_concept(GameState.CONCEPT_HYEOLWOL)
	hero.concept.set_physics_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(get_tree().get_nodes_in_group(CheongryongFx.LINGER_GROUP).is_empty(), "전환 후 물과 용 정리")
	arena.queue_free()
	await get_tree().process_frame
