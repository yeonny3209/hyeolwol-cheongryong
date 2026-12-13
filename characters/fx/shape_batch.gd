class_name ShapeBatch
extends RefCounted
## 볼록한 조각들을 모아 한 번의 호출로 그린다. 임시 실루엣(주인공, 적)과 인장처럼 조각이 많은 그림에 쓴다.
## 모아 둔 모양을 그대로 본떠 잔영으로 남길 수 있다.

const DISC_STEPS: int = 10

var points: PackedVector2Array = PackedVector2Array()
var colors: PackedColorArray = PackedColorArray()
var indices: PackedInt32Array = PackedInt32Array()

## 겹쳐 그릴 때 쓰는 번호와, 그것을 만들 때의 조각 번호. 조각 구성이 그대로면 다시 만들지 않는다.
var _stacked: PackedInt32Array = PackedInt32Array()
var _stacked_from: PackedInt32Array = PackedInt32Array()


func clear() -> void:
	points.clear()
	colors.clear()
	indices.clear()


## 꼭짓점을 차례로 이은 볼록 다각형
func convex(shape: PackedVector2Array, color: Color) -> void:
	var base: int = points.size()
	for p in shape:
		points.append(p)
		colors.append(color)
	for i in range(1, shape.size() - 1):
		indices.append(base)
		indices.append(base + i)
		indices.append(base + i + 1)


## 양 끝 굵기가 다른 막대. 팔다리, 칼, 끈에 쓴다.
func limb(from: Vector2, to: Vector2, from_width: float, to_width: float, color: Color) -> void:
	var side: Vector2 = (to - from).orthogonal().normalized() * 0.5
	if side == Vector2.ZERO:
		return
	convex(PackedVector2Array([from + side * from_width, to + side * to_width, to - side * to_width, from - side * from_width]), color)


func disc(center: Vector2, radius: float, color: Color, steps: int = DISC_STEPS) -> void:
	var shape := PackedVector2Array()
	for i in steps:
		shape.append(center + Vector2.from_angle(TAU * i / steps) * radius)
	convex(shape, color)


func rect(area: Rect2, color: Color) -> void:
	convex(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]), color)


## 중심선을 따라 굵기와 색이 변하는 띠. 목도리와 휜 궤적에 쓴다.
func strip(line: PackedVector2Array, widths: PackedFloat32Array, line_colors: PackedColorArray) -> void:
	var base: int = points.size()
	for i in line.size():
		var ahead: Vector2 = line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side: Vector2 = ahead.orthogonal().normalized() * widths[i] * 0.5
		points.append(line[i] + side)
		points.append(line[i] - side)
		colors.append(line_colors[i])
		colors.append(line_colors[i])
	for i in line.size() - 1:
		var k: int = base + i * 2
		indices.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))


func draw(canvas: CanvasItem) -> void:
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


## 같은 모양을 offsets만큼 옮겨 한 가지 색으로 깔고(테두리) 그 위에 본래 모양을 얹어 한 번에 그린다.
## 겹마다 따로 그리면 그래픽 버퍼도 겹마다 새로 만드는데, 웹에서는 그 값이 조각을 그리는 값보다 훨씬 크다.
func draw_outlined(canvas: CanvasItem, rim: Color, offsets: Array[Vector2]) -> void:
	var rims := PackedColorArray()
	rims.resize(offsets.size())
	rims.fill(rim)
	draw_rimmed(canvas, offsets, rims)


## draw_outlined과 같되 옮긴 겹마다 색이 다르다. 빛을 받는 쪽은 밝은 테두리, 반대쪽은 어두운 테두리가 된다.
func draw_rimmed(canvas: CanvasItem, offsets: Array[Vector2], rims: PackedColorArray) -> void:
	if indices.is_empty():
		return
	var layers := PackedVector2Array()
	var tints := PackedColorArray()
	var layer := PackedColorArray()
	layer.resize(points.size())
	for i in offsets.size():
		layers.append_array(Transform2D(0.0, offsets[i]) * points)
		layer.fill(rims[i])
		tints.append_array(layer)
	layers.append_array(points)
	tints.append_array(colors)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _stack(offsets.size() + 1), layers, tints)


func _stack(layers: int) -> PackedInt32Array:
	if _stacked.size() == indices.size() * layers and _stacked_from == indices:
		return _stacked
	_stacked_from = indices.duplicate()
	_stacked = PackedInt32Array()
	for layer in layers:
		var base: int = layer * points.size()
		for i in indices:
			_stacked.append(base + i)
	return _stacked


func copy() -> ShapeBatch:
	var other := ShapeBatch.new()
	other.points = points.duplicate()
	other.colors = colors.duplicate()
	other.indices = indices.duplicate()
	return other


## 다른 묶음을 변환해서 덧붙인다.
func append(other: ShapeBatch, transform: Transform2D) -> void:
	var base: int = points.size()
	points.append_array(transform * other.points)
	colors.append_array(other.colors)
	for i in other.indices:
		indices.append(base + i)
