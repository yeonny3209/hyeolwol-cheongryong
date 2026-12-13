class_name FoliageBatch
extends RefCounted
## 바람에 흔들리는 풀, 고사리, 갈대를 한 번에 그리는 묶음. ShapeBatch와 같지만 꼭짓점마다 "밑동에서 얼마나 높은가"를
## UV.y에 적어 둔다. 셰이더(foliage.gdshader)가 그 높이만큼 끝을 흔들고, 주인공이 지나가면 옆으로 눕힌다.

var points: PackedVector2Array = PackedVector2Array()
var colors: PackedColorArray = PackedColorArray()
var uvs: PackedVector2Array = PackedVector2Array()
var indices: PackedInt32Array = PackedInt32Array()


func clear() -> void:
	points.clear()
	colors.clear()
	uvs.clear()
	indices.clear()


func is_empty() -> bool:
	return indices.is_empty()


## 풀잎 하나: 밑동은 땅에 붙어 있고 끝(높이 height)이 lean만큼 기울어 있다. 굵기 width의 사각형이라 1px 잎도 끊기지 않는다.
func blade(base: Vector2, height: float, lean: float, width: float, root_color: Color, tip_color: Color) -> void:
	var i: int = points.size()
	var half: float = width * 0.5
	points.append_array(PackedVector2Array([base + Vector2(-half, 0.0), base + Vector2(half, 0.0), base + Vector2(lean + half, -height), base + Vector2(lean - half, -height)]))
	uvs.append_array(PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2(0.0, height), Vector2(0.0, height)]))
	colors.append_array(PackedColorArray([root_color, root_color, tip_color, tip_color]))
	indices.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3]))


## 높이 lift에 매달린 작은 덩어리 (꽃, 이삭, 버섯 갓). 잎끝과 함께 흔들린다.
func bud(center: Vector2, radius: float, lift: float, color: Color) -> void:
	var i: int = points.size()
	points.append_array(PackedVector2Array([center + Vector2(-radius, -radius), center + Vector2(radius, -radius), center + Vector2(radius, radius), center + Vector2(-radius, radius)]))
	uvs.append_array(PackedVector2Array([Vector2(0.0, lift), Vector2(0.0, lift), Vector2(0.0, lift), Vector2(0.0, lift)]))
	colors.append_array(PackedColorArray([color, color, color, color]))
	indices.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3]))


## 고사리처럼 한 밑동에서 부채꼴로 퍼지는 잎 몇 장
func tuft(base: Vector2, count: int, height: float, spread: float, root_color: Color, tip_color: Color) -> void:
	for k in count:
		var side: float = (float(k) / maxf(count - 1, 1) - 0.5) * 2.0
		blade(base + Vector2(side * 1.5, 0.0), height * (1.0 - absf(side) * 0.35), side * spread, 1.2, root_color, tip_color)


func draw(canvas: CanvasItem) -> void:
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors, uvs)
