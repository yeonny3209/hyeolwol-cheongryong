class_name HanuiArt
extends RefCounted
## 하늬 그림. 쉼터 곁에 선 하늬와 보스 뒤 막간에 바람을 타고 내려오는 하늬가 같은 그림을 쓴다.
## 코드로 그린 임시 그림이다: 저고리와 치마, 바람에 날리는 긴 머리, 몸을 감도는 바람 띠.

const SKIN: Color = Color(0.97, 0.87, 0.78)
const HAIR: Color = Color(0.09, 0.09, 0.14)
const JEOGORI: Color = Color(0.93, 0.91, 0.86)
const CHIMA: Color = Color(0.46, 0.66, 0.84)
const GOREUM: Color = Color(0.82, 0.20, 0.22)
const RIBBON: Color = Color(0.55, 0.92, 0.88)
const SHOE: Color = Color(0.26, 0.20, 0.22)
const WIND: Color = Color(0.70, 0.95, 0.92)
const SWAY_SPEED: float = 1.7
const BOB_SPEED: float = 2.2
const WIND_SPEED: float = 1.3
## 그림의 키. 말풍선이나 바람 연출을 머리 위에 둘 때 쓴다.
const HEIGHT: float = 33.0


## feet는 발 아래 가운데, facing이 1이면 오른쪽을 본다. clock은 흔들림을 위한 흐른 시간이다.
static func paint(canvas: CanvasItem, feet: Vector2, clock: float, facing: int) -> void:
	var bob: float = round(sin(clock * BOB_SPEED) * 0.8)
	var sway: float = sin(clock * SWAY_SPEED)
	canvas.draw_set_transform(feet + Vector2(0.0, bob), 0.0, Vector2(facing, 1.0))
	_wind(canvas, clock, false)
	_hair_tail(canvas, sway)
	_body(canvas, sway)
	_head(canvas)
	_wind(canvas, clock, true)
	canvas.draw_set_transform(Vector2.ZERO)


## 몸을 감도는 두 가닥 바람 띠. 뒤쪽 반은 몸 뒤에, 앞쪽 반은 몸 앞에 그린다.
static func _wind(canvas: CanvasItem, clock: float, front: bool) -> void:
	for strand in 2:
		var phase: float = clock * WIND_SPEED + strand * PI
		var points := PackedVector2Array()
		for i in 9:
			var a: float = phase + i * 0.32
			var in_front: bool = sin(a) > 0.0
			if in_front != front:
				continue
			points.append(Vector2(cos(a) * (11.0 + strand * 2.0), -12.0 - strand * 9.0 + sin(a * 2.0) * 2.0))
		if points.size() >= 2:
			canvas.draw_polyline(points, Color(WIND, 0.35 if front else 0.18), 1.2)


static func _hair_tail(canvas: CanvasItem, sway: float) -> void:
	var root := Vector2(-4.0, -28.0)
	var mid := Vector2(-8.0 + sway * 0.8, -22.0)
	var tip := Vector2(-11.0 + sway * 2.0, -15.0)
	canvas.draw_line(root, mid, HAIR, 3.0)
	canvas.draw_line(mid, tip, HAIR, 2.0)
	canvas.draw_rect(Rect2(tip + Vector2(-1.5, -1.0), Vector2(3.0, 4.0)), GOREUM)
	canvas.draw_rect(Rect2(Vector2(-6.0, -30.0), Vector2(2.0, 3.0)), RIBBON)


static func _body(canvas: CanvasItem, sway: float) -> void:
	var hem: float = sway * 1.2
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-4.0, -15.0), Vector2(4.0, -15.0), Vector2(8.0 + hem, -1.0), Vector2(-8.0 + hem, -1.0)]), CHIMA)
	canvas.draw_rect(Rect2(Vector2(-8.0 + hem, -3.0), Vector2(16.0, 2.0)), CHIMA.darkened(0.25))
	canvas.draw_line(Vector2(1.0, -14.0), Vector2(2.0 + hem, -3.0), CHIMA.lightened(0.18), 1.0)
	canvas.draw_rect(Rect2(Vector2(-4.0, -1.0), Vector2(3.0, 1.0)), SHOE)
	canvas.draw_rect(Rect2(Vector2(1.0, -1.0), Vector2(3.0, 1.0)), SHOE)
	canvas.draw_rect(Rect2(Vector2(-5.0, -22.0), Vector2(10.0, 8.0)), JEOGORI)
	canvas.draw_rect(Rect2(Vector2(-5.0, -15.0), Vector2(10.0, 1.0)), JEOGORI.darkened(0.15))
	canvas.draw_line(Vector2(-1.0, -22.0), Vector2(3.0, -18.0), Color.WHITE, 1.0)
	canvas.draw_line(Vector2(2.0, -18.0), Vector2(3.0 + sway, -11.0), GOREUM, 1.5)
	canvas.draw_rect(Rect2(Vector2(2.0, -21.0), Vector2(3.0, 6.0)), JEOGORI.darkened(0.06))
	canvas.draw_rect(Rect2(Vector2(3.0, -16.0), Vector2(2.0, 2.0)), SKIN)


static func _head(canvas: CanvasItem) -> void:
	canvas.draw_circle(Vector2(0.0, -27.0), 5.5, HAIR)
	canvas.draw_circle(Vector2(1.6, -26.4), 3.9, SKIN)
	canvas.draw_rect(Rect2(Vector2(-1.0, -31.5), Vector2(5.5, 2.5)), HAIR)
	canvas.draw_rect(Rect2(Vector2(3.0, -27.5), Vector2(1.0, 1.6)), HAIR)
	canvas.draw_rect(Rect2(Vector2(3.2, -25.2), Vector2(1.6, 0.8)), Color(0.95, 0.55, 0.55, 0.8))
