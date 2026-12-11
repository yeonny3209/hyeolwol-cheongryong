class_name FxRibbon
extends FxQuad
## 선을 따라 그리는 연출 조각 (검기, 달빛 궤적). UV.x는 시작에서 끝까지, UV.y는 폭 방향이다.

var _line: PackedVector2Array
var _width: float


## line은 월드 좌표다.
static func along(host: Node, shader: Shader, line: PackedVector2Array, width: float, lifetime: float, params: Dictionary = {}, wait: float = 0.0) -> FxRibbon:
	var ribbon := FxRibbon.new()
	ribbon._line = line
	ribbon._width = width
	var total: float = 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	var all: Dictionary = {&"length_px": total, &"width_px": width}
	all.merge(params, true)
	ribbon._setup(shader, Vector2(total, width), lifetime, all, wait)
	ribbon.top_level = true
	host.add_child(ribbon)
	return ribbon


static func straight(host: Node, shader: Shader, from: Vector2, to: Vector2, width: float, lifetime: float, params: Dictionary = {}, wait: float = 0.0) -> FxRibbon:
	return along(host, shader, PackedVector2Array([from, to]), width, lifetime, params, wait)


## 두 점 사이를 위로 휜 곡선으로 잇는다. lift가 클수록 크게 휜다.
static func arc_points(from: Vector2, to: Vector2, lift: float, count: int = 18) -> PackedVector2Array:
	var normal: Vector2 = (to - from).orthogonal().normalized()
	if normal.y > 0.0 or (is_zero_approx(normal.y) and normal.x < 0.0):
		normal = -normal
	var control: Vector2 = (from + to) * 0.5 + normal * lift * 2.0
	var line := PackedVector2Array()
	for i in count + 1:
		var t: float = float(i) / count
		line.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	return line


func _draw() -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var last: int = _line.size() - 1
	for i in _line.size():
		var ahead: Vector2 = _line[mini(i + 1, last)] - _line[maxi(i - 1, 0)]
		var side: Vector2 = ahead.orthogonal().normalized() * _width * 0.5
		var k: float = float(i) / last
		points.append_array(PackedVector2Array([_line[i] + side, _line[i] - side]))
		uvs.append_array(PackedVector2Array([Vector2(k, 0.0), Vector2(k, 1.0)]))
		colors.append_array(PackedColorArray([Color.WHITE, Color.WHITE]))
		if i < last:
			var b: int = i * 2
			indices.append_array(PackedInt32Array([b, b + 1, b + 2, b + 1, b + 3, b + 2]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors, uvs)
