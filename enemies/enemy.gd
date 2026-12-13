class_name Enemy
extends CharacterBody2D
## 적의 공통 기반. 체력, 피해 받기, 넉백, 죽음, 상태 효과(표식, 디버프 청기, 속박)까지만 있다. (패턴과 AI는 적별 스크립트)

## 숨이 끊겼다. 방과 보상이 이 신호를 듣는다.
signal died(enemy: Enemy)

## 스킬이 화면 안의 적을 찾을 때 쓰는 그룹
const GROUP: StringName = &"enemy"
const GRAVITY: float = 900.0
## 숫자가 겹쳐 읽히지 않도록 잇따라 뜨는 숫자를 번갈아 비켜 놓는 자리 (머리 위 기준)
const POPUP_LANES: Array[Vector2] = [Vector2(0, -64), Vector2(17, -58), Vector2(-17, -60), Vector2(10, -74), Vector2(-9, -78)]
const POPUP_LANE_RESET: float = 0.45
const POPUP_JITTER: float = 2.0
## 휘청이는 정도 = 피해 / 이 값 (상한 있음)
const RECOIL_DAMAGE: float = 10.0
const RECOIL_MAX: float = 2.6
const DEFAULT_TUNING: Tuning = preload("res://data/tuning.tres")
const DEATH_BURST: int = 14
const DEATH_BURST_SPEED: float = 150.0
const DEATH_BODY_Y: float = -20.0
## 쓰러뜨린 자리에 퍼지는 작은 충격파와 화면 밀림 (보스는 따로 크게 연출한다)
const KILL_SHOCK_RADIUS: float = 38.0
const KILL_SHOCK_STRENGTH: float = 0.45
const KILL_SHOCK_LIFE: float = 0.28
const KILL_KICK: float = 2.5
const KILL_INK: int = 10
const KILL_INK_COLOR: Color = Color(0.04, 0.02, 0.05, 0.9)
## 쓰러진 자리의 먹 자국: 반지름과, 컨셉 색을 먹빛으로 누르는 정도
const STAIN_SIZE: float = 12.0
const STAIN_DARKEN: float = 0.72

@export var max_hp: float = 100000.0
## 적 반응(넉백, 죽음) 수치. 기본은 data/tuning.tres이고 시험에서는 바꿔 끼운다.
@export var tuning: Tuning = DEFAULT_TUNING
## 보스는 폭발성 피해(R, G)에 최대 체력 비율 상한이 걸리고(GDD 7.2) 속박되지 않는다. (GDD 3.5)
@export var is_boss: bool = false

var hp: float
## 숨이 끊긴 뒤에는 피해도 스킬 대상도 되지 않는다
var is_dead: bool = false
## 맞아서 밀려나는 가로 속도. 스스로 걷는 속도와 따로 두어 걷는 적도 똑같이 밀린다.
var knock: float = 0.0
## 속박이 풀릴 때까지 남은 시간 (청룡 G)
var _bind_left: float = 0.0
## 숫자로 보여 주고 남은 소수 피해. 2.5씩 여러 번 들어와도 보이는 숫자의 합이 실제 피해와 맞게 한다.
var _popup_carry: float = 0.0
var _popup_lane: int = 0
var _popup_lane_left: float = 0.0

@onready var mark: MarkComponent = $MarkComponent
@onready var debuff: DebuffCheonggiComponent = $DebuffCheonggiComponent
@onready var _visual: EnemyVisual = $Visual


func _ready() -> void:
	hp = max_hp
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	_tick_status(delta)
	_move_body(delta)


func _tick_status(delta: float) -> void:
	_popup_lane_left = maxf(_popup_lane_left - delta, 0.0)
	_bind_left = maxf(_bind_left - delta, 0.0)
	knock *= exp(-tuning.ENEMY_KNOCKBACK_DECAY * delta)
	_visual.set_state(is_bound(), debuff.active)


## 기본 적은 스스로 움직이지 않는다. 떨어지고 밀려나기만 한다.
func _move_body(delta: float) -> void:
	velocity.y += GRAVITY * delta
	velocity.x = knock
	move_and_slide()


## is_bonus는 표식 추가 피해처럼 본 공격과 구분해 보여 주기 위한 표시용이다.
func take_damage(amount: float, source: Node = null, is_bonus: bool = false) -> void:
	if is_dead:
		return
	# 적을 다치게 하는 것은 단풍뿐이라 여기 한 곳에서 부적의 피해 증가를 건다
	amount *= 1.0 + Loadout.bonus(&"damage")
	hp = maxf(hp - amount, 0.0)
	_recoil(amount, source, is_bonus)
	_show_popup(amount, is_bonus)
	if hp <= 0.0:
		_die(source)


## 마지막 일격이 날아온 쪽의 반대로 쓰러지며 흩어진다. 표식과 디버프, 낙인은 터지지 않고 사라진다. (GDD 7.2, 8.2)
func _die(source: Node) -> void:
	is_dead = true
	remove_from_group(GROUP)
	clear_effects()
	# 쓰러지는 동안 맞거나 부딪히지 않게 판정을 뺀다
	collision_layer = 0
	var direction: float = _push_direction(source)
	knock += direction * tuning.ENEMY_KNOCKBACK_SPEED * RECOIL_MAX * tuning.ENEMY_DEATH_KNOCKBACK * _knockback_scale()
	_visual.die(tuning.ENEMY_DEATH_TIME, direction)
	_burst(direction)
	InkStain.spill(get_parent() as Node2D, global_position + Vector2(0.0, -4.0), _stain_size(), ConceptLook.current().accent.darkened(STAIN_DARKEN))
	if not is_boss:
		_finish_blow(direction)
	Sfx.play(&"hit_heavy", 0.8)
	died.emit(self)
	get_tree().create_timer(tuning.ENEMY_DEATH_TIME).timeout.connect(queue_free)


## 쓰러진 자리에 남는 먹 자국의 반지름. 몸집이 큰 적은 덮어 쓴다.
func _stain_size() -> float:
	return STAIN_SIZE


func _burst(direction: float) -> void:
	var at: Vector2 = global_position + Vector2(0.0, DEATH_BODY_Y)
	var tint: Color = ConceptLook.current().accent
	FxField.sparks(get_parent(), at, DEATH_BURST, Vector2(direction, -0.4), 140.0, DEATH_BURST_SPEED, tint)
	FxField.embers(get_parent(), at, DEATH_BURST / 2, 10.0, 40.0, tint)


## 마지막 일격이 들어간 것을 몸으로 느끼게: 멈춤을 조금 늘리고, 충격파와 먹물이 튀고, 화면이 밀린다
func _finish_blow(direction: float) -> void:
	var at: Vector2 = global_position + Vector2(0.0, DEATH_BODY_Y)
	GameState.hit_stop(tuning.KILL_HIT_STOP_TIME)
	ScreenFx.shock(self, at, KILL_SHOCK_RADIUS, KILL_SHOCK_STRENGTH, KILL_SHOCK_LIFE)
	ScreenFx.kick(self, Vector2(direction, 0.0), KILL_KICK)
	FxField.ink(get_parent(), at, KILL_INK, Vector2(direction, -0.2), 70.0, DEATH_BURST_SPEED * 0.8, KILL_INK_COLOR)


func _push_direction(source: Node) -> float:
	var from_x: float = (source as Node2D).global_position.x if source is Node2D else global_position.x - 1.0
	var direction: float = signf(global_position.x - from_x)
	return direction if direction != 0.0 else 1.0


func _knockback_scale() -> float:
	return tuning.BOSS_KNOCKBACK_SCALE if is_boss else 1.0


## 맞은 쪽 반대로 몸이 휘청였다 돌아와 타격이 실려 보이게 한다. 판정 위치는 그대로다.
func _recoil(amount: float, source: Node, is_bonus: bool) -> void:
	var from_x: float = (source as Node2D).global_position.x if source is Node2D else global_position.x - 1.0
	var direction: float = signf(global_position.x - from_x)
	var strength: float = 0.0 if is_bonus else minf(amount / RECOIL_DAMAGE, RECOIL_MAX)
	_visual.hit(direction, strength)
	# 몸이 휘청이는 데서 그치지 않고 실제로 뒤로 밀려난다. 속박된 적도 밀린다.
	knock += direction * strength * tuning.ENEMY_KNOCKBACK_SPEED * _knockback_scale()


func _show_popup(amount: float, is_bonus: bool) -> void:
	_popup_carry += amount
	var shown: int = int(_popup_carry + 0.001)
	_popup_carry -= shown
	if shown <= 0:
		return
	if _popup_lane_left <= 0.0:
		_popup_lane = 0
	var jitter := Vector2(randf_range(-POPUP_JITTER, POPUP_JITTER), 0.0)
	DamagePopup.spawn(get_parent(), global_position + POPUP_LANES[_popup_lane] + jitter, shown, is_bonus)
	_popup_lane = (_popup_lane + 1) % POPUP_LANES.size()
	_popup_lane_left = POPUP_LANE_RESET


# --- 속박 (GDD 8.4 G) ---

## 정해진 시간 동안 움직이지도 공격하지도 못한다. 보스에게는 통하지 않는다. 걸렸으면 true.
func bind(duration: float) -> bool:
	if is_boss:
		return false
	_bind_left = maxf(_bind_left, duration)
	return true


func is_bound() -> bool:
	return _bind_left > 0.0


## 컨셉이 남긴 상태 효과를 터뜨리지 않고 모두 지운다. (방을 벗어났을 때, 컨셉을 바꿨을 때)
func clear_effects() -> void:
	mark.clear()
	debuff.clear()
	_bind_left = 0.0
