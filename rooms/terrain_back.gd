@tool
class_name TerrainBack
extends Node2D
## 지형 뒤에 깔리는 구역별 배경 소품. 대나무, 무너진 기둥, 성벽, 바위 기둥, 종유석, 떠다니는 바위.
## 배경 셰이더(먼 산과 하늘)와 앞의 지형 사이를 채워 깊이를 만든다. 한 번 만들어 한 번에 그린다.

const FAR_FADE: float = 0.55

var terrain: RoomTerrain
var _batch: ShapeBatch = ShapeBatch.new()


func rebuild(look: TerrainLook) -> void:
	_batch.clear()
	if terrain == null:
		return
	var size: Vector2 = terrain.room_size()
	var salt: int = terrain.decor_seed
	match look.zone:
		1: _bamboo(size, salt)
		2: _temple(size, salt, look)
		3: _fortress(size, salt, look)
		4: _canyon(size, salt, look)
		5: _cave(size, salt, look)
		6: _rift(size, salt, look)
	queue_redraw()


func _draw() -> void:
	_batch.draw(self)


func _n(x: float, y: float, salt: int) -> float:
	return TerrainLook.noise(x, y, salt)


## 대나무 숲: 먼 줄기는 가늘고 흐리게, 가까운 줄기는 마디와 잎을 달아 두 겹으로 세운다.
func _bamboo(size: Vector2, salt: int) -> void:
	for depth in 2:
		var tint: Color = Color(0.07, 0.13, 0.12) if depth == 0 else Color(0.10, 0.19, 0.15)
		var leaf: Color = Color(0.09, 0.17, 0.13) if depth == 0 else Color(0.13, 0.25, 0.17)
		var width: float = 2.0 if depth == 0 else 4.0
		var x: float = _n(0.0, depth, salt) * 30.0
		while x < size.x:
			var n: float = _n(x, depth, salt)
			var top: float = n * 70.0 - 20.0
			_batch.rect(Rect2(x, top, width, size.y - top), tint)
			if depth == 1:
				_batch.rect(Rect2(x, top, 1.0, size.y - top), tint.lightened(0.12))
				var y: float = top + 14.0 + n * 10.0
				while y < size.y:
					_batch.rect(Rect2(x - 1.0, y, width + 2.0, 1.0), tint.darkened(0.3))
					if _n(x, y, salt) < 0.35:
						var side: float = 1.0 if _n(y, x, salt) < 0.5 else -1.0
						_batch.limb(Vector2(x + width * 0.5, y), Vector2(x + width * 0.5 + side * 13.0, y - 5.0), 2.4, 0.4, leaf)
					y += 22.0 + n * 8.0
			x += (16.0 if depth == 0 else 26.0) + n * 34.0


## 폐허 사원: 부서진 기둥과 늘어진 등롱
func _temple(size: Vector2, salt: int, look: TerrainLook) -> void:
	var stone: Color = look.body_top.darkened(0.55)
	var x: float = 40.0 + _n(1.0, 2.0, salt) * 80.0
	while x < size.x - 20.0:
		var n: float = _n(x, 3.0, salt)
		var top: float = size.y - 140.0 - n * 150.0
		_batch.rect(Rect2(x, top, 22.0, size.y - top), stone)
		_batch.rect(Rect2(x + 3.0, top, 2.0, size.y - top), stone.lightened(0.08))
		_batch.rect(Rect2(x - 4.0, top + 6.0, 30.0, 6.0), stone.darkened(0.1))
		# 부러진 꼭대기
		_batch.convex(PackedVector2Array([Vector2(x, top), Vector2(x + 8.0, top - 6.0 - n * 10.0), Vector2(x + 15.0, top - 2.0), Vector2(x + 22.0, top - 9.0), Vector2(x + 22.0, top)]), stone)
		x += 170.0 + n * 140.0
	var lx: float = 120.0 + _n(4.0, 5.0, salt) * 100.0
	while lx < size.x - 20.0:
		var drop: float = 30.0 + _n(lx, 6.0, salt) * 70.0
		_batch.rect(Rect2(lx, 0.0, 1.0, drop), Color(0.10, 0.08, 0.10))
		_batch.rect(Rect2(lx - 4.0, drop, 9.0, 12.0), Color(0.35, 0.10, 0.08))
		_batch.rect(Rect2(lx - 2.0, drop + 3.0, 5.0, 6.0), Color(0.75, 0.42, 0.18))
		lx += 260.0 + _n(lx, 7.0, salt) * 200.0


## 산중 요새: 군데군데 끊긴 뒷벽, 활 쏘는 창, 붉은 깃발
func _fortress(size: Vector2, salt: int, look: TerrainLook) -> void:
	var wall: Color = look.body_top.darkened(0.62)
	var x: float = _n(8.0, 1.0, salt) * 60.0
	while x < size.x:
		var n: float = _n(x, 9.0, salt)
		var width: float = 180.0 + n * 220.0
		var top: float = 30.0 + n * 90.0
		_batch.rect(Rect2(x, top, width, size.y - top), wall)
		var y: float = top + 16.0
		while y < size.y:
			_batch.rect(Rect2(x, y, width, 1.0), wall.darkened(0.25))
			y += 16.0
		var cren: float = x
		while cren < x + width - 10.0:
			_batch.rect(Rect2(cren, top - 8.0, 10.0, 8.0), wall)
			cren += 18.0
		var slit: float = x + 40.0
		while slit < x + width - 30.0:
			_batch.rect(Rect2(slit, top + 40.0, 4.0, 18.0), Color(0.02, 0.02, 0.04))
			slit += 70.0
		if n > 0.4:
			var fx: float = x + width * 0.5
			_batch.rect(Rect2(fx - 9.0, top + 12.0, 18.0, 46.0), Color(0.42, 0.07, 0.08))
			_batch.convex(PackedVector2Array([Vector2(fx - 9.0, top + 58.0), Vector2(fx, top + 66.0), Vector2(fx + 9.0, top + 58.0)]), Color(0.42, 0.07, 0.08))
			_batch.disc(Vector2(fx, top + 30.0), 4.0, Color(0.80, 0.62, 0.30), 8)
		x += width + 60.0 + n * 120.0


## 안개 협곡: 안개에 흐려진 바위 기둥과 꼭대기의 굽은 소나무, 기둥 사이의 깃발 줄
func _canyon(size: Vector2, salt: int, look: TerrainLook) -> void:
	var rock: Color = look.body_top.lerp(Color(0.55, 0.52, 0.56), FAR_FADE).darkened(0.5)
	var tops: Array[Vector2] = []
	var x: float = _n(2.0, 2.0, salt) * 50.0
	while x < size.x:
		var n: float = _n(x, 4.0, salt)
		var width: float = 50.0 + n * 90.0
		var top: float = 60.0 + n * 160.0
		_batch.convex(PackedVector2Array([Vector2(x + 6.0, top), Vector2(x + width - 4.0, top + 4.0), Vector2(x + width, size.y), Vector2(x, size.y)]), rock)
		_batch.rect(Rect2(x + 6.0, top, width - 10.0, 2.0), rock.lightened(0.15))
		# 해가 왼쪽 위에 있어 오른쪽 반이 그늘진다. 가로 금은 쌓인 지층이다.
		_batch.convex(PackedVector2Array([Vector2(x + width * 0.6, top + 2.0), Vector2(x + width - 4.0, top + 4.0), Vector2(x + width, size.y), Vector2(x + width * 0.62, size.y)]), rock.darkened(0.3))
		var layer_y: float = top + 14.0
		while layer_y < size.y:
			_batch.rect(Rect2(x + 4.0, layer_y, width - 6.0, 1.0), rock.darkened(0.18))
			layer_y += 12.0 + _n(x, layer_y, salt) * 14.0
		if n > 0.55:
			var at := Vector2(x + width * 0.5, top)
			_batch.limb(at, at + Vector2(10.0, -18.0), 3.0, 1.5, Color(0.12, 0.10, 0.10))
			_batch.convex(PackedVector2Array([at + Vector2(-6.0, -16.0), at + Vector2(24.0, -22.0), at + Vector2(20.0, -14.0)]), Color(0.14, 0.18, 0.14))
		tops.append(Vector2(x + width * 0.5, top + 10.0))
		x += width + 40.0 + n * 90.0
	for i in tops.size() - 1:
		if _n(tops[i].x, 5.0, salt) < 0.5:
			continue
		var from: Vector2 = tops[i]
		var to: Vector2 = tops[i + 1]
		var steps: int = 8
		for s in steps:
			var a: Vector2 = from.lerp(to, float(s) / steps) + Vector2(0.0, sin(float(s) / steps * PI) * 14.0)
			var colors: Array[Color] = [Color(0.6, 0.15, 0.12), Color(0.85, 0.75, 0.3), Color(0.2, 0.35, 0.6), Color(0.85, 0.85, 0.8)]
			_batch.rect(Rect2(a.x, a.y, 4.0, 6.0), colors[s % colors.size()].darkened(0.45))


## 지하 수맥: 천장의 종유석, 바닥의 석순, 빛나는 수정
func _cave(size: Vector2, salt: int, look: TerrainLook) -> void:
	var rock: Color = look.body_top.darkened(0.5)
	var x: float = 0.0
	while x < size.x:
		var n: float = _n(x, 12.0, salt)
		var w: float = 8.0 + n * 18.0
		_batch.convex(PackedVector2Array([Vector2(x, -2.0), Vector2(x + w, -2.0), Vector2(x + w * 0.5, 20.0 + n * 80.0)]), rock)
		x += w + 10.0 + n * 40.0
	var gx: float = 30.0
	while gx < size.x:
		var n: float = _n(gx, 13.0, salt)
		if n < 0.45:
			var base := Vector2(gx, size.y - 30.0 - n * 120.0)
			for k in 3:
				var tip: Vector2 = base + Vector2(-6.0 + k * 6.0, -10.0 - k % 2 * 8.0 - n * 10.0)
				_batch.convex(PackedVector2Array([base + Vector2(-3.0 + k * 6.0, 0.0), tip, base + Vector2(3.0 + k * 6.0, 0.0)]), look.accent.darkened(0.55 + k * 0.08))
			_batch.disc(base + Vector2(6.0, -8.0), 9.0, Color(look.accent, 0.06), 10)
		gx += 70.0 + n * 110.0


## 최종 구역: 갈라진 하늘 아래 떠 있는 바위 조각들
func _rift(size: Vector2, salt: int, look: TerrainLook) -> void:
	var x: float = 30.0
	while x < size.x:
		var n: float = _n(x, 21.0, salt)
		var at := Vector2(x, 40.0 + n * (size.y - 140.0))
		var r: float = 8.0 + n * 18.0
		_batch.convex(PackedVector2Array([at + Vector2(-r, 0.0), at + Vector2(-r * 0.4, -r * 0.6), at + Vector2(r * 0.7, -r * 0.5), at + Vector2(r, 0.0), at + Vector2(r * 0.2, r * 1.3)]), Color(0.08, 0.05, 0.08))
		_batch.rect(Rect2(at.x - r * 0.4, at.y - r * 0.6, r * 1.1, 1.0), look.accent.darkened(0.5))
		x += 90.0 + n * 150.0
