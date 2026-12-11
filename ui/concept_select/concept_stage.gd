class_name ConceptStage
extends SubViewport
## 선택 화면에서 컨셉 하나의 그림이 펼쳐지는 무대. 게임과 같은 640×360 도트로 그려 두고 ConceptSelect가 화면에 오려 붙인다.
## 무대의 원점은 주인공의 발이다.

const SCREEN: Vector2i = Vector2i(640, 360)
const SKY: Shader = preload("res://rooms/night_sky.gdshader")
const SKY_LAYER: int = -10
## 배경 셰이더가 시야 이동만큼 달을 밀고 각성할 때 내리는 양. 달을 원하는 자리에 두려면 되돌려야 한다.
const SKY_MOON_DRIFT: Vector2 = Vector2(0.025, 0.02)
const SKY_MOON_DROP: Vector2 = Vector2(0.0, 10.0)
## 배경 셰이더가 각성 때 그리는 달의 반지름(px)
const SKY_MOON_RADIUS: float = 56.0
## 화면이 옮겨 갈 때 산과 안개가 함께 밀리는 정도
const SKY_PARALLAX: float = 2.4

## 이 무대의 주인공
var hero: HeroPortrait
## 골라진 정도(0~1). 기운과 조각이 이만큼 짙어진다.
var power: float = 0.0

var _world: Node2D
var _sky: ShaderMaterial
var _clock: float = randf() * 20.0


func _init() -> void:
	size = SCREEN
	disable_3d = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _ready() -> void:
	_add_sky()
	_world = Node2D.new()
	add_child(_world)
	_build_world()


## 원점이 화면의 at에 오고 zoom배로 보이게 한다.
func aim(at: Vector2, zoom: float) -> void:
	canvas_transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, at)
	var camera := Vector2(-at.x * SKY_PARALLAX, 0.0)
	_sky.set_shader_parameter(&"camera", camera)
	_sky.set_shader_parameter(&"moon_place", at + _moon_at() * zoom + camera * SKY_MOON_DRIFT - SKY_MOON_DROP)
	_sky.set_shader_parameter(&"moon_size", _moon_radius() * zoom / SKY_MOON_RADIUS)


## 보이지 않는 동안에는 그리지 않는다.
func set_awake(active: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


## 원점에서 잰 달의 자리와 반지름(px)
func _moon_at() -> Vector2:
	return Vector2.ZERO


func _moon_radius() -> float:
	return SKY_MOON_RADIUS


func _concept() -> StringName:
	return GameState.CONCEPT_HYEOLWOL


func _build_world() -> void:
	pass


## 골랐을 때 한 번 터지는 연출
func surge() -> void:
	pass


func _add_sky() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	_sky.set_shader_parameter(&"noise_tex", FxKit.noise())
	_sky.set_shader_parameter(&"awaken", 1.0)
	_sky.set_shader_parameter(&"azure", ConceptLook.of(_concept()).azure)
	var layer := CanvasLayer.new()
	layer.layer = SKY_LAYER
	var rect := ColorRect.new()
	rect.material = _sky
	rect.size = SCREEN
	layer.add_child(rect)
	add_child(layer)


func _process(delta: float) -> void:
	_clock += delta
	_sky.set_shader_parameter(&"clock", _clock)


## 원점을 가로 가운데로 두고 발 높이에 맞춰 깔리는 바닥 조각
func _add_ground(shader: Shader, wide: float, above: float, below: float, z: int, params: Dictionary) -> FxQuad:
	var quad: FxQuad = FxQuad.attach(_world, shader, Vector2(0.0, (below - above) * 0.5), Vector2(wide, above + below), params)
	quad.set_param(&"foot", above)
	quad.z_index = z
	return quad
