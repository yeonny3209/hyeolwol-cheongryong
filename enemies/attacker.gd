class_name Attacker
extends Enemy
## 공격 테스트용 적. 플레이어가 범위 안에 있으면 예고 동작 뒤에 근접 공격 또는 투사체를 쏜다.
## 실제 적의 패턴이 아니라 피격과 혈월 F 같은 반응 스킬을 확인하기 위한 임시 적이다.

enum Mode { MELEE, RANGED }

const ATTACK_COLOR: Color = Color(1.0, 0.72, 0.30)
const SLASH: Shader = preload("res://characters/fx/shaders/slash.gdshader")
const SLASH_LIFE: float = 0.26
const SLASH_RADII: Vector2 = Vector2(50.0, 30.0)
const BODY_CENTER_Y: float = -20.0

@export var mode: Mode = Mode.MELEE
@export var detect_range: float = 220.0
@export var attack_interval: float = 2.0
## 공격 전 예고 시간. 이 동안 테두리가 노랗게 달아오르고 무기 끝이 번쩍인다.
@export var telegraph_time: float = 0.5
@export var melee_reach: float = 40.0
@export var projectile_speed: float = 160.0

var facing: int = -1
var _cooldown_left: float = 1.0
var _telegraph_left: float = 0.0


func _ready() -> void:
	super()
	_visual.kind = EnemyVisual.Kind.ARCHER if mode == Mode.RANGED else EnemyVisual.Kind.SWORDSMAN


func _physics_process(delta: float) -> void:
	super(delta)
	if is_dead:
		return
	if is_bound():
		_cancel_telegraph()
		return
	var player: Player = _find_player()
	if player == null:
		return
	if _telegraph_left > 0.0:
		_telegraph_left -= delta
		_visual.set_warning(1.0 - _telegraph_left / telegraph_time)
		if _telegraph_left <= 0.0:
			_visual.strike()
			_attack(player)
		return
	_cooldown_left -= delta
	if _cooldown_left <= 0.0 and global_position.distance_to(player.global_position) <= detect_range:
		_face(player)
		_telegraph_left = telegraph_time
		Sfx.intent(MonsterMove.Kind.SHOOT if mode == Mode.RANGED else MonsterMove.Kind.SLASH)


## 속박되면 준비하던 공격이 끊긴다. 풀린 뒤에는 예고부터 다시 시작해 피할 틈을 준다.
func _cancel_telegraph() -> void:
	if _telegraph_left <= 0.0:
		return
	_telegraph_left = 0.0
	_visual.set_warning(0.0)


func _find_player() -> Player:
	return get_tree().get_first_node_in_group(Player.GROUP) as Player


func _face(player: Player) -> void:
	facing = 1 if player.global_position.x >= global_position.x else -1
	_visual.scale.x = facing


func _attack(player: Player) -> void:
	_cooldown_left = attack_interval
	if mode == Mode.MELEE:
		_melee(player)
	else:
		_shoot(player)


## 앞쪽 reach 안에 플레이어가 있으면 맞는다.
func _melee(player: Player) -> void:
	_play_slash()
	var offset: Vector2 = player.global_position - global_position
	if signf(offset.x) == facing and absf(offset.x) <= melee_reach + 12.0 and absf(offset.y) <= 40.0:
		player.take_hit(self)


func _shoot(player: Player) -> void:
	Sfx.play(&"enemy_shoot")
	var from: Vector2 = global_position + Vector2(facing * 14.0, BODY_CENTER_Y)
	var aim: Vector2 = (player.global_position + Vector2(0.0, BODY_CENTER_Y) - from).normalized()
	EnemyProjectile.spawn(get_parent(), from, aim * projectile_speed, self)


## 적의 칼은 붉은 검기와 헷갈리지 않게 놋쇠 빛으로 그린다.
func _play_slash() -> void:
	Sfx.play(&"enemy_slash")
	var params: Dictionary = DashEffect.palette(ATTACK_COLOR)
	params.merge({&"radii": SLASH_RADII, &"thickness": 12.0, &"sweep_end": 0.15, &"angle_from": -2.3, &"angle_to": 0.7})
	var center: Vector2 = global_position + Vector2(facing * 4.0, BODY_CENTER_Y)
	var quad: FxQuad = FxQuad.spawn(get_parent(), SLASH, center, (SLASH_RADII + Vector2.ONE * 20.0) * 2.0, SLASH_LIFE, params)
	quad.scale.x = facing
