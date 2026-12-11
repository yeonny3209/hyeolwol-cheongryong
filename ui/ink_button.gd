class_name InkButton
extends Button
## 먹 획 위에 글자를 얹은 단추. 마우스를 올리는 것과 키보드, 패드로 고르는 것을 같은 초점으로 다뤄 모습이 늘 하나다.

const FONT_SIZE: int = 13
const GLOW_RATE: float = 14.0
## 획의 양 끝이 기운 정도와 붓결로 들쭉날쭉한 정도(px)
const SLANT: float = 7.0
const FRAY: Array[float] = [0.0, 3.2, 1.0, 4.4, 0.8]
const INK: Color = Color(0.030, 0.018, 0.030, 0.94)
const PRESS_DROP: float = 1.0
const MARK_GAP: float = 11.0

var caption: String = ""
var accent: Color = Color.WHITE

var _glow: float = 0.0


static func make(new_caption: String, area: Rect2) -> InkButton:
	var button := InkButton.new()
	button.caption = new_caption
	button.position = area.position
	button.size = area.size
	return button


func _init() -> void:
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _process(delta: float) -> void:
	var goal: float = 1.0 if has_focus() else 0.0
	if is_equal_approx(_glow, goal):
		return
	_glow = move_toward(lerpf(_glow, goal, 1.0 - exp(-GLOW_RATE * delta)), goal, delta)
	queue_redraw()


func _draw() -> void:
	var drop := Vector2(0.0, PRESS_DROP if is_pressed() else 0.0)
	var stroke: PackedVector2Array = Transform2D(0.0, drop) * _stroke()
	var shape := ShapeBatch.new()
	shape.convex(stroke, INK.lerp(accent.darkened(0.42), _glow * 0.92))
	shape.draw(self)
	var outline: PackedVector2Array = stroke.duplicate()
	outline.append(stroke[0])
	draw_polyline(outline, Color(accent, lerpf(0.40, 1.0, _glow)), 1.0 if _glow > 0.5 else 0.5)
	_draw_marks(drop)
	var tint: Color = MenuType.SOFT.lerp(Color.WHITE, _glow)
	MenuType.write_centered(self, MenuType.TEXT, caption, Vector2(size.x * 0.5, size.y * 0.5 + FONT_SIZE * 0.36) + drop, FONT_SIZE, tint)


## 왼쪽 위로 기운 획. 양 끝은 마른 붓처럼 갈라진다.
func _stroke() -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in FRAY.size():
		var k: float = float(i) / (FRAY.size() - 1)
		left.append(Vector2(lerpf(SLANT, 0.0, k) + FRAY[i] * 0.5, size.y * k))
		right.append(Vector2(size.x - lerpf(0.0, SLANT, k) - FRAY[FRAY.size() - 1 - i] * 0.5, size.y * k))
	left.reverse()
	right.append_array(left)
	return right


## 고른 단추의 글자 양옆에 켜지는 마름모
func _draw_marks(drop: Vector2) -> void:
	if _glow < 0.05:
		return
	var away: float = MenuType.width(MenuType.TEXT, caption, FONT_SIZE) * 0.5 + MARK_GAP + 4.0 * (1.0 - _glow)
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = size * 0.5 + Vector2(side * away, 0.0) + drop
		var reach: float = 2.6 * _glow
		draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -reach), at + Vector2(reach, 0.0), at + Vector2(0.0, reach), at + Vector2(-reach, 0.0)]), Color.WHITE)
