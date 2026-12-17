class_name AfterImage
extends Node2D
## 주인공의 모습을 그대로 본떠 제자리에 남기는 잔영. 불에 타들어 가듯 사라진다. (GDD 10장: 이동기는 붉은 잔상)

const SHADER: Shader = preload("res://characters/fx/shaders/ghost.gdshader")
const Z: int = -1
const CUT_DRIFT: float = 9.0
## 먹빛 몸에 붉은 테두리를 두르면 여러 장이 겹쳐도 한 사람씩 윤곽이 읽힌다. 셰이더는 알파로 테두리를 알아본다.
const RIM_MARK: Color = Color(1.0, 1.0, 1.0, 0.5)
const RIM_OFFSETS: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]

var life: float = 0.35
var delay: float = 0.0
## 베여서 갈라질 때 한쪽 조각이 밀려나는 방향. 0이면 갈라지지 않은 잔영이다.
var drift: Vector2 = Vector2.ZERO

var _shape: ShapeBatch
var _rimmed: bool = false
var _age: float = 0.0
var _shader_material: ShaderMaterial


## rimmed는 먹빛 몸에 테두리를 두를지 정한다. 촘촘히 남는 대시 잔상은 테두리가 겹쳐 지저분하므로 끈다.
static func spawn(host: Node, visual: PlayerVisual, tint: Color, fade_time: float, pose: BodyPose = null, wait: float = 0.0, rimmed: bool = true) -> AfterImage:
	return _make(host, visual.snapshot(pose), visual.global_transform, tint, fade_time, wait, rimmed)


## 비스듬히 베여 두 조각으로 갈라지는 잔영 (혈월 F). angle은 베인 선의 방향이다.
static func spawn_cut(host: Node, visual: PlayerVisual, tint: Color, fade_time: float, angle: float) -> void:
	var shape: ShapeBatch = visual.snapshot()
	var normal: Vector2 = Vector2.from_angle(angle).orthogonal()
	for side: float in [1.0, -1.0]:
		var half: AfterImage = _make(host, shape, visual.global_transform, tint, fade_time, 0.0, true)
		half._shader_material.set_shader_parameter(&"cut", Vector4(normal.x, normal.y, 0.0, side))
		half.drift = (normal + Vector2.from_angle(angle) * 0.8).normalized() * side * CUT_DRIFT


static func _make(host: Node, shape: ShapeBatch, at: Transform2D, tint: Color, fade_time: float, wait: float, rimmed: bool) -> AfterImage:
	var image := AfterImage.new()
	image._shape = shape
	image._rimmed = rimmed
	image.life = fade_time
	image.delay = wait
	image.z_index = Z
	image._shader_material = ShaderMaterial.new()
	image._shader_material.shader = SHADER
	image.material = image._shader_material
	image._shader_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	image._shader_material.set_shader_parameter(&"tint", tint)
	image._shader_material.set_shader_parameter(&"seed", FxKit.art_rng.randf())
	image._shader_material.set_shader_parameter(&"inked", 1.0 if rimmed else 0.0)
	image._shader_material.set_shader_parameter(&"light_color", ConceptLook.current().ghost_light)
	image._shader_material.set_shader_parameter(&"ember_color", ConceptLook.current().ghost_ember)
	host.add_child(image)
	image.global_transform = at
	return image


func _process(delta: float) -> void:
	_age += delta
	var k: float = clampf((_age - delay) / life, 0.0, 1.0)
	_shader_material.set_shader_parameter(&"progress", k)
	if drift != Vector2.ZERO:
		# 베인 직후 빠르게 벌어지고 점점 느려진다
		position += drift * delta * 4.0 * (1.0 - k) * (1.0 - k)
	if k >= 1.0:
		queue_free()


func _draw() -> void:
	if _rimmed:
		_shape.draw_outlined(self, RIM_MARK, RIM_OFFSETS)
	else:
		_shape.draw(self)
