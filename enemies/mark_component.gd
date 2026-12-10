class_name MarkComponent
extends Node2D
## 적에게 붙는 표식(혈월). 개수와 최대치는 적 쪽에서 관리한다. (GDD 11.2)
## 효과가 없는 상태이므로 개수만큼 머리 위에 붉은 문양을 그려 보여 준다. (GDD 10장)

const POP_SCALE: float = 1.7
const POP_TIME: float = 0.18
const BASE_SLOTS: int = 5
const PIP_RADIUS: float = 3.0
const PIP_GAP: float = 8.0
const FILLED_COLOR: Color = Color(0.9, 0.1, 0.15, 1.0)
const EMPTY_COLOR: Color = Color(0.9, 0.1, 0.15, 0.3)

var count: int = 0


## 최대치(cap)를 넘는 부여는 버린다. 실제로 늘어난 개수를 돌려준다.
func add(amount: int, cap: int) -> int:
	var added: int = clampi(amount, 0, maxi(cap - count, 0))
	if added > 0:
		count += added
		queue_redraw()
		_pop()
	return added


## 표식이 붙는 순간 문양이 커졌다 돌아와 눈에 띄게 한다.
func _pop() -> void:
	scale = Vector2.ONE * POP_SCALE
	create_tween().tween_property(self, "scale", Vector2.ONE, POP_TIME).set_ease(Tween.EASE_OUT)


## 표식을 터뜨린다. 한 번의 호출은 신호 한 번이다. (여러 개가 터져도 Q 초기화는 1회)
func consume(amount: int) -> int:
	var used: int = mini(amount, count)
	if used <= 0:
		return 0
	count -= used
	queue_redraw()
	GameState.mark_consumed.emit(get_parent(), used)
	return used


func consume_all() -> int:
	return consume(count)


## 각성이 끝나 최대치가 줄었을 때 초과분을 자른다. 터뜨림이 아니므로 신호는 없다.
func clamp_to(cap: int) -> void:
	if count > cap:
		count = cap
		queue_redraw()


func _draw() -> void:
	var slots: int = maxi(BASE_SLOTS, count)
	for i in slots:
		var center := Vector2((i - (slots - 1) * 0.5) * PIP_GAP, 0.0)
		var points := PackedVector2Array([
			center + Vector2(0, -PIP_RADIUS), center + Vector2(PIP_RADIUS, 0),
			center + Vector2(0, PIP_RADIUS), center + Vector2(-PIP_RADIUS, 0),
		])
		if i < count:
			draw_colored_polygon(points, FILLED_COLOR)
		else:
			points.append(points[0])
			draw_polyline(points, EMPTY_COLOR, 1.0)
