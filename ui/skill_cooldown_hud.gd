class_name SkillCooldownHud
extends CanvasLayer
## 준비된 기술과 실제로 재사용 대기를 되돌린 순간을 구분한다. 각성과 용 상태는 독립적인 시계를 쓴다.

## 화면 후처리(ScreenFx)보다 위. 글자가 흔들림과 번짐에 일그러지지 않게 한다.
const LAYER: int = 10
## HUD 칸 이름과 해금 이름. 해금 전 스킬은 칸을 보이지 않는다. (GDD 3.2: 해금 전 키는 반응하지 않는다)
const SLOT_ABILITY: Dictionary = {"Q": &"skill_q", "F": &"skill_f", "G": &"skill_g", "Shift": &"skill_shift", "R": &"skill_r", "T": &"transform", "용": &"transform"}
const SLOT_SIZE: Vector2 = Vector2(46.0, 17.0)
const SLOT_GAP: float = 3.0
const TOP_MARGIN: float = 5.0
const SIDE_MARGIN: float = 8.0
const FONT_SIZE: int = 8
## 준비된 칸 아래에 켜지는 줄의 두께
const LINE: float = 2.0
## 각성과 용 상태를 동시에 띄워도 첫 기술 칸(x=150) 앞에 여백을 둔다.
const HP_TRACK := Rect2(20, 10, 64, 7)
const HP_TEXT_WIDTH := 54
const HP_TRAIL_HOLD := 0.14
const HP_TRAIL_TIME := 0.28
const HP_HEAL_TIME := 0.42
const HP_FRAME := Color("cda86e")
const HP_DANGER := Color("ff9279")
## 컨셉 게이지(청기, 용의 기운)가 놓이는 높이와 줄 간격, 칸 간격
const GAUGE_TOP: float = 29.0
const GAUGE_ROW: float = 12.0
const GAUGE_STEP: float = 10.0
const PIP_RADIUS: float = 3.4
## 유지 시간 줄을 이만큼의 단계로만 줄인다
const GAUGE_LINE_STEPS: float = 60.0
const PIP_EMPTY_COLOR: Color = Color(0.14, 0.18, 0.26, 0.85)
const RESET_GLEAM: float = 0.26
const CLOCK_R: float = 4.5
const JADE := Color("82ffd2")

## 연출보다 눈에 띄면 안 되므로 먹색 바탕에 컨셉 색의 얇은 선만 쓴다. (색은 ConceptLook)
const PANEL_COLOR: Color = Color(0.03, 0.02, 0.05, 0.72)
const EDGE_COLOR: Color = Color(0.55, 0.50, 0.66, 0.35)
const TEXT_COLOR: Color = Color(0.96, 0.93, 0.92)
const TEXT_DIM_COLOR: Color = Color(0.62, 0.56, 0.62)

@export var player_path: NodePath

var _player: Player
var _canvas: Control
var _batch: ShapeBatch = ShapeBatch.new()
var _slots: Array[Dictionary] = []
var _gauges: Array[Dictionary] = []
## 마지막으로 그린 내용
var _drawn: Array = []
var _reset_glow: Dictionary[StringName, float] = {}
var _pending: Dictionary[StringName, float] = {}
var _book: ConceptBase
var _hp: float = 0.0
var _hp_max: int = 0
var _trail_from: int = 0
var _trail_left: float = 0.0
var _heal_from: float = 0.0
var _heal_left: float = 0.0


func _ready() -> void:
	layer = LAYER
	HangulFont.install()
	_player = get_node_or_null(player_path) as Player
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_slots)
	add_child(_canvas)
	_watch_book()
	Settings.changed.connect(_canvas.queue_redraw)


func _watch_book() -> void:
	if _player == null or _book == _player.concept:
		return
	if is_instance_valid(_book) and _book.has_signal(&"cooldown_returned"):
		_book.disconnect(&"cooldown_returned", _on_reset)
	_book = _player.concept
	_reset_glow.clear()
	if _book != null and _book.has_signal(&"cooldown_returned"):
		_book.connect(&"cooldown_returned", _on_reset)


func _on_reset(action: StringName) -> void:
	_reset_glow[action] = RESET_GLEAM


## 보이는 것이 달라졌을 때만 다시 그린다. 매 프레임 그리면 웹에서는 이 작은 HUD가 게임 전체만큼 무거워진다.
func _process(delta: float) -> void:
	if _player == null or _player.concept == null:
		return
	_watch_book()
	_pending = _book.buffered_skills()
	_slots.assign(_player.concept.skill_cooldowns().filter(_is_open))
	_gauges.assign(_player.concept.gauges().filter(_gauge_open))
	_track_health(_player.health, _player.max_health, delta)
	for action: StringName in _reset_glow.keys():
		_reset_glow[action] -= delta
		if _reset_glow[action] <= 0.0:
			_reset_glow.erase(action)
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
	var content: Array = [GameState.concept, _hp, _hp_max, _trail_pixels(), _heal_step(), _canvas.size, InputRouter.using_pad, InputRouter.using_touch]
	for slot in _slots:
		content.append_array([slot["label"], ceili(float(slot["left"]) * 10.0), slot["left"] <= 0.0, slot.get("text", ""), roundi(_gleam(slot) * 8), _queued(slot)])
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
	_write_health()
	for i in _slots.size():
		_write_slot(_slots[i], origin + Vector2(i * (SLOT_SIZE.x + SLOT_GAP), 0.0))
	if not _gauges.is_empty() and _gauges[0]["count"] == _gauges[0]["max"]:
		var at := Vector2(SIDE_MARGIN + GAUGE_STEP * float(_gauges[0]["max"]) + 2.0, GAUGE_TOP + 3.0)
		_canvas.draw_string_outline(MenuType.TEXT, at, "다음 기술", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, PANEL_COLOR)
		_canvas.draw_string(MenuType.TEXT, at, "다음 기술", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, JADE)


## 개별 방에 들어올 때는 현재값을 그대로 쓴다. 최대치가 바뀌면 이전 비율을 피격으로 오인하지 않는다.
func _track_health(current: float, maximum: int, delta: float) -> void:
	_trail_left = maxf(0.0, _trail_left - delta)
	_heal_left = maxf(0.0, _heal_left - delta)
	if current == _hp and maximum == _hp_max:
		return
	if _hp_max > 0 and current > _hp:
		# 0.5씩 자동 회복할 때는 숫자와 잔량만 갱신한다.
		if current - _hp >= 1.0 or maximum != _hp_max:
			_heal_from = _hp
			_heal_left = HP_HEAL_TIME
			_trail_left = 0.0
	elif _hp_max == maximum and current < _hp:
		_trail_from = _trail_pixels()
		_trail_left = HP_TRAIL_HOLD + HP_TRAIL_TIME
		_heal_left = 0.0
	else:
		_trail_left = 0.0
		_heal_left = 0.0
	_hp = current
	_hp_max = maximum


## 마지막 0.5와 완전 회복은 최대치에 관계없이 한 픽셀 이상 구별한다.
func _hp_pixels(amount: float) -> int:
	if amount <= 0 or _hp_max <= 0:
		return 0
	if amount >= _hp_max:
		return int(HP_TRACK.size.x)
	return clampi(roundi(HP_TRACK.size.x * amount / _hp_max), 1, int(HP_TRACK.size.x) - 1)


func _trail_pixels() -> int:
	var t: float = clampf(_trail_left / HP_TRAIL_TIME, 0.0, 1.0)
	return roundi(lerpf(_hp_pixels(_hp), _trail_from, t * t))


func _heal_step() -> int:
	return roundi(12.0 * _heal_left / HP_HEAL_TIME)


func _draw_health() -> void:
	if _hp_max <= 0:
		return
	var low: bool = LowHealthVeil.is_low(_hp, _hp_max)
	var rim: Color = HP_DANGER if low else HP_FRAME
	# 양끝을 접은 먹빛 바탕과 붉은 옥 장식
	_batch.convex(PackedVector2Array([
		Vector2(5, 13.5), Vector2(13, 5), Vector2(144, 5),
		Vector2(144, 17), Vector2(139, 22), Vector2(13, 22),
	]), Color("100d18ed"))
	_batch.rect(Rect2(18, 5, 124, 1), Color(rim, 0.43))
	_batch.rect(Rect2(18, 21, 119, 1), Color(rim, 0.30))
	var jewel := Vector2(13, 13.5)
	_draw_diamond(jewel, Vector2(6, 7), rim)
	_draw_diamond(jewel, Vector2(5, 5.5), Color("541629"))
	_draw_diamond(jewel, Vector2(3, 4), Color("ff5264") if _hp > 0 else PANEL_COLOR)
	_draw_diamond(jewel - Vector2(0, 1), Vector2(1.5, 2), Color("ffe6bf"))
	_batch.rect(HP_TRACK.grow(1.0), Color(rim, 0.6))
	_batch.rect(HP_TRACK, Color("321c28"))
	var filled: int = _hp_pixels(_hp)
	var trail: int = _trail_pixels()
	if trail > filled:
		_batch.rect(Rect2(HP_TRACK.position, Vector2(trail, HP_TRACK.size.y)), Color("f8c68d"))
	if filled > 0:
		var bar := Rect2(HP_TRACK.position, Vector2(filled, HP_TRACK.size.y))
		_batch.rect(bar, Color("ff483d") if low else Color("df2e48"))
		_batch.rect(Rect2(bar.position, Vector2(filled, 1)), Color("ff9c82"))
		_batch.rect(Rect2(bar.position.x, bar.end.y - 2, filled, 2), Color("941533"))
		if _heal_left > 0.0:
			var start: int = _hp_pixels(_heal_from)
			_batch.rect(Rect2(bar.position.x + start, bar.position.y, filled - start, bar.size.y), Color(JADE, _heal_step() / 12.0))
	# 한 번의 금색 눈금이 저체력 경계와 일치한다.
	var edge: float = HP_TRACK.position.x + roundf(HP_TRACK.size.x * LowHealthVeil.LOW_RATIO)
	_batch.convex(PackedVector2Array([Vector2(edge - 2, 19), Vector2(edge, 16), Vector2(edge + 2, 19)]), rim)


static func health_text(amount: float) -> String:
	return str(int(amount)) if amount == floorf(amount) else "%.1f" % amount


static func health_font_size(label: String) -> int:
	var size: int = 10
	while size > 8 and ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > HP_TEXT_WIDTH:
		size -= 1
	return size


func _write_health() -> void:
	if _hp_max <= 0:
		return
	var tint: Color = HP_DANGER if LowHealthVeil.is_low(_hp, _hp_max) else TEXT_COLOR
	tint = tint.lerp(JADE, _heal_step() / 12.0 * GameState.flash_scale)
	var label := "%s/%d" % [health_text(_hp), _hp_max]
	_canvas.draw_string(ThemeDB.fallback_font, Vector2(86, 17), label, HORIZONTAL_ALIGNMENT_RIGHT, HP_TEXT_WIDTH, health_font_size(label), tint)


## 컨셉이 알려 주는 게이지를 체력 아래에 한 줄씩 그린다. 밑줄은 유지 시간이 얼마나 남았는지다.
func _draw_gauges() -> void:
	var accent: Color = ConceptLook.current().accent
	for row in _gauges.size():
		var gauge: Dictionary = _gauges[row]
		var start := Vector2(SIDE_MARGIN + PIP_RADIUS, GAUGE_TOP + row * GAUGE_ROW)
		var filled: Color = JADE if gauge["shape"] == &"scale" else accent
		for i: int in gauge["max"]:
			_draw_pip(start + Vector2(i * GAUGE_STEP, 0.0), gauge["shape"], filled if i < int(gauge["count"]) else PIP_EMPTY_COLOR)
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


func _draw_slot(slot: Dictionary, at: Vector2) -> void:
	var left: float = slot["left"]
	var total: float = slot["total"]
	var ready: bool = left <= 0.0
	var look: ConceptLook = ConceptLook.current()
	var lit: bool = ready or slot.get("active", false)
	_batch.rect(Rect2(at, SLOT_SIZE), PANEL_COLOR)
	if slot.get("active", false):
		var ratio: float = clampf(left / total, 0.0, 1.0)
		var tint := JADE if slot["label"] == "용" else look.accent
		if ratio < 0.2:
			tint = Color("ffc978")
		_batch.rect(Rect2(at + Vector2(0, SLOT_SIZE.y - LINE), Vector2(SLOT_SIZE.x * ratio, LINE)), tint)
		_batch.rect(Rect2(at + Vector2(SLOT_SIZE.x * ratio - 1.0, SLOT_SIZE.y - 3.0), Vector2(1.0, 3.0)), TEXT_COLOR)
		return
	if not ready:
		# 남은 비율만큼 아래에서 채워 쿨타임이 줄어드는 것을 보여 준다.
		var height: float = floorf(SLOT_SIZE.y * clampf(left / total, 0.0, 1.0))
		_batch.rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y - height), Vector2(SLOT_SIZE.x, height)), look.fill)
	_batch.rect(Rect2(at + Vector2(0.0, SLOT_SIZE.y - LINE), Vector2(SLOT_SIZE.x, LINE)), look.accent if lit else EDGE_COLOR)
	if ready and slot["label"] == "T":
		_draw_diamond(at + Vector2(21, 8), Vector2(6, 3), JADE)
		_draw_diamond(at + Vector2(21, 8), Vector2(1.8, 2.5), PANEL_COLOR)
	elif ready:
		_draw_seal(at + Vector2(37, 8), slot["label"], look)
	var shine := _gleam(slot)
	if shine > 0.0:
		# 초기화는 양 가장자리에서 안쪽으로 되감기는 두 획으로 표현한다.
		for side: float in [-1.0, 1.0]:
			var tip := at + Vector2(SLOT_SIZE.x * (0.5 + side * 0.45 * shine), 7.0)
			var tint := Color(TEXT_COLOR, shine * lerpf(0.32, 0.82, GameState.flash_scale))
			_batch.limb(tip, tip + Vector2(3.0 * side, -6.0), 2.0, 0.6, tint)
			_batch.limb(tip, tip + Vector2(3.0 * side, 6.0), 2.0, 0.6, tint)


## 입력키를 바꿔도 준비된 칸의 작은 문양은 제자리에 남는다.
func _draw_seal(at: Vector2, key: String, look: ConceptLook) -> void:
	var tint := look.accent.lerp(TEXT_COLOR, 0.50)
	var water := look.azure > 0.0
	match key:
		"Q":
			if water:
				_batch.limb(at + Vector2(-5, 0), at + Vector2(5, 0), 1.0, 3.0, tint)
				_batch.limb(at + Vector2(5, -4), at + Vector2(5, 4), 1.5, 1.0, tint)
			else:
				for i in 2:
					var tip := at + Vector2(i * 4, -4)
					_batch.limb(tip, tip + Vector2(-6, 8), 2.4, 0.6, tint)
		"F":
			if water:
				_batch.disc(at, 4.5, tint)
				_batch.disc(at - Vector2(2, 0), 4.0, Color("122237"))
			else:
				for side: float in [-1.0, 1.0]:
					_batch.limb(at + Vector2(0, -4), at + Vector2(4 * side, 4), 3.5, 0.5, tint)
		"G":
			_draw_diamond(at, Vector2(5.0, 5.0), tint)
			_draw_diamond(at, Vector2(3.6, 3.6), PANEL_COLOR)
			if water:
				_batch.limb(at - Vector2(6, 0), at + Vector2(6, 0), 1.0, 1.0, tint)
			else:
				_draw_diamond(at, Vector2(1.5, 2.5), tint)
		"Shift":
			if water:
				for x: int in [-3, 0, 3]:
					_batch.limb(at + Vector2(x, -4), at + Vector2(x, 4), 2.0, 0.5, tint)
			else:
				_batch.disc(at, 4.5, tint)
				_batch.disc(at + Vector2(2, -1), 4.0, Color("271425"))
		"R":
			_batch.disc(at, 5.0, tint, 16)
			_batch.disc(at, 3.8, PANEL_COLOR, 16)
			_batch.disc(at, 2.2, JADE if water else look.accent)


func _queued(slot: Dictionary) -> bool:
	return not slot.get("active", false) and _pending.has(SLOT_ABILITY.get(slot["label"], &""))


func _gleam(slot: Dictionary) -> float:
	var action: StringName = SLOT_ABILITY.get(slot["label"], &"")
	return float(_reset_glow.get(action, 0.0)) / RESET_GLEAM


func _key_name(slot: Dictionary) -> String:
	var label: String = slot["label"]
	if not SLOT_ABILITY.has(label) or slot.get("active", false):
		return label
	var key: String = InputLabel.of(SLOT_ABILITY[label])
	if key.is_empty():
		return label
	return key.left(5)


func _write_slot(slot: Dictionary, at: Vector2) -> void:
	var left: float = slot["left"]
	var ready: bool = left <= 0.0
	var lit: bool = ready or slot.get("active", false)
	var baseline: float = at.y + SLOT_SIZE.y * 0.5 + 2.0
	var tint: Color = TEXT_COLOR if lit else TEXT_DIM_COLOR
	var offset: float = 4.0
	if slot.get("active", false):
		_draw_clock(at + Vector2(7, 8), slot)
		offset = 13.0
	if _queued(slot):
		_canvas.draw_rect(Rect2(at, SLOT_SIZE), Color("ffd28b"), false, 1.0)
	var key: String = _key_name(slot)
	var key_size: int = FONT_SIZE
	var available: float = SLOT_SIZE.x - offset - (19.0 if not ready or slot.has("text") else 15.0)
	while key_size > 6 and ThemeDB.fallback_font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, key_size).x > available:
		key_size -= 1
	_canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x + offset, baseline), key, HORIZONTAL_ALIGNMENT_LEFT, available, key_size, tint)
	if not ready or slot.has("text"):
		var remaining: String = "%.1f" % (ceilf(left * 10.0) / 10.0)
		_canvas.draw_string(ThemeDB.fallback_font, Vector2(at.x, baseline), slot.get("text", remaining), HORIZONTAL_ALIGNMENT_RIGHT, SLOT_SIZE.x - 3.0, FONT_SIZE, TEXT_COLOR)


func _draw_clock(center: Vector2, slot: Dictionary) -> void:
	var ratio: float = clampf(float(slot["left"]) / float(slot["total"]), 0.0, 1.0)
	if slot["label"] == "용":
		# 겹쳤을 때도 각성의 원과 구별되도록 비늘을 연이어 그린다.
		var scales: int = _player.tuning.CR_DRAGON_QI_NEEDED
		for i in scales:
			var color: Color = JADE if ratio * scales > i else EDGE_COLOR
			var middle: Vector2 = center + Vector2(0.0, 4.0 - i * 2.5)
			_canvas.draw_polyline(PackedVector2Array([middle + Vector2(-4, -2), middle, middle + Vector2(4, -2)]), color, 1.5)
	else:
		_canvas.draw_circle(center, CLOCK_R, EDGE_COLOR, false, 1.0)
		_canvas.draw_arc(center, CLOCK_R, -PI * 0.5, TAU * ratio - PI * 0.5, 24, ConceptLook.current().accent, 2.0)
