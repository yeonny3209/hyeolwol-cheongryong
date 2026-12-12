class_name ContrastVeil
extends Node2D
## 색 대비 설정 (GDD 13장 접근성): 켜면 배경(하늘과 먼 풍경)을 어둡게 덮어 발판, 적, 공격이 또렷하게 보이게 한다.
## 먼 풍경(TerrainBack, z -3)과 지형(z 0) 사이에 놓인다.

const Z: int = -2
const ALPHA: float = 0.55
const MARGIN: float = 400.0

var area: Rect2 = Rect2()


func _ready() -> void:
	z_index = Z
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Settings.contrast
	queue_redraw()


func _draw() -> void:
	draw_rect(area.grow(MARGIN), Color(0.0, 0.0, 0.0, ALPHA))
