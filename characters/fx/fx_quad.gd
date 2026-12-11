class_name FxQuad
extends Node2D
## 셰이더 한 장으로 그리는 연출 조각. progress가 0에서 1까지 흐르면 스스로 사라진다.
## 히트스톱 동안에는 첫 프레임이 화면에 멈춰 있으므로, 셰이더는 progress 0에서 이미 강한 모습이어야 한다.

const PROGRESS: StringName = &"progress"
const DEFAULT_Z: int = 6

var life: float = 0.3
var delay: float = 0.0
var size: Vector2 = Vector2(64.0, 64.0)
## false면 시간이 지나도 저절로 흐르거나 사라지지 않는다. 각성의 후광처럼 부른 쪽이 값을 정하는 조각에 쓴다.
var timed: bool = true

var _age: float = 0.0
var _shader_material: ShaderMaterial


## params는 셰이더 변수 이름과 값. half_size(px)와 잡음 텍스처, 씨앗은 여기서 채워 준다.
static func spawn(host: Node, shader: Shader, at: Vector2, quad_size: Vector2, lifetime: float, params: Dictionary = {}, wait: float = 0.0) -> FxQuad:
	var quad := FxQuad.new()
	quad._setup(shader, quad_size, lifetime, params, wait)
	host.add_child(quad)
	quad.global_position = at
	return quad


## 다른 노드에 붙여 계속 켜 두는 조각. 값은 set_param으로 바꾼다.
static func attach(parent: Node2D, shader: Shader, at: Vector2, quad_size: Vector2, params: Dictionary = {}) -> FxQuad:
	var quad := FxQuad.new()
	quad._setup(shader, quad_size, 1.0, params, 0.0)
	quad.timed = false
	quad.position = at
	parent.add_child(quad)
	return quad


func set_param(param: StringName, value: Variant) -> void:
	_shader_material.set_shader_parameter(param, value)


func _setup(shader: Shader, quad_size: Vector2, lifetime: float, params: Dictionary, wait: float) -> void:
	life = lifetime
	delay = wait
	size = quad_size
	z_index = DEFAULT_Z
	_shader_material = ShaderMaterial.new()
	_shader_material.shader = shader
	material = _shader_material
	set_param(&"noise_tex", FxKit.noise())
	set_param(&"half_size", quad_size * 0.5)
	set_param(&"seed", randf())
	for key: StringName in params:
		set_param(key, params[key])
	set_param(PROGRESS, 0.0)
	visible = wait <= 0.0


func _process(delta: float) -> void:
	if not timed:
		return
	_age += delta
	var t: float = _age - delay
	if t < 0.0:
		return
	visible = true
	if t >= life:
		queue_free()
		return
	set_param(PROGRESS, t / life)


func _draw() -> void:
	draw_texture_rect(FxKit.white(), Rect2(-size * 0.5, size), false)
