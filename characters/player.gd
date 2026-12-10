class_name Player
extends CharacterBody2D
## 두 컨셉이 공유하는 플레이어. 지금은 좌우 이동, 점프, 대시만 있다.

enum State { GROUND, AIR, DASH }

@export var tuning: Tuning

var state: State = State.AIR
var facing: int = 1

var _jump_buffer_left: float = 0.0
var _dash_buffer_left: float = 0.0
var _coyote_left: float = 0.0
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _can_cut_jump: bool = false

@onready var _visual: Node2D = $Visual


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_buffer_inputs()
	if _can_start_dash():
		_start_dash()
	if state == State.DASH:
		_process_dash(delta)
	else:
		_process_move(delta)


func _update_timers(delta: float) -> void:
	_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)
	_dash_buffer_left = maxf(_dash_buffer_left - delta, 0.0)
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	if is_on_floor():
		_coyote_left = tuning.COYOTE_TIME
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)


func _buffer_inputs() -> void:
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_left = tuning.INPUT_BUFFER_TIME
	if Input.is_action_just_pressed("dash"):
		_dash_buffer_left = tuning.INPUT_BUFFER_TIME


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
	velocity.x = move_toward(velocity.x, direction * tuning.MOVE_SPEED, rate * delta)


func _try_jump() -> void:
	if _jump_buffer_left <= 0.0 or _coyote_left <= 0.0:
		return
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	_can_cut_jump = true
	velocity.y = -tuning.jump_speed()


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


# --- 대시 ---

## 공중 대시는 3구역 보상이므로 해금 시스템이 생기기 전까지는 지상에서만 허용한다.
func _can_start_dash() -> bool:
	return (
		_dash_buffer_left > 0.0
		and _dash_cooldown_left <= 0.0
		and state != State.DASH
		and is_on_floor()
	)


func _start_dash() -> void:
	_set_facing(_input_direction())
	_dash_buffer_left = 0.0
	_dash_time_left = tuning.DASH_DURATION
	_dash_cooldown_left = tuning.DASH_COOLDOWN
	state = State.DASH


func _process_dash(delta: float) -> void:
	# 0.18초는 물리 프레임으로 나누어떨어지지 않는다. 마지막 프레임은 남은 시간만큼만 움직여 거리를 맞춘다.
	var step: float = minf(delta, _dash_time_left)
	velocity = Vector2(facing * tuning.dash_speed() * step / delta, 0.0)
	move_and_slide()
	_dash_time_left -= step
	if _dash_time_left <= 0.0:
		_end_dash()


func _end_dash() -> void:
	velocity.x = facing * tuning.MOVE_SPEED
	state = State.GROUND if is_on_floor() else State.AIR
