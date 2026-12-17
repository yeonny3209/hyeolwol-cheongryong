class_name HyeolwolConcept
extends ConceptBase
## 혈월(GDD 7장). 기본 공격 3단 콤보, 표식, 패시브 붉은 기운(E)을 담당한다.
## 스킬(Q, F, G, Shift, R)은 하나씩 이 모듈에 추가한다.

signal cooldown_returned(action: StringName)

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
## 도착 지점에서 빈 공간을 찾아 넓혀 가는 간격(px)과 한 바퀴에 살피는 방향 수
const SHIFT_SEARCH_STEP: float = 4.0
const SHIFT_SEARCH_DIRECTIONS: int = 24
## 찾은 자리를 원래 도착 지점 쪽으로 바짝 붙이는 횟수 (4px을 0.25px까지)
const SHIFT_REFINE_STEPS: int = 4
## 몸을 이만큼 줄여서 훑는다. 엔진은 시작할 때 이미 닿아 있는 지형을 무시하므로, 그대로 훑으면 딛고 선 바닥을 뚫고 내려간다.
const SHIFT_SWEEP_SKIN: float = 0.1
## 빈 자리를 볼 때 봐주는 겹침(px). 딛고 선 바닥에 살짝 닿은 것까지 막혔다고 보지 않게 한다.
const FREE_SKIN: float = 0.5
const SHIFT_TINT: Color = Color(0.96, 0.34, 0.42, 0.42)
## 충돌 레이어 BLOCK_STORY (5번째 = 16)
const STORY_MASK: int = 16
const MAX_PATH_HITS: int = 16
## 길 찾기가 벽에서 띄워 준 만큼 양 끝이 어긋나는 것을 봐주는 거리(px)
const DETOUR_SNAP: float = 14.0
const Q_TINT: Color = Color(1.0, 0.11, 0.15, 0.85)
## 대시 잔상의 색. 혈월의 이동 능력은 붉은 잔상이다. (GDD 3.2)
const DASH_TINT: Color = Color(1.0, 0.13, 0.17, 0.55)
const AIR_DASH_TINT: Color = Color(1.0, 0.20, 0.20, 0.85)
## 기술을 쓴 뒤 자세를 붙잡아 두는 시간 (초). 조작은 막지 않는 그림일 뿐이다.
const LUNGE_POSE_TIME: float = 0.24
const CAST_POSE_TIME: float = 0.28
const MOON_POSE_TIME: float = 0.55
const SHIFT_POSE_TIME: float = 0.14
## 잔영이 출발점부터 차례로 타 사라지게 하는 간격 (초)
const GHOST_STAGGER: float = 0.028
## 잔영 사이의 간격(px). 이보다 촘촘하면 서로 뭉쳐 윤곽이 사라진다.
const GHOST_SPACING: float = 40.0
const F_CUT_ANGLE: float = -0.5

var _steps: Array[AttackStep] = []
var _q_cooldown_left: float = 0.0
var _q_chain: int = 0
var _q_chain_left: float = 0.0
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
var _ward: FxQuad
## 보스 상한 때문에 E의 추가 피해를 폭발 피해에 합쳐 넣을 때 개별 추가 피해를 건너뛴다.
var _skip_bonus_damage: bool = false
var _batching_marks: bool = false
var _reset_pending: bool = false


func _on_setup() -> void:
	_build_attack_steps()
	_setup_skills([SKILL_F, SKILL_R, SKILL_G, SKILL_SHIFT, SKILL_Q])
	GameState.mark_consumed.connect(_on_mark_consumed)
	GameState.cooldown_reset.connect(_on_cooldown_reset)
	_warm_up.call_deferred()


## 컨셉을 바꿀 때: 자세와 각성 연출을 거두고, 터지기 전의 낙인도 지운다. 남은 폭발 예약은 이 노드가 사라지며 함께 끊긴다.
func teardown() -> void:
	player.get_tree().call_group(SkillStroke.GROUP, &"queue_free")
	if _f_stance_left > 0.0:
		_end_stance(true)
	if is_instance_valid(_awake_aura):
		_awake_aura.detach()
	player.get_tree().call_group(BrandSeal.GROUP, "queue_free")


## 처음 쓰는 순간 화면이 끊기지 않도록 연출 셰이더를 시작할 때 한 번씩 그려 둔다. (보이지 않는다)
func _warm_up() -> void:
	HyeolwolFx.warm_up(player.get_parent(), player.global_position)
	player.spawn_afterimage(Color(Q_TINT, 0.0), HyeolwolFx.WARM_UP_TIME)


func _physics_process(delta: float) -> void:
	_q_cooldown_left = maxf(_q_cooldown_left - delta, 0.0)
	_q_chain_left = maxf(_q_chain_left - delta, 0.0)
	_g_cooldown_left = maxf(_g_cooldown_left - delta, 0.0)
	_shift_cooldown_left = maxf(_shift_cooldown_left - delta, 0.0)
	_r_cooldown_left = maxf(_r_cooldown_left - delta, 0.0)
	_update_awakening(delta)
	_f_cooldown_left = maxf(_f_cooldown_left - delta, 0.0)
	_update_stance(delta)
	_update_buffers(delta)
	if not player.is_skill_locked():
		_cast_buffered()
	_update_preview(delta)


func _cast_buffered() -> void:
	if _buffers[SKILL_F] > 0.0 and _f_cooldown_left <= 0.0 and _f_stance_left <= 0.0:
		_buffers[SKILL_F] = 0.0
		_start_stance()
	if _buffers[SKILL_R] > 0.0 and _r_cooldown_left <= 0.0:
		_buffers[SKILL_R] = 0.0
		_cast_moon_burst()
	if _buffers[SKILL_G] > 0.0 and _g_cooldown_left <= 0.0 and _try_brand():
		_buffers[SKILL_G] = 0.0
	if _buffers[SKILL_SHIFT] > 0.0 and _shift_cooldown_left <= 0.0 and _try_moon_move():
		_buffers[SKILL_SHIFT] = 0.0
	if _buffers[SKILL_Q] > 0.0 and _q_cooldown_left <= 0.0 and _try_red_move():
		_buffers[SKILL_Q] = 0.0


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
		{"label": "Q", "left": _q_cooldown_left, "total": tuning.HW_Q_COOLDOWN * Loadout.skill_cooldown(&"skill_q")},
		{"label": "G", "left": _g_cooldown_left, "total": tuning.HW_G_COOLDOWN * Loadout.skill_cooldown(&"skill_g")},
		{"label": "Shift", "left": _shift_cooldown_left, "total": tuning.HW_SHIFT_COOLDOWN * Loadout.skill_cooldown(&"skill_shift")},
		{"label": "F", "left": _f_cooldown_left, "total": tuning.HW_F_COOLDOWN * Loadout.skill_cooldown(&"skill_f")},
		{"label": "R", "left": _r_cooldown_left, "total": tuning.HW_R_COOLDOWN * Loadout.skill_cooldown(&"skill_r")},
	]
	if is_awake():
		list.append({"label": "각성", "left": _awake_left, "total": tuning.HW_R_AWAKE_TIME, "active": true})
	return list


func combo_window() -> float:
	return tuning.HW_COMBO_WINDOW


func dash_tint(is_air: bool) -> Color:
	return AIR_DASH_TINT if is_air else DASH_TINT


func is_awake() -> bool:
	return _awake_left > 0.0


## 각성 중에는 표식 최대치가 늘어난다. (GDD 7.2)
func mark_max() -> int:
	return tuning.HW_MARK_MAX_AWAKE if is_awake() else tuning.HW_MARK_MAX


func on_attack_start(step_index: int) -> FxQuad:
	return HyeolwolFx.slash(player.get_parent(), _body_center(), player.facing, _steps[step_index], step_index)


## 7.1: 타격이 적중할 때마다 표식 1개를 부여한다. 최대치에서는 아무 일도 없다.
func on_attack_hit(target: Enemy, step_index: int) -> void:
	target.take_damage(tuning.BASE_DAMAGE * _steps[step_index].damage_mult, player)
	if not target.is_dead:
		target.mark.add(1, mark_max())


func on_melee_contact(at: Vector2, step_index: int) -> void:
	HyeolwolFx.basic_hit(player.get_parent(), at, player.facing, step_index, player.is_on_floor() and not player.is_swimming())


# --- Q 붉은 이동 (GDD 7.3, 7.4) ---

## Q의 대상. 마우스는 커서에 가장 가까운 적, 패드는 스틱 방향(없으면 바라보는 쪽)에 가장 가까운 적이다. (GDD 4장, 7.4)
func _pick_index(centers: Array[Vector2]) -> int:
	var stick: Vector2 = _stick()
	if stick != Vector2.ZERO:
		return RedMove.nearest_to_direction(centers, _body_center(), stick)
	if InputRouter.aims_forward():
		return RedMove.nearest_in_front(centers, _body_center(), player.facing)
	return RedMove.nearest_index(centers, _cursor_world())


func _screen_rect() -> Rect2:
	var viewport: Viewport = player.get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()


## 후보 하나의 도착 정보. 갈 수 없는 적이면 빈 Dictionary. line은 몸 중심이 지나는 길이다.
## 도착 자리가 지형 속이면 반대편을 시도한다. 곧게 갈 수 없으면 틈을 따라 돌아간다. (7.4 지형 처리 1, 2차)
func _plan_for(enemy: Enemy) -> Dictionary:
	var side: int = RedMove.arrival_side(player.global_position.x, enemy.global_position.x, player.facing, _q_last_side)
	var blocked: Array[Dictionary] = []
	for s in [side, -side]:
		var arrival := Vector2(enemy.global_position.x + s * tuning.HW_Q_ARRIVE_OFFSET, enemy.global_position.y)
		if not _is_free(arrival):
			continue
		var goal: Vector2 = arrival + Vector2(0.0, BODY_CENTER_Y)
		var plan: Dictionary = {"enemy": enemy, "arrival": arrival, "facing": -s, "side": s, "line": PackedVector2Array([_body_center(), goal])}
		if _is_path_clear(_body_center(), goal):
			return plan
		blocked.append(plan)
	for plan in blocked:
		plan["line"] = _detour(plan["line"])
		if not (plan["line"] as PackedVector2Array).is_empty():
			return plan
	return {}


## 벽을 돌아가는 길. 직선 거리의 HW_Q_DETOUR_RATIO배보다 길거나 이어지지 않으면 빈 배열. (7.4 지형 처리 2차)
func _detour(straight: PackedVector2Array) -> PackedVector2Array:
	var from: Vector2 = straight[0]
	var to: Vector2 = straight[1]
	var map: RID = player.get_world_2d().navigation_map
	if not map.is_valid() or NavigationServer2D.map_get_iteration_id(map) == 0:
		return PackedVector2Array()
	var line: PackedVector2Array = NavigationServer2D.map_get_path(map, from, to, true)
	# 막힌 곳이면 가장 가까운 데까지만 가는 길이 나온다. 끝이 도착 자리가 아니면 못 가는 적이다.
	if line.size() < 2 or line[-1].distance_to(to) > DETOUR_SNAP or line[0].distance_to(from) > DETOUR_SNAP:
		return PackedVector2Array()
	line[0] = from
	line[-1] = to
	if RedMove.path_length(line) > from.distance_to(to) * tuning.HW_Q_DETOUR_RATIO:
		return PackedVector2Array()
	for i in range(1, line.size()):
		if not _is_path_clear(line[i - 1], line[i]):
			return PackedVector2Array()
	return line


## 몸이 들어갈 빈 자리인지 본다. 엔진의 test_move는 벽에 몇 px 파묻힌 자리도 밀어내면 된다며 통과시켜서 직접 겹쳐 본다.
func _is_free(feet: Vector2) -> bool:
	return player.get_world_2d().direct_space_state.intersect_shape(_free_query(feet), 1).is_empty()


func _free_query(feet: Vector2) -> PhysicsShapeQueryParameters2D:
	var query: PhysicsShapeQueryParameters2D = _body_query(feet, FREE_SKIN)
	query.collision_mask = WALL_MASK
	var excluded: Array[RID] = []
	for node in player.get_tree().get_nodes_in_group(TestBlock.ONE_WAY_GROUP):
		excluded.append((node as CollisionObject2D).get_rid())
	query.exclude = excluded
	return query


## feet에 선 몸 모양을 사방으로 skin만큼 줄인 검사 도형
func _body_query(feet: Vector2, skin: float) -> PhysicsShapeQueryParameters2D:
	var body: RectangleShape2D = (player.get_node("CollisionShape2D") as CollisionShape2D).shape
	var shape := RectangleShape2D.new()
	shape.size = body.size - Vector2.ONE * skin * 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, feet + Vector2(0.0, BODY_CENTER_Y))
	return query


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
	var enemies: Array[Enemy] = []
	var centers: Array[Vector2] = []
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or not screen.has_point(enemy.global_position + Vector2(0.0, BODY_CENTER_Y)):
			continue
		enemies.append(enemy)
		centers.append(enemy.global_position + Vector2(0.0, BODY_CENTER_Y))
	# 가장 가까운 후보부터 검사해 첫 성공에서 멈춘다. 미리보기 때 화면 전체를 길 찾기하지 않는다.
	while not centers.is_empty():
		var index: int = _pick_index(centers)
		if index < 0:
			break
		var plan: Dictionary = _plan_for(enemies[index])
		if not plan.is_empty():
			return plan
		centers.remove_at(index)
		enemies.remove_at(index)
	return {}


func _update_preview(delta: float) -> void:
	if not _preview.begin(delta, _body_center(), not player.is_skill_locked(), player.health > 0.0):
		return
	if _q_cooldown_left <= 0.0 and GameState.has_ability(SKILL_Q):
		var plan: Dictionary = _pick_q_plan()
		if not plan.is_empty():
			var target: Enemy = plan["enemy"]
			_preview.red_move(plan["line"], target.global_position + Vector2(0, BODY_CENTER_Y), tuning.HW_Q_PATH_WIDTH)
	if _g_cooldown_left <= 0.0 and GameState.has_ability(SKILL_G):
		var target: Enemy = _brand_target()
		_preview.brand(_cursor_world() if target == null else target.global_position + Vector2(0, BODY_CENTER_Y), target == null)
	if _shift_cooldown_left <= 0.0 and GameState.has_ability(SKILL_SHIFT):
		var destination: Vector2 = _shift_destination(player.global_position, _shift_direction())
		if destination != player.global_position:
			var target: Enemy = _shift_target(destination + Vector2(0, BODY_CENTER_Y))
			_preview.shift(destination, Vector2.INF if target == null else target.global_position + Vector2(0, BODY_CENTER_Y))


func _try_red_move() -> bool:
	var plan: Dictionary = _pick_q_plan()
	if plan.is_empty():
		return false
	var target: Enemy = plan["enemy"]
	var arrival: Vector2 = plan["arrival"]
	var line: PackedVector2Array = plan["line"]
	var hit_enemies: Array[Enemy] = _enemies_along(line, target.global_position + Vector2(0.0, BODY_CENTER_Y))
	if not hit_enemies.has(target):
		hit_enemies.append(target)
	# 쿨타임은 표식을 소모하지 않은 Q에만 돈다. 소모하면 아래 신호가 곧바로 되돌린다. (7.4)
	_q_cooldown_left = tuning.HW_Q_COOLDOWN * Loadout.skill_cooldown(&"skill_q")
	_q_last_side = plan["side"]
	var marked: bool = target.mark.count > 0
	var last: bool = target.mark.count == 1
	_q_chain = mini(_q_chain + 1 if _q_chain_left > 0.0 else 1, mark_max()) if marked else 0
	_q_chain_left = HyeolwolFx.CHAIN_WINDOW if marked and not last else 0.0
	_spawn_q_trail(line)
	var previous_hp := target.hp
	var center := target.global_position + Vector2.DOWN * BODY_CENTER_Y
	var along := line[-2].direction_to(line[-1])
	if along.is_zero_approx():
		along = Vector2(plan["facing"], 0.0)
	var hits: Array[Vector2] = []
	player.enter_skill(arrival, plan["facing"], tuning.HW_Q_RECOVERY_TIME, tuning.HW_Q_INVULN_TIME)
	player.hold_pose(BodyPose.lunge(), LUNGE_POSE_TIME)
	# 본 타격이 막타여도 사망 정리가 표식을 먼저 지워 초기화를 잃지 않게 한다.
	target.mark.consume(1)
	for enemy in hit_enemies:
		var before := previous_hp if enemy == target else enemy.hp
		var contact := center if enemy == target else _route_contact(line, center, enemy)
		enemy.take_damage(tuning.BASE_DAMAGE * _q_damage_mult() * Loadout.skill_power(&"skill_q"), player)
		_skill_contact(enemy, before, contact, along, SKILL_Q, enemy == target, marked and enemy == target)
		if enemy.hp < before:
			hits.append(contact)
	HyeolwolFx.q_path(player.get_parent(), line, hits, player.facing, center, _q_chain, last, target.hp < previous_hp)
	GameState.hit_stop(tuning.HIT_STOP_TIME)
	GameState.skill_used.emit(SKILL_Q)
	return true


## 각성 중에는 Q 피해가 늘어난다. (GDD 7.8)
## 표식을 주는 스킬은 2단계부터 표식을 하나 더 준다 (GDD 3.8)
func _mark_upgrade(skill_id: StringName) -> int:
	return 1 if Loadout.skill_level(skill_id) >= 2 else 0


func _q_damage_mult() -> float:
	var bonus: float = tuning.HW_R_AWAKE_Q_BONUS if is_awake() else 0.0
	return tuning.HW_Q_DAMAGE_MULT * (1.0 + bonus)


## 지나는 길 전체에서 맞는 적. 마지막 구간은 도착 자리가 아니라 대상 중심까지 잰다.
func _enemies_along(line: PackedVector2Array, target: Vector2) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for i in range(1, line.size()):
		var to: Vector2 = target if i == line.size() - 1 else line[i]
		for enemy in _enemies_on_path(line[i - 1], to):
			if not found.has(enemy):
				found.append(enemy)
	return found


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
## 도착점에 가까울수록 진하고 늦게 사라져 어느 쪽으로 갔는지 읽힌다.
func _spawn_trail(line: PackedVector2Array, tint: Color, pose: BodyPose) -> void:
	var from: Vector2 = player.global_position
	var count: int = clampi(int(line[0].distance_to(line[-1]) / GHOST_SPACING), 2, tuning.HW_Q_GHOST_COUNT)
	for i in count:
		var k: float = float(i) / count
		player.global_position = line[int(k * (line.size() - 1))]
		# 뛰쳐나가는 자세에서 마지막 자세로 이어지게 해 움직임이 읽히게 한다
		var step_pose: BodyPose = BodyPose.between(BodyPose.dash(), pose, k)
		player.spawn_afterimage(Color(tint, tint.a * lerpf(0.40, 1.0, k)), tuning.HW_Q_GHOST_FADE, step_pose, i * GHOST_STAGGER)
	player.global_position = from


## 두 발 위치 사이를 잔상 개수만큼 곧게 나눈 점
func _straight_line(from: Vector2, to: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in tuning.HW_Q_GHOST_COUNT + 1:
		line.append(from.lerp(to, float(i) / tuning.HW_Q_GHOST_COUNT))
	return line


## 우회 시 검흔이 벽을 가로지르지 않도록 실제 꺾인 선에서 가장 가까운 자리를 쓴다.
func _route_contact(line: PackedVector2Array, center: Vector2, enemy: Enemy) -> Vector2:
	var body := enemy.global_position + Vector2.DOWN * BODY_CENTER_Y
	var nearest := body
	var best := INF
	for i in range(1, line.size()):
		var end := center if i == line.size() - 1 else line[i]
		var point := Geometry2D.get_closest_point_to_segment(body, line[i - 1], end)
		var d := point.distance_squared_to(body)
		if d < best:
			nearest = point
			best = d
	return SkillStroke.surface(enemy, nearest)


func _spawn_q_trail(line: PackedVector2Array) -> void:
	var feet := PackedVector2Array()
	for point in RedMove.resample(line, tuning.HW_Q_GHOST_COUNT):
		feet.append(point - Vector2(0.0, BODY_CENTER_Y))
	_spawn_trail(feet, HyeolwolFx.chain_color(_q_chain), BodyPose.lunge())


# --- G 붉은 낙인 (GDD 7.3, 7.6) ---

## 커서에서 HW_G_SELECT_RANGE 안의 가장 가까운 적에게 표식을 주고, 잠시 뒤 전부 터뜨린다.
## 대상이 없으면 발동하지 않고 쿨타임도 돌지 않는다.
func _brand_target() -> Enemy:
	var enemies: Array[Enemy] = []
	var centers: Array[Vector2] = []
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null:
			enemies.append(enemy)
			centers.append(enemy.global_position + Vector2(0.0, BODY_CENTER_Y))
	var index: int = MarkMath.nearest_within(centers, _cursor_world(), tuning.HW_G_SELECT_RANGE)
	return null if index < 0 else enemies[index]


func _try_brand() -> bool:
	var target: Enemy = _brand_target()
	if target == null:
		return false
	_g_cooldown_left = tuning.HW_G_COOLDOWN * Loadout.skill_cooldown(&"skill_g")
	target.mark.add(tuning.HW_G_MARK_COUNT + _mark_upgrade(&"skill_g"), mark_max())
	HyeolwolFx.brand_cast(player.get_parent(), target, tuning.HW_G_DELAY)
	if not player.is_skill_locked():
		player.hold_pose(BodyPose.cast(), CAST_POSE_TIME)
	GameState.skill_used.emit(SKILL_G)
	# 타이머가 도는 동안 대상이 사라질 수 있어 폭발 시점에 다시 확인한다.
	player.get_tree().create_timer(tuning.HW_G_DELAY, false).timeout.connect(_detonate_brand.bind(weakref(target)))
	return true


## 남은 표식 수에 비례해 폭발한다. 그 사이 Q로 소모했으면 그만큼 약하다. 대상이 죽었으면 취소. (7.6)
func _detonate_brand(recipient: WeakRef) -> void:
	var target := recipient.get_ref() as Enemy
	if target == null or not target.is_inside_tree() or target.is_queued_for_deletion() or target.hp <= 0.0 or target.mark.count <= 0:
		return
	if not is_inside_tree() or player.concept != self:
		return
	var count: int = target.mark.count
	if _burst_marks(target, tuning.HW_G_BURST_MULT * Loadout.skill_power(&"skill_g"), true):
		HyeolwolFx.brand_burst(player.get_parent(), target.global_position + Vector2(0.0, BODY_CENTER_Y), count)


## 표식을 전부 터뜨린다(G, R 공통). 보스 상한은 E의 추가 피해까지 합친 폭발 전체에 걸어야 해서
## 합산해 한 번에 넣고 E의 개별 피해는 끈다. Q 초기화는 신호로 이어서 발동한다.
## with_moon은 터지는 자리에 달을 띄울지 정한다. (연출만 바뀐다)
func _burst_marks(target: Enemy, per_mark_mult: float, with_moon: bool, primary: bool = true) -> bool:
	var count: int = target.mark.count
	if count <= 0:
		return false
	var per_mark: float = per_mark_mult + tuning.HW_MARK_BONUS_MULT
	var damage: float = MarkMath.burst_damage(count, per_mark, tuning.BASE_DAMAGE, target.is_boss, target.max_hp, tuning.BOSS_BURST_CAP)
	var at := target.global_position + Vector2(0.0, BODY_CENTER_Y)
	var before := target.hp
	_skip_bonus_damage = true
	target.mark.consume(count)
	_skip_bonus_damage = false
	target.take_burst(damage, player)
	_skill_contact(target, before, at, Vector2.UP if with_moon else _body_center().direction_to(at), SKILL_G if with_moon else SKILL_R, primary, true)
	if target.hp < before:
		HyeolwolFx.mark_burst(player.get_parent(), at, count, with_moon)
	GameState.hit_stop(tuning.HIT_STOP_TIME)
	return target.hp < before


# --- F 붉은 잔영 (GDD 7.3, 7.5) ---

## 자세에 들어가면 쿨타임이 돌기 시작한다. 피격이 없으면 끝날 때 절반만 소모한 것으로 되돌린다.
func _start_stance() -> void:
	_f_cooldown_left = tuning.HW_F_COOLDOWN * Loadout.skill_cooldown(&"skill_f")
	_f_stance_left = tuning.HW_F_STANCE_TIME
	player.set_visual_tint(F_STANCE_TINT)
	player.hold_pose(BodyPose.guard(), tuning.HW_F_STANCE_TIME)
	_ward = HyeolwolFx.stance(player, Vector2(0.0, BODY_CENTER_Y), tuning.HW_F_STANCE_TIME)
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
	player.release_pose()
	if is_instance_valid(_ward):
		_ward.queue_free()
	if countered:
		return
	HyeolwolFx.stance_fade(player.get_parent(), _body_center())
	var consumed: float = tuning.HW_F_COOLDOWN * Loadout.skill_cooldown(&"skill_f") * tuning.HW_F_MISS_COOLDOWN_RATIO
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
	SkillStroke.paint(player.get_parent(), SkillStroke.Motif.FOLD, _body_center(), Vector2.RIGHT, 0.34, 1.0, HyeolwolFx.RED, true)
	var target: Enemy = source as Enemy
	if target == null:
		target = _nearest_enemy()
	if target == null:
		return
	target.mark.add(tuning.HW_F_MARK_COUNT + _mark_upgrade(&"skill_f"), mark_max())
	var side: int = int(signf(target.global_position.x - player.global_position.x))
	if side == 0:
		side = player.facing
	if not _teleport_behind(target, side):
		# 갈 자리가 없으면 이동을 취소하고 쿨타임을 돌려준다. 공격을 막은 것과 표식은 그대로다. (GDD 3.3)
		_f_cooldown_left = 0.0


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


## 적의 뒤쪽(플레이어가 있던 반대쪽)으로 간다. 지형에 막히면 반대편으로 보정하고, 둘 다 막히면 옮기지 않고 false.
func _teleport_behind(target: Enemy, side: int) -> bool:
	for s in [side, -side]:
		var arrival := Vector2(target.global_position.x + s * tuning.HW_F_BEHIND_OFFSET, target.global_position.y)
		if not _is_free(arrival):
			continue
		var body := Vector2(0.0, BODY_CENTER_Y)
		var from: Vector2 = player.global_position
		if _crosses_story_wall(from + body, arrival + body):
			continue
		# 원래 서 있던 자리에 붉은 잔영을 길게 남긴다. 스킬 이름 그대로의 연출이다.
		player.spawn_cut_afterimage(F_AFTERIMAGE_TINT, F_AFTERIMAGE_FADE, F_CUT_ANGLE)
		_spawn_trail(_straight_line(from, arrival), Q_TINT, BodyPose.lunge())
		HyeolwolFx.counter(player.get_parent(), from + body, target.global_position + body, arrival + body, player.facing)
		player.teleport_to(arrival, -s)
		player.hold_pose(BodyPose.lunge(), LUNGE_POSE_TIME)
		player._visual.cast_follow(&"counter")
		GameState.hit_stop(tuning.HIT_STOP_TIME)
		return true
	return false


## 통과 불가 벽은 어떤 이동기로도 넘을 수 없다. (GDD 3.3)
func _crosses_story_wall(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, STORY_MASK)
	query.hit_from_inside = true
	return not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# --- R 붉은 달의 폭발과 각성 (GDD 7.3, 7.8) ---

## 범위 안 모든 적의 표식을 터뜨리고 각성에 들어간다. 적이 없어도 각성은 시작된다.
func _cast_moon_burst() -> void:
	_r_cooldown_left = tuning.HW_R_COOLDOWN * Loadout.skill_cooldown(&"skill_r")
	_batching_marks = true
	var primary := true
	for enemy in _enemies_in_radius():
		if _burst_marks(enemy, tuning.HW_R_BURST_MULT * Loadout.skill_power(&"skill_r"), false, primary):
			primary = false
	_batching_marks = false
	if _reset_pending:
		_reset_q()
	_awake_left = tuning.HW_R_AWAKE_TIME
	_awake_tick_left = tuning.HW_R_AWAKE_TICK
	HyeolwolFx.moon_burst(player.get_parent(), _body_center(), tuning.HW_R_RADIUS)
	player.hold_pose(BodyPose.cast(), MOON_POSE_TIME)
	_awake_aura = AwakeningAura.attach(player, tuning.HW_R_RADIUS)
	GameState.skill_used.emit(SKILL_R)


## 범위(R과 같은 원) 안의 적. 1초 틱과 폭발 때만 부른다. 매 프레임 계산하지 않는다. (7.8)
func _enemies_in_radius() -> Array[Enemy]:
	return _enemies_within(_body_center(), tuning.HW_R_RADIUS)


func _update_awakening(delta: float) -> void:
	if not is_awake():
		return
	_awake_left -= delta
	_awake_tick_left -= delta
	if is_instance_valid(_awake_aura):
		_awake_aura.set_remaining(_awake_left / tuning.HW_R_AWAKE_TIME)
	if _awake_tick_left <= 0.0:
		_awake_tick_left += tuning.HW_R_AWAKE_TICK
		_awake_tick()
	if _awake_left <= 0.0:
		_end_awakening()


## 1초마다 범위 안 모든 적에게 표식을 준다.
func _awake_tick() -> void:
	for enemy in _enemies_in_radius():
		enemy.mark.add(tuning.HW_R_AWAKE_MARK_COUNT, mark_max())
	if is_instance_valid(_awake_aura):
		_awake_aura.pulse()


## 각성이 끝나면 최대치가 줄어드니 7개였던 적은 5개로 자른다. 터뜨림이 아니라서 신호가 없다.
func _end_awakening() -> void:
	_awake_left = 0.0
	if is_instance_valid(_awake_aura):
		_awake_aura.detach()
	_awake_aura = null
	HyeolwolFx.awake_end(player.get_parent(), _body_center())
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null:
			enemy.mark.clamp_to(tuning.HW_MARK_MAX)


# --- Shift 달의 이동 (GDD 7.3, 7.7) ---

## 커서 방향으로 96px. 일반 벽(WALL_PASSABLE)은 통과하지만 지형(GROUND)과 통과 불가 벽(BLOCK_STORY)에는 막힌다.
## 이동 직후 무적은 없다.
func _try_moon_move() -> bool:
	var direction: Vector2 = _shift_direction()
	var start: Vector2 = player.global_position
	var destination: Vector2 = _shift_destination(start, direction)
	# 갈 자리가 없으면 이동을 취소한다. 쿨타임도 돌지 않는다. (GDD 3.3)
	if destination == start:
		return false
	_shift_cooldown_left = tuning.HW_SHIFT_COOLDOWN * Loadout.skill_cooldown(&"skill_shift")
	_play_shift_effect(start, destination)
	var facing: int = int(signf(direction.x)) if absf(direction.x) > 0.01 else player.facing
	player.teleport_to(destination, facing)
	player.hold_pose(BodyPose.dash(), SHIFT_POSE_TIME)
	_mark_at_arrival(destination + Vector2(0.0, BODY_CENTER_Y))
	GameState.skill_used.emit(SKILL_SHIFT)
	return true


func _shift_direction() -> Vector2:
	var to_cursor: Vector2 = _cursor_world() - _body_center()
	return to_cursor.normalized() if to_cursor.length() > 1.0 else Vector2(player.facing, 0.0)


## 96px 앞이 비어 있으면 그대로, 지형 속이거나 막는 지형 너머면 거기서 가장 가까운 빈 자리로 보정한다. (3.3, 7.7)
## 출발점보다 나은 자리가 없으면 start를 돌려준다.
func _shift_destination(start: Vector2, direction: Vector2) -> Vector2:
	var goal: Vector2 = start + direction * tuning.HW_SHIFT_DISTANCE
	# 보정 후보마다 도형을 할당하고 방 전체 발판을 수집하지 않도록 한 번의 탐색에서 재사용한다.
	var sweep: PhysicsShapeQueryParameters2D = _body_query(start, SHIFT_SWEEP_SKIN)
	sweep.collision_mask = SHIFT_BLOCK_MASK
	sweep.exclude = _platforms_overhead(start)
	var can_land: Callable = _can_shift_to.bind(start, _free_query(start), sweep)
	if can_land.call(goal):
		return goal
	var radius: float = SHIFT_SEARCH_STEP
	while radius < tuning.HW_SHIFT_DISTANCE:
		# 위쪽부터 살펴 바닥에 걸린 경우 그대로 바닥 위로 올라오게 한다
		for i in SHIFT_SEARCH_DIRECTIONS:
			var offset: Vector2 = Vector2.UP.rotated(TAU * i / SHIFT_SEARCH_DIRECTIONS) * radius
			if can_land.call(goal + offset):
				return _pull_toward(can_land, goal, offset)
		radius += SHIFT_SEARCH_STEP
	return start


## 찾은 자리에서 도착 지점 쪽으로 빈 공간이 끝나는 데까지 다가간다.
func _pull_toward(can_land: Callable, goal: Vector2, offset: Vector2) -> Vector2:
	var far: float = offset.length()
	var near: float = maxf(far - SHIFT_SEARCH_STEP, 0.0)
	var direction: Vector2 = offset.normalized()
	for i in SHIFT_REFINE_STEPS:
		var middle: float = (near + far) * 0.5
		if can_land.call(goal + direction * middle):
			far = middle
		else:
			near = middle
	return goal + direction * far


## 몸이 들어갈 빈 자리이고, 가는 길에 막는 지형이 없는지 본다. 일반 벽(WALL_PASSABLE)은 길을 막지 않는다.
func _can_shift_to(destination: Vector2, start: Vector2, occupancy: PhysicsShapeQueryParameters2D, sweep: PhysicsShapeQueryParameters2D) -> bool:
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	occupancy.transform = Transform2D(0.0, destination + Vector2(0, BODY_CENTER_Y))
	if not space.intersect_shape(occupancy, 1).is_empty():
		return false
	sweep.motion = destination - start
	var fractions: PackedFloat32Array = space.cast_motion(sweep)
	return fractions.is_empty() or fractions[0] >= 1.0


## 얇은 발판은 아래에서 위로는 뚫고 올라갈 수 있다. 딛고 선 발판은 바닥이므로 그대로 막는다.
func _platforms_overhead(start: Vector2) -> Array[RID]:
	var found: Array[RID] = []
	for node in player.get_tree().get_nodes_in_group(TestBlock.ONE_WAY_GROUP):
		var platform: CollisionObject2D = node as CollisionObject2D
		if platform != null and platform.global_position.y < start.y - 1.0:
			found.append(platform.get_rid())
	return found


## 도착 지점 반지름 안의 적 한 명에게 표식을 준다. 대상 선택은 MarkMath에 있다. (7.7)
func _mark_at_arrival(center: Vector2) -> void:
	var recipient: Enemy = _shift_target(center)
	if recipient != null:
		recipient.mark.add(tuning.HW_SHIFT_MARK_COUNT + _mark_upgrade(&"skill_shift"), mark_max())
		HyeolwolFx.shift_mark(player.get_parent(), center, recipient.global_position + Vector2(0, BODY_CENTER_Y))


func _shift_target(center: Vector2) -> Enemy:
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
	return null if index < 0 else enemies[index]


func _play_shift_effect(start: Vector2, destination: Vector2) -> void:
	_spawn_trail(FxRibbon.arc_points(start, destination, HyeolwolFx.SHIFT_LIFT), SHIFT_TINT, BodyPose.dash())
	var body: Vector2 = Vector2(0.0, BODY_CENTER_Y)
	var facing: int = 1 if destination.x >= start.x else -1
	HyeolwolFx.shift(player.get_parent(), start + body, destination + body, facing)


func _on_cooldown_reset(skill_id: StringName) -> void:
	if skill_id == SKILL_Q:
		if _q_cooldown_left > 0.0:
			cooldown_returned.emit(skill_id)
		_q_cooldown_left = 0.0


## 7.2 붉은 기운(E): 표식이 터질 때마다 개당 추가 피해, Q 쿨타임 초기화.
## 터뜨림은 신호로 들어오므로 어떤 스킬이 터뜨렸는지 신경 쓰지 않는다.
func _on_mark_consumed(target: Node, count: int) -> void:
	if not is_instance_valid(target) or not target is Enemy:
		return
	var enemy := target as Enemy
	var points := enemy.mark.burst_points(count)
	SkillStroke.recall(player.get_parent(), enemy.global_position + Vector2.DOWN * BODY_CENTER_Y, points, HyeolwolFx.RED)
	HyeolwolFx.mark_shatter(player.get_parent(), points)
	if not _skip_bonus_damage:
		(target as Enemy).take_damage(count * tuning.BASE_DAMAGE * tuning.HW_MARK_BONUS_MULT, player, true)
	if _batching_marks:
		_reset_pending = true
	else:
		_reset_q()


func _reset_q() -> void:
	_reset_pending = false
	HyeolwolFx.q_ready(player, Vector2(player.facing * 10.0, BODY_CENTER_Y))
	GameState.cooldown_reset.emit(SKILL_Q)
