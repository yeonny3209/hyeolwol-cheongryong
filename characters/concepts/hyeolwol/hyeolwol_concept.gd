class_name HyeolwolConcept
extends ConceptBase
## 혈월(GDD 7장). 기본 공격 3단 콤보, 표식, 패시브 붉은 기운(E)을 담당한다.
## 스킬(Q, F, G, Shift, R)은 하나씩 이 모듈에 추가한다.

const BODY_CENTER_Y: float = -20.0
const SKILL_Q: StringName = &"skill_q"
const SKILL_G: StringName = &"skill_g"
const SKILL_SHIFT: StringName = &"skill_shift"
const SKILL_R: StringName = &"skill_r"
const SKILL_F: StringName = &"skill_f"
## 회피 자세 동안 몸에 입히는 색
const F_STANCE_TINT: Color = Color(1.0, 0.45, 0.5)
## 반격 때 원래 자리에 남는 잔영의 색과 사라지는 시간
const F_AFTERIMAGE_TINT: Color = Color(0.95, 0.12, 0.2, 0.7)
const F_AFTERIMAGE_FADE: float = 0.8
## 충돌 레이어 GROUND, BLOCK_STORY (3, 5번째 = 4+16). Shift는 WALL_PASSABLE만 통과한다.
const SHIFT_BLOCK_MASK: int = 20
const SHIFT_CORRECT_STEP: float = 2.0
const SHIFT_TINT: Color = Color(1.0, 0.55, 0.65, 0.75)
## 충돌 레이어 GROUND, WALL_PASSABLE, BLOCK_STORY (3~5번째 = 4+8+16)
const WALL_MASK: int = 28
const ENEMY_MASK: int = 2
const MAX_PATH_HITS: int = 16
const Q_TINT: Color = Color(0.95, 0.12, 0.2, 0.75)

var _steps: Array[AttackStep] = []
var _q_cooldown_left: float = 0.0
var _q_buffer_left: float = 0.0
## 직전 Q가 도착한 쪽(대상 기준 +1 오른쪽, -1 왼쪽). 다음 Q는 반대편으로 간다.
var _q_last_side: int = 0
var _g_cooldown_left: float = 0.0
var _shift_cooldown_left: float = 0.0
var _r_cooldown_left: float = 0.0
var _f_cooldown_left: float = 0.0
var _f_stance_left: float = 0.0
## 붉은 달의 각성 남은 시간(0이면 각성 아님)과 다음 표식 부여까지 남은 시간
var _awake_left: float = 0.0
var _awake_tick_left: float = 0.0
var _awake_aura: AwakeningAura
## 보스 상한 때문에 E의 추가 피해를 폭발 피해에 합쳐 넣을 때 개별 추가 피해를 건너뛴다.
var _skip_bonus_damage: bool = false


func _on_setup() -> void:
	_build_attack_steps()
	GameState.mark_consumed.connect(_on_mark_consumed)
	GameState.cooldown_reset.connect(_on_cooldown_reset)


func _physics_process(delta: float) -> void:
	_q_cooldown_left = maxf(_q_cooldown_left - delta, 0.0)
	_q_buffer_left = maxf(_q_buffer_left - delta, 0.0)
	_g_cooldown_left = maxf(_g_cooldown_left - delta, 0.0)
	_shift_cooldown_left = maxf(_shift_cooldown_left - delta, 0.0)
	_r_cooldown_left = maxf(_r_cooldown_left - delta, 0.0)
	_update_awakening(delta)
	_f_cooldown_left = maxf(_f_cooldown_left - delta, 0.0)
	_update_stance(delta)
	if Input.is_action_just_pressed(SKILL_F) and _f_cooldown_left <= 0.0 and _f_stance_left <= 0.0 and not player.is_skill_locked():
		_start_stance()
	if Input.is_action_just_pressed(SKILL_R) and _r_cooldown_left <= 0.0 and not player.is_skill_locked():
		_cast_moon_burst()
	if Input.is_action_just_pressed(SKILL_G) and _g_cooldown_left <= 0.0:
		_try_brand()
	if Input.is_action_just_pressed(SKILL_SHIFT) and _shift_cooldown_left <= 0.0 and not player.is_skill_locked():
		_try_moon_move()
	if Input.is_action_just_pressed(SKILL_Q):
		_q_buffer_left = tuning.INPUT_BUFFER_TIME
	# 후딜 중에 누른 Q는 버퍼에 남아 후딜이 끝나는 즉시 이어진다. (연속 사용)
	if _q_buffer_left > 0.0 and _q_cooldown_left <= 0.0 and not player.is_skill_locked():
		if _try_red_move():
			_q_buffer_left = 0.0


func _build_attack_steps() -> void:
	for i in tuning.HW_ATTACK_DURATIONS.size():
		var step := AttackStep.new()
		step.duration = tuning.HW_ATTACK_DURATIONS[i]
		step.hit_time = tuning.HW_ATTACK_HIT_TIMES[i]
		step.lunge_speed = tuning.HW_ATTACK_LUNGE_SPEEDS[i]
		step.reach = tuning.HW_ATTACK_REACH
		step.height = tuning.HW_ATTACK_HEIGHT
		step.damage_mult = tuning.HW_ATTACK_DAMAGE_MULT
		_steps.append(step)


func get_attack_steps() -> Array[AttackStep]:
	return _steps


## 각성 중에는 남은 시간을 한 칸 더 보여 준다.
func skill_cooldowns() -> Array[Dictionary]:
	var list: Array[Dictionary] = [
		{"label": "Q", "left": _q_cooldown_left, "total": tuning.HW_Q_COOLDOWN},
		{"label": "G", "left": _g_cooldown_left, "total": tuning.HW_G_COOLDOWN},
		{"label": "Shift", "left": _shift_cooldown_left, "total": tuning.HW_SHIFT_COOLDOWN},
		{"label": "F", "left": _f_cooldown_left, "total": tuning.HW_F_COOLDOWN},
		{"label": "R", "left": _r_cooldown_left, "total": tuning.HW_R_COOLDOWN},
	]
	if is_awake():
		list.append({"label": "Awake", "left": _awake_left, "total": tuning.HW_R_AWAKE_TIME})
	return list


func combo_window() -> float:
	return tuning.HW_COMBO_WINDOW


func is_awake() -> bool:
	return _awake_left > 0.0


## 각성 중에는 표식 최대치가 늘어난다. (GDD 7.2)
func mark_max() -> int:
	return tuning.HW_MARK_MAX_AWAKE if is_awake() else tuning.HW_MARK_MAX


func on_attack_start(step_index: int) -> void:
	var center: Vector2 = player.global_position + Vector2(0.0, BODY_CENTER_Y)
	SlashEffect.spawn(player.get_parent(), center, player.facing, _steps[step_index].reach, step_index)


## 7.1: 타격이 적중할 때마다 표식 1개를 부여한다. 최대치에서는 아무 일도 없다.
func on_attack_hit(target: Enemy, step_index: int) -> void:
	target.take_damage(tuning.BASE_DAMAGE * _steps[step_index].damage_mult, player)
	target.mark.add(1, mark_max())
	HyeolwolFx.basic_hit(player.get_parent(), target.global_position + Vector2(0.0, BODY_CENTER_Y), player.facing, step_index)


# --- Q 붉은 이동 (GDD 7.3, 7.4) ---

func _body_center() -> Vector2:
	return player.global_position + Vector2(0.0, BODY_CENTER_Y)


## 마우스 커서(월드 좌표). 오른쪽 스틱이 기울어 있으면 몸 중심에서 그 방향의 가상 커서를 쓴다.
func _cursor_world() -> Vector2:
	var aim: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", tuning.AIM_STICK_DEADZONE)
	if aim != Vector2.ZERO:
		return _body_center() + aim.normalized() * tuning.AIM_STICK_DISTANCE
	return player.get_global_mouse_position()


func _screen_rect() -> Rect2:
	var viewport: Viewport = player.get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()


## 후보 하나의 도착 정보. 갈 수 없는 적이면 빈 Dictionary.
## 도착 자리가 지형 속이면 반대편을 시도하고, 몸에서 도착 자리까지 벽이 막고 있으면 후보에서 뺀다. (7.4 지형 처리 1차)
func _plan_for(enemy: Enemy) -> Dictionary:
	var side: int = RedMove.arrival_side(player.global_position.x, enemy.global_position.x, player.facing, _q_last_side)
	for s in [side, -side]:
		var arrival := Vector2(enemy.global_position.x + s * tuning.HW_Q_ARRIVE_OFFSET, enemy.global_position.y)
		if player.test_move(Transform2D(0.0, arrival), Vector2.ZERO):
			continue
		if _is_path_clear(_body_center(), arrival + Vector2(0.0, BODY_CENTER_Y)):
			return {"enemy": enemy, "arrival": arrival, "facing": -s, "side": s}
	return {}


## 얇은 발판은 벽이 아니라 길을 막지 않는다. 막는 것은 일반 지형뿐이다.
func _is_path_clear(from: Vector2, to: Vector2) -> bool:
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var excluded: Array[RID] = []
	while true:
		var query := PhysicsRayQueryParameters2D.create(from, to, WALL_MASK)
		query.exclude = excluded
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return true
		var collider: Object = hit["collider"]
		if collider is CollisionObject2D and (collider as Node).is_in_group(TestBlock.ONE_WAY_GROUP):
			excluded.append((collider as CollisionObject2D).get_rid())
			continue
		return false
	return true


## 화면 안에서 갈 수 있는 적 가운데 커서에 가장 가까운 적의 계획. 없으면 빈 Dictionary.
func _pick_q_plan() -> Dictionary:
	var screen: Rect2 = _screen_rect()
	var plans: Array[Dictionary] = []
	var centers: Array[Vector2] = []
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or not screen.has_point(enemy.global_position + Vector2(0.0, BODY_CENTER_Y)):
			continue
		var plan: Dictionary = _plan_for(enemy)
		if plan.is_empty():
			continue
		plans.append(plan)
		centers.append(enemy.global_position + Vector2(0.0, BODY_CENTER_Y))
	var index: int = RedMove.nearest_index(centers, _cursor_world())
	return {} if index < 0 else plans[index]


func _try_red_move() -> bool:
	var plan: Dictionary = _pick_q_plan()
	if plan.is_empty():
		return false
	var target: Enemy = plan["enemy"]
	var arrival: Vector2 = plan["arrival"]
	var start: Vector2 = _body_center()
	var hit_enemies: Array[Enemy] = _enemies_on_path(start, target.global_position + Vector2(0.0, BODY_CENTER_Y))
	if not hit_enemies.has(target):
		hit_enemies.append(target)
	# 쿨타임은 표식을 소모하지 않은 Q에만 돈다. 소모하면 아래 신호가 곧바로 되돌린다. (7.4)
	_q_cooldown_left = tuning.HW_Q_COOLDOWN
	_q_last_side = plan["side"]
	_play_q_effect(start, arrival, hit_enemies)
	player.enter_skill(arrival, plan["facing"], tuning.HW_Q_RECOVERY_TIME, tuning.HW_Q_INVULN_TIME)
	for enemy in hit_enemies:
		enemy.take_damage(tuning.BASE_DAMAGE * _q_damage_mult(), player)
	GameState.hit_stop(tuning.HIT_STOP_TIME)
	target.mark.consume(1)
	GameState.skill_used.emit(SKILL_Q)
	return true


## 각성 중에는 Q 피해가 늘어난다. (GDD 7.8)
func _q_damage_mult() -> float:
	var bonus: float = tuning.HW_R_AWAKE_Q_BONUS if is_awake() else 0.0
	return tuning.HW_Q_DAMAGE_MULT * (1.0 + bonus)


## 출발점부터 대상 중심까지 폭 HW_Q_PATH_WIDTH의 띠 안에 있는 적.
func _enemies_on_path(from: Vector2, to: Vector2) -> Array[Enemy]:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(from.distance_to(to), tuning.HW_Q_PATH_WIDTH)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = ENEMY_MASK
	query.transform = Transform2D((to - from).angle(), (from + to) * 0.5)
	var found: Array[Enemy] = []
	for result in player.get_world_2d().direct_space_state.intersect_shape(query, MAX_PATH_HITS):
		var enemy: Enemy = result["collider"] as Enemy
		if enemy != null and not found.has(enemy):
			found.append(enemy)
	return found


## 몸을 잠깐 옮겨 가며 잔상을 남기고 원위치한다. 같은 물리 프레임 안이라 화면에는 보이지 않는다.
func _spawn_trail(from: Vector2, to: Vector2, tint: Color) -> void:
	for i in tuning.HW_Q_GHOST_COUNT:
		player.global_position = from.lerp(to, float(i) / tuning.HW_Q_GHOST_COUNT)
		player.spawn_afterimage(tint, tuning.HW_Q_GHOST_FADE)
	player.global_position = from


## 지나간 길에 붉은 잔상과 검기를 남긴다. (게임 규칙과 무관한 연출)
func _play_q_effect(start: Vector2, arrival: Vector2, hit_enemies: Array[Enemy]) -> void:
	_spawn_trail(player.global_position, arrival, Q_TINT)
	var hit_points: Array[Vector2] = []
	for enemy in hit_enemies:
		hit_points.append(enemy.global_position + Vector2(0.0, BODY_CENTER_Y))
	HyeolwolFx.q_path(player.get_parent(), start, arrival + Vector2(0.0, BODY_CENTER_Y), hit_points)


# --- G 붉은 낙인 (GDD 7.3, 7.6) ---

## 커서에서 HW_G_SELECT_RANGE 안의 가장 가까운 적에게 표식을 주고, 잠시 뒤 전부 터뜨린다.
## 대상이 없으면 발동하지 않고 쿨타임도 돌지 않는다.
func _try_brand() -> bool:
	var enemies: Array[Enemy] = []
	var centers: Array[Vector2] = []
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null:
			enemies.append(enemy)
			centers.append(enemy.global_position + Vector2(0.0, BODY_CENTER_Y))
	var index: int = MarkMath.nearest_within(centers, _cursor_world(), tuning.HW_G_SELECT_RANGE)
	if index < 0:
		return false
	var target: Enemy = enemies[index]
	_g_cooldown_left = tuning.HW_G_COOLDOWN
	target.mark.add(tuning.HW_G_MARK_COUNT, mark_max())
	HyeolwolFx.brand_cast(player.get_parent(), target, tuning.HW_G_DELAY)
	GameState.skill_used.emit(SKILL_G)
	# 타이머가 도는 동안 대상이 사라질 수 있어 폭발 시점에 다시 확인한다.
	player.get_tree().create_timer(tuning.HW_G_DELAY).timeout.connect(_detonate_brand.bind(target))
	return true


## 남은 표식 수에 비례해 폭발한다. 그 사이 Q로 소모했으면 그만큼 약하다. 대상이 죽었으면 취소. (7.6)
func _detonate_brand(target: Enemy) -> void:
	if not is_instance_valid(target) or target.hp <= 0.0 or target.mark.count <= 0:
		return
	_burst_marks(target, tuning.HW_G_BURST_MULT)
	HyeolwolFx.brand_burst(player.get_parent(), target.global_position + Vector2(0.0, BODY_CENTER_Y))


## 표식을 전부 터뜨린다(G, R 공통). 보스 상한은 E의 추가 피해까지 합친 폭발 전체에 걸어야 해서
## 합산해 한 번에 넣고 E의 개별 피해는 끈다. Q 초기화는 신호로 이어서 발동한다.
func _burst_marks(target: Enemy, per_mark_mult: float) -> void:
	var count: int = target.mark.count
	if count <= 0:
		return
	var per_mark: float = per_mark_mult + tuning.HW_MARK_BONUS_MULT
	var damage: float = MarkMath.burst_damage(count, per_mark, tuning.BASE_DAMAGE, target.is_boss, target.max_hp, tuning.BOSS_BURST_CAP)
	target.take_damage(damage, player)
	HyeolwolFx.mark_burst(player.get_parent(), target.global_position + Vector2(0.0, BODY_CENTER_Y), count)
	_skip_bonus_damage = true
	target.mark.consume(count)
	_skip_bonus_damage = false


# --- F 붉은 잔영 (GDD 7.3, 7.5) ---

## 자세에 들어가면 쿨타임이 돌기 시작한다. 피격이 없으면 끝날 때 절반만 소모한 것으로 되돌린다.
func _start_stance() -> void:
	_f_cooldown_left = tuning.HW_F_COOLDOWN
	_f_stance_left = tuning.HW_F_STANCE_TIME
	player.set_visual_tint(F_STANCE_TINT)
	HyeolwolFx.stance(player.get_parent(), _body_center())
	GameState.skill_used.emit(SKILL_F)


func _update_stance(delta: float) -> void:
	if _f_stance_left <= 0.0:
		return
	_f_stance_left -= delta
	if _f_stance_left <= 0.0:
		_end_stance(false)


## 자세가 끝났다. 피격으로 끝났으면 쿨타임 전체, 헛돌았으면 비율만큼만 소모한다. (발동 중 무적은 없다)
func _end_stance(countered: bool) -> void:
	_f_stance_left = 0.0
	player.set_visual_tint(Color.WHITE)
	if countered:
		return
	var consumed: float = tuning.HW_F_COOLDOWN * tuning.HW_F_MISS_COOLDOWN_RATIO
	_f_cooldown_left = minf(_f_cooldown_left, maxf(consumed - tuning.HW_F_STANCE_TIME, 0.0))


## 자세 중 피격이 들어오면 무효화하고 반격한다. 회피 불가 공격은 막지 못한다. (7.5)
func intercept_hit(source: Node, unavoidable: bool) -> bool:
	if unavoidable or _f_stance_left <= 0.0:
		return false
	_end_stance(true)
	_counter(source)
	return true


## 공격한 적(없으면 가장 가까운 적)에게 표식을 주고 그 뒤로 순간이동한다.
func _counter(source: Node) -> void:
	var target: Enemy = source as Enemy
	if target == null:
		target = _nearest_enemy()
	if target == null:
		return
	target.mark.add(tuning.HW_F_MARK_COUNT, mark_max())
	var side: int = int(signf(target.global_position.x - player.global_position.x))
	if side == 0:
		side = player.facing
	_teleport_behind(target, side)


func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	var best_dist: float = INF
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null:
			continue
		var dist: float = enemy.global_position.distance_squared_to(player.global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


## 적의 뒤쪽(플레이어가 있던 반대쪽)으로 간다. 지형에 막히면 반대편으로 보정하고, 둘 다 막히면 제자리에 둔다.
func _teleport_behind(target: Enemy, side: int) -> void:
	for s in [side, -side]:
		var arrival := Vector2(target.global_position.x + s * tuning.HW_F_BEHIND_OFFSET, target.global_position.y)
		if player.test_move(Transform2D(0.0, arrival), Vector2.ZERO):
			continue
		var body := Vector2(0.0, BODY_CENTER_Y)
		var from: Vector2 = player.global_position
		# 원래 서 있던 자리에 붉은 잔영을 길게 남긴다. 스킬 이름 그대로의 연출이다.
		player.spawn_afterimage(F_AFTERIMAGE_TINT, F_AFTERIMAGE_FADE)
		_spawn_trail(from, arrival, Q_TINT)
		HyeolwolFx.counter(player.get_parent(), target.global_position + body, from + body, arrival + body)
		player.teleport_to(arrival, -s)
		return


# --- R 붉은 달의 폭발과 각성 (GDD 7.3, 7.8) ---

## 범위 안 모든 적의 표식을 터뜨리고 각성에 들어간다. 적이 없어도 각성은 시작된다.
func _cast_moon_burst() -> void:
	_r_cooldown_left = tuning.HW_R_COOLDOWN
	for enemy in _enemies_in_radius():
		_burst_marks(enemy, tuning.HW_R_BURST_MULT)
	_awake_left = tuning.HW_R_AWAKE_TIME
	_awake_tick_left = tuning.HW_R_AWAKE_TICK
	HyeolwolFx.moon_burst(player.get_parent(), _body_center(), tuning.HW_R_RADIUS)
	_awake_aura = AwakeningAura.attach(player, tuning.HW_R_RADIUS)
	GameState.skill_used.emit(SKILL_R)


## 범위(R과 같은 원) 안의 적. 1초 틱과 폭발 때만 부른다. 매 프레임 계산하지 않는다. (7.8)
func _enemies_in_radius() -> Array[Enemy]:
	var found: Array[Enemy] = []
	var center: Vector2 = _body_center()
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null:
			continue
		if (enemy.global_position + Vector2(0.0, BODY_CENTER_Y)).distance_to(center) <= tuning.HW_R_RADIUS:
			found.append(enemy)
	return found


func _update_awakening(delta: float) -> void:
	if not is_awake():
		return
	_awake_left -= delta
	_awake_tick_left -= delta
	if _awake_tick_left <= 0.0:
		_awake_tick_left += tuning.HW_R_AWAKE_TICK
		_awake_tick()
	if _awake_left <= 0.0:
		_end_awakening()


## 1초마다 범위 안 모든 적에게 표식을 준다.
func _awake_tick() -> void:
	for enemy in _enemies_in_radius():
		enemy.mark.add(tuning.HW_R_AWAKE_MARK_COUNT, mark_max())
	HyeolwolFx.awake_tick(player.get_parent(), _body_center(), tuning.HW_R_RADIUS)


## 각성이 끝나면 최대치가 줄어드니 7개였던 적은 5개로 자른다. 터뜨림이 아니라서 신호가 없다.
func _end_awakening() -> void:
	_awake_left = 0.0
	if is_instance_valid(_awake_aura):
		_awake_aura.detach()
	_awake_aura = null
	HyeolwolFx.awake_end(player.get_parent(), _body_center(), tuning.HW_R_RADIUS)
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null:
			enemy.mark.clamp_to(tuning.HW_MARK_MAX)


# --- Shift 달의 이동 (GDD 7.3, 7.7) ---

## 커서 방향으로 96px. 일반 벽(WALL_PASSABLE)은 통과하지만 지형(GROUND)과 통과 불가 벽(BLOCK_STORY)에는 막힌다.
## 이동 직후 무적은 없다.
func _try_moon_move() -> void:
	var direction: Vector2 = _shift_direction()
	var start: Vector2 = player.global_position
	var destination: Vector2 = _shift_destination(start, direction)
	_shift_cooldown_left = tuning.HW_SHIFT_COOLDOWN
	_play_shift_effect(start, destination)
	var facing: int = int(signf(direction.x)) if absf(direction.x) > 0.01 else player.facing
	player.teleport_to(destination, facing)
	_mark_at_arrival(destination + Vector2(0.0, BODY_CENTER_Y))
	GameState.skill_used.emit(SKILL_SHIFT)


func _shift_direction() -> Vector2:
	var to_cursor: Vector2 = _cursor_world() - _body_center()
	return to_cursor.normalized() if to_cursor.length() > 1.0 else Vector2(player.facing, 0.0)


## 막는 지형 앞까지만 가고, 도착 자리가 일반 벽 속이면 경로를 되짚어 가장 가까운 빈 자리로 보정한다. (7.7)
func _shift_destination(start: Vector2, direction: Vector2) -> Vector2:
	var travel: float = tuning.HW_SHIFT_DISTANCE * _shift_free_fraction(start, direction)
	while travel > 0.0:
		var candidate: Vector2 = start + direction * travel
		if not player.test_move(Transform2D(0.0, candidate), Vector2.ZERO):
			return candidate
		travel -= SHIFT_CORRECT_STEP
	return start


## 몸 모양 그대로 훑어서 막는 지형에 닿기 직전까지의 비율(0~1)을 구한다.
func _shift_free_fraction(start: Vector2, direction: Vector2) -> float:
	var shape: Shape2D = (player.get_node("CollisionShape2D") as CollisionShape2D).shape
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = SHIFT_BLOCK_MASK
	query.transform = Transform2D(0.0, start + Vector2(0.0, BODY_CENTER_Y))
	query.motion = direction * tuning.HW_SHIFT_DISTANCE
	var fractions: PackedFloat32Array = player.get_world_2d().direct_space_state.cast_motion(query)
	return fractions[0] if fractions.size() > 0 else 1.0


## 도착 지점 반지름 안의 적 한 명에게 표식을 준다. 대상 선택은 MarkMath에 있다. (7.7)
func _mark_at_arrival(center: Vector2) -> void:
	var enemies: Array[Enemy] = []
	var points: Array[Vector2] = []
	var counts: Array[int] = []
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null:
			enemies.append(enemy)
			points.append(enemy.global_position + Vector2(0.0, BODY_CENTER_Y))
			counts.append(enemy.mark.count)
	var index: int = MarkMath.pick_shift_target(points, counts, center, tuning.HW_SHIFT_MARK_RADIUS, mark_max())
	if index >= 0:
		enemies[index].mark.add(tuning.HW_SHIFT_MARK_COUNT, mark_max())


func _play_shift_effect(start: Vector2, destination: Vector2) -> void:
	_spawn_trail(start, destination, SHIFT_TINT)
	var body: Vector2 = Vector2(0.0, BODY_CENTER_Y)
	var facing: int = 1 if destination.x >= start.x else -1
	HyeolwolFx.shift(player.get_parent(), start + body, destination + body, facing)


func _on_cooldown_reset(skill_id: StringName) -> void:
	if skill_id == SKILL_Q:
		_q_cooldown_left = 0.0


## 7.2 붉은 기운(E): 표식이 터질 때마다 개당 추가 피해, Q 쿨타임 초기화.
## 터뜨림은 신호로 들어오므로 어떤 스킬이 터뜨렸는지 신경 쓰지 않는다.
func _on_mark_consumed(target: Node, count: int) -> void:
	if not is_instance_valid(target) or not target is Enemy:
		return
	if not _skip_bonus_damage:
		(target as Enemy).take_damage(count * tuning.BASE_DAMAGE * tuning.HW_MARK_BONUS_MULT, player, true)
	GameState.cooldown_reset.emit(&"skill_q")
