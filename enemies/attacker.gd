class_name Attacker
extends Enemy
## 공격 테스트용 적. 플레이어가 범위 안에 있으면 예고 동작 뒤에 근접 공격 또는 투사체를 쏜다.
## 실제 적의 패턴이 아니라 피격과 혈월 F 같은 반응 스킬을 확인하기 위한 임시 적이다.

enum Mode { MELEE, RANGED }

const TELEGRAPH_COLOR: Color = Color(1.0, 0.8, 0.3)
const BODY_CENTER_Y: float = -20.0

@export var mode: Mode = Mode.MELEE
@export var detect_range: float = 220.0
@export var attack_interval: float = 2.0
## 공격 전 예고 시간. 이 동안 몸이 노랗게 변한다.
@export var telegraph_time: float = 0.5
@export var melee_reach: float = 40.0
@export var projectile_speed: float = 160.0

var facing: int = -1
var _cooldown_left: float = 1.0
var _telegraph_left: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	var player: Player = _find_player()
	if player == null:
		return
	if _telegraph_left > 0.0:
		_telegraph_left -= delta
		if _telegraph_left <= 0.0:
			_visual.modulate = Color.WHITE
			_attack(player)
		return
	_cooldown_left -= delta
	if _cooldown_left <= 0.0 and global_position.distance_to(player.global_position) <= detect_range:
		_face(player)
		_telegraph_left = telegraph_time
		_visual.modulate = TELEGRAPH_COLOR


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
	var offset: Vector2 = player.global_position - global_position
	if signf(offset.x) == facing and absf(offset.x) <= melee_reach + 12.0 and absf(offset.y) <= 40.0:
		player.take_hit(self)


func _shoot(player: Player) -> void:
	var from: Vector2 = global_position + Vector2(facing * 14.0, BODY_CENTER_Y)
	var aim: Vector2 = (player.global_position + Vector2(0.0, BODY_CENTER_Y) - from).normalized()
	EnemyProjectile.spawn(get_parent(), from, aim * projectile_speed, self)
