class_name EnemyProjectile
extends Area2D
## 원거리 적이 쏘는 투사체. 플레이어에게 닿으면 쏜 적을 공격자로 해서 피격을 알린다. (GDD 7.5: F는 투사체도 무효화)

## 충돌 레이어 PROJECTILE_ENEMY(7번째 = 64), 검사 대상은 PLAYER(1)와 GROUND, BLOCK_STORY(4+16)
const LAYER: int = 64
const MASK: int = 1 + 4 + 16
const SIZE: float = 6.0
const COLOR: Color = Color(1.0, 0.66, 0.24)
const CORE: Color = Color(1.0, 0.96, 0.82)
const TAIL_LENGTH: float = 34.0
const GLOW_RADIUS: float = 17.0
const EMBER_INTERVAL: float = 0.05
const LIFETIME: float = 3.0

var shooter: Enemy
var velocity: Vector2 = Vector2.ZERO
## 포물선으로 던지는 것은 아래로 끌린다
var fall_gravity: float = 0.0
## 플레이어 체력 피해 (GDD 3.4: 일반 1칸, 강한 공격 2칸)
var damage: float = 1.0
var tint: Color = COLOR
## 0보다 크면 닿은 자리에서 이 반지름만큼 터진다
var burst_radius: float = 0.0
var _ember_left: float = 0.0


static func spawn(host: Node, at: Vector2, speed_vector: Vector2, from_enemy: Enemy) -> EnemyProjectile:
	var projectile := EnemyProjectile.new()
	projectile.shooter = from_enemy
	projectile.velocity = speed_vector
	host.add_child(projectile)
	projectile.global_position = at
	return projectile


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = MASK
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = SIZE * 0.5
	shape.shape = circle
	add_child(shape)
	material = FxKit.additive()
	z_index = 5
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(LIFETIME).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	velocity.y += fall_gravity * delta
	position += velocity * delta
	if fall_gravity != 0.0:
		queue_redraw()
	_ember_left -= delta
	if _ember_left <= 0.0:
		_ember_left = EMBER_INTERVAL
		FxField.embers(get_parent(), global_position, 1, 2.0, 18.0, tint, 0.45)


## 날아가는 방향 뒤로 빛 꼬리가 길게 끌린다.
func _draw() -> void:
	var ahead: Vector2 = velocity.normalized()
	var side: Vector2 = ahead.orthogonal()
	var faded := Color(tint, 0.0)
	var girth: float = 2.6 * (1.4 if damage > 1 or burst_radius > 0.0 else 1.0)
	FxKit.draw_glow(self, Vector2.ZERO, GLOW_RADIUS, Color(tint, 0.7))
	draw_primitive(PackedVector2Array([side * girth, -ahead * TAIL_LENGTH, -side * girth]), PackedColorArray([tint, faded, tint]), PackedVector2Array())
	draw_colored_polygon(PackedVector2Array([ahead * 8.0, side * girth, -ahead * 4.0, -side * girth]), CORE)


func _on_body_entered(body: Node2D) -> void:
	FxField.sparks(get_parent(), global_position, 9, -velocity.normalized(), 150.0, 190.0, tint)
	FxLight.flash(get_parent(), global_position, tint, 50.0, 0.9, 0.16)
	var attacker: Enemy = shooter if is_instance_valid(shooter) else null
	if body is Player:
		(body as Player).take_hit(attacker, damage)
	elif burst_radius > 0.0:
		_burst(attacker)
	queue_free()


## 땅에 떨어진 폭탄은 둘레를 터뜨린다. 가까이 있던 플레이어가 맞는다.
func _burst(attacker: Enemy) -> void:
	Sfx.play(&"mon_burst")
	FxField.sparks(get_parent(), global_position, 18, Vector2.UP, 160.0, 220.0, tint)
	FxField.mist(get_parent(), global_position, 8, burst_radius * 0.5, 60.0, Color(0.5, 0.45, 0.42, 0.5), 0.7, 14.0)
	FxLight.flash(get_parent(), global_position, tint, burst_radius * 2.5, 1.4, 0.25)
	ScreenFx.shake(self, 0.25)
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null and player.global_position.distance_to(global_position) <= burst_radius + 12.0:
		player.take_hit(attacker, damage)
