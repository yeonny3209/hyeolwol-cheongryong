@tool
class_name RoomFoliage
extends Node2D
## 지형 위의 흔들리는 풀과 잎. RoomTerrain이 풀잎을 쌓아 주면 한 번에 그리고, 흔드는 일은 셰이더가 한다.
## 주인공이 풀 위에 서면 발치의 풀이 옆으로 눕고, 달리면 지나가는 자리를 따라 풀이 갈라진다.

const SHADER: Shader = preload("res://rooms/foliage.gdshader")
## 지형(0)보다 앞이라 발목이 풀에 살짝 잠긴다
const Z: int = 1
## 이 속도(px/s)로 달리면 풀이 가장 크게 눕는다
const PUSH_SPEED: float = 110.0
## 서 있기만 해도 발치의 풀은 이만큼 눕는다
const PUSH_STANDING: float = 0.55
const PUSH_SETTLE: float = 4.0

var batch: FoliageBatch = FoliageBatch.new()
var _material: ShaderMaterial
var _clock: float = 0.0
var _push: float = 0.0
var _player: CharacterBody2D


func _ready() -> void:
	z_index = Z
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material


## 풀잎을 다 쌓은 뒤 부른다. wind는 구역의 바람 세기(ZoneMood.wind)다.
func refresh(wind: float) -> void:
	if _material == null:
		return
	_material.set_shader_parameter(&"wind", wind)
	queue_redraw()


func _draw() -> void:
	batch.draw(self)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or batch.is_empty():
		return
	_clock += delta
	_material.set_shader_parameter(&"clock", _clock)
	_follow_player(delta)


func _follow_player(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Player.GROUP) as CharacterBody2D
		if _player == null:
			return
	var goal: float = 0.0
	if _player.is_on_floor():
		goal = PUSH_STANDING + (1.0 - PUSH_STANDING) * clampf(absf(_player.velocity.x) / PUSH_SPEED, 0.0, 1.0)
	_push = move_toward(_push, goal, delta * PUSH_SETTLE)
	_material.set_shader_parameter(&"push_at", _player.global_position)
	_material.set_shader_parameter(&"push_power", _push)
