class_name SkillCooldownHud
extends CanvasLayer
## 화면 위쪽에 스킬 쿨타임을 보여 주는 임시 HUD. 컨셉이 알려 주는 목록을 그대로 그린다.

## 화면 후처리(ScreenFx)보다 위. 글자가 흔들림과 번짐에 일그러지지 않게 한다.
const LAYER: int = 10
## HUD 칸 이름과 해금 이름. 해금 전 스킬은 칸을 보이지 않는다. (GDD 3.2: 해금 전 키는 반응하지 않는다)
const SLOT_ABILITY: Dictionary = {"F": &"skill_f", "G": &"skill_g", "Shift": &"skill_shift", "R": &"skill_r", "T": &"transform", "용": &"transform"}
const SLOT_SIZE: Vector2 = Vector2(46.0, 17.0)
const SLOT_GAP: float = 3.0
const TOP_MARGIN: float = 5.0
const SIDE_MARGIN: float = 8.0
const FONT_SIZE: int = 8
## 준비된 칸 아래에 켜지는 줄의 두께
const LINE: float = 2.0
const HEART_SIZE: Vector2 = Vector2(9.0, 9.0)
const HEART_GAP: float = 3.0
## 컨셉 게이지(청기, 용의 기운)가 놓이는 높이와 줄 간격, 칸 간격
const GAUGE_TOP: float = 25.0
const GAUGE_ROW: float = 12.0
const GAUGE_STEP: float = 10.0
const PIP_RADIUS: float = 3.4
## 유지 시간 줄을 이만큼의 단계로만 줄인다
const GAUGE_LINE_STEPS: float = 60.0
const PIP_EMPTY_COLOR: Color = Color(0.14, 0.18, 0.26, 0.85)

## 연출보다 눈에 띄면 안 되므로 먹색 바탕에 컨셉 색의 얇은 선만 쓴다. (색은 ConceptLook)
const PANEL_COLOR: Color = Color(0.03, 0.02, 0.05, 0.72)
const EDGE_COLOR: Color = Color(0.55, 0.50, 0.66, 0.35)
const HEART_COLOR: Color = Color(0.94, 0.16, 0.19)
const TEXT_COLOR: Color = Color(0.96, 0.93, 0.92)
const TEXT_DIM_COLOR: Color = Color(0.62, 0.56, 0.62)
const HEART_EMPTY_COLOR: Color = Color(0.20, 0.14, 0.20, 0.85)

@export var player_path: NodePath

var _player: Player
var _canvas: Control
var _batch: ShapeBatch = ShapeBatch.new()
var _slots: Array[Dictionary] = []
var _gauges: Array[Dictionary] = []
## 마지막으로 그린 내용
var _drawn: Array = []


func _ready() -> void:
	layer = LAYER
	HangulFont.install()
	_player = get_node_or_null(player_path) as Player
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_slots)
	add_child(_canvas)


## 보이는 것이 달라졌을 때만 다시 그린다. 매 프레임 그리면 웹에서는 이 작은 HUD가 게임 전체만큼 무거워진다.
func _process(_delta: float) -> void:
	if _player == null or _player.concept == null:
		return
	_slots.assign(_player.concept.skill_cooldowns().filter(_is_open))
	_gauges.assign(_player.concept.gauges().filter(_gauge_open))
	var content: Array = _content()
	if content != _drawn:
		_drawn = content
		_canvas.queue_redraw()


func _is_open(slot: Dictionary) -> bool:
	return GameState.has_ability(SLOT_ABILITY.get(slot["label"], GameState.STARTING_SKILL))


## 용의 기운은 변신(T)을 얻기 전에는 보여 주지 않는다 (GDD 3.2: 4구역 전에는 용 상태가 없다)
func _gauge_open(gauge: Dictionary) -> bool:
	return gauge.get("shape", &"") != &"scale" or GameState.has_ability(&"transform")


func _content() -> Array:
	var content: Array = [GameState.concept, _player.health, _player.max_health, _canvas.size]
	for slot in _slots:
		content.append_array([slot["label"], roundi(float(slot["left"]) * 10.0), slot["left"] <= 0.0, slot.get("text", "")])
	for gauge in _gauges:
		content.append_array([gauge["count"], roundi(float(gauge["ratio"]) * GAUGE_LINE_STEPS)])
	return content


func _draw_slots() -> void:
	if _player == null or _player.concept == null:
		return
	_batch.clear()
	_draw_health()
	_draw_gauges()
	var total_width: float = _slots.size() * SLOT_SIZE.x + maxi(_slots.size() - 1, 0) * SLOT_GAP
	var origin := Vector2(floorf((_canvas.size.x - total_width) * 0.5), TOP_MARGIN)
	for i in _slots.size():
		_draw_slot(_slots[i], origin + Vector2(i * (SLOT_SIZE.x + SLOT_GAP), 0.0))
	# 바탕 도형을 한 번에 그린 뒤 글자를 얹는다
	_batch.draw(_canvas)
	for i in _slots.size():
		_write_slot(_slots[i], origin + Vector2(i * (SLOT_SIZE.x + SLOT_GAP), 0.0))


## 체력은 칸 수만큼 마름모로 보여 준다. (GDD 3.4: 체력은 칸 단위)
func _draw_health() -> void:
	for i in _player.max_health:
		var center := Vector2(SIDE_MARGIN + i * (HEART_SIZE.x + HEART_GAP), TOP_MARGIN) + HEART_SIZE * 0.5 + Vector2(0.0, 3.0)
		_draw_diamond(center, HEART_SIZE * 0.5 + Vector2.ONE, PANEL_COLOR)
		var left: float = _player.health - i
		_draw_diamond(center, HEART_SIZE * 0.5, HEART_COLOR if left >= 1.0 else HEART_EMPTY_COLOR)
		if left >= 0.5 and left < 1.0:
			_draw_half_diamond(center, HEART_SIZE * 0.5, HEART_COLOR)


## 컨셉이 알려 주는 게이지를 체력 아래에 한 줄씩 그린다. 밑줄은 유지 시간이 얼마나 남았는지다.
func _draw_gauges() -> void:
	var accent: Color = ConceptLook.current().accent
	for row in _gauges.size():
		var gauge: Dictionary = _gauges[row]
		var start := Vector2(SIDE_MARGIN + PIP_RADIUS, GAUGE_TOP + row * GAUGE_ROW)
		for i: int in gauge["max"]:
			_draw_pip(start + Vector2(i * GAUGE_STEP, 0.0), gauge["shape"], accent if i < int(gauge["count"]) else PIP_EMPTY_COLOR)
		var width: float = (int(gauge["max"]) - 1) * GAUGE_STEP + PIP_RADIUS * 2.0
		_batch.rect(Rect2(start + Vector2(-PIP_RADIUS, PIP_RADIUS + 1.5), Vector2(width * clampf(gauge["ratio"], 0.0, 1.0), 1.0)), accent)


func _draw_pip(center: Vector2, shape: StringName, color: Color) -> void:
	if shape == &"scale":
		_draw_diamond(center, Vector2.ONE * (PIP_RADIUS + 1.0), PANEL_COLOR)
		_draw_diamond(center, Vector2.ONE * PIP_RADIUS, color)
		return
	_batch.disc(center, PIP_RADIUS + 1.0, PANEL_COLOR, 16)
	_batch.disc(center, PIP_RADIUS, color, 16)


func _draw_diamond(center: Vector2, half: Vector2, color: Color) -> void:
	_batch.convex(PackedVector2Array([
		center + Vector2(0.0, -half.y), center + Vector2(half.x, 0.0), center + Vector2(0.0, half.y), center + Vector2(-half.x, 0.0),
	]), color)


## 반 칸 남은 체력은 마름모의 왼쪽 반만 채운다
func _draw_half_diamond(center: Vector2, half: Vector2, color: Color) -> void:
	_batch.convex(PackedVector2Array([center + Vector2(0.0, -half.y), center + Vector2(0.0, half.y), center + Vector2(-half.x, 0.0)]), color)


func _draw_slot(slot: Dictionary, at: Vector2) -> void:
	var left: float = slot["left"]
	var total: float = slot["total"]
	var ready: bool = left <= 0.0
	var look: ConceptLook = ConceptLook.current()
	var lit: bool = ready or slot.get("active", false)
	_batch.rect(Rect2(at, SLOT_SIZE), PANEL_COLOR)
	if not ready:
		# 남은 비율만큼 아래에서 채워 쿨타임이 줄어드는 것을 보여 준다.
		var height: float = floorf(SLOT_SIZE.y * clampf(left / total, 0.0, 1.0))
		_batch.rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y - height), Vector2(SLOT_SIZE.x, height)), look.fill)
	_batch.rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y - LINE), Vector2(SLOT_SIZE.x, LINE)), look.accent if lit else EDGE_COLOR)


func _write_slot(slot: Dictionary, at: Vector2) -> void:
	var left: float = slot["left"]
	var ready: bool = left <= 0.0
	var lit: bool = ready or slot.get("active", false)
	var baseline: float = at.y + SLOT_SIZE.y * 0.5 + 2.0
	var tint: Color = TEXT_COLOR if lit else TEXT_DIM_COLOR
	_canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x + 4.0, baseline), slot["label"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, tint)
	if not ready or slot.has("text"):
		_canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x, baseline), slot.get("text", "%.1f" % left), HORIZONTAL_ALIGNMENT_RIGHT, SLOT_SIZE.x - 4.0, FONT_SIZE, TEXT_COLOR)
