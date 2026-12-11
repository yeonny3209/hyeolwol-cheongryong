class_name SkillCooldownHud
extends CanvasLayer
## 화면 위쪽에 스킬 쿨타임을 보여 주는 임시 HUD. 컨셉이 알려 주는 목록을 그대로 그린다.

## 화면 후처리(ScreenFx)보다 위. 글자가 흔들림과 번짐에 일그러지지 않게 한다.
const LAYER: int = 10
const SLOT_SIZE: Vector2 = Vector2(46.0, 17.0)
const SLOT_GAP: float = 3.0
const TOP_MARGIN: float = 5.0
const SIDE_MARGIN: float = 8.0
const FONT_SIZE: int = 8
## 준비된 칸 아래에 켜지는 줄의 두께
const LINE: float = 2.0
const HEART_SIZE: Vector2 = Vector2(9.0, 9.0)
const HEART_GAP: float = 3.0

## 연출보다 눈에 띄면 안 되므로 먹색 바탕에 얇은 붉은 선만 쓴다.
const PANEL_COLOR: Color = Color(0.03, 0.02, 0.05, 0.72)
const EDGE_COLOR: Color = Color(0.55, 0.50, 0.66, 0.35)
const READY_COLOR: Color = Color(0.94, 0.16, 0.19)
const FILL_COLOR: Color = Color(0.46, 0.05, 0.10, 0.62)
const TEXT_COLOR: Color = Color(0.96, 0.93, 0.92)
const TEXT_DIM_COLOR: Color = Color(0.62, 0.56, 0.62)
const HEART_EMPTY_COLOR: Color = Color(0.20, 0.14, 0.20, 0.85)

@export var player_path: NodePath

var _player: Player
var _canvas: Control


func _ready() -> void:
	layer = LAYER
	_player = get_node_or_null(player_path) as Player
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_slots)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_slots() -> void:
	if _player == null or _player.concept == null:
		return
	_draw_health()
	var slots: Array[Dictionary] = _player.concept.skill_cooldowns()
	var total_width: float = slots.size() * SLOT_SIZE.x + maxi(slots.size() - 1, 0) * SLOT_GAP
	var origin := Vector2(floorf((_canvas.size.x - total_width) * 0.5), TOP_MARGIN)
	for i in slots.size():
		_draw_slot(slots[i], origin + Vector2(i * (SLOT_SIZE.x + SLOT_GAP), 0.0))


## 체력은 칸 수만큼 마름모로 보여 준다. (GDD 3.4: 체력은 칸 단위)
func _draw_health() -> void:
	for i in _player.tuning.PLAYER_MAX_HEALTH:
		var center := Vector2(SIDE_MARGIN + i * (HEART_SIZE.x + HEART_GAP), TOP_MARGIN) + HEART_SIZE * 0.5 + Vector2(0.0, 3.0)
		_draw_diamond(center, HEART_SIZE * 0.5 + Vector2.ONE, PANEL_COLOR)
		_draw_diamond(center, HEART_SIZE * 0.5, READY_COLOR if i < _player.health else HEART_EMPTY_COLOR)


func _draw_diamond(center: Vector2, half: Vector2, color: Color) -> void:
	_canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -half.y), center + Vector2(half.x, 0.0), center + Vector2(0.0, half.y), center + Vector2(-half.x, 0.0),
	]), color)


func _draw_slot(slot: Dictionary, at: Vector2) -> void:
	var left: float = slot["left"]
	var total: float = slot["total"]
	var ready: bool = left <= 0.0
	_canvas.draw_rect(Rect2(at, SLOT_SIZE), PANEL_COLOR)
	if not ready:
		# 남은 비율만큼 아래에서 채워 쿨타임이 줄어드는 것을 보여 준다.
		var height: float = floorf(SLOT_SIZE.y * clampf(left / total, 0.0, 1.0))
		_canvas.draw_rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y - height), Vector2(SLOT_SIZE.x, height)), FILL_COLOR)
	_canvas.draw_rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y - LINE), Vector2(SLOT_SIZE.x, LINE)), READY_COLOR if ready else EDGE_COLOR)
	var baseline: float = at.y + SLOT_SIZE.y * 0.5 + 2.0
	var tint: Color = TEXT_COLOR if ready else TEXT_DIM_COLOR
	_canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x + 4.0, baseline), slot["label"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, tint)
	if not ready:
		_canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x, baseline), "%.1f" % left, HORIZONTAL_ALIGNMENT_RIGHT, SLOT_SIZE.x - 4.0, FONT_SIZE, TEXT_COLOR)
