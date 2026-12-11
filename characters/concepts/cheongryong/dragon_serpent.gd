class_name DragonSerpent
extends Node2D
## 용 한 마리를 그린다. 등뼈(머리가 첫 점, 월드 좌표)만 정해 주면 몸통, 비늘, 갈기, 다리, 머리를 붙인다.
## 움직임은 부르는 쪽이 정한다: 몸을 감는 용(CoilDragon), 길을 따라 나는 용(DragonFlight).

const BODY: Shader = preload("res://characters/fx/shaders/dragon_body.gdshader")
const HEAD: Shader = preload("res://characters/fx/shaders/dragon_head.gdshader")

## dragon_body.gdshader의 RADIUS_RANGE와 같은 값
const RADIUS_RANGE: float = 64.0
## 다리가 붙는 자리 (머리 0, 꼬리 1)와 젓는 박자
const LEGS: Array[float] = [0.20, 0.27, 0.56, 0.63]
const LEG_BEAT: float = 5.5
## 머리 그림 1배가 어울리는 몸 반지름(px)
const HEAD_GIRTH: float = 5.4
const OUTLINE: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]
const MIN_POINTS: int = 3

## 가장 굵은 곳의 반지름(px)과 온전한 몸길이(px). 등뼈가 이보다 짧으면 꼬리가 아직 안 나온 것이다.
var girth: float = 5.0
var body_length: float = 160.0
## 입을 벌린 정도, 달아오른 정도, 흩어진 정도, 갈기가 날리는 세기 (모두 0~1)
var jaw: float = 0.0
var flare: float = 0.0
var dissolve: float = 0.0
var wind: float = 0.5
## 물속으로 이미 들어가 보이지 않는 앞부분의 길이(px). 0보다 크면 머리도 그리지 않는다.
var sunk: float = 0.0
## 등뼈의 끝에서 이만큼(px)은 붓결로 흩어진다. 연기에 잠긴 목의 밑동처럼 꼬리까지 나오지 않은 몸에 쓴다.
var tail_fade: float = 0.0
var has_legs: bool = true
## true면 몸길이를 등뼈의 길이에 맞춘다. 앞뒤로 돌아가며 그림에서 짧아 보이는 몸(CoilDragon)에 쓴다.
var fits_spine: bool = false

var _clock: float = randf() * 10.0
var _back: Node2D
var _front: Node2D
var _back_parts: Node2D
var _front_parts: Node2D
var _body_material: ShaderMaterial
var _head_material: ShaderMaterial
## 0은 몸 뒤로 돌아간 부분, 1은 앞으로 나온 부분
var _strips: Array[Strip] = [Strip.new(), Strip.new()]
var _parts: Array[ShapeBatch] = [ShapeBatch.new(), ShapeBatch.new()]
var _limb: ShapeBatch = ShapeBatch.new()
var _head: ShapeBatch = ShapeBatch.new()
var _spine: PackedVector2Array = PackedVector2Array()
var _depths: PackedFloat32Array = PackedFloat32Array()
## 등뼈의 점마다 머리에서 잰 거리(px)
var _walked: PackedFloat32Array = PackedFloat32Array()


## 몸통을 그릴 삼각형 묶음
class Strip:
	var points: PackedVector2Array = PackedVector2Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()


## z_back, z_front는 몸의 뒤로 돌아간 부분과 앞으로 나온 부분이 그려질 순서다. 좌표는 월드 그대로 쓴다.
func setup(new_girth: float, new_length: float, z_back: int, z_front: int, palette: Dictionary) -> void:
	girth = new_girth
	body_length = new_length
	top_level = true
	_body_material = _make_material(BODY, palette)
	_head_material = _make_material(HEAD, palette)
	_back_parts = _layer(z_back, _head_material, func() -> void: _draw_parts(_back_parts, 0))
	_back = _layer(z_back, _body_material, func() -> void: _draw_strip(_back, 0))
	_front_parts = _layer(z_front, _head_material, func() -> void: _draw_parts(_front_parts, 1))
	_front = _layer(z_front, _body_material, func() -> void: _draw_strip(_front, 1))
	# 머리는 몸통 위에 얹혀야 목이 이어져 보인다
	for layer in [[z_back, 2], [z_front, 3]]:
		var head_layer: Node2D = _layer(layer[0], _head_material, Callable())
		head_layer.name = "Head%d" % layer[1]
		head_layer.draw.connect(_draw_head.bind(head_layer, layer[1] == 3))


func _make_material(shader: Shader, palette: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter(&"noise_tex", FxKit.noise())
	made.set_shader_parameter(&"seed", randf())
	for key: StringName in palette:
		made.set_shader_parameter(key, palette[key])
	return made


func _layer(z: int, with_material: Material, painter: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.z_index = z
	layer.material = with_material
	if painter.is_valid():
		layer.draw.connect(painter)
	add_child(layer)
	return layer


## 앞뒤로 얼마나 굵은지. 목은 잘록하고 가슴이 가장 굵고 꼬리는 실처럼 가늘다.
static func profile(k: float) -> float:
	return lerpf(0.66, 1.0, smoothstep(0.0, 0.24, k)) * pow(maxf(1.0 - k, 0.0), 0.62) + 0.05


## spine은 머리부터 꼬리까지의 월드 좌표, depths는 점마다 앞(+1)인지 뒤(-1)인지. 비워 두면 전부 앞이다.
func pose(spine: PackedVector2Array, depths: PackedFloat32Array = PackedFloat32Array()) -> void:
	_spine = spine
	_depths = depths
	_rebuild()


func _process(delta: float) -> void:
	_clock += delta


func _rebuild() -> void:
	for i in 2:
		_strips[i] = Strip.new()
		_parts[i].clear()
	if _spine.size() >= MIN_POINTS:
		_measure()
		_build_body()
		if has_legs:
			_build_legs()
	_body_material.set_shader_parameter(&"length_px", body_length)
	for shared: ShaderMaterial in [_body_material, _head_material]:
		shared.set_shader_parameter(&"dissolve", dissolve)
		shared.set_shader_parameter(&"flare", flare)
	for child in get_children():
		(child as Node2D).queue_redraw()


func _measure() -> void:
	_walked.resize(_spine.size())
	_walked[0] = sunk
	for i in range(1, _spine.size()):
		_walked[i] = _walked[i - 1] + _spine[i].distance_to(_spine[i - 1])
	if fits_spine:
		body_length = _walked[-1]


func _depth(i: int) -> float:
	return _depths[i] if i < _depths.size() else 1.0


## 나아가는 쪽(머리 쪽) 방향
func _ahead(i: int) -> Vector2:
	var span: Vector2 = _spine[maxi(i - 1, 0)] - _spine[mini(i + 1, _spine.size() - 1)]
	return span.normalized() if span != Vector2.ZERO else Vector2.RIGHT


func _radius(i: int) -> float:
	return girth * profile(clampf(_walked[i] / body_length, 0.0, 1.0))


## 등은 늘 위쪽을 향한다. 몸이 세로로 설 때는 등이 어느 쪽도 아니게 되어 갈기가 잠깐 눕는다.
func _back_side(ahead: Vector2) -> float:
	return clampf(ahead.x * 2.2, -1.0, 1.0)


func _build_body() -> void:
	for i in _spine.size() - 1:
		var layer: int = 1 if _depth(i) + _depth(i + 1) >= 0.0 else 0
		var strip: Strip = _strips[layer]
		var base: int = strip.points.size()
		_add_rib(strip, i)
		_add_rib(strip, i + 1)
		strip.indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))


func _add_rib(strip: Strip, i: int) -> void:
	var ahead: Vector2 = _ahead(i)
	var across: Vector2 = ahead.orthogonal()
	var w: float = _radius(i)
	# 갈기와 빛이 들어갈 여백까지 넉넉히 편다
	var reach: float = w * 2.0 + 5.0
	var whole: float = clampf((_walked[-1] - _walked[i]) / tail_fade, 0.0, 1.0) if tail_fade > 0.0 else 1.0
	var shape := Color(w / RADIUS_RANGE, _depth(i) * 0.5 + 0.5, _back_side(ahead) * 0.5 + 0.5, whole)
	strip.points.append_array(PackedVector2Array([_spine[i] + across * reach, _spine[i] - across * reach]))
	strip.uvs.append_array(PackedVector2Array([Vector2(_walked[i], reach), Vector2(_walked[i], -reach)]))
	strip.colors.append_array(PackedColorArray([shape, shape]))


func _build_legs() -> void:
	var size: float = girth / HEAD_GIRTH
	for n in LEGS.size():
		var i: int = _index_at(LEGS[n] * body_length)
		if i < 0:
			continue
		var ahead: Vector2 = _ahead(i)
		var up: float = 1.0 if ahead.x >= 0.0 else -1.0
		var belly: Vector2 = -ahead.orthogonal() * up
		_limb.clear()
		DragonArt.leg(_limb, sin(_clock * LEG_BEAT + n * 1.9), n % 2 == 1)
		var root: Vector2 = _spine[i] + belly * _radius(i) * 0.45
		_parts[1 if _depth(i) >= 0.0 else 0].append(_limb, Transform2D(ahead * size, belly * size, root))


## 머리에서 distance만큼 떨어진 점의 번호. 몸이 아직 거기까지 나오지 않았으면 -1.
func _index_at(distance: float) -> int:
	for i in _walked.size():
		if _walked[i] >= distance:
			return i
	return -1


func _draw_strip(canvas: Node2D, layer: int) -> void:
	var strip: Strip = _strips[layer]
	if not strip.indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), strip.indices, strip.points, strip.colors, strip.uvs)


func _draw_parts(canvas: Node2D, layer: int) -> void:
	_parts[layer].draw_outlined(canvas, DragonArt.INK, OUTLINE)


func _draw_head(canvas: Node2D, in_front: bool) -> void:
	if sunk > 0.0 or _spine.size() < MIN_POINTS or in_front != (_depth(0) >= 0.0):
		return
	var ahead: Vector2 = (_spine[0] - _spine[mini(3, _spine.size() - 1)]).normalized()
	if ahead == Vector2.ZERO:
		return
	var size: float = girth / HEAD_GIRTH
	var up: float = 1.0 if ahead.x >= 0.0 else -1.0
	var at := Transform2D(ahead * size, -ahead.orthogonal() * up * size, _spine[0])
	_head.clear()
	DragonArt.head(_head, jaw, _clock, wind)
	# 머리는 돌리고 키워서 그리므로, 화면에서 1px인 테두리를 머리 기준의 거리로 바꿔 준다
	var offsets: Array[Vector2] = []
	for offset in OUTLINE:
		offsets.append(at.affine_inverse().basis_xform(offset))
	canvas.draw_set_transform_matrix(at)
	_head.draw_outlined(canvas, DragonArt.INK, offsets)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
