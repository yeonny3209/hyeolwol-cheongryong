class_name Player
extends CharacterBody2D
## 두 컨셉이 공유하는 플레이어. 이동, 점프, 대시와 기본 공격 상태가 공통이고, 컨셉별 공격과 스킬은 concept 모듈이 맡는다.

enum State { GROUND, AIR, DASH, ATTACK, SKILL, CLIMB, GUARD }

signal health_changed(current: float, maximum: int)
signal died
signal combat_event(label: String)
signal melee_checked(area: Rect2, hits: int)
signal blade_contact(point: Vector2, primary: bool)

const ContactField := preload("res://characters/fx/contact_field.gd")
@onready var contact_fx := ContactField.new()
var _dash_from: Vector2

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
## 칼에 깨지는 것(항아리, 금 간 벽)이 있는 8번 층
const BREAKABLE_MASK: int = 128
const MAX_HITS_PER_ATTACK: int = 16
## 몸의 키(px). 수면에서 머리가 나왔는지 볼 때 쓴다 (GDD 5장: 캐릭터 약 24×40)
const BODY_HEIGHT: float = 40.0
## 머리가 수면에서 이만큼 안에 있으면 점프가 물 밖으로 뛰어오르기가 된다
const SURFACE_LEAP_BAND: float = 14.0
const WALL_DUST_INTERVAL: float = 0.08
const LADDER_REGRAB_TIME: float = 0.25
const LADDER_JUMP_SCALE: float = 0.75
## 막는 자세를 물리 프레임마다 이어 주는 시간. 막기를 놓으면 곧 원래 자세로 돌아간다.
const GUARD_POSE_HOLD: float = 0.08

@export var tuning: Tuning

var state: State = State.AIR
var facing: int = 1

var _jump_buffer_left: float = 0.0
var _dash_buffer_left: float = 0.0
var _dash_direction: int = 0
var _coyote_left: float = 0.0
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _can_cut_jump: bool = false
var _guard_buffer_left: float = 0.0
var _guard_left: float = 0.0
var _guard_cooldown_left: float = 0.0
## 이번 막기에서 한 번이라도 튕겨 냈는지. 성공했으면 대기 없이 바로 다시 막을 수 있다.
var _parried: bool = false
var _guard_ring: GuardRing
var _air_jump_used: bool = false
var _spin_tween: Tween
var _air_dash_used: bool = false
var _dash_speed: float = 0.0
var _dash_is_air: bool = false
var _ghost_left: float = 0.0
var _tilt_tween: Tween
var _drop_platform: CollisionObject2D
var _drop_time_left: float = 0.0
## 벽 타기: 붙어 있는 벽 쪽(+1 오른쪽, -1 왼쪽, 0 없음), 마지막으로 붙었던 쪽, 벽 점프 유예와 입력 잠금
var _wall_dir: int = 0
var _wall_last_dir: int = 0
var _wall_grace_left: float = 0.0
var _wall_lock_left: float = 0.0
var _wall_dust_left: float = 0.0
## 수중 이동: 지금 몸이 들어가 있는 물 구역들
var _waters: Array[Node2D] = []
## 사다리: 겹쳐 있는 사다리와, 뛰어내린 직후 다시 붙잡지 않게 하는 시간
var _ladder: Node2D = null
var _ladder_regrab_left: float = 0.0

var concept: ConceptBase
var _attack_steps: Array[AttackStep] = []
var _attack_buffer_left: float = 0.0
var _attack_direction: int = 0
var _attack_index: int = 0
var _attack_time: float = 0.0
var _attack_hit_done: bool = false
var _resolving_melee: bool = false
var _swing_fx: FxQuad
var _combo_window_left: float = 0.0
var _skill_recovery_left: float = 0.0
## 스킬 직후 무적 남은 시간. 피격 시스템이 생기면 이 값을 보고 피해를 무시한다.
var invulnerable_left: float = 0.0
## 피해 감소 설정에서 아직 체력으로 깎지 않은 피해의 몫
var _damage_carry: float = 0.0
## 현재 HP. 피해 감소로 생기는 소수점 이하는 _damage_carry에 모은다.
var health: float = 0.0
## 다음 회복까지 적립한 게임 시간(초). 피격이나 방 이동으로 초기화하지 않는다.
var regen_elapsed: float = 0.0
## 체력 증가 아이템을 먹을수록 늘어난다. 방이 세이브를 읽어 정해 준다. (GDD 3.4)
var max_health: int = 0
var _blink_tween: Tween

@onready var _visual: PlayerVisual = $Visual


func _ready() -> void:
	add_to_group(GROUP)
	if max_health <= 0:
		max_health = tuning.PLAYER_MAX_HEALTH
	health = max_health
	add_child(contact_fx)
	_guard_ring = GuardRing.new(self)
	add_child(_guard_ring)
	_setup_concept()
	GameState.skill_used.connect(_on_skill_used)
	Settings.changed.connect(_sync_debug)
	_sync_debug()


func _sync_debug() -> void:
	var view: Node = get_node_or_null("CombatDebug")
	if Settings.combat_debug == Settings.CombatDebugMode.OFF:
		if view != null:
			remove_child(view)
			view.queue_free()
	elif view == null:
		view = preload("res://ui/combat_debug.gd").new()
		view.name = "CombatDebug"
		add_child(view)


func _on_skill_used(action: StringName) -> void:
	# 발사나 표식 부여가 확정된 경우만 뒤 경직을 끊는다. 무효 조준은 콤보를 유지한다.
	if state == State.ATTACK and _attack_hit_done:
		_cancel_attack()
	_visual.cast_follow(action)


## 컨셉은 세이브에 고정된 값이라 시작할 때 한 번만 만든다. (GDD 1장)
func _setup_concept() -> void:
	if GameState.concept == GameState.CONCEPT_CHEONGRYONG:
		concept = CheongryongConcept.new()
	elif GameState.concept == GameState.CONCEPT_PLAIN:
		concept = PlainConcept.new()
	else:
		concept = HyeolwolConcept.new()
	add_child(concept)
	concept.setup(self)
	_attack_steps = concept.get_attack_steps()


## 컨셉을 바꿔 끼운다. 정식 규칙에서는 세이브마다 고정이므로 테스트용 전환(ConceptSwitcher)에서만 부른다.
func change_concept(concept_id: StringName) -> void:
	_cancel_attack()
	_reset_feedback()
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
	_regenerate_health(delta)
	_update_timers(delta)
	_buffer_inputs()
	if _can_start_dash():
		_end_guard()
		_cancel_attack()
		_start_dash()
	elif _can_start_guard():
		_cancel_attack()
		_start_guard()
	elif state == State.ATTACK and _attack_hit_done and _can_jump_cancel():
		_cancel_attack()
		_process_move(delta)
		return
	if state == State.GUARD:
		_process_guard(delta)
	elif state == State.DASH:
		_process_dash(delta)
	elif state == State.SKILL:
		_process_skill(delta)
	elif state == State.CLIMB:
		_process_climb(delta)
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
	_wall_grace_left = maxf(_wall_grace_left - delta, 0.0)
	_wall_lock_left = maxf(_wall_lock_left - delta, 0.0)
	_ladder_regrab_left = maxf(_ladder_regrab_left - delta, 0.0)
	_guard_buffer_left = maxf(_guard_buffer_left - delta, 0.0)
	if _guard_cooldown_left > 0.0:
		_guard_cooldown_left = maxf(_guard_cooldown_left - delta, 0.0)
		if is_zero_approx(_guard_cooldown_left):
			_guard_cooldown_left = 0.0
			_guard_ring.ready_again()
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
		_dash_direction = _input_direction()
	if Input.is_action_just_pressed("attack"):
		_attack_buffer_left = tuning.INPUT_BUFFER_TIME
		_attack_direction = _input_direction()
	if not Input.is_action_pressed("guard"):
		_guard_buffer_left = 0.0
	elif Input.is_action_just_pressed("guard") and state != State.GUARD:
		_guard_buffer_left = tuning.INPUT_BUFFER_TIME


## 스틱을 살짝 기울여도 속도가 일정하도록 방향만 쓴다. (GDD의 이동 속도는 한 가지 값이다)
func _input_direction() -> int:
	return int(signf(Input.get_axis("move_left", "move_right")))


## 짧게 방향과 버튼을 같이 눌렀다면 예약 중에 손을 떼도 그 방향으로 나간다.
## 도중에 반대쪽을 계속 누르고 있으면 새 방향을 우선한다.
func _reserved_facing(pressed: int) -> int:
	var held := _input_direction()
	return held if held != 0 else pressed


## 소용돌이나 하늘의 바람이 몸을 끌어당긴다. 막는 중에도 끌려간다 (GDD 3.5 청연, 천공). 벽은 넘지 않는다.
func drag(shift: Vector2) -> void:
	if health <= 0 or state == State.CLIMB:
		return
	move_and_collide(shift)


## 장면 연출에서 상대를 바라보게 한다
func face(direction: int) -> void:
	_set_facing(direction)


func _set_facing(direction: int) -> void:
	if direction == 0:
		return
	facing = direction
	_visual.scale.x = direction


# --- 이동과 점프 ---

func _process_move(delta: float) -> void:
	var direction: int = _input_direction()
	if _try_grab_ladder():
		return
	if is_swimming():
		_process_swim(delta, direction)
		return
	_set_facing(direction)
	_apply_run(direction, delta)
	_try_jump()
	_cut_jump_on_release()
	# 중력을 이동 앞뒤로 반씩 나눠 적용해야 프레임 간격과 상관없이 점프 높이가 GDD 값과 맞는다.
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	_update_wall_slide(direction, delta)
	state = State.GROUND if is_on_floor() else State.AIR


func _apply_run(direction: int, delta: float) -> void:
	# 벽을 차고 튀어 나간 직후에는 벽 쪽 입력에 끌려 되붙지 않게 잠깐 입력을 무시한다
	if _wall_lock_left > 0.0:
		return
	var rate: float = tuning.MOVE_DECEL if direction == 0 else tuning.MOVE_ACCEL
	velocity.x = move_toward(velocity.x, direction * _move_speed(), rate * delta)


func _move_speed() -> float:
	return tuning.MOVE_SPEED * concept.move_speed_mult() * (1.0 + Loadout.bonus(&"move_speed"))


func _can_jump_cancel() -> bool:
	return _jump_buffer_left > 0.0 and (is_swimming() or _coyote_left > 0.0 or _wall_grace_left > 0.0 or (has_double_jump() and not _air_jump_used))


func _try_jump() -> void:
	if _jump_buffer_left <= 0.0:
		return
	# S+Space는 얇은 발판 위에서만 내려가기다. 그 외에는 평소처럼 점프한다.
	if Input.is_action_pressed("move_down") and _try_drop_through():
		return
	# 지상 점프(코요테 포함)가 먼저다. 그래야 발판 끝에서 늦게 눌러도 더블 점프를 낭비하지 않는다.
	if _coyote_left > 0.0:
		if is_on_floor():
			contact_fx.movement(global_position, Vector2.UP, ContactField.Style.LEAP, 0.64)
		_start_jump(tuning.jump_speed())
		Sfx.play(&"jump")
	elif _wall_grace_left > 0.0:
		_wall_jump()
	elif has_double_jump() and not _air_jump_used:
		_air_jump_used = true
		contact_fx.movement(global_position, Vector2.UP, ContactField.Style.LEAP)
		_start_jump(tuning.double_jump_speed())
		Sfx.play(&"double_jump")
		_play_spin()


func _start_jump(speed: float) -> void:
	combat_event.emit("추가 도약" if _air_jump_used else "도약")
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


# --- 해금 (GDD 3.2: 이동 능력은 두 컨셉이 같은 진행 열쇠를 공유한다) ---

func has_double_jump() -> bool:
	return GameState.has_ability(GameState.ABILITY_DOUBLE_JUMP)


func has_air_dash() -> bool:
	return GameState.has_ability(GameState.ABILITY_AIR_DASH)


func has_wall_climb() -> bool:
	return GameState.has_ability(GameState.ABILITY_WALL_CLIMB)


func has_swim() -> bool:
	return GameState.has_ability(GameState.ABILITY_SWIM)


# --- 벽 타기 (2구역 보스 보상) ---

func is_wall_sliding() -> bool:
	return _wall_dir != 0


## 떨어지는 중에 벽 쪽으로 방향을 누르고 있으면 벽에 붙어 천천히 미끄러진다. 붙으면 공중 점프와 공중 대시가 돌아온다.
func _update_wall_slide(direction: int, delta: float) -> void:
	var side: int = _touching_wall_side()
	if side == 0 or side != direction or is_on_floor() or velocity.y < 0.0 or not has_wall_climb():
		_wall_dir = 0
		return
	_wall_dir = side
	_wall_last_dir = side
	_wall_grace_left = tuning.WALL_JUMP_GRACE
	_air_jump_used = false
	_air_dash_used = false
	velocity.y = minf(velocity.y, tuning.WALL_SLIDE_SPEED)
	_set_facing(-side)
	_wall_dust_left -= delta
	if _wall_dust_left <= 0.0:
		_wall_dust_left = WALL_DUST_INTERVAL
		FxField.mist(get_parent(), global_position + Vector2(side * HALF_WIDTH, -6.0), 1, 4.0, 14.0, Color(0.8, 0.8, 0.85, 0.35), 0.4, 6.0)


func _touching_wall_side() -> int:
	if not is_on_wall():
		return 0
	return -int(signf(get_wall_normal().x))


## 벽을 차고 반대쪽 위로 튀어 오른다. 잔상 색은 컨셉을 따른다. (GDD 3.2: 혈월 붉은 잔상, 청룡 푸른 물결)
func _wall_jump() -> void:
	var away: int = -_wall_last_dir
	contact_fx.movement(global_position + Vector2(-away * HALF_WIDTH, BODY_CENTER_Y), Vector2(away, 0), ContactField.Style.LEAP, 0.78)
	_start_jump(tuning.jump_speed())
	velocity.x = away * tuning.WALL_JUMP_PUSH
	_wall_lock_left = tuning.WALL_JUMP_LOCK
	_wall_grace_left = 0.0
	_wall_dir = 0
	_set_facing(away)
	Sfx.play(&"jump", 1.15)
	spawn_afterimage(_dash_tint(), tuning.DASH_GHOST_FADE)


# --- 수중 이동 (4구역 보스 보상) ---

## 물 구역이 들어오고 나갈 때 알려 준다.
func enter_water(zone: Node2D) -> void:
	if not zone in _waters:
		_waters.append(zone)
		FxField.drops(get_parent(), global_position, 8, Vector2.UP, 70.0, 120.0, Color(0.6, 0.85, 1.0, 0.8))


func exit_water(zone: Node2D) -> void:
	_waters.erase(zone)


func is_in_water() -> bool:
	return not _waters.is_empty()


func is_swimming() -> bool:
	return is_in_water() and has_swim()


## 물속에서는 천천히 가라앉고, 점프로 헤엄쳐 오른다. 수면 가까이에서 누르면 물 밖으로 뛰어오른다.
func _process_swim(delta: float, direction: int) -> void:
	_set_facing(direction)
	_wall_dir = 0
	_air_jump_used = false
	_air_dash_used = false
	velocity.x = move_toward(velocity.x, direction * _move_speed() * tuning.WATER_MOVE_SCALE, tuning.MOVE_ACCEL * delta)
	var sink: float = tuning.WATER_DIVE_SPEED if Input.is_action_pressed("move_down") else tuning.WATER_SINK_SPEED
	velocity.y = move_toward(velocity.y, sink, tuning.WATER_DRAG * delta)
	if _jump_buffer_left > 0.0:
		_swim_stroke()
	move_and_slide()
	state = State.GROUND if is_on_floor() else State.AIR


func _swim_stroke() -> void:
	_jump_buffer_left = 0.0
	var head: float = global_position.y - BODY_HEIGHT
	var near_surface: bool = head <= _water_surface() + SURFACE_LEAP_BAND
	velocity.y = -(tuning.jump_speed() if near_surface else tuning.WATER_STROKE_SPEED)
	FxField.drops(get_parent(), global_position + Vector2(0.0, BODY_CENTER_Y), 6, Vector2.DOWN, 80.0, 70.0, Color(0.7, 0.9, 1.0, 0.7))
	Sfx.play(&"swim")
	contact_fx.movement(global_position, Vector2.UP, ContactField.Style.RIPPLE)


func _water_surface() -> float:
	var surface: float = INF
	for zone in _waters:
		surface = minf(surface, zone.global_position.y)
	return surface


# --- 사다리 (GDD 4장: W는 상호작용과 사다리) ---

func set_ladder(ladder: Node2D) -> void:
	_ladder = ladder


func clear_ladder(ladder: Node2D) -> void:
	if _ladder != ladder:
		return
	_ladder = null
	if state == State.CLIMB:
		state = State.AIR


func is_climbing() -> bool:
	return state == State.CLIMB


## 사다리 앞에서 위(W)를 누르면 잡는다. 꼭대기 덮개 위에서 아래(S)를 누르면 덮개를 지나 내려간다.
func _try_grab_ladder() -> bool:
	if _ladder == null or _ladder_regrab_left > 0.0:
		return false
	var up: bool = Input.is_action_pressed("interact")
	var down: bool = Input.is_action_pressed("move_down")
	if up and _ladder.reaches_above(global_position):
		start_climb(_ladder)
		return true
	if down and is_on_floor() and _ladder.is_top_at(global_position):
		_drop_hatch()
		start_climb(_ladder)
		return true
	if down and not is_on_floor() and not up:
		start_climb(_ladder)
		return true
	return false


func start_climb(ladder: Node2D) -> void:
	_ladder = ladder
	_cancel_attack()
	_stop_spin()
	_wall_dir = 0
	_air_jump_used = false
	_air_dash_used = false
	velocity = Vector2.ZERO
	state = State.CLIMB


func _process_climb(delta: float) -> void:
	if _ladder == null or not is_instance_valid(_ladder):
		state = State.AIR
		return
	if _jump_buffer_left > 0.0:
		_leave_ladder()
		return
	var axis: float = Input.get_axis("interact", "move_down")
	_set_facing(_input_direction())
	velocity = Vector2(0.0, axis * tuning.LADDER_SPEED)
	global_position.x = move_toward(global_position.x, _ladder.center_x(), tuning.LADDER_SNAP_SPEED * delta)
	move_and_slide()
	if global_position.y <= _ladder.top_y():
		# 꼭대기 덮개 위로 올라섰다
		global_position.y = _ladder.top_y()
		velocity = Vector2.ZERO
		state = State.GROUND
	elif axis > 0.0 and is_on_floor():
		state = State.GROUND


## 사다리에서 점프하면 손을 놓고 살짝 뛰어오른다.
func _leave_ladder() -> void:
	_jump_buffer_left = 0.0
	_ladder_regrab_left = LADDER_REGRAB_TIME
	state = State.AIR
	_start_jump(tuning.jump_speed() * LADDER_JUMP_SCALE)
	velocity.x = _input_direction() * _move_speed()


## 발밑의 얇은 발판(사다리 덮개)을 잠깐 통과하게 한다.
func _drop_hatch() -> void:
	var platform: CollisionObject2D = _find_one_way_floor()
	if platform == null:
		return
	_drop_platform = platform
	_drop_time_left = tuning.DROP_THROUGH_TIME
	add_collision_exception_with(platform)


# --- 기본 공격 (콤보 진행은 공통, 타의 수치와 효과는 컨셉이 정한다) ---

func _update_combo_timers(delta: float) -> void:
	_attack_buffer_left = maxf(_attack_buffer_left - delta, 0.0)
	if state == State.ATTACK or _attack_index == 0:
		return
	_combo_window_left -= delta
	if _combo_window_left <= 0.0:
		_attack_index = 0


func _can_start_attack() -> bool:
	return state != State.CLIMB and concept != null and not _attack_steps.is_empty() and _attack_buffer_left > 0.0


func _start_attack() -> void:
	_clear_swing()
	_set_facing(_reserved_facing(_attack_direction))
	_attack_direction = 0
	_attack_buffer_left = 0.0
	_attack_time = 0.0
	_attack_hit_done = false
	state = State.ATTACK
	combat_event.emit("기본 %d타 시작" % (_attack_index + 1))
	_swing_fx = concept.on_attack_start(_attack_index)
	if _swing_fx != null:
		_swing_fx.timed = false


func _clear_swing() -> void:
	if is_instance_valid(_swing_fx):
		_swing_fx.queue_free()
	_swing_fx = null


func _exit_tree() -> void:
	_clear_swing()
	_reset_feedback()


func _reset_feedback() -> void:
	contact_fx.clear()
	_visual.reset_art()
	for echo in get_tree().get_nodes_in_group(&"melee_echo"):
		if echo.get_parent() == get_parent():
			echo.queue_free()
	Sfx.stop_art()
	InputRouter.stop_pulse()
	ScreenFx.clear_impacts()


func _sync_swing(age: float, landed: bool) -> void:
	if not is_instance_valid(_swing_fx):
		return
	_swing_fx.align_swing(global_position + Vector2(0.0, BODY_CENTER_Y), age, landed)
	if landed:
		_swing_fx = null


func _process_attack(delta: float) -> void:
	var step: AttackStep = _attack_steps[_attack_index]
	_attack_time += delta
	if not _attack_hit_done and (_attack_time >= step.hit_time or is_equal_approx(_attack_time, step.hit_time)):
		_attack_hit_done = true
		var landed_fx := _swing_fx
		_sync_swing(step.hit_time, true)
		var connected := _apply_attack_hit(step)
		if is_instance_valid(landed_fx) and connected:
			landed_fx.set_param(&"hit_weight", 1.0)
	_apply_attack_motion(step, delta)
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	if not _attack_hit_done:
		_sync_swing(_attack_time, false)
	if _attack_time >= step.duration or is_equal_approx(_attack_time, step.duration):
		_finish_attack_step()


## 판정 시점까지는 앞으로 나아가고(0이면 제자리), 그 뒤에는 멈춘다.
func _apply_attack_motion(step: AttackStep, delta: float) -> void:
	if _attack_time < step.hit_time and step.lunge_speed > 0.0:
		velocity.x = facing * step.lunge_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, tuning.MOVE_DECEL * delta)


## 판정 시점에 한 번만 몸 앞 사각형 안의 적을 모은다. 같은 적은 한 번만 맞는다.
func melee_rect(step: AttackStep) -> Rect2:
	var size := Vector2(step.reach, step.height)
	var center := Vector2(facing * (HALF_WIDTH + step.reach * 0.5), BODY_CENTER_Y)
	return Rect2(global_position + center - size * 0.5, size)


func _apply_attack_hit(step: AttackStep) -> bool:
	var area: Rect2 = melee_rect(step)
	var shape := RectangleShape2D.new()
	shape.size = area.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = ENEMY_MASK
	query.transform = Transform2D(0.0, area.get_center())
	var hit_enemies: Dictionary[Enemy, Vector2] = {}
	var previous_hp: Dictionary[Enemy, float] = {}
	var prior_qi: Dictionary[Enemy, bool] = {}
	var primary: Enemy
	var nearest: float = INF
	var axis := Vector2(facing, -0.88 if _attack_index == 1 else (0.51 if _attack_index == 0 else 0.80))
	_resolving_melee = true
	for result in get_world_2d().direct_space_state.intersect_shape(query, MAX_HITS_PER_ATTACK):
		var enemy: Enemy = result["collider"] as Enemy
		if enemy == null or enemy.is_dead or hit_enemies.has(enemy):
			continue
		# 피해를 입으면 적이 사라지거나 판정이 꺼질 수 있으므로 먼저 접점을 고정한다.
		var at := _contact_point(area, enemy, result["shape"])
		hit_enemies[enemy] = at
		var hp_before := enemy.hp
		previous_hp[enemy] = hp_before
		prior_qi[enemy] = GameState.concept == GameState.CONCEPT_CHEONGRYONG and enemy.debuff != null and enemy.debuff.active
		concept.on_attack_hit(enemy, _attack_index)
		if enemy.hp == hp_before and not enemy.is_dead and not enemy is BossChain:
			# 염무 본체처럼 튕겨 낸 타격에는 적중음과 붉은 검흔을 얹지 않는다.
			hit_enemies[enemy] = Vector2.INF
			contact_fx.strike(enemy, hp_before, at, axis, &"attack", false, false)
			continue
		var distance := global_position.distance_squared_to(at)
		if distance < nearest:
			nearest = distance
			primary = enemy
	for enemy: Enemy in hit_enemies:
		var at := hit_enemies[enemy]
		if not at.is_finite():
			continue
		var burst := prior_qi[enemy] and (not enemy.debuff.active or previous_hp[enemy] - enemy.hp > tuning.BASE_DAMAGE * step.damage_mult + 0.001)
		contact_fx.strike(enemy, previous_hp[enemy], at, axis, &"attack", enemy == primary, burst, is_finisher())
		if enemy == primary:
			concept.on_melee_contact(at, _attack_index)
			if is_finisher():
				Sfx.play(&"blade_end")
		else:
			FxField.sparks(get_parent(), at, 5, Vector2(facing, -0.25), 66.0, 240.0, ConceptLook.current().accent)
		blade_contact.emit(at, enemy == primary)
	_resolving_melee = false
	melee_checked.emit(area, hit_enemies.size())
	if not hit_enemies.is_empty():
		GameState.hit_stop(tuning.HIT_STOP_TIME)
	_smash_breakables(step)
	return primary != null


## 실제로 부딪힌 형상과 검 범위의 교집합을 쓴다. 긴 사슬이나 큰 보스의 발로 불꽃이 쏠리지 않는다.
static func _contact_point(area: Rect2, enemy: Enemy, shape_index: int) -> Vector2:
	var owner_id := enemy.shape_find_owner(shape_index)
	var shape := enemy.shape_owner_get_owner(owner_id) as CollisionShape2D
	if shape != null and shape.shape != null:
		var overlap := area.intersection(shape.global_transform * shape.shape.get_rect())
		if overlap.has_area():
			return overlap.get_center()
	return area.get_center()


## 같은 휘두름에 걸린 항아리와 금 간 벽도 벤다. 적이 아니므로 컨셉 효과(표식, 청기)는 주지 않는다.
## 항아리는 밟고 지나갈 수 있어 몸과 겹쳐 있기 쉬우므로, 몸 한가운데부터 칼끝까지를 본다.
func _smash_breakables(step: AttackStep) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(HALF_WIDTH + step.reach, step.height)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = BREAKABLE_MASK
	query.transform = Transform2D(0.0, global_position + Vector2(facing * shape.size.x * 0.5, BODY_CENTER_Y))
	for result in get_world_2d().direct_space_state.intersect_shape(query, MAX_HITS_PER_ATTACK):
		var target: Object = result["collider"]
		if target != null and target.has_method(&"smash"):
			target.call(&"smash", float(facing))


## 다음 타 입력이 이미 들어와 있으면 곧바로 이어 가고, 아니면 입력 대기 시간을 둔다.
func _finish_attack_step() -> void:
	_clear_swing()
	_attack_index = (_attack_index + 1) % _attack_steps.size()
	if _attack_buffer_left > 0.0:
		_start_attack()
		return
	state = State.GROUND if is_on_floor() else State.AIR
	_combo_window_left = concept.combo_window()


## 그림이 휘두름을 판정 시점에 맞출 때 읽는 값들. 0이면 치켜든 순간, 1이면 판정 시점이다.
func attack_index() -> int:
	return _attack_index


func is_finisher() -> bool:
	return _resolving_melee and _attack_index == _attack_steps.size() - 1


func attack_swing() -> float:
	return clampf(_attack_time / maxf(_attack_steps[_attack_index].hit_time, 0.001), 0.0, 1.0)


## 대시 같은 다른 행동이 공격을 끊으면 콤보는 처음부터 다시 시작한다.
func _cancel_attack() -> void:
	if state != State.ATTACK:
		return
	_clear_swing()
	state = State.GROUND if is_on_floor() else State.AIR
	_attack_index = 0
	_attack_buffer_left = 0.0
	combat_event.emit("공격 취소")


# --- 막기 (GDD 3.6): 우클릭을 누르고 있는 동안 막고, 그때 들어온 공격은 무효가 되며 공격한 적이 다친다 ---

func is_guarding() -> bool:
	return state == State.GUARD


## 남은 막기 시간의 비율 (1 → 0)
func guard_fraction() -> float:
	return clampf(_guard_left / guard_time(), 0.0, 1.0)


func guard_cooldown_fraction() -> float:
	return clampf(_guard_cooldown_left / maxf(tuning.GUARD_COOLDOWN, 0.001), 0.0, 1.0)


func _can_start_guard() -> bool:
	if _guard_buffer_left <= 0.0 or _guard_cooldown_left > 0.0 or is_swimming():
		return false
	return state == State.GROUND or state == State.AIR or (state == State.ATTACK and _attack_hit_done)


func _start_guard() -> void:
	_guard_buffer_left = 0.0
	_guard_left = guard_time()
	_parried = false
	_attack_index = 0
	_set_facing(_input_direction())
	state = State.GUARD
	combat_event.emit("막기 시작")
	Sfx.play(&"guard_lift")
	hold_pose(BodyPose.guard(), GUARD_POSE_HOLD)


## 점프와 공격을 누르면 막기를 풀고 바로 그 행동을 한다. 최대 시간이 지나면 저절로 풀리고, 다시 눌러야 한다.
func _process_guard(delta: float) -> void:
	_guard_left -= delta
	# 우클릭을 놓으면서 동시에 베면 한 물리 틱 미뤄지지 않고 같은 틱에 공격을 시작한다.
	if _can_start_attack() and _jump_buffer_left <= 0.0 and not is_swimming():
		_end_guard()
		_start_attack()
		_process_attack(delta)
		return
	if _guard_left <= 0.0 or is_zero_approx(_guard_left) or not Input.is_action_pressed("guard") or _jump_buffer_left > 0.0 or is_swimming():
		_end_guard()
		_process_move(delta)
		return
	var direction: int = _input_direction()
	_set_facing(direction)
	velocity.x = move_toward(velocity.x, direction * _move_speed() * tuning.GUARD_MOVE_SCALE, tuning.MOVE_DECEL * delta)
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	hold_pose(BodyPose.guard(), GUARD_POSE_HOLD)


func _end_guard() -> void:
	if state != State.GUARD:
		return
	state = State.GROUND if is_on_floor() else State.AIR
	release_pose()
	if not _parried:
		_guard_cooldown_left = tuning.GUARD_COOLDOWN
	combat_event.emit("막기 종료" if _parried else "빈 막기 · 대기")


## 튕겨 내기: 피해를 없애고, 잠깐 무적을 주어 같은 공격이 연달아 닿지 않게 하고, 공격한 적에게 돌려준다
func _parry(source: Node, contact: Vector2 = Vector2.INF) -> void:
	_parried = true
	GuardRing.learned = true
	invulnerable_left = tuning.PARRY_INVULN
	_guard_ring.parry(source, contact)
	combat_event.emit("튕김 · 반격")
	GameState.hit_stop(tuning.HIT_STOP_TIME)
	if is_instance_valid(source) and source is Enemy:
		var attacker := source as Enemy
		if attacker.is_dead:
			return
		var before := attacker.hp
		var at := attacker.global_position + Vector2(0, BODY_CENTER_Y)
		attacker.take_counter(tuning.BASE_DAMAGE * tuning.PARRY_DAMAGE_MULT * (1.0 + Loadout.bonus(&"parry")), self)
		contact_fx.strike(attacker, before, at, _guard_ring._contact.direction_to(at), &"guard", true, false)


# --- 피격 (GDD 3.4) ---

## 적의 공격이 닿았을 때 부른다. 무적 중이면 무시하고, 컨셉이 막아 내면(혈월 F) 피해가 없다.
## unavoidable은 보스의 회피 불가 패턴 같은 막을 수 없는 공격이다. 피해를 입었으면 true.
func take_hit(source: Node, damage: float = tuning.ENEMY_ATTACK_DAMAGE, unavoidable: bool = false, contact: Vector2 = Vector2.INF) -> bool:
	if damage <= 0.0 or invulnerable_left > 0.0 or health <= 0:
		return false
	if concept != null and concept.intercept_hit(source, unavoidable):
		combat_event.emit("잔영 · 무효")
		return false
	# 회피 불가 패턴과 가시·낭떠러지는 막을 수 없다
	if state == State.GUARD and not unavoidable:
		_parry(source, contact)
		return false
	if state == State.GUARD:
		_guard_ring.break_guard(source, contact)
	_end_guard()
	if not unavoidable:
		_guard_ring.remind()
	var split: Vector2 = Settings.split_damage(damage, Settings.damage_scale(), _damage_carry)
	_damage_carry = split.y
	var lost: float = minf(health, split.x)
	health -= lost
	combat_event.emit("피격 -%s HP" % String.num(lost, 1))
	invulnerable_left = tuning.PLAYER_HIT_INVULN + Loadout.bonus(&"invuln")
	health_changed.emit(health, max_health)
	_play_hit_blink()
	Sfx.play(&"hurt")
	_play_hurt_effect(source)
	if health <= 0:
		regen_elapsed = 0.0
		died.emit()
	return true


func guard_time() -> float:
	return tuning.GUARD_MAX_TIME + Loadout.bonus(&"guard_time")


## 쉼터, 부활, 회복, 최대 체력 강화가 체력을 바꾼다.
func set_health(value: float, maximum: int = max_health) -> void:
	_damage_carry = 0.0
	max_health = maximum
	health = clampf(value, 0.0, max_health)
	if health <= 0.0 or health >= max_health:
		regen_elapsed = 0.0
	health_changed.emit(health, max_health)


func _regenerate_health(delta: float) -> void:
	if health <= 0.0 or health >= max_health or tuning.PLAYER_HP_REGEN_PER_SECOND <= 0.0:
		return
	regen_elapsed += delta
	# 60프레임의 합이 부동소수점 오차로 1초에 조금 못 미칠 수 있다.
	var seconds := floori(regen_elapsed + 0.000001)
	if seconds < 1:
		return
	regen_elapsed = maxf(0.0, regen_elapsed - seconds)
	# set_health와 달리 피해 감소 옵션의 소수점 잔여량을 보존한다.
	health = minf(max_health, health + seconds * tuning.PLAYER_HP_REGEN_PER_SECOND)
	if health >= max_health:
		regen_elapsed = 0.0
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
	return health <= 0.0 or state in [State.SKILL, State.DASH, State.CLIMB] or (state == State.ATTACK and not _attack_hit_done)


## 후딜과 무적 없이 자리만 옮기는 순간이동(Shift). 진행 중인 공격과 대시는 끊긴다.
func teleport_to(new_position: Vector2, new_facing: int) -> void:
	_end_guard()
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
	_end_guard()
	_cancel_attack()
	_stop_spin()
	global_position = new_position
	velocity = Vector2.ZERO
	_set_facing(new_facing)
	_skill_recovery_left = recovery
	# 순간이동이나 변신으로 먼저 얻은 피격 보호가 짧아지지 않아야 한다.
	invulnerable_left = maxf(invulnerable_left, invulnerable)
	state = State.SKILL


func _process_skill(delta: float) -> void:
	_apply_gravity(delta * 0.5)
	move_and_slide()
	_apply_gravity(delta * 0.5)
	_skill_recovery_left -= delta
	if _skill_recovery_left <= 0.0 or is_zero_approx(_skill_recovery_left):
		_skill_recovery_left = 0.0
		combat_event.emit("기술 후딜 종료")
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
	if state == State.CLIMB or (state == State.ATTACK and not _attack_hit_done):
		return false
	return is_on_floor() or is_swimming() or (has_air_dash() and not _air_dash_used)


func _start_dash() -> void:
	combat_event.emit("대시 시작")
	_set_facing(_reserved_facing(_dash_direction))
	_dash_direction = 0
	_dash_buffer_left = 0.0
	_dash_time_left = tuning.DASH_DURATION
	_dash_cooldown_left = tuning.DASH_COOLDOWN * (1.0 - Loadout.bonus(&"dash_cooldown"))
	_dash_is_air = not is_on_floor()
	_dash_from = global_position
	release_pose()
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
	var travel := global_position - _dash_from
	if travel.length_squared() > 9.0:
		var layer := ContactField.Style.GALE if _dash_is_air else ContactField.Style.STEP
		if is_swimming():
			layer = ContactField.Style.RIPPLE
		var at := global_position + Vector2(0.0, BODY_CENTER_Y if _dash_is_air else -1.8)
		contact_fx.movement(at, travel, layer, minf(travel.length() / 44.0, 1.0))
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
