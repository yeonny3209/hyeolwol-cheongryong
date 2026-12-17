class_name CoilDragon
extends DragonSerpent
## 용 상태 동안 주인공의 몸을 감아 도는 용. (GDD 8.2, 10장: 기존 캐릭터에 푸른 용 이펙트를 덮는다)
## 공격할 때마다 머리가 그쪽으로 튀어 나갔다가 돌아온다.

const BONES: int = 46
const GIRTH: float = 4.9
## 한 바퀴의 가로와 세로 반지름(px). 세로로 눌러 비스듬히 내려다본 것처럼 보이게 한다.
const ORBIT: Vector2 = Vector2(31.0, 10.0)
## 몸길이에 해당하는 각도(라디안)와 도는 빠르기
const BODY_TURN: float = 8.6
const TURN_SPEED: float = 3.3
## 돌면서 오르내리는 폭(px)과, 한 바퀴에 오르내리는 비율
const CLIMB: float = 17.0
const CLIMB_RATIO: float = 0.36
## 몸이 주인공을 뒤늦게 따라오는 정도와 기억하는 시간(초)
const TRAIL: float = 0.16
const TRAIL_TIME: float = 0.5
const TRAIL_STEPS: int = 24

const ENTER_TIME: float = 0.55
const ENTER_RADIUS: float = 2.3
const ENTER_DROP: float = 54.0
const LEAVE_TIME: float = 0.7
const LEAVE_RISE: float = 190.0
const LUNGE_TIME: float = 0.34
## 튀어 나갈 때 함께 끌려가는 목의 길이 (점의 수)
const NECK: int = 20
const SHED_INTERVAL: float = 0.16
const Z_BACK: int = 5
const Z_FRONT: int = 8

var _owner_body: Node2D
var _age: float = 0.0
var _turn: float = 0.0
var _leaving: float = -1.0
var _lunge: Vector2 = Vector2.ZERO
var _lunge_left: float = 0.0
var _shed_left: float = 0.0
## 지나온 자리. 앞쪽이 최근이다.
var _history: PackedVector2Array = PackedVector2Array()
var _history_left: float = 0.0


## wait초 동안은 먹으로 흩어진 채 보이지 않다가 나타난다. 큰 용이 몸에 깃든 다음에 감기 시작하게 한다.
static func coil(host: Node, body: Node2D, wait: float = 0.0) -> CoilDragon:
	var dragon := CoilDragon.new()
	dragon._age = -wait
	dragon._owner_body = body
	dragon.fits_spine = true
	host.add_child(dragon)
	dragon.setup(GIRTH, 170.0, Z_BACK, Z_FRONT, CheongryongFx.JADE)
	dragon._history.resize(TRAIL_STEPS)
	dragon._history.fill(body.global_position)
	return dragon


## 그쪽으로 머리를 내지른다. 물이나 이빨이 닿을 입의 자리(월드 좌표)를 돌려준다.
func strike(direction: Vector2, reach: float) -> Vector2:
	_lunge = direction.normalized() * reach
	_lunge_left = LUNGE_TIME
	return _owner_body.global_position + _lunge


## 하늘로 풀려 올라가며 사라진다.
func leave() -> void:
	if _leaving < 0.0:
		_leaving = 0.0


func _process(delta: float) -> void:
	super(delta)
	_age += delta
	_turn += delta * TURN_SPEED
	_lunge_left = maxf(_lunge_left - delta, 0.0)
	if _leaving >= 0.0:
		_leaving += delta / LEAVE_TIME
		if _leaving >= 1.0:
			queue_free()
			return
	_remember(delta)
	_update_mood()
	_lay_coil()
	_shed_scales(delta)


func _remember(delta: float) -> void:
	_history_left -= delta
	if _history_left > 0.0:
		return
	_history_left = TRAIL_TIME / TRAIL_STEPS
	_history.insert(0, _owner_body.global_position)
	_history.resize(TRAIL_STEPS)


func _update_mood() -> void:
	var lunging: float = _lunge_power()
	jaw = maxf(lunging, 0.06 + 0.06 * sin(_age * 2.1))
	wind = 0.45 + 0.4 * lunging
	flare = maxf(0.9 * (1.0 - _age / ENTER_TIME), 0.35 * lunging)
	dissolve = maxf(0.75 * (1.0 - _age / (ENTER_TIME * 0.6)), _leaving * 1.05 if _leaving >= 0.0 else 0.0)


## 0에서 빠르게 치솟았다가 천천히 돌아온다.
func _lunge_power() -> float:
	var k: float = 1.0 - _lunge_left / LUNGE_TIME
	return smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.42, 1.0, k)) if _lunge_left > 0.0 else 0.0


func _lay_coil() -> void:
	var enter: float = 1.0 - pow(1.0 - clampf(_age / ENTER_TIME, 0.0, 1.0), 3.0)
	var wide: float = lerpf(ENTER_RADIUS, 1.0, enter) + maxf(_leaving, 0.0) * 0.5
	var lift: float = lerpf(ENTER_DROP, 0.0, enter) - pow(maxf(_leaving, 0.0), 2.0) * LEAVE_RISE
	var spine := PackedVector2Array()
	var depths := PackedFloat32Array()
	var lunging: float = _lunge_power()
	for i in BONES:
		var k: float = float(i) / (BONES - 1)
		var angle: float = _turn - k * BODY_TURN
		var around := Vector2(cos(angle) * ORBIT.x * wide, sin(angle) * ORBIT.y * wide + sin(angle * CLIMB_RATIO) * CLIMB)
		var at: Vector2 = _anchor(k) + around + Vector2(0.0, lift * (1.0 - k * 0.35 * maxf(_leaving, 0.0)))
		if lunging > 0.0 and i < NECK:
			# 목이 부드럽게 휘며 따라가고 머리 끝만 목표에 닿는다
			var pull: float = pow(1.0 - float(i) / NECK, 1.5) * lunging
			at = at.lerp(_owner_body.global_position + _lunge * (1.0 - 0.75 * float(i) / NECK), pull)
		spine.append(at)
		depths.append(1.0 if i < NECK and lunging > 0.25 else sin(angle))
	pose(spine, depths)


## 꼬리로 갈수록 주인공이 조금 전에 있던 자리를 따라온다.
func _anchor(k: float) -> Vector2:
	var past: Vector2 = _history[mini(int(k * (TRAIL_STEPS - 1)), TRAIL_STEPS - 1)]
	return _owner_body.global_position.lerp(past, TRAIL)


func _shed_scales(delta: float) -> void:
	_shed_left -= delta
	if _shed_left > 0.0 or _age < 0.0 or _spine.is_empty():
		return
	_shed_left = SHED_INTERVAL
	var at: Vector2 = _spine[FxKit.art_rng.randi_range(4, _spine.size() - 1)]
	FxField.scales(get_parent(), at, 1, Vector2.DOWN, 160.0, 34.0, 2.0, 0.9)
