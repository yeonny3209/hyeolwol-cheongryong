class_name MenuType
extends RefCounted
## 메뉴 글자의 글꼴과 색. 글꼴은 Noto Serif KR이고 사용 조건은 ui/fonts/OFL.txt에 있다.

const TEXT: Font = preload("res://ui/fonts/NotoSerifKR-SemiBold.ttf")
## 제목용 굵은 글꼴. 월하단풍 月下丹楓, 혈월 청룡 血月 靑龍과 영문, 숫자만 들어 있다.
const TITLE: Font = preload("res://ui/fonts/NotoSerifKR-Black.ttf")

const PAPER: Color = Color(0.96, 0.93, 0.90)
const SOFT: Color = Color(0.78, 0.74, 0.75)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.85)


static var _sharp_users: int = 0
static var _original_mode: Window.ContentScaleMode = Window.CONTENT_SCALE_MODE_VIEWPORT


## 그림은 게임과 같은 도트로 두되, 작은 한글이 뭉개지지 않도록 글자만 창의 해상도로 또렷하게 그린다. 화면마다 부르고 떠날 때 leave_sharp로 돌려놓는다.
static func enter_sharp(window: Window) -> void:
	if _sharp_users == 0:
		_original_mode = window.content_scale_mode
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_sharp_users += 1


static func leave_sharp(window: Window) -> void:
	_sharp_users = maxi(_sharp_users - 1, 0)
	if _sharp_users == 0:
		window.content_scale_mode = _original_mode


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
