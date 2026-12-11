class_name MenuType
extends RefCounted
## 메뉴 글자의 글꼴과 색. 글꼴은 Noto Serif KR이고 사용 조건은 ui/fonts/OFL.txt에 있다.

const TEXT: Font = preload("res://ui/fonts/NotoSerifKR-SemiBold.ttf")
## 제목용 굵은 글꼴. 혈월 청룡 血月 靑龍과 영문, 숫자만 들어 있다.
const TITLE: Font = preload("res://ui/fonts/NotoSerifKR-Black.ttf")

const PAPER: Color = Color(0.96, 0.93, 0.90)
const SOFT: Color = Color(0.78, 0.74, 0.75)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.85)


## 기준선(왼쪽 끝)에 맞춰 한 줄을 쓴다.
static func write(canvas: CanvasItem, font: Font, text: String, at: Vector2, size: int, tint: Color) -> void:
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, tint)


static func write_centered(canvas: CanvasItem, font: Font, text: String, at: Vector2, size: int, tint: Color) -> void:
	write(canvas, font, text, at - Vector2(width(font, text, size) * 0.5, 0.0), size, tint)


## 밝은 그림 위에서도 읽히도록 어두운 테두리를 두르고 쓴다.
static func write_over_art(canvas: CanvasItem, font: Font, text: String, at: Vector2, size: int, tint: Color, border: int) -> void:
	var from: Vector2 = at - Vector2(width(font, text, size) * 0.5, 0.0)
	canvas.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, border, Color(SHADOW, SHADOW.a * tint.a))
	canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, tint)


static func width(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
