class_name DamagePopup
extends Node2D
## 맞은 피해 숫자. 기본 글꼴은 640×360에서 흐려 보여 도트 숫자를 직접 찍는다.

const GLYPH_WIDTH: int = 5
const GLYPH_HEIGHT: int = 7
const GLYPHS: Array[String] = [
	".###.##.####.####.####.####.##.###.",
	"..##..###...##...##...##...##..####",
	"####....##...##..##..##..##...#####",
	"####....##...##.###....##...######.",
	"...##..###.######.#######...##...##",
	"#######...####....##...####.##.###.",
	".###.##...##...####.##.####.##.###.",
	"#####...##...##..##..##...##...##..",
	".###.##.####.##.###.##.####.##.###.",
	".###.##.####.##.####...##...##.###.",
]
const RISE: float = 20.0
const LIFE: float = 0.66
const POP_TIME: float = 0.10
const POP_SCALE: float = 1.48
const FADE_FROM: float = 0.62
const Z: int = 12
const GROUP: StringName = &"damage_popups"
const MERGE_TIME: float = 0.15
const MARK_GAP: float = 22.0
const ROW_GAP: float = 25.0
const SIDE_GAP: float = 3.0
const MAX_ROWS: int = 3
const INK: Color = Color(0.04, 0.0, 0.015)

const NORMAL_COLOR: Color = Color(1.0, 0.97, 0.92)
## 이 피해부터 두 배 크기로 보여 준다 (표시 기준일 뿐 게임 규칙이 아니다)
const BIG_AMOUNT: float = 24.0
const BONUS_DELAY: float = 0.07

static var _textures: Array[ImageTexture] = []

var _text: String
var _pixel: float = 1.0
var _age: float = 0.0
var _delay: float = 0.0
var _start: Vector2
var _counter: bool = false
var _target_id: int = 0
var _bonus: bool = false
var _total: int = 0
var _hits: int = 0
var _rise: float = RISE
var _pop: float = POP_SCALE


## 같은 적에게 연달아 들어간 짧은 다단 히트만 합산한다. 본타·추가 피해·반격은 서로 합치지 않는다.
static func spawn(host: Node, at: Vector2, amount: float, is_bonus: bool, counter: bool = false, target: Enemy = null) -> void:
	var active: Array[Node] = host.get_tree().get_nodes_in_group(GROUP)
	var id: int = target.get_instance_id() if target != null else 0
	if target != null and is_instance_valid(target.mark):
		at = target.mark.global_position + Vector2.UP * MARK_GAP
	var popup: DamagePopup
	if not counter and id != 0:
		for node in active:
			var prior := node as DamagePopup
			if prior._target_id == id and prior._bonus == is_bonus and not prior._counter and prior._age <= MERGE_TIME and not prior.is_queued_for_deletion():
				popup = prior
				break
	if popup == null:
		popup = DamagePopup.new()
		popup._target_id = id
		popup._counter = counter
		popup._bonus = is_bonus
		popup.material = FxKit.unshaded()
		popup.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		popup.z_index = Z
		popup.add_to_group(ScreenFx.HIDDEN_GROUP)
		popup.add_to_group(GROUP)
		host.add_child(popup)
	popup._add_hit(roundi(amount), at, active)


func _add_hit(amount: int, at: Vector2, active: Array[Node]) -> void:
	_total += amount
	_hits += 1
	_text = str(_total)
	# 개별 타격이 강할 때만 크게 그린다. 다단 피해가 쌓여도 숫자가 옆 표식까지 커지지 않는다.
	if amount >= BIG_AMOUNT:
		_pixel = 2.0
	_pop = 1.18 if _hits > 1 or _pixel > 1.0 else POP_SCALE
	_delay = maxf(_delay - _age, 0.0) if _hits > 1 else (BONUS_DELAY if _bonus else 0.0)
	_age = 0.0
	var look: ConceptLook = ConceptLook.current()
	modulate = look.bonus if _bonus else (look.big if _pixel > 1.0 else NORMAL_COLOR)
	if _counter:
		modulate = GuardRing.GOLD
	visible = _delay <= 0.0
	_place(at, active)
	global_position = _start
	scale = Vector2.ONE * _pop
	queue_redraw()


func _half_width() -> float:
	var digits: float = ((_text.length() * (GLYPH_WIDTH + 1)) + 2) * _pixel * 0.5
	return ceilf((digits + (11.0 if _counter else 0.0)) * _pop)


## 이전 숫자가 더 올라갈 자리까지 비운다. 매 프레임 서로 밀어내지 않고 생성할 때만 정한다.
func _place(at: Vector2, active: Array[Node]) -> void:
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var half: float = _half_width()
	var left: float = view.position.x + half + SIDE_GAP
	var right: float = view.end.x - half - SIDE_GAP
	var top: float = view.position.y + ROW_GAP
	var on_screen: bool = view.has_point(at + Vector2.DOWN * MARK_GAP)
	if on_screen:
		at.x = clampf(at.x, left, right)
		at.y = maxf(at.y, top)
	else:
		left = -INF
		right = INF
		top = -INF
	_start = at.round()
	# 좌우로 멀어져 다른 적의 피해로 보일 때는 한 줄 위를 먼저 쓴다.
	var best: float = INF
	for row in MAX_ROWS:
		var lift: float = row * (ROW_GAP + RISE)
		if lift >= best or at.y - lift < top:
			break
		var center := Vector2(at.x, at.y - lift)
		var x: float = _free_column(center, active, left, right, half)
		var cost: float = absf(x - at.x) + lift
		if cost < best:
			best = cost
			_start = Vector2(x, center.y).round()
	_rise = minf(RISE, maxf(0.0, _start.y - top))


func _free_column(at: Vector2, active: Array[Node], left: float, right: float, half: float) -> float:
	var candidates: Array[float] = [at.x]
	var neighbors: Array[DamagePopup] = []
	for node in active:
		var other := node as DamagePopup
		if other == self or other.is_queued_for_deletion() or other.get_parent() != get_parent():
			continue
		if other.global_position.y <= at.y - ROW_GAP - RISE or other._start.y - other._rise >= at.y + ROW_GAP:
			continue
		neighbors.append(other)
		var gap: float = half + other._half_width() + SIDE_GAP
		candidates.append(other._start.x + gap)
		candidates.append(other._start.x - gap)
	var best: float = INF
	var column: float = INF
	for x in candidates:
		var distance: float = absf(x - at.x)
		if distance >= best or x < left or x > right:
			continue
		var clear: bool = true
		for other in neighbors:
			if absf(other._start.x - x) < half + other._half_width() + SIDE_GAP:
				clear = false
				break
		if clear:
			column = x
			best = distance
	return column


## 숫자 하나를 검은 테두리까지 포함해 텍스처로 굽는다. 아래로 갈수록 살짝 어두워 입체감이 난다.
static func _glyph(digit: int) -> ImageTexture:
	if _textures.is_empty():
		for pattern in GLYPHS:
			_textures.append(_bake(pattern))
	return _textures[digit]


static func _bake(pattern: String) -> ImageTexture:
	var image := Image.create(GLYPH_WIDTH + 2, GLYPH_HEIGHT + 2, false, Image.FORMAT_RGBA8)
	for pass_index in 2:
		for i in pattern.length():
			if pattern[i] != "#":
				continue
			var at := Vector2i(i % GLYPH_WIDTH + 1, i / GLYPH_WIDTH + 1)
			if pass_index == 0:
				image.fill_rect(Rect2i(at - Vector2i.ONE, Vector2i(3, 3)), INK)
			else:
				var shade: float = lerpf(1.0, 0.72, float(at.y - 1) / (GLYPH_HEIGHT - 1))
				image.set_pixelv(at, Color(shade, shade, shade))
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	_age += delta
	var t: float = _age - _delay
	if t < 0.0:
		return
	visible = true
	var k: float = minf(t / LIFE, 1.0)
	# 합산 중에는 제자리에서 값만 바뀐다. 마지막 타격이 끝난 뒤에 한 번 떠오른다.
	var flight: float = clampf((t - MERGE_TIME) / (LIFE - MERGE_TIME), 0.0, 1.0)
	global_position = (_start - Vector2(0.0, _rise * (1.0 - pow(1.0 - flight, 3.0)))).round()
	scale = Vector2.ONE * lerpf(_pop, 1.0, smoothstep(0.0, POP_TIME, t))
	modulate.a = 1.0 - smoothstep(FADE_FROM, 1.0, k)
	if k >= 1.0:
		queue_free()


func _draw() -> void:
	var advance: float = (GLYPH_WIDTH + 1) * _pixel
	var size := Vector2(GLYPH_WIDTH + 2, GLYPH_HEIGHT + 2) * _pixel
	var from := Vector2(-advance * _text.length() * 0.5, -size.y * 0.5).round()
	# 색을 읽기 어려운 화면에서도 반격임을 구분할 수 있도록 작은 방패를 붙인다.
	if _counter:
		var shield := PackedVector2Array()
		for point in GuardRing.SHIELD:
			shield.append(Vector2(from.x - 6.0, 0.0) + point * 0.8)
		draw_polyline(shield, GuardRing.INK, 3.0)
		draw_polyline(shield, Color.WHITE, 1.5)
	elif _hits > 1:
		# 두 겹의 밑줄은 한 번의 큰 피해와 구별되는 짧은 연속 피해의 합계다.
		var line := Rect2(from.x, size.y * 0.5 + 1.0, advance * _text.length(), 1.0)
		draw_rect(line.grow(1.0).expand(line.end + Vector2.DOWN * 3.0), INK)
		draw_rect(line, Color.WHITE)
		draw_rect(Rect2(line.position + Vector2.DOWN * 2.0, line.size), Color.WHITE)
	for i in _text.length():
		draw_texture_rect(_glyph(int(_text[i])), Rect2(from + Vector2(advance * i, 0.0), size), false)
