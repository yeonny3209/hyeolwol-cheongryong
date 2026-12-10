class_name EnemyProjectile
extends Area2D
## 원거리 적이 쏘는 투사체. 플레이어에게 닿으면 쏜 적을 공격자로 해서 피격을 알린다. (GDD 7.5: F는 투사체도 무효화)

## 충돌 레이어 PROJECTILE_ENEMY(7번째 = 64), 검사 대상은 PLAYER(1)와 GROUND, BLOCK_STORY(4+16)
const LAYER: int = 64
const MASK: int = 1 + 4 + 16
const SIZE: float = 6.0
const COLOR: Color = Color(1.0, 0.55, 0.15)
const LIFETIME: float = 3.0

var shooter: Enemy
var velocity: Vector2 = Vector2.ZERO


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
	var body := Polygon2D.new()
	body.color = COLOR
	body.polygon = PackedVector2Array([Vector2(0, -SIZE), Vector2(SIZE, 0), Vector2(0, SIZE), Vector2(-SIZE, 0)])
	add_child(body)
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(LIFETIME).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += velocity * delta


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).take_hit(shooter)
	queue_free()
