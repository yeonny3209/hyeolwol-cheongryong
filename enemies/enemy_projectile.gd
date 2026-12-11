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
var _ember_left: float = 0.0


static func spawn(host: Node, at: Vector2, speed_vector: Vector2, from_enemy: Enemy) -> void:
	var projectile := EnemyProjectile.new()
	projectile.shooter = from_enemy
	projectile.velocity = speed_vector
	host.add_child(projectile)
	projectile.global_position = at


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
	position += velocity * delta
	_ember_left -= delta
	if _ember_left <= 0.0:
		_ember_left = EMBER_INTERVAL
		FxField.embers(get_parent(), global_position, 1, 2.0, 18.0, COLOR, 0.45)


## 날아가는 방향 뒤로 빛 꼬리가 길게 끌린다.
func _draw() -> void:
	var ahead: Vector2 = velocity.normalized()
	var side: Vector2 = ahead.orthogonal()
	var faded := Color(COLOR, 0.0)
	FxKit.draw_glow(self, Vector2.ZERO, GLOW_RADIUS, Color(COLOR, 0.7))
	draw_primitive(PackedVector2Array([side * 2.6, -ahead * TAIL_LENGTH, -side * 2.6]), PackedColorArray([COLOR, faded, COLOR]), PackedVector2Array())
	draw_colored_polygon(PackedVector2Array([ahead * 8.0, side * 2.6, -ahead * 4.0, -side * 2.6]), CORE)


func _on_body_entered(body: Node2D) -> void:
	FxField.sparks(get_parent(), global_position, 9, -velocity.normalized(), 150.0, 190.0, COLOR)
	FxLight.flash(get_parent(), global_position, COLOR, 50.0, 0.9, 0.16)
	if body is Player:
		(body as Player).take_hit(shooter if is_instance_valid(shooter) else null)
	queue_free()
