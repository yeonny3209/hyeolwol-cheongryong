class_name BossPropVisual
extends EnemyVisual
## 보스 싸움의 표적이 되는 물건 그림: 염무의 군기(flag)와 천관의 사슬(chain).
## 적 그림과 같은 테두리, 번쩍임, 휘청임을 쓰도록 EnemyVisual을 잇는다.

const POLE: Color = Color(0.30, 0.20, 0.14)
const BANNER: Color = Color(0.74, 0.12, 0.12)
const BANNER_SHADE: Color = Color(0.46, 0.06, 0.08)
const BANNER_MARK: Color = Color(0.95, 0.80, 0.42)
const GOLD: Color = Color(0.96, 0.80, 0.36)
const GOLD_SHADE: Color = Color(0.62, 0.46, 0.18)
const FLAG_HEIGHT: float = 96.0
const BANNER_SIZE: Vector2 = Vector2(46.0, 30.0)
const LINK_GAP: float = 9.0

## &"flag" 또는 &"chain"
var prop: StringName = &"flag"
## 사슬 길이 (아래 끝에서 위로)
var length: float = 120.0
## 사슬이 끊겨 떨어지는 중 (0~1)
var fall: float = 0.0
## 사슬이 이어져 빛나는 중
var joined: bool = false
## 사슬을 친 횟수 (금이 간다)
var cracks: int = 0
var cloth_left: float = 1.0
var regrow: float = 0.0
var chain_hits: int = 3


func _ready() -> void:
	super()
	# 숨 쉬듯 늘 다시 그린다 (깃발이 펄럭이고 사슬이 흔들린다)
	kind = Kind.SWORDSMAN


func _build(shape: ShapeBatch) -> void:
	if prop == &"chain":
		_build_chain(shape)
	else:
		_build_flag(shape)


func _build_flag(shape: ShapeBatch) -> void:
	shape.rect(Rect2(Vector2(-2.0, -FLAG_HEIGHT), Vector2(4.0, FLAG_HEIGHT)), POLE)
	shape.disc(Vector2(0.0, -FLAG_HEIGHT - 2.0), 3.0, BANNER_MARK, 8)
	var tug: float = smoothstep(0.0, FLASH_HOLD + FLASH_FADE, _flash_left)
	var top := Vector2(2.0, -FLAG_HEIGHT + 4.0 + tug * 4.0)
	var points := PackedVector2Array()
	for i in 7:
		var t: float = float(i) / 6.0
		points.append(top + Vector2(t * BANNER_SIZE.x, sin(_clock * 3.0 - t * 4.0) * 3.0 * t))
	for i in range(6, -1, -1):
		var t: float = float(i) / 6.0
		var torn: float = (1.0 - cloth_left) * t * (0.25 if i % 2 == 0 else 0.75)
		points.append(top + Vector2(t * BANNER_SIZE.x, BANNER_SIZE.y * (1.0 - torn) + sin(_clock * 3.0 - t * 4.0) * 3.0 * t))
	shape.convex(PackedVector2Array([points[0], points[1], points[12], points[13]]), BANNER_SHADE)
	for i in range(1, 6):
		shape.convex(PackedVector2Array([points[i], points[i + 1], points[12 - i], points[13 - i]]), BANNER if i % 2 == 1 else BANNER.darkened(0.08))
	var mark: Vector2 = top + Vector2(BANNER_SIZE.x * 0.5, BANNER_SIZE.y * 0.38)
	shape.disc(mark, 6.0, BANNER_MARK, 12)
	shape.disc(mark, 4.0, BANNER_SHADE, 10)
	shape.disc(mark, 2.0, BANNER_MARK, 6)
	var knot := Vector2(0, -44 + tug * 7)
	shape.disc(knot, 6.5, BANNER_SHADE, 12)
	shape.disc(knot, 5, BANNER_MARK, 12)
	shape.disc(knot, 3, BANNER_SHADE, 10)
	for side: int in [-1, 1]:
		shape.limb(knot + Vector2(0, 4), knot + Vector2(side * (4.0 + tug * 4.0), 12), 2.0, 1.0, BANNER)
	if tug > 0:
		shape.limb(mark - Vector2(1, 7), mark + Vector2(2, 11), 1.8, 0.5, Color(1.0, 0.9, 0.5, tug))


func _build_chain(shape: ShapeBatch) -> void:
	var sway: float = sin(_clock * 1.4) * 2.0
	var drop: float = fall * length * 0.6
	var tint: Color = GOLD.lightened(0.25) if joined else GOLD
	var links: int = int(length / LINK_GAP)
	for i in links:
		var y: float = -i * LINK_GAP + drop
		var x: float = sway * (1.0 - float(i) / links)
		var color: Color = tint if i % 2 == 0 else GOLD_SHADE
		if fall > 0.0:
			color = Color(color, 1.0 - fall)
		if i % 2 == 0:
			_ellipse_ring(shape, Vector2(x, y - LINK_GAP * 0.5), Vector2(3.0, 5.5), color)
		else:
			shape.rect(Rect2(Vector2(x - 1.0, y - LINK_GAP), Vector2(2.0, LINK_GAP)), color)
	# 바닥 쪽 매듭은 공격으로 뻗는 사슬과 구별되는 표적이다.
	if fall <= 0.0:
		var knot := Vector2(sway, -LINK_GAP)
		shape.disc(knot, LINK_GAP, GOLD_SHADE.darkened(0.45), 12)
		shape.disc(knot, LINK_GAP - 2.0, Color(0.50, 0.94, 1.0) if joined else tint, 12)
		shape.disc(knot, LINK_GAP - 4.0, GOLD_SHADE.darkened(0.45), 12)
	if cracks < chain_hits:
		for i in chain_hits:
			var node := Vector2(sway + (i - (chain_hits - 1.0) * 0.5) * 5.0, -LINK_GAP)
			shape.disc(node, 2.4, GOLD_SHADE.darkened(0.6), 8)
			shape.disc(node, 1.7, Color.WHITE if i < cracks else GOLD_SHADE, 6)
	elif regrow > 0.0:
		var start := Vector2(-8, -LINK_GAP)
		shape.limb(start, start + Vector2(16, 0), 4.0, 4.0, GOLD_SHADE.darkened(0.6))
		shape.limb(start, start + Vector2(16 * (1.0 - regrow), 0), 2.0, 2.0, GOLD)
	if joined:
		var rise := fposmod(_clock * 1.7, 1.0) * length
		shape.limb(Vector2(0, -rise), Vector2(0, -rise + 9.0), 3.0, 0.5, Color(0.63, 0.97, 1.0))


func _ellipse_ring(shape: ShapeBatch, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var a: float = TAU * i / 10.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	shape.convex(points, color)
	shape.convex(PackedVector2Array([center + Vector2(-radii.x * 0.4, -radii.y * 0.6), center + Vector2(radii.x * 0.4, -radii.y * 0.6), center + Vector2(radii.x * 0.4, radii.y * 0.6), center + Vector2(-radii.x * 0.4, radii.y * 0.6)]), GOLD_SHADE.darkened(0.5))
