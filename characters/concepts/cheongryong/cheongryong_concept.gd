class_name CheongryongConcept
extends ConceptBase
## 청룡(GDD 8장). 스킬을 이어 써서 청기를 쌓고, 가득 찬 채로 한 번 더 써서 쿨타임을 되돌리며 용의 기운을 모은다.
## 여기서는 기본 공격과 스킬의 판정만 맡는다. 패시브(DragonQi, AzureQi)는 신호를 듣고 스스로 움직인다. (GDD 11.2)

## 공격 한 번이 적에게 닿았다. 파란 기운(AzureQi)이 듣고 디버프 청기를 터뜨리거나 새로 건다.
signal struck(target: Enemy, strike: QiStrike)

const SKILL_Q: StringName = &"skill_q"
const SKILL_F: StringName = &"skill_f"
const SKILL_G: StringName = &"skill_g"
const SKILL_SHIFT: StringName = &"skill_shift"
const SKILL_R: StringName = &"skill_r"
const TRANSFORM: StringName = &"transform"
const SKILLS: Array[StringName] = [SKILL_Q, SKILL_F, SKILL_G, SKILL_SHIFT, SKILL_R]
## 쿨타임 초기화가 되돌리는 스킬. R은 대상이 아니다. (8.2)
const RESETTABLE: Array[StringName] = [SKILL_Q, SKILL_F, SKILL_G, SKILL_SHIFT]
const MAX_HITS: int = 16
## 위 방향 입력. 입력 맵(GDD 4장)에서 W와 왼쪽 스틱 위는 상호작용과 위를 함께 맡는다. 누른 채 Q를 쓰면 위로 쏜다. (8.4)
const UP_ACTION: StringName = &"interact"

## 대시 잔상의 색. 청룡의 이동 능력은 푸른 물결이다. (GDD 3.2)
const DASH_TINT: Color = Color(0.16, 0.66, 1.0, 0.55)
const AIR_DASH_TINT: Color = Color(0.24, 0.90, 0.92, 0.85)
## 기술을 쓴 뒤 자세를 붙잡아 두는 시간 (초). 조작은 막지 않는 그림일 뿐이다.
const THRUST_POSE_TIME: float = 0.26
const WAVE_POSE_TIME: float = 0.22
const ROAR_POSE_TIME: float = 0.50
const POUR_POSE_TIME: float = 0.34
const AWAKEN_POSE_TIME: float = 0.60

## 자신에게 쌓이는 청기. 구슬과 HUD가 함께 읽는다.
var gauge: CheonggiGauge

var _steps: Array[AttackStep] = []
var _dragon_qi: DragonQi
var _azure_qi: AzureQi
var _presence: DragonPresence
var _casts: Dictionary[StringName, Callable] = {}
var _cooldowns: Dictionary[StringName, float] = {}
## 마지막으로 걸린 쿨타임의 길이. 각성 중에는 짧아지므로 HUD는 이 값으로 남은 비율을 잰다.
var _totals: Dictionary[StringName, float] = {}
var _buffers: Dictionary[StringName, float] = {}
## 푸른 용의 각성(R)과 이동 속도 증가(용 상태의 Shift)가 끝날 때까지 남은 시간
var _awake_left: float = 0.0
var _haste_left: float = 0.0


func _on_setup() -> void:
	_build_attack_steps()
	_casts = {SKILL_Q: _cast_qi_energy, SKILL_F: _cast_wave, SKILL_G: _cast_roar, SKILL_SHIFT: _cast_waterfall, SKILL_R: _cast_awakening}
	for skill_id in SKILLS:
		_cooldowns[skill_id] = 0.0
		_totals[skill_id] = _base_cooldown(skill_id)
		_buffers[skill_id] = 0.0
	_buffers[TRANSFORM] = 0.0
	gauge = CheonggiGauge.new(tuning)
	_setup_passives()
	_presence = DragonPresence.attach(player, gauge, _dragon_qi)
	GameState.cooldown_reset.connect(_on_cooldown_reset)
	CheongryongFx.warm_up.call_deferred(player.get_parent(), player.global_position)


func _setup_passives() -> void:
	_dragon_qi = DragonQi.new()
	add_child(_dragon_qi)
	_dragon_qi.setup(gauge, tuning, RESETTABLE)
	player.died.connect(_dragon_qi.on_died)
	_azure_qi = AzureQi.new()
	add_child(_azure_qi)
	_azure_qi.setup(player, struck)
	_azure_qi.burst.connect(_on_debuff_burst)
	_azure_qi.applied.connect(_on_debuff_applied)


## 컨셉을 바꿀 때: 몸에 감긴 기운과 아직 흐르는 물을 모두 거둔다.
func teardown() -> void:
	_presence.vanish()
	player.get_tree().call_group(CheongryongFx.LINGER_GROUP, &"queue_free")


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_buffer_inputs()
	if player.is_skill_locked():
		return
	for skill_id in SKILLS:
		_try_cast(skill_id)
	_try_transform()


func _update_timers(delta: float) -> void:
	for skill_id in SKILLS:
		_cooldowns[skill_id] = maxf(_cooldowns[skill_id] - delta, 0.0)
	for action: StringName in _buffers:
		_buffers[action] = maxf(_buffers[action] - delta, 0.0)
	gauge.tick(delta)
	_dragon_qi.tick(delta)
	_haste_left = maxf(_haste_left - delta, 0.0)
	if is_awake():
		_update_awakening(delta)


## 누른 순간 쓸 수 없어도 잠깐 기억해 두었다가 쓴다. (GDD 5장 입력 버퍼)
func _buffer_inputs() -> void:
	for action: StringName in _buffers:
		if Input.is_action_just_pressed(action):
			_buffers[action] = tuning.INPUT_BUFFER_TIME


# --- 기본 공격 (GDD 8.1) ---

func _build_attack_steps() -> void:
	for i in tuning.CR_ATTACK_DURATIONS.size():
		var step := AttackStep.new()
		step.duration = tuning.CR_ATTACK_DURATIONS[i]
		step.hit_time = tuning.CR_ATTACK_HIT_TIMES[i]
		step.lunge_speed = tuning.CR_ATTACK_LUNGE_SPEEDS[i]
		step.reach = tuning.CR_ATTACK_REACH
		step.height = tuning.CR_ATTACK_HEIGHT
		step.damage_mult = tuning.CR_ATTACK_DAMAGE_MULT
		_steps.append(step)


func get_attack_steps() -> Array[AttackStep]:
	return _steps


func combo_window() -> float:
	return tuning.CR_COMBO_WINDOW


func dash_tint(is_air: bool) -> Color:
	return AIR_DASH_TINT if is_air else DASH_TINT


func on_attack_start(step_index: int) -> void:
	CheongryongFx.slash(player.get_parent(), _body_center(), player.facing, _steps[step_index], step_index)
	_presence.lunge(Vector2(player.facing, 0.0), _steps[step_index].reach)


## 스킬이 아니라서 청기는 쌓이지 않는다. 청기가 있거나 용 상태일 때만 디버프 청기를 건다.
func on_attack_hit(target: Enemy, step_index: int) -> void:
	CheongryongFx.basic_hit(player.get_parent(), _center_of(target), player.facing, step_index)
	_strike(target, _make_strike(_steps[step_index].damage_mult, gauge.count > 0 or is_dragon()))


# --- 공격 한 번의 처리 ---

func is_dragon() -> bool:
	return _dragon_qi.is_dragon()


func is_awake() -> bool:
	return _awake_left > 0.0


func _center_of(enemy: Enemy) -> Vector2:
	return enemy.global_position + Vector2(0.0, BODY_CENTER_Y)


## 지금의 청기와 상태로 공격 값을 정해 둔다.
func _make_strike(damage_mult: float, applies: bool) -> QiStrike:
	var strike := QiStrike.new()
	strike.damage_mult = damage_mult
	strike.burst_mult = _burst_mult()
	strike.applies = applies
	return strike


## 터뜨림 피해: 용 상태에서는 더 세고 내 청기만큼 늘어난다. 각성 중에는 거기에 다시 곱한다. (8.2)
func _burst_mult() -> float:
	var mult: float = tuning.CR_BURST_MULT
	if is_dragon():
		mult = CheonggiMath.scaled(tuning.CR_BURST_MULT_DRAGON, tuning.CR_BURST_PER_CHEONGGI_DRAGON, gauge.count)
	return mult * (1.0 + tuning.CR_R_BURST_BONUS) if is_awake() else mult


## 본 피해를 먼저 주고 디버프 청기는 파란 기운에 맡긴다.
func _strike(target: Enemy, strike: QiStrike) -> void:
	_damage(target, strike)
	struck.emit(target, strike)


func _damage(target: Enemy, strike: QiStrike) -> void:
	if strike.damage_mult > 0.0:
		target.take_damage(tuning.BASE_DAMAGE * strike.damage_mult, player)


func _on_debuff_burst(target: Enemy, at: Vector2) -> void:
	CheongryongFx.debuff_burst(player.get_parent(), at, _center_of(target), is_dragon() or is_awake())
	GameState.hit_stop(tuning.HIT_STOP_TIME)


func _on_debuff_applied(_target: Enemy, at: Vector2) -> void:
	CheongryongFx.debuff_apply(player.get_parent(), at)


# --- 스킬 공통 ---

func _base_cooldown(skill_id: StringName) -> float:
	return _tuned_cooldown(skill_id) * Loadout.skill_cooldown(skill_id)


func _tuned_cooldown(skill_id: StringName) -> float:
	match skill_id:
		SKILL_Q: return tuning.CR_Q_COOLDOWN
		SKILL_F: return tuning.CR_F_COOLDOWN
		SKILL_G: return tuning.CR_G_COOLDOWN
		SKILL_SHIFT: return tuning.CR_SHIFT_COOLDOWN
	return tuning.CR_R_COOLDOWN


func _start_cooldown(skill_id: StringName) -> void:
	var time: float = _base_cooldown(skill_id)
	if is_awake():
		time = CheonggiMath.cooldown(time, tuning.CR_R_COOLDOWN_CUT, tuning.CR_R_COOLDOWN_FLOOR)
	_cooldowns[skill_id] = time
	_totals[skill_id] = time


## 쿨타임을 먼저 걸고 신호를 나중에 보내야, 초기화를 일으킨 스킬 자신의 쿨타임도 함께 되돌아간다. (8.2)
func _try_cast(skill_id: StringName) -> void:
	# 해금 전 스킬 키는 눌러도 반응하지 않는다 (GDD 3.2)
	if not GameState.has_ability(skill_id):
		_buffers[skill_id] = 0.0
		return
	if _buffers[skill_id] <= 0.0 or _cooldowns[skill_id] > 0.0:
		return
	_buffers[skill_id] = 0.0
	_start_cooldown(skill_id)
	var resets: bool = CheonggiMath.triggers_reset(gauge.count, tuning.CR_CHEONGGI_MAX)
	var extra: int = _casts[skill_id].call()
	GameState.skill_used.emit(skill_id)
	# 이 스킬이 초기화를 일으켰다면 G가 터뜨린 만큼의 적립도 무시된다. (8.4 G)
	if extra > 0 and not resets:
		gauge.gain(extra)


func _on_cooldown_reset(skill_id: StringName) -> void:
	if _cooldowns.has(skill_id):
		_cooldowns[skill_id] = 0.0


## from에서 direction으로 지형에 닿을 때까지의 거리. 얇은 발판은 벽이 아니라 막지 않는다.
func _open_distance(from: Vector2, direction: Vector2, reach: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * reach, WALL_MASK)
	var excluded: Array[RID] = []
	for node in player.get_tree().get_nodes_in_group(TestBlock.ONE_WAY_GROUP):
		excluded.append((node as CollisionObject2D).get_rid())
	query.exclude = excluded
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	return reach if hit.is_empty() else from.distance_to(hit["position"])


# --- Q 청기 에너지 (8.4) ---

## 청기는 스킬을 쓰기 직전의 개수로 계산한다. 적이 없어도 물은 나간다.
func _cast_qi_energy() -> int:
	if is_dragon():
		player.hold_pose(BodyPose.thrust(), THRUST_POSE_TIME)
		_spout_all()
		return 0
	var ahead: Vector2 = _q_direction()
	# 위로 쏠 때는 칼끝을 하늘로 치켜든다
	player.hold_pose(BodyPose.cast() if ahead == Vector2.UP else BodyPose.thrust(), THRUST_POSE_TIME)
	_spout(ahead)
	return 0


## 일반 상태 Q의 방향. 위를 누르고 있으면 곧장 위, 아니면 바라보는 쪽이다. (8.4)
func _q_direction() -> Vector2:
	return Vector2.UP if Input.is_action_pressed(UP_ACTION) else Vector2(player.facing, 0.0)


## 일반 상태: 정한 쪽으로 곧게 뻗고 처음 닿은 적에게서 멈춘다. 디버프는 터뜨리기만 하고 새로 걸지 않는다.
func _spout(ahead: Vector2) -> void:
	var reach: float = _open_distance(_body_center(), ahead, tuning.SKILL_RANGE_QWATER)
	var target: Enemy = _first_enemy_along(ahead, reach)
	var strike: QiStrike = _make_strike(CheonggiMath.scaled(tuning.CR_Q_DAMAGE_MULT, tuning.CR_Q_PER_CHEONGGI, gauge.count) * Loadout.skill_power(SKILL_Q), false)
	var end: Vector2 = _body_center() + ahead * reach
	if target != null:
		# 물줄기는 맞은 적의 몸 중심까지만 그린다
		end = _body_center() + ahead * (_center_of(target) - _body_center()).dot(ahead)
	CheongryongFx.jet(player.get_parent(), _body_center(), end, gauge.count, target != null)
	if target != null:
		_strike(target, strike)
		GameState.hit_stop(tuning.HIT_STOP_TIME)


## ahead는 옆(±x)이나 위다. 판정 상자를 물줄기 쪽으로 길게 눕히거나 세운다.
func _first_enemy_along(ahead: Vector2, reach: float) -> Enemy:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(reach, tuning.CR_Q_WIDTH) if ahead.y == 0.0 else Vector2(tuning.CR_Q_WIDTH, reach)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = ENEMY_MASK
	query.transform = Transform2D(0.0, _body_center() + ahead * reach * 0.5)
	var found: Array[Enemy] = []
	var distances: Array[float] = []
	for result in player.get_world_2d().direct_space_state.intersect_shape(query, MAX_HITS):
		var enemy: Enemy = result["collider"] as Enemy
		if enemy != null:
			found.append(enemy)
			distances.append((enemy.global_position - player.global_position).dot(ahead))
	var index: int = CheonggiMath.nearest(distances)
	return null if index < 0 else found[index]


## 용 상태: 반지름 안의 모든 적에게 저절로 날아간다. 용이 뿜는 물이라 지형에 막히지 않는다.
func _spout_all() -> void:
	var strike: QiStrike = _make_strike(CheonggiMath.scaled(tuning.CR_Q_DAMAGE_MULT_DRAGON, tuning.CR_Q_PER_CHEONGGI_DRAGON, gauge.count) * Loadout.skill_power(SKILL_Q), true)
	var targets: Array[Enemy] = _enemies_within(_body_center(), tuning.CR_Q_RADIUS_DRAGON)
	var points: Array[Vector2] = []
	for enemy in targets:
		points.append(_center_of(enemy))
	var ahead: Vector2 = Vector2(player.facing, 0.0) if points.is_empty() else (points[0] - _body_center())
	var mouth: Vector2 = _presence.lunge(ahead, tuning.CR_ATTACK_REACH)
	CheongryongFx.jet_volley(player.get_parent(), mouth, points, player.facing, gauge.count)
	for enemy in targets:
		_strike(enemy, strike)
	if not targets.is_empty():
		GameState.hit_stop(tuning.HIT_STOP_TIME)


# --- F 물결 베기 (8.4) ---

## 짧게 베며 물결을 날린다. 용 상태에서는 적을 꿰뚫고 지나간다.
func _cast_wave() -> int:
	var ahead := Vector2(player.facing, 0.0)
	var reach: float = _open_distance(_body_center(), ahead, tuning.CR_F_RANGE)
	var wave: WaterWave = WaterWave.launch(player.get_parent(), _body_center(), player.facing, reach, is_dragon(), tuning)
	wave.hit.connect(_on_wave_hit.bind(_make_strike(tuning.CR_F_DAMAGE_MULT * Loadout.skill_power(SKILL_F), true), player.facing))
	player.hold_pose(BodyPose.slash(0, 1.0), WAVE_POSE_TIME)
	CheongryongFx.wave_cast(player.get_parent(), _body_center(), player.facing)
	_presence.lunge(ahead, tuning.CR_ATTACK_REACH)
	return 0


func _on_wave_hit(target: Enemy, strike: QiStrike, facing: int) -> void:
	CheongryongFx.wave_hit(player.get_parent(), _center_of(target), facing)
	_strike(target, strike)
	GameState.hit_stop(tuning.HIT_STOP_TIME)


# --- G 용의 포효 (8.4) ---

## 범위 안의 적을 묶고 디버프 청기를 모두 터뜨린다. 터뜨린 개수를 돌려주면 그만큼 청기가 더 쌓인다.
## 본 피해는 없고, 새로 걸지도 않는다. 보스에게는 폭발성 피해의 상한이 걸린다.
func _cast_roar() -> int:
	var radius: float = tuning.CR_G_RADIUS_DRAGON if is_dragon() else tuning.CR_G_RADIUS
	var bind_time: float = tuning.CR_G_BIND_TIME_DRAGON if is_dragon() else tuning.CR_G_BIND_TIME
	var strike: QiStrike = _make_strike(0.0, false)
	strike.capped = true
	strike.burst_mult *= Loadout.skill_power(SKILL_G)
	player.hold_pose(BodyPose.roar(), ROAR_POSE_TIME)
	CheongryongFx.roar(player.get_parent(), _body_center(), player.facing, radius, is_dragon())
	var popped: int = 0
	for enemy in _enemies_within(_body_center(), radius):
		if enemy.bind(bind_time):
			WaterBind.attach(enemy)
		if enemy.debuff.active:
			popped += 1
		struck.emit(enemy, strike)
	return popped


# --- Shift 용의 폭포 (8.4) ---

## 커서 자리에 원을 그리고 잠시 뒤 물을 붓는다. 사거리 밖을 가리키면 사거리 끝에 생긴다.
func _cast_waterfall() -> int:
	var at: Vector2 = CheonggiMath.clamp_to_range(_body_center(), _cursor_world(), tuning.SKILL_RANGE_QWATER)
	var radius: float = tuning.CR_SHIFT_RADIUS_DRAGON if is_dragon() else tuning.CR_SHIFT_RADIUS
	var mult: float = tuning.CR_SHIFT_DAMAGE_MULT_DRAGON if is_dragon() else tuning.CR_SHIFT_DAMAGE_MULT
	var fall: Waterfall = Waterfall.pour(player.get_parent(), at, radius, tuning)
	fall.poured.connect(_on_poured.bind(_make_strike(mult * Loadout.skill_power(SKILL_SHIFT), true)))
	player.hold_pose(BodyPose.cast(), POUR_POSE_TIME)
	if is_dragon():
		_haste_left = tuning.CR_SHIFT_HASTE_TIME
		CheongryongFx.haste(player)
	return 0


## 피해는 틱마다, 디버프 청기의 터뜨림과 부여는 적 하나에 한 번만 처리한다.
func _on_poured(target: Enemy, first: bool, strike: QiStrike) -> void:
	CheongryongFx.pour_hit(player.get_parent(), _center_of(target), first)
	if not first:
		_damage(target, strike)
		return
	_strike(target, strike)
	GameState.hit_stop(tuning.HIT_STOP_TIME)


func move_speed_mult() -> float:
	return 1.0 + tuning.CR_SHIFT_HASTE_BONUS if _haste_left > 0.0 else 1.0


# --- R 푸른 용의 각성 (8.4) ---

## R을 뺀 모든 스킬의 쿨타임을 되돌리고 각성에 들어간다. 이 되돌림은 용의 기운을 주지 않는다.
func _cast_awakening() -> int:
	for skill_id in RESETTABLE:
		GameState.cooldown_reset.emit(skill_id)
	_awake_left = tuning.CR_R_AWAKE_TIME
	player.hold_pose(BodyPose.cast(), AWAKEN_POSE_TIME)
	CheongryongFx.awaken(player.get_parent(), _body_center(), player.facing)
	_presence.awaken()
	return 0


func _update_awakening(delta: float) -> void:
	_awake_left = maxf(_awake_left - delta, 0.0)
	_presence.set_awake_ratio(_awake_left / tuning.CR_R_AWAKE_TIME)
	if not is_awake():
		_presence.calm()
		CheongryongFx.awaken_end(player.get_parent(), _body_center())


# --- T 용 변신 (8.2) ---

## 용의 기운이 모자라면 아무 일도 없다. 변신하는 동안은 무적이고 움직일 수 없다.
func _try_transform() -> void:
	if _buffers[TRANSFORM] <= 0.0 or not _dragon_qi.can_transform() or not GameState.has_ability(TRANSFORM):
		return
	_buffers[TRANSFORM] = 0.0
	player.enter_skill(player.global_position, player.facing, tuning.CR_DRAGON_FORM_INVULN, tuning.CR_DRAGON_FORM_INVULN)
	player.hold_pose(BodyPose.ascend(), tuning.CR_DRAGON_FORM_INVULN)
	_dragon_qi.start_form()


# --- HUD ---

func skill_cooldowns() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var labels: Array[String] = ["Q", "F", "G", "Shift", "R"]
	for i in SKILLS.size():
		list.append({"id": SKILLS[i], "label": labels[i], "left": _cooldowns[SKILLS[i]], "total": _totals[SKILLS[i]]})
	list.append(_transform_slot())
	if is_awake():
		list.append({"label": "각성", "left": _awake_left, "total": tuning.CR_R_AWAKE_TIME, "active": true})
	return list


## 변신 전에는 모은 용의 기운을, 변신한 뒤에는 남은 시간을 보여 준다.
func _transform_slot() -> Dictionary:
	if is_dragon():
		return {"label": "용", "left": _dragon_qi.form_left(), "total": tuning.CR_DRAGON_FORM_TIME, "active": true}
	var needed: int = tuning.CR_DRAGON_QI_NEEDED
	return {"label": "T", "left": float(needed - _dragon_qi.qi), "total": float(needed), "text": "%d/%d" % [_dragon_qi.qi, needed]}


func gauges() -> Array[Dictionary]:
	return [
		{"shape": &"drop", "count": gauge.count, "max": tuning.CR_CHEONGGI_MAX, "ratio": gauge.hold_ratio()},
		{"shape": &"scale", "count": _dragon_qi.qi, "max": tuning.CR_DRAGON_QI_NEEDED, "ratio": 0.0},
	]
