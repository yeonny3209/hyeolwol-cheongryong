class_name CheongryongStage
extends ConceptStage
## 청룡의 무대: 푸른 달이 뜬 먹빛 바다, 잔잔해진 물 위에 선 주인공을 큰 용이 감아 돈다. (GDD 10장: 파랑 + 초록)

const INK_SEA: Shader = preload("res://ui/concept_select/ink_sea.gdshader")
const MOON_AT: Vector2 = Vector2(-46.0, -206.0)
const MOON_RADIUS: float = 60.0
const HERO_SIZE: float = 3.3
const SEA_WIDTH: float = 1180.0
const SEA_ABOVE: float = 60.0
const SEA_BELOW: float = 170.0
const Z_SEA_BACK: int = -1
const Z_SEA_FRONT: int = 8
## 이 번호의 물결부터 주인공 앞에 깔린다
const FRONT_WAVE: int = 2
const WAVES: int = 5
const SCALE_INTERVAL: float = 0.16
const DROP_INTERVAL: float = 0.10

var dragon: StageDragon

var _seas: Array[FxQuad] = []
var _scale_left: float = 0.0
var _drop_left: float = 0.0


func _concept() -> StringName:
	return GameState.CONCEPT_CHEONGRYONG


func _moon_at() -> Vector2:
	return MOON_AT


func _moon_radius() -> float:
	return MOON_RADIUS


func _build_world() -> void:
	dragon = StageDragon.coil_around(_world)
	hero = HeroPortrait.stand(_world, _concept(), _stance, HERO_SIZE, -1.0)
	_add_sea(Z_SEA_BACK, 0, FRONT_WAVE - 1)
	_add_sea(Z_SEA_FRONT, FRONT_WAVE, WAVES - 1)


func _add_sea(z: int, first: int, last: int) -> void:
	var sea: FxQuad = _add_ground(INK_SEA, SEA_WIDTH, SEA_ABOVE, SEA_BELOW, z, CheongryongFx.AZURE)
	sea.set_param(&"moon_x", MOON_AT.x)
	sea.set_param(&"first", first)
	sea.set_param(&"last", last)
	# 앞뒤 물결이 같은 붓결로 이어지게 한다
	sea.set_param(&"seed", 0.23)
	_seas.append(sea)


## 칼을 세워 들고 물결을 다스리는 자세
func _stance(clock: float) -> BodyPose:
	var pose: BodyPose = BodyPose.guard()
	var breath: float = sin(clock * 1.5)
	pose.front_leg = Vector2(0.34, 0.22)
	pose.back_leg = Vector2(-0.36, 0.12)
	pose.lean = -0.03 + breath * 0.012
	pose.front_hand = Vector2(8.6, 0.6 + breath * 0.5)
	pose.back_hand = Vector2(-8.5, 3.0 + breath * 0.6)
	pose.blade = -1.36 + breath * 0.015
	return pose


func _process(delta: float) -> void:
	super(delta)
	for sea in _seas:
		sea.set_param(&"clock", _clock)
	dragon.rage = power
	_scatter(delta)


func _scatter(delta: float) -> void:
	_scale_left -= delta * (1.0 + power)
	_drop_left -= delta * (1.0 + power)
	if _scale_left <= 0.0:
		_scale_left = SCALE_INTERVAL
		FxField.scales(_world, Vector2(randf_range(-170.0, 170.0), randf_range(-260.0, -60.0)), 1, Vector2(0.4, 1.0), 80.0, 60.0, 10.0, 2.6)
	if _drop_left <= 0.0:
		_drop_left = DROP_INTERVAL
		FxField.drops(_world, Vector2(randf_range(-200.0, 200.0), randf_range(-2.0, 16.0)), 1, Vector2.UP, 50.0, 210.0, ConceptLook.of(_concept()).accent, 0.9, 8.0)


func surge() -> void:
	dragon.roar()
	FxField.drops(_world, Vector2(0.0, 0.0), 70, Vector2.UP, 120.0, 620.0, ConceptLook.of(_concept()).accent, 1.1, 60.0)
	FxField.scales(_world, Vector2(0.0, -90.0), 40, Vector2.UP, 360.0, 380.0, 50.0, 1.6)
