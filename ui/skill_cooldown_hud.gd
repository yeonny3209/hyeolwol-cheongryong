class_name SkillCooldownHud
extends CanvasLayer
## 화면 위쪽에 스킬 쿨타임을 보여 주는 임시 HUD. 컨셉이 알려 주는 목록을 그대로 그린다.

const SLOT_SIZE: Vector2 = Vector2(52.0, 22.0)
const SLOT_GAP: float = 4.0
const TOP_MARGIN: float = 4.0
const FONT_SIZE: int = 8
const READY_COLOR: Color = Color(0.9, 0.2, 0.25, 0.9)
const COOLDOWN_COLOR: Color = Color(0.15, 0.15, 0.2, 0.85)
const FILL_COLOR: Color = Color(0.55, 0.12, 0.17, 0.9)
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0)

@export var player_path: NodePath

var _player: Player
var _canvas: Control


func _ready() -> void:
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
	var origin := Vector2((_canvas.size.x - total_width) * 0.5, TOP_MARGIN)
	for i in slots.size():
		_draw_slot(slots[i], origin + Vector2(i * (SLOT_SIZE.x + SLOT_GAP), 0.0))


## 체력은 임시로 글자로만 보여 준다.
func _draw_health() -> void:
	var text: String = "HP %d/%d" % [_player.health, _player.tuning.PLAYER_MAX_HEALTH]
	_canvas.draw_string(ThemeDB.fallback_font, Vector2(6.0, TOP_MARGIN + 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE + 2, TEXT_COLOR)


func _draw_slot(slot: Dictionary, at: Vector2) -> void:
	var left: float = slot["left"]
	var total: float = slot["total"]
	var rect := Rect2(at, SLOT_SIZE)
	if left <= 0.0:
		_canvas.draw_rect(rect, READY_COLOR)
	else:
		_canvas.draw_rect(rect, COOLDOWN_COLOR)
		# 남은 비율만큼 아래에서 채워 쿨타임이 줄어드는 것을 보여 준다.
		var ratio: float = clampf(left / total, 0.0, 1.0)
		_canvas.draw_rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y * (1.0 - ratio)), Vector2(SLOT_SIZE.x, SLOT_SIZE.y * ratio)), FILL_COLOR)
	var text: String = "%s %s" % [slot["label"], "OK" if left <= 0.0 else "%.1f" % left]
	_canvas.draw_string(ThemeDB.fallback_font, at + Vector2(3.0, SLOT_SIZE.y * 0.5 + 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, SLOT_SIZE.x - 4.0, FONT_SIZE, TEXT_COLOR)
