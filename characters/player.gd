class_name Player
extends CharacterBody2D
## 두 컨셉이 공유하는 플레이어. 이동, 점프, 대시와 기본 공격 상태가 공통이고, 컨셉별 공격과 스킬은 concept 모듈이 맡는다.

enum State { GROUND, AIR, DASH, ATTACK, SKILL }

signal health_changed(current: int, maximum: int)
signal died

## 적이 플레이어를 찾을 때 쓰는 그룹
const GROUP: StringName = &"player"
const BLINK_COUNT: int = 5
const BLINK_ALPHA: float = 0.35
const HURT_POSE_TIME: float = 0.22
const HURT_COLOR: Color = Color(1.0, 0.12, 0.14)

const HALF_WIDTH: float = 12.0
const BODY_CENTER_Y: float = -20.0
## 충돌 레이어 ENEMY (2번째 레이어 = 비트값 2)
const ENEMY_MASK: int = 2
const MAX_HITS_PER_ATTACK: int = 16

@export var tuning: Tuning
## 더블 점프는 1구역 보스 보상이다. 해금 시스템이 생기기 전까지 테스트를 위해 기본으로 켜 둔다.
@export var double_jump_unlocked: bool = true
## 공중 대시는 3구역 보스 보상이다. 마찬가지로 테스트를 위해 기본으로 켜 둔다.
@export var air_dash_unlocked: bool = true

var state: State = State.AIR
var facing: int = 1

var _jump_buffer_left: float = 0.0
var _dash_buffer_left: float = 0.0
var _coyote_left: float = 0.0
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _can_cut_jump: bool = false
var _air_jump_used: bool = false
var _spin_tween: Tween
var _air_dash_used: bool = false
var _dash_speed: float = 0.0
var _dash_is_air: bool = false
var _ghost_left: float = 0.0
var _tilt_tween: Tween
var _drop_platform: CollisionObject2D
var _drop_time_left: float = 0.0

var concept: ConceptBase
var _attack_steps: Array[AttackStep] = []
var _attack_buffer_left: float = 0.0
var _attack_index: int = 0
var _attack_time: float = 0.0
var _attack_hit_done: bool = false
var _attack_queued: bool = false
var _combo_window_left: float = 0.0
var _skill_recovery_left: float = 0.0
## 스킬 직후 무적 남은 시간. 피격 시스템이 생기면 이 값을 보고 피해를 무시한다.
var invulnerable_left: float = 0.0
var health: int = 0
## 체력 증가 아이템을 먹을수록 늘어난다. 방이 세이브를 읽어 정해 준다. (GDD 3.4)
var max_health: int = 0
var _blink_tween: Tween

@onready var _visual: PlayerVisual = $Visual


func _ready() -> void:
	add_to_group(GROUP)
	if max_health <= 0:
		max_health = tuning.PLAYER_MAX_HEALTH
	health = max_health
	_setup_concept()


## 컨셉은 세이브에 고정된 값이라 시작할 때 한 번만 만든다. (GDD 1장)
func _setup_concept() -> void:
	if GameState.concept == GameState.CONCEPT_CHEONGRYONG:
		concept = CheongryongConcept.new()
	else:
		concept = HyeolwolConcept.new()
	add_child(concept)
	concept.setup(self)
	_attack_steps = concept.get_attack_steps()


## 컨셉을 바꿔 끼운다. 정식 규칙에서는 세이브마다 고정이므로 테스트용 전환(ConceptSwitcher)에서만 부른다.
func change_concept(concept_id: StringName) -> void:
	_cancel_attack()
	# 두 컨셉은 콤보 타수가 달라 이어지던 콤보를 남겨 두면 없는 타를 찾게 된다
	_attack_index = 0
	_attack_buffer_left = 0.0
	concept.teardown()
	remove_child(concept)
	concept.queue_free()
	release_pose()
	GameState.concept = concept_id
	_setup_concept()


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_buffer_inputs()
	if _can_start_dash():
		_cancel_attack()
		_start_dash()
	if state == State.DASH:
		_process_dash(delta)
	elif state == State.SKILL:
		_process_skill(delta)
	elif state == State.ATTACK:
		_process_attack(delta)
	elif _can_start_attack():
		_start_attack()
		_process_attack(delta)
	else:
		_process_move(delta)


func _update_timers(delta: float) -> void:
	_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)
	_dash_buffer_left = maxf(_dash_buffer_left - delta, 0.0)
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	invulnerable_left = maxf(invulnerable_left - delta, 0.0)
	_update_drop_through(delta)
	_update_combo_timers(delta)
	if is_on_floor():
		_coyote_left = tuning.COYOTE_TIME
		_air_jump_used = false
		_air_dash_used = false
		_stop_spin()
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)


func _buffer_inputs() -> void:
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_left = tuning.INPUT_BUFFER_TIME
	if Input.is_action_just_pressed("dash"):
		_dash_buffer_left = tuning.INPUT_BUFFER_TIME
	if Input.is_action_just_pressed("attack"):
		_attack_buffer_left = tuning.INPUT_BUFFER_TIME
		_attack_queued = state == State.ATTACK


## 스틱을 살짝 기울여도 속도가 일정하도록 방향만 쓴다. (GDD의 이동 속도는 한 가지 값이다)
func _input_direction() -> int:
	return int(signf(Input.get_axis("move_left", "move_right")))


func _set_facing(direction: int) -> void:
	if direction == 0:
		return
	facing = direction
	_visual.scale.x = direction


# --- 이동과 점프 ---

func _process_move(delta: float) -> void:
	var direction: int = _input_direction()
	_set_facing(direction)
	_apply_run(direction, delta)
	_try_jump()
	_cut_jump_on_release()
	# 중력을 이동 앞뒤로 반씩 나눠 적용해야 프레임 간격과 상관없이 점프 높이가 GDD 값과 맞는다.
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	state = State.GROUND if is_on_floor() else State.AIR


func _apply_run(direction: int, delta: float) -> void:
	var rate: float = tuning.MOVE_DECEL if direction == 0 else tuning.MOVE_ACCEL
	velocity.x = move_toward(velocity.x, direction * _move_speed(), rate * delta)


func _move_speed() -> float:
	return tuning.MOVE_SPEED * concept.move_speed_mult()


func _try_jump() -> void:
	if _jump_buffer_left <= 0.0:
		return
	# S+Space는 얇은 발판 위에서만 내려가기다. 그 외에는 평소처럼 점프한다.
	if Input.is_action_pressed("move_down") and _try_drop_through():
		return
	# 지상 점프(코요테 포함)가 먼저다. 그래야 발판 끝에서 늦게 눌러도 더블 점프를 낭비하지 않는다.
	if _coyote_left > 0.0:
		_start_jump(tuning.jump_speed())
		Sfx.play(&"jump")
	elif double_jump_unlocked and not _air_jump_used:
		_air_jump_used = true
		_start_jump(tuning.double_jump_speed())
		Sfx.play(&"double_jump")
		_play_spin()


func _start_jump(speed: float) -> void:
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	_can_cut_jump = true
	velocity.y = -speed


func _cut_jump_on_release() -> void:
	if velocity.y >= 0.0:
		_can_cut_jump = false
	elif _can_cut_jump and not Input.is_action_pressed("jump"):
		_can_cut_jump = false
		velocity.y *= tuning.JUMP_CUT_RATIO


func _apply_gravity(delta: float) -> void:
	var gravity: float = tuning.rise_gravity()
	if velocity.y >= 0.0:
		gravity *= tuning.FALL_GRAVITY_SCALE
	velocity.y = minf(velocity.y + gravity * delta, tuning.MAX_FALL_SPEED)


# --- 기본 공격 (콤보 진행은 공통, 타의 수치와 효과는 컨셉이 정한다) ---

func _update_combo_timers(delta: float) -> void:
	_attack_buffer_left = maxf(_attack_buffer_left - delta, 0.0)
	if state == State.ATTACK or _attack_index == 0:
		return
	_combo_window_left -= delta
	if _combo_window_left <= 0.0:
		_attack_index = 0


func _can_start_attack() -> bool:
	return concept != null and not _attack_steps.is_empty() and _attack_buffer_left > 0.0


func _start_attack() -> void:
	_set_facing(_input_direction())
	_attack_buffer_left = 0.0
	_attack_queued = false
	_attack_time = 0.0
	_attack_hit_done = false
	state = State.ATTACK
	concept.on_attack_start(_attack_index)


func _process_attack(delta: float) -> void:
	var step: AttackStep = _attack_steps[_attack_index]
	_attack_time += delta
	if not _attack_hit_done and _attack_time >= step.hit_time:
		_attack_hit_done = true
		_apply_attack_hit(step)
	_apply_attack_motion(step, delta)
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	if _attack_time >= step.duration:
		_finish_attack_step()


## 판정 시점까지는 앞으로 나아가고(0이면 제자리), 그 뒤에는 멈춘다.
func _apply_attack_motion(step: AttackStep, delta: float) -> void:
	if _attack_time < step.hit_time and step.lunge_speed > 0.0:
		velocity.x = facing * step.lunge_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, tuning.MOVE_DECEL * delta)


## 판정 시점에 한 번만 몸 앞 사각형 안의 적을 모은다. 같은 적은 한 번만 맞는다.
func _apply_attack_hit(step: AttackStep) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(step.reach, step.height)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = ENEMY_MASK
	var center_x: float = HALF_WIDTH + step.reach * 0.5
	query.transform = Transform2D(0.0, global_position + Vector2(facing * center_x, BODY_CENTER_Y))
	var hit_enemies: Dictionary = {}
	for result in get_world_2d().direct_space_state.intersect_shape(query, MAX_HITS_PER_ATTACK):
		var enemy: Enemy = result["collider"] as Enemy
		if enemy == null or hit_enemies.has(enemy):
			continue
		hit_enemies[enemy] = true
		concept.on_attack_hit(enemy, _attack_index)
	if not hit_enemies.is_empty():
		GameState.hit_stop(tuning.HIT_STOP_TIME)


## 다음 타 입력이 이미 들어와 있으면 곧바로 이어 가고, 아니면 입력 대기 시간을 둔다.
func _finish_attack_step() -> void:
	_attack_index = (_attack_index + 1) % _attack_steps.size()
	if _attack_queued or _attack_buffer_left > 0.0:
		_start_attack()
		return
	state = State.GROUND if is_on_floor() else State.AIR
	_combo_window_left = concept.combo_window()


## 그림이 휘두름을 판정 시점에 맞출 때 읽는 값들. 0이면 치켜든 순간, 1이면 판정 시점이다.
func attack_index() -> int:
	return _attack_index


func attack_swing() -> float:
	return clampf(_attack_time / maxf(_attack_steps[_attack_index].hit_time, 0.001), 0.0, 1.0)


## 대시 같은 다른 행동이 공격을 끊으면 콤보는 처음부터 다시 시작한다.
func _cancel_attack() -> void:
	if state != State.ATTACK:
		return
	state = State.AIR
	_attack_index = 0
	_attack_queued = false


# --- 피격 (GDD 3.4) ---

## 적의 공격이 닿았을 때 부른다. 무적 중이면 무시하고, 컨셉이 막아 내면(혈월 F) 피해가 없다.
## unavoidable은 보스의 회피 불가 패턴 같은 막을 수 없는 공격이다. 피해를 입었으면 true.
func take_hit(source: Node, damage: int = 1, unavoidable: bool = false) -> bool:
	if invulnerable_left > 0.0 or health <= 0:
		return false
	if concept != null and concept.intercept_hit(source, unavoidable):
		return false
	health = maxi(health - damage, 0)
	invulnerable_left = tuning.PLAYER_HIT_INVULN
	health_changed.emit(health, max_health)
	_play_hit_blink()
	Sfx.play(&"hurt")
	_play_hurt_effect(source)
	if health <= 0:
		died.emit()
	return true


## 쉼터, 부활, 체력 증가 아이템이 체력을 바꾼다.
func set_health(value: int, maximum: int = max_health) -> void:
	max_health = maximum
	health = clampi(value, 0, max_health)
	health_changed.emit(health, max_health)


## 무적 시간 동안 깜빡여서 맞았음과 무적임을 알린다.
func _play_hit_blink() -> void:
	if _blink_tween != null:
		_blink_tween.kill()
	_visual.modulate.a = 1.0
	_blink_tween = create_tween().set_loops(BLINK_COUNT)
	var half: float = tuning.PLAYER_HIT_INVULN / (BLINK_COUNT * 2.0)
	_blink_tween.tween_property(_visual, "modulate:a", BLINK_ALPHA, half)
	_blink_tween.tween_property(_visual, "modulate:a", 1.0, half)


## 맞은 쪽 반대로 카메라가 밀리고 붉은 파편이 튄다. 몸은 밀리지 않는다. (넉백은 아직 없는 규칙이다)
func _play_hurt_effect(source: Node) -> void:
	var away: float = float(-facing)
	if source is Node2D:
		away = signf(global_position.x - (source as Node2D).global_position.x)
	var at: Vector2 = global_position + _visual.position
	var push := Vector2(away, -0.3)
	_visual.hold(BodyPose.hurt(), HURT_POSE_TIME)
	FxField.sparks(get_parent(), at, 16, push, 100.0, 260.0, HURT_COLOR)
	FxField.ink(get_parent(), at, 12, push, 120.0, 190.0, Color(0.05, 0.0, 0.02))
	FxLight.flash(get_parent(), at, HURT_COLOR, 90.0, 1.4, 0.3)
	ScreenFx.kick(self, push, 9.0)
	ScreenFx.shake(self, 0.55)
	ScreenFx.chroma(self, at, 5.0, 0.35)
	ScreenFx.flash(self, Color(HURT_COLOR, 0.28), 0.22)


## 스킬 자세 등을 색으로 보여 줄 때 쓴다. 깜빡임이 쓰는 투명도는 건드리지 않는다.
func set_visual_tint(tint: Color) -> void:
	_visual.modulate = Color(tint.r, tint.g, tint.b, _visual.modulate.a)


# --- 스킬 공통 (순간이동류 스킬이 쓰는 후딜과 무적. 스킬 자체는 컨셉이 정한다) ---

func is_skill_locked() -> bool:
	return state == State.SKILL


## 후딜과 무적 없이 자리만 옮기는 순간이동(Shift). 진행 중인 공격과 대시는 끊긴다.
func teleport_to(new_position: Vector2, new_facing: int) -> void:
	_cancel_attack()
	_stop_spin()
	global_position = new_position
	velocity.y = 0.0
	_set_facing(new_facing)
	if state == State.DASH:
		state = State.GROUND if is_on_floor() else State.AIR


## 잔영을 남긴다. 스킬 연출이 위치를 옮겨 가며 부른다. 자세를 주지 않으면 지금 모습을 본뜬다.
func spawn_afterimage(tint: Color, fade_time: float, pose: BodyPose = null, delay: float = 0.0) -> void:
	AfterImage.spawn(get_parent(), _visual, tint, fade_time, pose, delay)


## 그 자리에 남은 잔영이 angle 방향으로 베여 갈라진다.
func spawn_cut_afterimage(tint: Color, fade_time: float, angle: float) -> void:
	AfterImage.spawn_cut(get_parent(), _visual, tint, fade_time, angle)


## 스킬이 정해 주는 자세와 겉모습. 그림만 바뀌고 조작과 판정은 그대로다.
func hold_pose(pose: BodyPose, time: float) -> void:
	_visual.hold(pose, time)


func release_pose() -> void:
	_visual.release()


func set_awakened_look(active: bool) -> void:
	_visual.set_awakened(active)


## 용 상태 동안 머리에 뿔 모양의 기운이 돋는다.
func set_dragon_look(active: bool) -> void:
	_visual.set_dragon(active)


## 순간이동 직후: 진행 중이던 공격과 대시를 끊고, 후딜 동안 조작을 막고, 무적을 건다.
func enter_skill(new_position: Vector2, new_facing: int, recovery: float, invulnerable: float) -> void:
	_cancel_attack()
	_stop_spin()
	global_position = new_position
	velocity = Vector2.ZERO
	_set_facing(new_facing)
	_skill_recovery_left = recovery
	invulnerable_left = invulnerable
	state = State.SKILL


func _process_skill(delta: float) -> void:
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	_skill_recovery_left -= delta
	if _skill_recovery_left <= 0.0:
		state = State.GROUND if is_on_floor() else State.AIR


# --- 얇은 발판 내려가기 ---

## 밟고 있는 얇은 발판이 있으면 잠시 충돌을 꺼서 통과한다. 별도 충돌 레이어를 늘리지 않으려고 예외 목록을 쓴다.
func _try_drop_through() -> bool:
	if not is_on_floor():
		return false
	var platform: CollisionObject2D = _find_one_way_floor()
	if platform == null:
		return false
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	_drop_platform = platform
	_drop_time_left = tuning.DROP_THROUGH_TIME
	add_collision_exception_with(platform)
	velocity.y = tuning.DROP_START_SPEED
	return true


func _find_one_way_floor() -> CollisionObject2D:
	for i in get_slide_collision_count():
		var hit: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = hit.get_collider()
		if hit.get_normal().y < -0.5 and collider is CollisionObject2D and (collider as Node).is_in_group(TestBlock.ONE_WAY_GROUP):
			return collider as CollisionObject2D
	return null


func _update_drop_through(delta: float) -> void:
	if _drop_platform == null:
		return
	_drop_time_left -= delta
	if _drop_time_left <= 0.0:
		remove_collision_exception_with(_drop_platform)
		_drop_platform = null


# --- 더블 점프 연출 ---

## 바라보는 방향으로 앞구르기하듯 한 바퀴 돈다. 판정(충돌 상자)은 돌리지 않고 그림만 돌린다.
func _play_spin() -> void:
	_stop_spin()
	_spin_tween = create_tween()
	_spin_tween.tween_property(_visual, "rotation", facing * TAU, tuning.DOUBLE_JUMP_SPIN_TIME)
	_spin_tween.tween_callback(_stop_spin)


## 회전 중에 착지해도 몸이 비스듬히 남지 않도록 즉시 원위치한다.
func _stop_spin() -> void:
	if _spin_tween != null:
		_spin_tween.kill()
		_spin_tween = null
	if _tilt_tween != null:
		_tilt_tween.kill()
		_tilt_tween = null
	_visual.rotation = 0.0


# --- 대시 ---

## 공중 대시는 해금되어 있고 이번 체공에서 아직 안 썼을 때만 된다. (GDD: 공중에서 1회, 착지 시 초기화)
func _can_start_dash() -> bool:
	if _dash_buffer_left <= 0.0 or _dash_cooldown_left > 0.0 or state == State.DASH or state == State.SKILL:
		return false
	return is_on_floor() or (air_dash_unlocked and not _air_dash_used)


func _start_dash() -> void:
	_set_facing(_input_direction())
	_dash_buffer_left = 0.0
	_dash_time_left = tuning.DASH_DURATION
	_dash_cooldown_left = tuning.DASH_COOLDOWN
	_dash_is_air = not is_on_floor()
	_dash_speed = tuning.air_dash_speed() if _dash_is_air else tuning.dash_speed()
	_ghost_left = 0.0
	state = State.DASH
	if _dash_is_air:
		_air_dash_used = true
	Sfx.play(&"dash")
	_play_dash_start()


func _process_dash(delta: float) -> void:
	_spawn_dash_ghosts(delta)
	# 0.18초는 물리 프레임으로 나누어떨어지지 않는다. 마지막 프레임은 남은 시간만큼만 움직여 거리를 맞춘다.
	var step: float = minf(delta, _dash_time_left)
	velocity = Vector2(facing * _dash_speed * step / delta, 0.0)
	move_and_slide()
	_dash_time_left -= step
	if _dash_time_left <= 0.0:
		_end_dash()


func _end_dash() -> void:
	velocity.x = facing * _move_speed()
	state = State.GROUND if is_on_floor() else State.AIR
	if _dash_is_air:
		_recover_tilt()


# --- 대시 연출 ---

## 이펙트 색은 컨셉이 정한다. (GDD 3.2: 혈월 붉은 잔상, 청룡 푸른 물결)
func _dash_tint() -> Color:
	return concept.dash_tint(_dash_is_air) if concept != null else DashEffect.NEUTRAL_TINT


func _spawn_dash_ghosts(delta: float) -> void:
	_ghost_left -= delta
	if _ghost_left > 0.0:
		return
	_ghost_left = tuning.DASH_GHOST_INTERVAL
	AfterImage.spawn(get_parent(), _visual, _dash_tint(), tuning.DASH_GHOST_FADE, null, 0.0, false)


## 공중 대시는 앞으로 기운 몸과 더 큰 파동으로 지상 대시와 구분한다.
func _play_dash_start() -> void:
	if _dash_is_air:
		_stop_spin()
		_set_tilt(1.0)
	DashEffect.launch(get_parent(), global_position, _visual.position, facing, _dash_tint(), _dash_is_air)


func _recover_tilt() -> void:
	_tilt_tween = create_tween()
	_tilt_tween.tween_method(_set_tilt, 1.0, 0.0, tuning.DASH_TILT_RECOVER)


func _set_tilt(k: float) -> void:
	_visual.rotation = DashEffect.tilt_angle(facing, k)
