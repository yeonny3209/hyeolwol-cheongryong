class_name Waterfall
extends Node2D
## Shift 용의 폭포. 푸른 원으로 자리를 예고한 뒤 1초 동안 물을 붓고, 0.1초마다 범위 안의 적을 알린다. (GDD 8.4)
## 시간과 범위만 잰다. 피해와 디버프는 스킬 쪽이 정하고, 그림은 WaterfallArt가 그린다.

## first는 이 폭포에 처음 닿았는지. 디버프 청기는 그때 한 번만 처리한다.
signal poured(enemy: Enemy, first: bool)

const MAX_HITS: int = 32
## 프레임 시간을 더하다 생기는 오차로 마지막 틱이 밀리지 않게 하는 여유 (초)
const TIME_EPSILON: float = 0.0005

var _radius: float
var _warning: float
var _tick: float
var _tick_count: int
var _age: float = 0.0
var _ticks_done: int = 0
var _met: Array[Enemy] = []
var _shape: CircleShape2D = CircleShape2D.new()
var _art: WaterfallArt


static func pour(host: Node, at: Vector2, radius: float, tuning: Tuning, dragon: bool = false) -> Waterfall:
	var fall := Waterfall.new()
	fall._radius = radius
	fall._warning = tuning.CR_SHIFT_WARNING
	fall._tick = tuning.CR_SHIFT_TICK
	fall._tick_count = tuning.CR_SHIFT_TICK_COUNT
	host.add_child(fall)
	fall.global_position = at
	fall._art = WaterfallArt.make(radius, fall._warning, fall._tick * fall._tick_count, dragon)
	fall.add_child(fall._art)
	return fall


func _ready() -> void:
	add_to_group(CheongryongFx.LINGER_GROUP)
	_shape.radius = _radius


## 예고가 끝나는 순간 첫 틱이 들어가고, 정해진 횟수를 다 채우면 판정이 끝난다.
func _physics_process(delta: float) -> void:
	_age += delta
	while _ticks_done < _tick_count and _age + TIME_EPSILON >= _warning + _ticks_done * _tick:
		_ticks_done += 1
		_art.beat(_ticks_done)
		_pour_once()
	_art.flow(_age, delta)


func _pour_once() -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.collision_mask = ConceptBase.ENEMY_MASK
	query.transform = global_transform
	for result in get_world_2d().direct_space_state.intersect_shape(query, MAX_HITS):
		var enemy: Enemy = result["collider"] as Enemy
		if enemy == null:
			continue
		var first: bool = not _met.has(enemy)
		if first:
			_met.append(enemy)
		poured.emit(enemy, first)
