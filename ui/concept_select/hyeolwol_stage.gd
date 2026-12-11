class_name HyeolwolStage
extends ConceptStage
## 혈월의 무대: 두 쪽으로 베인 붉은 달 아래, 칼이 꽂힌 억새밭에 낮게 선 주인공. (GDD 10장: 검정 + 빨강)

const CUT_MOON: Shader = preload("res://ui/concept_select/cut_moon.gdshader")
const BLADE_FIELD: Shader = preload("res://ui/concept_select/blade_field.gdshader")
const MOON_AT: Vector2 = Vector2(14.0, -128.0)
const MOON_RADIUS: float = 98.0
const CUT_ANGLE: float = -0.50
const HERO_SIZE: float = 3.5
const HERO_AT: Vector2 = Vector2(-4.0, 0.0)
const FIELD_WIDTH: float = 1180.0
const FIELD_ABOVE: float = 74.0
const FIELD_BELOW: float = 170.0
const Z_MOON: int = -4
const Z_SWORDS: int = -3
const Z_FIELD: int = 8
const LEAF_INTERVAL: float = 0.20
const EMBER_INTERVAL: float = 0.12
## 땅에 꽂힌 칼: x, y, 기울기, 크기
const PLANTED: Array[Vector4] = [
	Vector4(-176.0, 4.0, 0.22, 2.1), Vector4(-128.0, 8.0, -0.15, 2.7), Vector4(104.0, 5.0, 0.30, 2.5),
	Vector4(148.0, 9.0, -0.12, 2.0), Vector4(196.0, 6.0, 0.10, 2.8), Vector4(-236.0, 6.0, -0.08, 2.4), Vector4(262.0, 6.0, -0.24, 2.2),
]

var _moon: FxQuad
var _field: FxQuad
var _leaf_left: float = 0.0
var _ember_left: float = 0.0


func _concept() -> StringName:
	return GameState.CONCEPT_HYEOLWOL


func _moon_at() -> Vector2:
	return MOON_AT


func _moon_radius() -> float:
	return MOON_RADIUS


func _build_world() -> void:
	_moon = FxQuad.attach(_world, CUT_MOON, MOON_AT, Vector2.ONE * MOON_RADIUS * 3.5, {&"radius": MOON_RADIUS, &"cut_angle": CUT_ANGLE, &"seed": 0.37})
	_moon.z_index = Z_MOON
	var swords := Node2D.new()
	swords.z_index = Z_SWORDS
	swords.draw.connect(_draw_planted.bind(swords))
	_world.add_child(swords)
	hero = HeroPortrait.stand(_world, _concept(), _stance, HERO_SIZE, 1.0)
	hero.position += HERO_AT
	_field = _add_ground(BLADE_FIELD, FIELD_WIDTH, FIELD_ABOVE, FIELD_BELOW, Z_FIELD, {&"seed": 0.11})


## 달을 벤 칼을 내뻗은 채 멈춘 자세. 숨결만큼만 흔들린다.
func _stance(clock: float) -> BodyPose:
	var pose: BodyPose = BodyPose.lunge()
	var breath: float = sin(clock * 1.9)
	pose.lean += breath * 0.014
	pose.front_hand += Vector2(0.0, -1.6 + breath * 0.35)
	pose.back_hand += Vector2(1.0, 1.5 + breath * 0.5)
	pose.blade = -0.16 + breath * 0.012
	return pose


func _process(delta: float) -> void:
	super(delta)
	_moon.set_param(&"clock", _clock)
	_field.set_param(&"clock", _clock)
	_moon.set_param(&"slip", lerpf(9.0, 17.0, power))
	_moon.set_param(&"gap", lerpf(1.6, 3.2, power))
	_scatter(delta)


func _scatter(delta: float) -> void:
	_leaf_left -= delta * (1.0 + power)
	_ember_left -= delta * (1.0 + power * 1.5)
	if _leaf_left <= 0.0:
		_leaf_left = LEAF_INTERVAL
		FxField.leaves(_world, Vector2(randf_range(-120.0, 330.0), randf_range(-260.0, -80.0)), 1, Vector2(-1.0, 0.45), 40.0, 120.0, 12.0, 3.4)
	if _ember_left <= 0.0:
		_ember_left = EMBER_INTERVAL
		FxField.embers(_world, Vector2(randf_range(-190.0, 190.0), randf_range(-30.0, 14.0)), 1, 16.0, 26.0, ConceptLook.of(_concept()).scarf, 2.2)


func surge() -> void:
	FxField.leaves(_world, Vector2(0.0, -70.0), 46, Vector2.UP, 360.0, 460.0, 40.0, 1.6)
	FxField.sparks(_world, MOON_AT, 60, Vector2.from_angle(CUT_ANGLE), 40.0, 900.0, ConceptLook.of(_concept()).bonus, 0.6)


# --- 꽂힌 칼 ---

func _draw_planted(canvas: Node2D) -> void:
	var shape := ShapeBatch.new()
	for item in PLANTED:
		_add_planted(shape, Vector2(item.x, item.y), item.z, item.w)
	shape.draw_outlined(canvas, ConceptLook.of(_concept()).lining, [Vector2(1, 0), Vector2(0, -1)] as Array[Vector2])


## 자루가 위로 솟은 채 비스듬히 박힌 칼의 그림자
func _add_planted(shape: ShapeBatch, root: Vector2, lean: float, size: float) -> void:
	var up := Vector2(sin(lean), -cos(lean))
	var side: Vector2 = up.orthogonal()
	var ink := Color(0.055, 0.0, 0.022)
	var guard: Vector2 = root + up * 22.0 * size
	shape.limb(root, guard, 1.5 * size, 1.5 * size, ink.lightened(0.05))
	shape.limb(root + side * 0.4 * size, guard + side * 0.4 * size, 0.4 * size, 0.4 * size, Color(0.62, 0.10, 0.12))
	shape.limb(guard - side * 2.6 * size, guard + side * 2.6 * size, 1.0 * size, 1.0 * size, ink)
	shape.limb(guard, guard + up * 8.5 * size, 1.5 * size, 1.3 * size, ink)
