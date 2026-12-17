class_name GroundShadow
extends Node2D
## 발밑 그림자. 몸 아래 땅을 찾아 납작한 그림자를 깔아, 땅에 붙은 느낌과 공중에 뜬 높이를 보여 준다.
## 높이 뜰수록 작고 옅어진다. 주인공과 적이 함께 쓴다.

## 땅(3번 층, 얇은 발판 포함)만 본다
const MASK: int = 4
## 이보다 높이 뜨면 그리지 않는다
const REACH: float = 120.0
const ALPHA: float = 0.42
## 지형(0)과 풀(1) 위, 인물(7) 아래
const Z: int = 1
const INK: Color = Color(0.0, 0.0, 0.03)

var half_width: float = 10.0
## 주인 몸에서 발이 있는 자리 (주인 좌표)
var feet: Vector2 = Vector2.ZERO
var host: Node2D
var _height: float = -1.0


static func attach(owner: Node2D, width_half: float, feet_at: Vector2 = Vector2.ZERO) -> GroundShadow:
	var shadow := GroundShadow.new()
	shadow.host = owner
	shadow.half_width = width_half
	shadow.feet = feet_at
	shadow.top_level = true
	shadow.z_index = Z
	# 같은 틱에 소환이 취소되면 주인이 먼저 사라진다. 그림자가 스스로 정리하게 한다.
	shadow._attach_when_ready.call_deferred()
	return shadow


func _attach_when_ready() -> void:
	if not is_instance_valid(host) or host.is_queued_for_deletion():
		queue_free()
		return
	host.add_child(self)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(host) or not host.is_visible_in_tree():
		visible = false
		return
	var from: Vector2 = host.global_position + feet + Vector2(0.0, -2.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, REACH), MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	visible = not hit.is_empty()
	if not visible:
		return
	var ground: Vector2 = hit["position"]
	_height = ground.y - from.y - 2.0
	global_position = ground.round()
	queue_redraw()


func _draw() -> void:
	var k: float = 1.0 - clampf(_height / REACH, 0.0, 1.0)
	var w: float = round(half_width * (0.5 + 0.5 * k))
	# 도트 그림이라 타원 대신 가운데가 진한 두 겹 띠로 그린다
	draw_rect(Rect2(-w, -1.0, w * 2.0, 2.0), Color(INK, ALPHA * 0.55 * k))
	draw_rect(Rect2(-round(w * 0.62), -2.0, round(w * 0.62) * 2.0, 3.0), Color(INK, ALPHA * k))
