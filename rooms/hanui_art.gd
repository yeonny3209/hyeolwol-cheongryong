class_name HanuiArt
extends RefCounted
## 하늬 그림 (GDD 2.3): 열 살쯤 된 맨발의 소년. 짧은 저고리와 바지, 바람이 없어도 흩날리는 짧은 머리,
## 몸을 감도는 두 가닥 바람 띠. 단풍을 따라 떠다니는 하늬와 쉼터에 내려앉은 하늬가 같은 그림을 쓴다.
## 코드로 그린 임시 그림이다 (GDD 12장 에셋 정책).

const SKIN: Color = Color(0.97, 0.87, 0.78)
const HAIR: Color = Color(0.09, 0.09, 0.14)
const JEOGORI: Color = Color(0.93, 0.91, 0.86)
const BAJI: Color = Color(0.46, 0.62, 0.78)
const BAND: Color = Color(0.55, 0.92, 0.88)
const WIND: Color = Color(0.70, 0.95, 0.92)
const SWAY_SPEED: float = 1.7
const BOB_SPEED: float = 2.2
const WIND_SPEED: float = 1.3
## 바람이 없어도 머리카락이 흩날리는 빠르기
const HAIR_SPEED: float = 3.4
## 그림의 키. 말풍선이나 바람 연출을 머리 위에 둘 때 쓴다.
const HEIGHT: float = 31.0


## feet는 발 아래 가운데, facing이 1이면 오른쪽을 본다. clock은 흔들림을 위한 흐른 시간이다.
## floating이면 발끝이 아래로 늘어진 채 떠 있는 자세다.
static func paint(canvas: CanvasItem, feet: Vector2, clock: float, facing: int, floating: bool = false) -> void:
	var bob: float = round(sin(clock * BOB_SPEED) * 0.8)
	var sway: float = sin(clock * SWAY_SPEED)
	canvas.draw_set_transform(feet + Vector2(0.0, bob), 0.0, Vector2(facing, 1.0))
	_wind(canvas, clock, false)
	_legs(canvas, sway, floating)
	_body(canvas, sway)
	_head(canvas, clock)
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
			points.append(Vector2(cos(a) * (10.0 + strand * 2.0), -10.0 - strand * 9.0 + sin(a * 2.0) * 2.0))
		if points.size() >= 2:
			canvas.draw_polyline(points, Color(WIND, 0.35 if front else 0.18), 1.2)


## 맨발의 가는 다리. 떠 있을 때는 발끝이 아래로 늘어진다.
static func _legs(canvas: CanvasItem, sway: float, floating: bool) -> void:
	var drop: float = 2.0 if floating else 0.0
	var swing: float = sway * (1.2 if floating else 0.4)
	canvas.draw_line(Vector2(-2.0, -10.0), Vector2(-2.5 + swing, -1.0 + drop), BAJI, 3.0)
	canvas.draw_line(Vector2(2.0, -10.0), Vector2(2.5 - swing * 0.6, -1.0 + drop), BAJI.darkened(0.12), 3.0)
	canvas.draw_rect(Rect2(Vector2(-4.0 + swing, -1.5 + drop), Vector2(3.0, 1.5)), SKIN)
	canvas.draw_rect(Rect2(Vector2(1.5 - swing * 0.6, -1.5 + drop), Vector2(3.0, 1.5)), SKIN.darkened(0.08))


static func _body(canvas: CanvasItem, sway: float) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-4.5, -21.0), Vector2(4.5, -21.0), Vector2(5.5 + sway * 0.5, -10.0), Vector2(-5.5 + sway * 0.5, -10.0)]), JEOGORI)
	canvas.draw_rect(Rect2(Vector2(-5.5, -11.5), Vector2(11.0, 1.5)), BAND)
	canvas.draw_line(Vector2(-1.0, -21.0), Vector2(3.0, -16.0), Color.WHITE, 1.0)
	canvas.draw_rect(Rect2(Vector2(2.5, -20.0), Vector2(3.0, 6.0)), JEOGORI.darkened(0.06))
	canvas.draw_rect(Rect2(Vector2(3.5, -14.5), Vector2(2.0, 2.0)), SKIN)


## 짧은 머리카락이 바람 없이도 뒤로 흩날린다
static func _head(canvas: CanvasItem, clock: float) -> void:
	for i in 4:
		var flutter: float = sin(clock * HAIR_SPEED + i * 1.3)
		var root := Vector2(-2.0, -28.5 + i * 1.4)
		canvas.draw_line(root, root + Vector2(-5.0 - i * 0.6 + flutter * 1.5, 1.0 + flutter), HAIR, 1.6)
	canvas.draw_circle(Vector2(0.0, -25.5), 5.2, HAIR)
	canvas.draw_circle(Vector2(1.6, -24.8), 3.7, SKIN)
	canvas.draw_rect(Rect2(Vector2(-1.0, -29.5), Vector2(5.0, 2.3)), HAIR)
	canvas.draw_rect(Rect2(Vector2(3.0, -26.0), Vector2(1.0, 1.6)), HAIR)
	canvas.draw_rect(Rect2(Vector2(3.2, -23.6), Vector2(1.6, 0.8)), Color(0.95, 0.55, 0.55, 0.8))
