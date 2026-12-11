class_name ScreenFx
extends CanvasLayer
## 화면 전체에 거는 연출: 흔들림, 밀림, 순간 확대, 조명, 충격파, 색 갈라짐, 한 컷 반전, 번쩍임, 각성 색감.
## 세기는 GameState의 배율을 한 번 더 곱한다. 0이면 꺼지므로 접근성 옵션이 생기면 그 값만 바꾸면 된다. (GDD 10장, 12장)

## 월드(0)보다 위, HUD보다 아래. 후처리가 글자까지 일그러뜨리지 않게 한다.
const LAYER: int = 5
const SHADER: Shader = preload("res://characters/fx/shaders/screen.gdshader")
const MAX_SHOCKS: int = 4
## 반전 컷 동안 검은 그림자로 서는 인물들. 하얗게 밝혀 두면 셰이더가 먹으로 뒤집는다.
const SILHOUETTE_GROUP: StringName = &"impact_silhouette"
const SILHOUETTE_BOOST: Color = Color(12.0, 12.0, 12.0)
const SET_SILHOUETTE: StringName = &"set_silhouette"
const SILHOUETTE_FROM: float = 0.5
## 반전 컷 동안 숨는 것들 (피해 숫자). 세 색만 남으면 글자가 검은 덩어리로 뭉개진다.
const HIDDEN_GROUP: StringName = &"impact_hidden"
const MAX_LIGHTS: int = 8

## 흔들림은 누적값의 제곱에 비례한다. 약한 타격은 은근하게, 큰 기술은 확 세게 느껴진다.
const SHAKE_PIXELS: float = 15.0
const SHAKE_DECAY: float = 2.1
const SHAKE_SPEED: float = 34.0
const KICK_STIFFNESS: float = 520.0
const KICK_DAMPING: float = 30.0
## 밀림을 나눠 계산하는 한 걸음 (초)
const KICK_STEP: float = 1.0 / 60.0
const PUNCH_DECAY: float = 9.0
const AWAKEN_FADE: float = 0.6
## 로딩이나 일시정지 뒤에 한꺼번에 흐르지 않게 하는 윗선 (초)
const MAX_REAL_STEP: float = 0.05

static var _current: ScreenFx

var _material: ShaderMaterial
var _rect: ColorRect
var _noise: FastNoiseLite = FastNoiseLite.new()
var _clock: float = 0.0
var _last_ticks: int = 0
var _trauma: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _kick_velocity: Vector2 = Vector2.ZERO
var _punch: float = 0.0
var _focus_world: Vector2 = Vector2.ZERO

## 충격파 하나 = {at, radius, strength, width, life, age}
var _shocks: Array[Dictionary] = []
## 시간이 지나면 0으로 돌아가는 값들: 이름 → {from, life, age, hold}
var _fades: Dictionary = {}
var _flash_color: Color = Color.WHITE
var _silhouetted: bool = false
var _awaken: float = 0.0
var _awaken_goal: float = 0.0
## 용 상태의 비구름이 낀 정도
var _storm: float = 0.0
var _storm_goal: float = 0.0
var _look: ConceptLook


# --- 바깥에서 부르는 함수 ---

## 아직 없으면 만들어 트리 꼭대기에 둔다. 방이 바뀌어도 하나만 유지된다.
static func of(host: Node) -> ScreenFx:
	if not is_instance_valid(_current):
		_current = ScreenFx.new()
		host.get_tree().root.add_child.call_deferred(_current)
	return _current


## trauma는 0~1. 겹치면 더해지고 1에서 멈춘다.
static func shake(host: Node, trauma: float) -> void:
	var fx: ScreenFx = of(host)
	fx._trauma = minf(fx._trauma + trauma, 1.0)


## 카메라가 한쪽으로 툭 밀렸다가 돌아온다. 방향이 있는 공격은 무작위 흔들림보다 이쪽이 힘 있게 보인다.
static func kick(host: Node, direction: Vector2, pixels: float) -> void:
	of(host)._kick_velocity += direction.normalized() * pixels * KICK_DAMPING


static func punch(host: Node, amount: float) -> void:
	var fx: ScreenFx = of(host)
	fx._punch = maxf(fx._punch, amount)


static func shock(host: Node, at: Vector2, radius: float, strength: float, life: float, width: float = 26.0) -> void:
	var fx: ScreenFx = of(host)
	if fx._shocks.size() >= MAX_SHOCKS:
		fx._shocks.pop_front()
	fx._shocks.append({"at": at, "radius": radius, "strength": strength, "width": width, "life": life, "age": 0.0})


static func chroma(host: Node, at: Vector2, pixels: float, life: float) -> void:
	of(host)._start_fade(&"chroma", pixels, life, 0.0, at)


static func zoom_blur(host: Node, at: Vector2, amount: float, life: float) -> void:
	of(host)._start_fade(&"zoom_blur", amount, life, 0.0, at)


## 먹과 종이와 피, 세 색만 남는 한 컷. 정말 큰 순간에만 쓴다.
static func impact(host: Node, at: Vector2, hold: float) -> void:
	of(host)._start_fade(&"impact", minf(GameState.flash_scale, 1.0), 0.001, hold, at)


## 중심만 남기고 어두워졌다 돌아온다.
static func darken(host: Node, at: Vector2, amount: float, hold: float, life: float) -> void:
	of(host)._start_fade(&"darken", amount, life, hold, at)


static func flash(host: Node, color: Color, life: float) -> void:
	var fx: ScreenFx = of(host)
	fx._flash_color = color
	fx._start_fade(&"flash", color.a * GameState.flash_scale, life)


static func set_awakened(host: Node, active: bool) -> void:
	of(host)._awaken_goal = 1.0 if active else 0.0


## 배경이 함께 물들 수 있도록 각성 색감의 진행도를 알려 준다.
static func awaken_amount() -> float:
	return _current._awaken if is_instance_valid(_current) else 0.0


## 용 상태 동안 하늘에 비구름이 끼고 비가 내린다. 그리는 것은 배경이 맡고 여기서는 진행도만 든다.
static func set_storm(host: Node, active: bool) -> void:
	of(host)._storm_goal = 1.0 if active else 0.0


static func storm_amount() -> float:
	return _current._storm if is_instance_valid(_current) else 0.0


# --- 내부 ---

func _ready() -> void:
	layer = LAYER
	_last_ticks = Time.get_ticks_usec()
	_noise.frequency = 1.0
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func _process(delta: float) -> void:
	# 히트스톱으로 세상이 멈춰도 카메라는 계속 떨려야 충격이 산다. 그래서 흔들림은 실제 시간으로 돌린다.
	var real_delta: float = _real_delta()
	_update_camera(real_delta)
	_update_lights()
	_update_shocks(delta)
	_update_fades(delta, real_delta)
	_apply_look()
	_awaken = move_toward(_awaken, _awaken_goal, delta / AWAKEN_FADE)
	_storm = move_toward(_storm, _storm_goal, delta / AWAKEN_FADE)
	_material.set_shader_parameter(&"awaken", _awaken)
	_material.set_shader_parameter(&"resolution", get_viewport().get_visible_rect().size)
	_material.set_shader_parameter(&"focus", _to_screen(_focus_world))


## 컨셉이 바뀌었을 때만 색을 다시 넘긴다.
func _apply_look() -> void:
	var look: ConceptLook = ConceptLook.current()
	if look == _look:
		return
	_look = look
	_material.set_shader_parameter(&"ink_color", look.impact_ink)
	_material.set_shader_parameter(&"paper_color", look.impact_paper)
	_material.set_shader_parameter(&"accent_color", look.impact_accent)
	_material.set_shader_parameter(&"split_tint", look.split_tint)
	_material.set_shader_parameter(&"awaken_tone", look.awaken_tone)
	_material.set_shader_parameter(&"awaken_gain", look.awaken_gain)
	_material.set_shader_parameter(&"awaken_edge", look.awaken_edge)
	_material.set_shader_parameter(&"azure", look.azure)


## delta를 배속으로 나누면 히트스톱이 걸리는 프레임에 값이 20배로 튀어 한 컷 반전이 건너뛰어진다. 그래서 시계로 잰다.
func _real_delta() -> float:
	var now: int = Time.get_ticks_usec()
	var passed: float = (now - _last_ticks) / 1000000.0
	_last_ticks = now
	return minf(passed, MAX_REAL_STEP)


func _to_screen(world: Vector2) -> Vector2:
	return get_viewport().canvas_transform * world


func _update_camera(delta: float) -> void:
	_clock += delta * SHAKE_SPEED
	_trauma = maxf(_trauma - SHAKE_DECAY * delta, 0.0)
	_advance_kick(delta)
	_punch *= exp(-PUNCH_DECAY * delta)
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	var power: float = _trauma * _trauma * SHAKE_PIXELS
	var jitter := Vector2(_noise.get_noise_2d(_clock, 0.0), _noise.get_noise_2d(0.0, _clock)) * power * 2.0
	camera.offset = ((jitter + _kick) * GameState.shake_scale).round()
	camera.zoom = Vector2.ONE * (1.0 + _punch * GameState.shake_scale)


## 한 걸음이 길면(초당 21프레임 아래) 용수철이 잦아들지 않고 거꾸로 커져 카메라가 화면 밖으로 날아간다. 짧게 나눠 계산한다.
func _advance_kick(delta: float) -> void:
	var left: float = delta
	while left > 0.0:
		var step: float = minf(left, KICK_STEP)
		_kick_velocity += (-KICK_STIFFNESS * _kick - KICK_DAMPING * _kick_velocity) * step
		_kick += _kick_velocity * step
		left -= step


## 켜져 있는 조명 가운데 밝은 순서로 넘긴다.
func _update_lights() -> void:
	var lights: Array[Node] = get_tree().get_nodes_in_group(FxLight.GROUP)
	if lights.size() > MAX_LIGHTS:
		lights.sort_custom(func(a: FxLight, b: FxLight) -> bool: return a.energy * a.radius > b.energy * b.radius)
	var packed: Array[Vector4] = []
	var colors: Array[Vector3] = []
	for i in MAX_LIGHTS:
		if i >= lights.size():
			packed.append(Vector4(0.0, 0.0, 1.0, 0.0))
			colors.append(Vector3.ZERO)
			continue
		var light: FxLight = lights[i] as FxLight
		var at: Vector2 = _to_screen(light.global_position)
		packed.append(Vector4(at.x, at.y, light.radius, light.energy))
		colors.append(Vector3(light.color.r, light.color.g, light.color.b))
	_material.set_shader_parameter(&"lights", packed)
	_material.set_shader_parameter(&"light_colors", colors)


func _update_shocks(delta: float) -> void:
	var packed: Array[Vector4] = []
	var widths := PackedFloat32Array()
	for shock_data: Dictionary in _shocks.duplicate():
		shock_data["age"] += delta
		var k: float = shock_data["age"] / shock_data["life"]
		if k >= 1.0:
			_shocks.erase(shock_data)
			continue
		var at: Vector2 = _to_screen(shock_data["at"])
		var width: float = float(shock_data["width"]) * (0.6 + 0.4 * k)
		# 띠가 중심까지 덮은 채로 시작하면 화면이 볼록 렌즈처럼 부푼다. 띠 하나만큼 떨어진 곳에서 시작한다.
		var radius: float = lerpf(width, float(shock_data["radius"]), 1.0 - pow(1.0 - k, 3.0))
		packed.append(Vector4(at.x, at.y, radius, float(shock_data["strength"]) * (1.0 - k) * GameState.shake_scale))
		widths.append(width)
	while packed.size() < MAX_SHOCKS:
		packed.append(Vector4.ZERO)
		widths.append(1.0)
	_material.set_shader_parameter(&"shocks", packed)
	_material.set_shader_parameter(&"shock_widths", widths)


func _start_fade(key: StringName, from: float, life: float, hold: float = 0.0, at: Vector2 = Vector2.INF) -> void:
	if at != Vector2.INF:
		_focus_world = at
	# 더 센 연출이 진행 중이면 약한 쪽이 덮어써서 김이 빠지지 않게 한다
	if _fades.has(key) and _fade_value(_fades[key]) > from:
		return
	_fades[key] = {"from": from, "life": life, "hold": hold, "age": 0.0}


func _fade_value(fade: Dictionary) -> float:
	var k: float = clampf((float(fade["age"]) - float(fade["hold"])) / maxf(float(fade["life"]), 0.001), 0.0, 1.0)
	return float(fade["from"]) * (1.0 - k) * (1.0 - k)


func _set_silhouettes(active: bool) -> void:
	if active == _silhouetted:
		return
	_silhouetted = active
	get_tree().call_group(SILHOUETTE_GROUP, SET_SILHOUETTE, active)
	for node in get_tree().get_nodes_in_group(HIDDEN_GROUP):
		(node as CanvasItem).self_modulate.a = 0.0 if active else 1.0


func _update_fades(delta: float, real_delta: float) -> void:
	for key: StringName in _fades.keys():
		var fade: Dictionary = _fades[key]
		# 한 컷 반전은 히트스톱 동안 보여 주는 것이라 실제 시간으로 센다
		fade["age"] += real_delta if key == &"impact" else delta
		var value: float = _fade_value(fade)
		if key == &"impact":
			# 반전은 한 컷이다. 잦아드는 중간값이 걸리면 화면이 회색으로 탁해진다.
			value = float(fade["from"]) if float(fade["age"]) < float(fade["hold"]) else 0.0
		if key == &"flash":
			_material.set_shader_parameter(key, Color(_flash_color, value))
		else:
			_material.set_shader_parameter(key, value)
		if key == &"impact":
			_set_silhouettes(value > SILHOUETTE_FROM)
		if float(fade["age"]) >= float(fade["life"]) + float(fade["hold"]):
			_fades.erase(key)
