class_name DashEffect
extends RefCounted
## 대시 연출 모음. 게임 규칙과 무관한 그림 효과만 둔다. (컨셉별 색은 나중에 이 상수를 갈아 끼운다)

const GROUND_TINT: Color = Color(0.85, 0.85, 0.95, 0.45)
const AIR_TINT: Color = Color(0.45, 0.9, 1.0, 0.8)
const BURST_COUNT: int = 14
const BURST_LIFETIME: float = 0.35
const BURST_SPEED_MIN: float = 60.0
const BURST_SPEED_MAX: float = 180.0
const BURST_SPREAD_DEG: float = 45.0
const BURST_SIZE_MIN: float = 2.0
const BURST_SIZE_MAX: float = 4.0
## 공중 대시 중 몸이 앞으로 기우는 각도
const TILT_DEG: float = 20.0


## 지금 모습을 복사해 제자리에 남기고 서서히 지운다. 지나간 자리가 잔상으로 보인다.
static func spawn_ghost(source: Node2D, host: Node, tint: Color, fade_time: float) -> void:
	var ghost: Node2D = source.duplicate()
	host.add_child(ghost)
	ghost.global_transform = source.global_transform
	ghost.modulate = tint
	ghost.z_index = -1
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, fade_time)
	tween.tween_callback(ghost.queue_free)


## 출발점에서 진행 반대 방향으로 조각이 튀는 효과.
static func spawn_burst(host: Node, at: Vector2, facing: int, tint: Color) -> void:
	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.amount = BURST_COUNT
	burst.lifetime = BURST_LIFETIME
	burst.explosiveness = 1.0
	burst.direction = Vector2(-facing, 0.0)
	burst.spread = BURST_SPREAD_DEG
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = BURST_SPEED_MIN
	burst.initial_velocity_max = BURST_SPEED_MAX
	burst.scale_amount_min = BURST_SIZE_MIN
	burst.scale_amount_max = BURST_SIZE_MAX
	burst.color = Color(tint, 1.0)
	burst.finished.connect(burst.queue_free)
	host.add_child(burst)
	burst.global_position = at


## 진행도 k(1=가장 기울어짐, 0=똑바로)에 맞춘 회전각. 바라보는 쪽으로 숙인다.
static func tilt_angle(facing: int, k: float) -> float:
	return facing * deg_to_rad(TILT_DEG) * k
