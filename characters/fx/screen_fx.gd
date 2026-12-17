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
## 연출 빛(기술, 피격)과 방의 빛(등롱, 수정)을 각각 이만큼까지 한 화면에 쓴다.
const MAX_LIGHTS: int = 8
const MAX_AMBIENT: int = 8
## 화면 밖이라도 빛이 이만큼 안쪽으로 번져 들어오면 계산에 넣는다
const AMBIENT_MARGIN: float = 1.0
const FLICKER_SPEED: float = 9.0

## 같은 화면의 타격 중 무엇을 따라갈지 정하는 순서다. 작은 것부터 적는다.
enum Hit { NORMAL, FINISHER, BURST, COUNTER, KILL, BOSS_KILL }
## 흔들림은 가장 강한 충격의 제곱에 비례한다. 여러 적이 맞아도 흔들림을 더하지 않는다.
const SHAKE_PIXELS: float = 15.0
const SHAKE_DECAY: float = 2.1
const SHAKE_SPEED: float = 34.0
## 첫 화면에서 이미 힘이 보이고 뒤이어 살짝 반동만 남도록 하는 감쇠 진동.
const KICK_FREQUENCY: float = 29.0
const KICK_DAMPING: float = 19.5
const KICK_ONSET: float = 0.46
const KICK_IMPULSE: float = 14.5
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
var _pending_kick: Vector2 = Vector2.ZERO
var _pending_hit: Hit = Hit.NORMAL
var _punch: float = 0.0
var _focus_world: Vector2 = Vector2.ZERO
var _accent_at: Vector2
var _accent_dir: Vector2
var _accent_power := 0.0
const EDGE_DECAY := 7.8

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
## 구역의 등불 세기. 낮인 구역일수록 방의 빛이 약하다.
var _ambient_scale: float = 1.0
## _ready 전에 들어온 구역 분위기. 재질이 생기면 그때 넣는다.
var _mood: ZoneMood


# --- 바깥에서 부르는 함수 ---

## 레이어는 방을 넘어 재사용한다. 이전 보스의 확대나 반전이 다음 방을 덮지 않게 한다.
static func clear_impacts() -> void:
	if not is_instance_valid(_current):
		return
	var fx := _current
	fx._pending_kick = Vector2.ZERO
	fx._pending_hit = Hit.NORMAL
	fx._kick = Vector2.ZERO
	fx._kick_velocity = Vector2.ZERO
	fx._trauma = 0.0
	fx._accent_power = 0.0
	fx._punch = 0.0
	fx._shocks.clear()
	fx._fades.clear()
	fx._awaken = 0.0
	fx._awaken_goal = 0.0
	fx._storm = 0.0
	fx._storm_goal = 0.0
	if not fx.is_inside_tree() or fx._material == null:
		return
	fx._set_silhouettes(false)
	for key: StringName in [&"impact", &"chroma", &"zoom_blur", &"darken", &"awaken"]:
		fx._material.set_shader_parameter(key, 0.0)
	fx._material.set_shader_parameter(&"flash", Color.TRANSPARENT)
	fx._material.set_shader_parameter(&"edge_power", 0.0)
	fx._update_shocks(0.0)
	fx._update_camera(0.0)

## 아직 없으면 만들어 트리 꼭대기에 둔다. 방이 바뀌어도 하나만 유지된다.
static func of(host: Node) -> ScreenFx:
	if not is_instance_valid(_current):
		_current = ScreenFx.new()
		host.get_tree().root.add_child.call_deferred(_current)
	return _current


## 순간이동과 피격이 겹쳐도 개별 강도의 최댓값까지만 흔든다.
static func shake(host: Node, trauma: float) -> void:
	var fx: ScreenFx = of(host)
	fx._trauma = maxf(fx._trauma, clampf(trauma, 0.0, 1.0))


## 카메라가 한쪽으로 툭 밀렸다가 돌아온다. 방향이 있는 공격은 무작위 흔들림보다 이쪽이 힘 있게 보인다.
static func kick(host: Node, direction: Vector2, pixels: float, hit: Hit = Hit.NORMAL) -> void:
	var fx: ScreenFx = of(host)
	fx._queue_kick(direction, pixels, hit)


func _queue_kick(direction: Vector2, pixels: float, hit: Hit) -> void:
	if direction.is_zero_approx() or pixels <= 0.0 or hit < _pending_hit:
		return
	if hit == _pending_hit and _pending_kick.length_squared() >= pixels * pixels:
		return
	_pending_hit = hit
	_pending_kick = direction.normalized() * minf(SHAKE_PIXELS, pixels)


static func punch(host: Node, amount: float) -> void:
	var fx: ScreenFx = of(host)
	fx._punch = maxf(fx._punch, amount)


static func accent(host: Node, point: Vector2, axis: Vector2, strength: float) -> void:
	var fx := of(host)
	if fx._accent_power > strength or GameState.flash_scale <= 0.0:
		return
	fx._accent_at = point
	fx._accent_dir = axis.normalized()
	fx._accent_power = strength


static func shock(host: Node, at: Vector2, radius: float, strength: float, life: float, width: float = 26.0) -> void:
	var fx: ScreenFx = of(host)
	if fx._shocks.size() >= MAX_SHOCKS:
		fx._shocks.pop_front()
	fx._shocks.append({"at": at, "radius": radius, "strength": strength, "width": width, "life": life, "age": 0.0})


static func chroma(host: Node, at: Vector2, pixels: float, life: float) -> void:
	of(host)._start_fade(&"chroma", pixels * GameState.flash_scale, life, 0.0, at)


static func zoom_blur(host: Node, at: Vector2, amount: float, life: float) -> void:
	of(host)._start_fade(&"zoom_blur", amount * GameState.shake_scale, life, 0.0, at)


## 먹과 종이와 피, 세 색만 남는 한 컷. 정말 큰 순간에만 쓴다.
static func impact(host: Node, at: Vector2, hold: float) -> void:
	of(host)._start_fade(&"impact", minf(GameState.flash_scale, 1.0), 0.001, hold, at)


## 중심만 남기고 어두워졌다 돌아온다.
static func darken(host: Node, at: Vector2, amount: float, hold: float, life: float) -> void:
	of(host)._start_fade(&"darken", amount * GameState.flash_scale, life, hold, at)


static func flash(host: Node, color: Color, life: float) -> void:
	var fx: ScreenFx = of(host)
	if fx._fades.has(&"flash") and fx._fade_value(fx._fades[&"flash"]) > color.a * GameState.flash_scale:
		return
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


## 구역의 시간대에 맞춰 화면 색보정, 가장자리 먹/종이 번짐, 종이 결, 등불 세기를 바꾼다. null이면 기본값이다.
static func set_mood(host: Node, mood: ZoneMood) -> void:
	# 게임을 끌 때 방이 빠지면서 부르는 경우까지 새로 만들 필요는 없다
	if mood == null and not is_instance_valid(_current):
		return
	of(host)._apply_mood(mood if mood != null else ZoneMood.of(0))


# --- 내부 ---

func _ready() -> void:
	layer = LAYER
	_last_ticks = Time.get_ticks_usec()
	_noise.frequency = 1.0
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	_apply_mood(_mood if _mood != null else ZoneMood.of(0))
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
	if _accent_power > 0.0:
		var center := _to_screen(_accent_at)
		_material.set_shader_parameter(&"edge_cut", Vector4(center.x, center.y, _accent_dir.x, _accent_dir.y))
		_accent_power = maxf(0.0, _accent_power - EDGE_DECAY * real_delta)
		_material.set_shader_parameter(&"edge_power", _accent_power * GameState.flash_scale)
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
	# 진동과 방향성 밀림을 함께 제한한다. 확대 배율과 HUD에는 월드 좌표 흔들림을 더하지 않는다.
	var limit: float = SHAKE_PIXELS * GameState.shake_scale
	camera.offset = ((jitter + _kick) * GameState.shake_scale).round().limit_length(limit)
	camera.zoom = Vector2.ONE * (1.0 + _punch * GameState.shake_scale)


## 감쇠 진동의 해를 직접 사용해 30·60·120Hz에서 같은 시간에 같은 위치로 돌아온다.
func _advance_kick(delta: float) -> void:
	if not _pending_kick.is_zero_approx():
		_kick = _pending_kick * KICK_ONSET
		_kick_velocity = _pending_kick * KICK_IMPULSE
		_pending_kick = Vector2.ZERO
		_pending_hit = Hit.NORMAL
	if _kick.is_zero_approx() and _kick_velocity.is_zero_approx():
		return
	var decay := exp(-KICK_DAMPING * delta)
	var c := cos(KICK_FREQUENCY * delta)
	var s := sin(KICK_FREQUENCY * delta)
	var a := _kick
	var b := (_kick_velocity + a * KICK_DAMPING) / KICK_FREQUENCY
	_kick = (a * c + b * s) * decay
	_kick_velocity = (b * c - a * s) * KICK_FREQUENCY * decay - _kick * KICK_DAMPING


func _apply_mood(mood: ZoneMood) -> void:
	_mood = mood
	_ambient_scale = mood.lantern_power
	if _material == null:
		return
	_material.set_shader_parameter(&"grade_shadow", _rgb(mood.grade_shadow))
	_material.set_shader_parameter(&"grade_light", _rgb(mood.grade_light))
	_material.set_shader_parameter(&"grade_saturation", mood.saturation)
	_material.set_shader_parameter(&"grade_contrast", mood.contrast)
	_material.set_shader_parameter(&"edge_color", _rgb(mood.edge_color))
	_material.set_shader_parameter(&"edge_amount", mood.edge_amount)
	_material.set_shader_parameter(&"paper", mood.paper)
	_material.set_shader_parameter(&"bloom", mood.bloom)


func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## 연출 빛은 밝은 순서로, 방의 빛은 화면에 닿는 것만 가까운 순서로 넘긴다.
func _update_lights() -> void:
	var lights: Array[Node] = get_tree().get_nodes_in_group(FxLight.GROUP)
	if lights.size() > MAX_LIGHTS:
		lights.sort_custom(func(a: FxLight, b: FxLight) -> bool: return a.energy * a.radius > b.energy * b.radius)
	var packed: Array[Vector4] = []
	var colors: Array[Vector3] = []
	for i in mini(lights.size(), MAX_LIGHTS):
		var light: FxLight = lights[i] as FxLight
		var at: Vector2 = _to_screen(light.global_position)
		packed.append(Vector4(at.x, at.y, light.radius, light.energy))
		colors.append(_rgb(light.color))
	for light in _visible_ambient():
		var at: Vector2 = _to_screen(light.global_position)
		var waver: float = 1.0 - light.flicker * (0.5 + 0.5 * sin(_clock / SHAKE_SPEED * FLICKER_SPEED + light.global_position.x * 0.37) * sin(_clock / SHAKE_SPEED * FLICKER_SPEED * 1.7 + light.global_position.y))
		packed.append(Vector4(at.x, at.y, light.radius, light.energy * _ambient_scale * waver))
		colors.append(_rgb(light.color))
	while packed.size() < MAX_LIGHTS + MAX_AMBIENT:
		packed.append(Vector4(0.0, 0.0, 1.0, 0.0))
		colors.append(Vector3.ZERO)
	_material.set_shader_parameter(&"lights", packed)
	_material.set_shader_parameter(&"light_colors", colors)


## 화면에 빛이 닿는 방의 빛. 많으면 화면 가운데에서 가까운 것부터 고른다.
func _visible_ambient() -> Array[FxLight]:
	var view: Rect2 = get_viewport().get_visible_rect()
	var found: Array[FxLight] = []
	for node in get_tree().get_nodes_in_group(FxLight.AMBIENT_GROUP):
		var light: FxLight = node as FxLight
		if not light.is_visible_in_tree():
			continue
		var at: Vector2 = _to_screen(light.global_position)
		if view.grow(light.radius * AMBIENT_MARGIN).has_point(at):
			found.append(light)
	if found.size() > MAX_AMBIENT:
		var middle: Vector2 = view.get_center()
		found.sort_custom(func(a: FxLight, b: FxLight) -> bool: return _to_screen(a.global_position).distance_squared_to(middle) < _to_screen(b.global_position).distance_squared_to(middle))
		found.resize(MAX_AMBIENT)
	return found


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
	# 더 센 연출이 진행 중이면 약한 쪽이 덮어써서 김이 빠지지 않게 한다
	if from <= 0.0 or (_fades.has(key) and _fade_value(_fades[key]) > from):
		return
	if at != Vector2.INF:
		_focus_world = at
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
