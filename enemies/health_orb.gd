class_name HealthOrb
extends Node2D
## 일반 적이 낮은 확률로 떨어뜨리는 회복 구슬. (GDD 3.4)
## 튀어 올랐다 떨어져 땅에서 통통 튀고, 가까이 가면 빨려 온다. 오래 두면 깜빡이다 사라진다.

const GRAVITY: float = 600.0
const BOUNCE: float = 0.45
const POP_SPEED: float = 150.0
const PULL_RANGE: float = 44.0
const PULL_SPEED: float = 260.0
const TAKE_RANGE: float = 14.0
const LIFE: float = 10.0
const BLINK_FROM: float = 3.0
const RADIUS: float = 4.0
const MASK: int = 4 + 16
const COLOR: Color = Color(1.0, 0.35, 0.42)
const CORE: Color = Color(1.0, 0.92, 0.9)

var velocity: Vector2
var _life: float = LIFE
var _clock: float = 0.0


static func spawn(host: Node, at: Vector2) -> void:
	var orb := HealthOrb.new()
	orb.velocity = Vector2(randf_range(-0.5, 0.5), -1.0).normalized() * POP_SPEED
	host.add_child.call_deferred(orb)
	orb.position = at


func _ready() -> void:
	z_index = 6


func _physics_process(delta: float) -> void:
	_life -= delta
	_clock += delta
	if _life <= 0.0:
		queue_free()
		return
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null and _try_take(player, delta):
		return
	_fall(delta)
	visible = _life > BLINK_FROM or fmod(_clock, 0.2) < 0.12
	queue_redraw()


func _try_take(player: Player, delta: float) -> bool:
	var center: Vector2 = player.global_position + Vector2(0, -20)
	var gap: float = global_position.distance_to(center)
	# 체력이 가득하면 줍지 않고 남겨 둔다. 다치고 돌아와 먹을 수 있다.
	if player.health <= 0 or not _can_take(player) or gap > PULL_RANGE:
		return false
	if gap <= TAKE_RANGE:
		_take(player)
		return true
	global_position = global_position.move_toward(center, PULL_SPEED * delta)
	velocity = Vector2.ZERO
	return true


func _can_take(player: Player) -> bool:
	return player.health < player.max_health


func _take(player: Player) -> void:
	player.set_health(player.health + player.tuning.HEALTH_ORB_HEAL)
	Sfx.play(&"orb")
	FxField.sparks(get_parent(), global_position, 10, Vector2.UP, 180.0, 90.0, COLOR)
	FxLight.flash(get_parent(), global_position, COLOR, 40.0, 1.0, 0.25)
	queue_free()


func _fall(delta: float) -> void:
	velocity.y += GRAVITY * delta
	var step: Vector2 = velocity * delta
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + step + step.normalized() * RADIUS, MASK))
	if hit.is_empty():
		global_position += step
		return
	var normal: Vector2 = hit["normal"]
	global_position = hit["position"] + normal * RADIUS
	velocity = velocity.bounce(normal) * BOUNCE
	if velocity.length() < 20.0:
		velocity = Vector2.ZERO


func _draw() -> void:
	var pulse: float = 1.0 + 0.15 * sin(_clock * 8.0)
	FxKit.draw_glow(self, Vector2.ZERO, 14.0 * pulse, Color(COLOR, 0.55))
	draw_circle(Vector2.ZERO, RADIUS * pulse, COLOR)
	draw_circle(Vector2(-1, -1), RADIUS * 0.45, CORE)
