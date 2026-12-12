class_name InkFigures
extends RefCounted
## 이야기 장면의 수묵 실루엣 인물. 몸은 먹빛 하나로 칠하고 색은 띠나 리본 같은 한두 군데에만 얹는다.
## feet는 발밑 가운데, s는 크기 배율, facing은 1이면 오른쪽을 본다. 그린 뒤 변환을 되돌린다.

const SWAY_SPEED: float = 1.8


## 단풍: 상투, 바람에 날리는 머리띠 꼬리, 등에 멘 검, 허리띠
static func swordsman(c: CanvasItem, feet: Vector2, s: float, facing: int, clock: float, ink: Color, accent: Color) -> void:
	var sway: float = sin(clock * SWAY_SPEED)
	c.draw_set_transform(feet, 0.0, Vector2(s * facing, s))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-5.0, -18.0), Vector2(-1.0, -18.0), Vector2(-2.0, 0.0), Vector2(-7.0, 0.0)]), ink)
	c.draw_colored_polygon(PackedVector2Array([Vector2(1.0, -18.0), Vector2(5.0, -18.0), Vector2(7.0, 0.0), Vector2(2.0, 0.0)]), ink)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6.0, -37.0), Vector2(6.0, -37.0), Vector2(9.0, -13.0), Vector2(-9.0 - sway, -11.0)]), ink)
	c.draw_rect(Rect2(-6.0, -25.0, 12.0, 2.0), accent)
	c.draw_line(Vector2(-7.0, -21.0), Vector2(7.0, -47.0), ink, 2.0)
	c.draw_line(Vector2(4.0, -43.0), Vector2(9.0, -46.0), ink, 2.6)
	c.draw_circle(Vector2(0.0, -42.0), 5.0, ink)
	c.draw_circle(Vector2(-1.0, -48.0), 2.3, ink)
	c.draw_line(Vector2(-4.0, -44.0), Vector2(-13.0 - sway * 2.0, -41.0 + sway), accent, 1.4)
	c.draw_set_transform(Vector2.ZERO)


## 사부 앞에 무릎 꿇은 단풍
static func kneeling(c: CanvasItem, feet: Vector2, s: float, facing: int, ink: Color, accent: Color) -> void:
	c.draw_set_transform(feet, 0.0, Vector2(s * facing, s))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-12.0, 0.0), Vector2(-10.0, -9.0), Vector2(4.0, -10.0), Vector2(8.0, 0.0)]), ink)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-4.0, -30.0), Vector2(6.0, -30.0), Vector2(7.0, -8.0), Vector2(-7.0, -8.0)]), ink)
	c.draw_rect(Rect2(-5.0, -18.0, 11.0, 2.0), accent)
	c.draw_circle(Vector2(2.0, -35.0), 5.0, ink)
	c.draw_circle(Vector2(1.0, -41.0), 2.2, ink)
	c.draw_line(Vector2(-18.0, 0.0), Vector2(14.0, 0.0), ink, 1.6)
	c.draw_set_transform(Vector2.ZERO)


## 사부: 책상다리로 앉은 노인. 흰 수염과 지팡이
static func master(c: CanvasItem, feet: Vector2, s: float, facing: int, ink: Color, beard: Color) -> void:
	c.draw_set_transform(feet, 0.0, Vector2(s * facing, s))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-16.0, 0.0), Vector2(-12.0, -10.0), Vector2(12.0, -10.0), Vector2(17.0, 0.0)]), ink)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-8.0, -30.0), Vector2(8.0, -30.0), Vector2(11.0, -8.0), Vector2(-11.0, -8.0)]), ink)
	c.draw_circle(Vector2(1.0, -35.0), 5.5, ink)
	c.draw_circle(Vector2(0.0, -42.0), 2.6, ink)
	c.draw_colored_polygon(PackedVector2Array([Vector2(2.0, -33.0), Vector2(7.0, -33.0), Vector2(5.0, -21.0)]), beard)
	c.draw_line(Vector2(3.0, -37.0), Vector2(7.0, -36.0), beard, 1.0)
	c.draw_line(Vector2(15.0, -50.0), Vector2(13.0, 0.0), ink, 1.6)
	c.draw_set_transform(Vector2.ZERO)


## 하늬: 치마와 저고리, 길게 날리는 머리, 몸을 감도는 바람 띠
static func girl(c: CanvasItem, feet: Vector2, s: float, facing: int, clock: float, ink: Color, accent: Color) -> void:
	var sway: float = sin(clock * SWAY_SPEED)
	c.draw_set_transform(feet, 0.0, Vector2(s * facing, s))
	for strand in 2:
		var points := PackedVector2Array()
		for i in 14:
			var a: float = clock * 1.3 + strand * PI + i * 0.36
			points.append(Vector2(cos(a) * (12.0 + strand * 3.0), -12.0 - strand * 10.0 + sin(a * 2.0) * 2.5))
		c.draw_polyline(points, Color(accent, 0.35), 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-4.0, -15.0), Vector2(4.0, -15.0), Vector2(8.0 + sway, 0.0), Vector2(-8.0 + sway, 0.0)]), ink)
	c.draw_rect(Rect2(-5.0, -22.0, 10.0, 8.0), ink)
	c.draw_line(Vector2(2.0, -18.0), Vector2(3.0 + sway, -11.0), Color(0.85, 0.22, 0.22), 1.4)
	c.draw_circle(Vector2(0.0, -27.0), 5.4, ink)
	c.draw_line(Vector2(-4.0, -28.0), Vector2(-9.0 + sway, -21.0), ink, 3.0)
	c.draw_line(Vector2(-9.0 + sway, -21.0), Vector2(-13.0 + sway * 2.0, -13.0), ink, 2.0)
	c.draw_rect(Rect2(-7.0, -31.0, 2.0, 3.0), accent)
	c.draw_set_transform(Vector2.ZERO)
