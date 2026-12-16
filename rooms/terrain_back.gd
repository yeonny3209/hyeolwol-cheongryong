@tool
class_name TerrainBack
extends Node2D
## 지형 뒤에 깔리는 구역별 배경 소품. 대나무, 무너진 기둥, 성벽, 바위 기둥, 종유석, 떠다니는 바위.
## 배경 셰이더(먼 산과 하늘)와 앞의 지형 사이를 채워 깊이를 만든다. 한 번 만들어 한 번에 그린다.

const FAR_FADE: float = 0.55
## 마을: 바닥 두께는 방 생성기(tools/world_gen.py GROUND_T)와 같다. 집은 이 선 위에 앉는다.
const VILLAGE_GROUND: float = 40.0
const WINDOW_LIGHT: Color = Color(0.98, 0.74, 0.40)
const THATCH: Color = Color(0.30, 0.25, 0.15)
const CLAY: Color = Color(0.21, 0.17, 0.14)
const TIMBER: Color = Color(0.09, 0.07, 0.06)
const STONE: Color = Color(0.20, 0.20, 0.22)
const PERSIMMON: Color = Color(0.86, 0.42, 0.13)
const LANTERN_RED: Color = Color(0.55, 0.12, 0.08)
## 배경 소품을 먼 곳으로 밀어내는 안개 띠의 수 (아래로 갈수록 짙다). 색과 세기는 구역의 ZoneMood가 정한다.
const MIST_BANDS: int = 8

var terrain: RoomTerrain
var _batch: ShapeBatch = ShapeBatch.new()
## 이번에 그린 불빛 자리 [자리, 반지름, 세기, 일렁임]. 게임 중에는 FxLight로 세워 주변을 실제로 밝힌다.
var _lamps: Array[Array] = []
var _lights: Array[Node] = []


func rebuild(look: TerrainLook) -> void:
	_batch.clear()
	_lamps.clear()
	if terrain == null:
		return
	var size: Vector2 = terrain.room_size()
	var salt: int = terrain.decor_seed
	match look.style:
		1:
			if terrain.theme == &"village":
				_village(size, salt)
			else:
				_bamboo(size, salt, 2)
		2: _temple(size, salt, look)
		3: _fortress(size, salt, look)
		4: _canyon(size, salt, look)
		5: _cave(size, salt, look)
		6: _rift(size, salt, look)
	_mist(size, ZoneMood.of(look.zone))
	_light_lamps(look.zone)
	queue_redraw()


## 그림 속 등롱, 창, 횃불, 수정 자리에 방의 빛을 세운다. 편집기에서는 세우지 않는다(씬에 저장되면 안 된다).
func _light_lamps(zone: int) -> void:
	for light in _lights:
		if is_instance_valid(light):
			light.queue_free()
	_lights.clear()
	if Engine.is_editor_hint():
		return
	var tint: Color = ZoneMood.of(zone).lantern
	for lamp in _lamps:
		_lights.append(FxLight.ambient(self, lamp[0], tint, lamp[1], lamp[2], lamp[3]))


func _lamp(at: Vector2, reach: float, power: float, waver: float) -> void:
	_lamps.append([at, reach, power, waver])


func _draw() -> void:
	_batch.draw(self)


func _n(x: float, y: float, salt: int) -> float:
	return TerrainLook.noise(x, y, salt)


## 대나무 숲: 먼 줄기는 가늘고 흐리게, 가까운 줄기는 마디와 잎을 달아 두 겹으로 세운다.
func _bamboo(size: Vector2, salt: int, layers: int) -> void:
	for depth in layers:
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


## 변방 마을: 초가집과 돌담, 장독대, 감나무, 등롱. 뒤로는 성긴 대숲이 이어진다. 창호지 불빛이 밤 마을을 살린다.
func _village(size: Vector2, salt: int) -> void:
	_bamboo(size, salt, 1)
	var ground: float = size.y - VILLAGE_GROUND
	var x: float = 90.0 + _n(3.0, 1.0, salt) * 60.0
	while x < size.x - 150.0:
		var n: float = _n(x, 31.0, salt)
		var width: float = 120.0 + n * 60.0
		_house(Vector2(x, ground), width, n)
		var gap: float = 80.0 + _n(x, 32.0, salt) * 100.0
		_stone_wall(x + width + 8.0, ground, gap - 16.0, salt)
		if n > 0.5:
			_persimmon(Vector2(x + width + gap * 0.5, ground), salt)
		else:
			_jars(Vector2(x + width + 18.0, ground), salt)
		x += width + gap
	_lanterns(size, ground, salt)


func _house(base: Vector2, width: float, n: float) -> void:
	var height: float = 40.0 + n * 10.0
	var wall_top: float = base.y - height
	_batch.rect(Rect2(base.x + 4.0, base.y - 6.0, width - 8.0, 6.0), STONE)
	_batch.rect(Rect2(base.x + 10.0, wall_top, width - 20.0, height - 6.0), CLAY)
	for post in [base.x + 10.0, base.x + width * 0.5 - 1.0, base.x + width - 13.0]:
		_batch.rect(Rect2(post, wall_top, 3.0, height - 6.0), TIMBER)
	_batch.rect(Rect2(base.x + 10.0, wall_top + 4.0, width - 20.0, 2.0), TIMBER)
	# 창호지 창과 문: 창은 불이 켜져 있다
	var window := Rect2(base.x + 20.0, wall_top + 12.0, 16.0, 14.0)
	_batch.disc(window.get_center(), 20.0, Color(WINDOW_LIGHT, 0.07), 12)
	_lamp(window.get_center(), 64.0, 0.55, 0.08)
	_batch.rect(window, WINDOW_LIGHT.darkened(0.15 + n * 0.25))
	_batch.rect(Rect2(window.position.x + 7.0, window.position.y, 1.0, window.size.y), TIMBER)
	_batch.rect(Rect2(window.position.x, window.position.y + 6.0, window.size.x, 1.0), TIMBER)
	_batch.rect(Rect2(base.x + width * 0.5 + 10.0, wall_top + 10.0, 15.0, height - 16.0), Color(0.13, 0.10, 0.08))
	# 둥근 초가지붕과 새끼줄
	var roof_y: float = wall_top + 2.0
	_batch.convex(PackedVector2Array([Vector2(base.x - 6.0, roof_y), Vector2(base.x + 6.0, roof_y - 16.0), Vector2(base.x + width * 0.28, roof_y - 28.0), Vector2(base.x + width * 0.72, roof_y - 28.0), Vector2(base.x + width - 6.0, roof_y - 16.0), Vector2(base.x + width + 6.0, roof_y)]), THATCH)
	_batch.rect(Rect2(base.x - 6.0, roof_y - 2.0, width + 12.0, 3.0), THATCH.darkened(0.35))
	_batch.rect(Rect2(base.x + width * 0.28, roof_y - 29.0, width * 0.44, 2.0), THATCH.lightened(0.12))
	var rope: float = base.x + 18.0
	while rope < base.x + width - 10.0:
		_batch.limb(Vector2(rope, roof_y - 1.0), Vector2(rope + 8.0, roof_y - 26.0), 1.0, 1.0, THATCH.darkened(0.25))
		rope += 22.0


func _stone_wall(x: float, ground: float, length: float, salt: int) -> void:
	var sx: float = x
	while sx < x + length:
		var n: float = _n(sx, 33.0, salt)
		_batch.disc(Vector2(sx, ground - 5.0), 5.0, STONE.darkened(n * 0.3), 8)
		_batch.disc(Vector2(sx + 4.0, ground - 13.0), 4.5, STONE.lightened(0.05).darkened(n * 0.25), 8)
		sx += 9.0
	_batch.rect(Rect2(x - 3.0, ground - 19.0, length + 6.0, 3.0), THATCH.darkened(0.3))


func _persimmon(base: Vector2, salt: int) -> void:
	var trunk: Color = Color(0.12, 0.08, 0.07)
	_batch.limb(base, base + Vector2(2.0, -46.0), 5.0, 3.0, trunk)
	_batch.limb(base + Vector2(1.0, -30.0), base + Vector2(-16.0, -48.0), 2.5, 1.0, trunk)
	_batch.limb(base + Vector2(2.0, -38.0), base + Vector2(18.0, -54.0), 2.5, 1.0, trunk)
	var leaf: Color = Color(0.10, 0.16, 0.11)
	for c in [Vector2(-14.0, -52.0), Vector2(4.0, -60.0), Vector2(18.0, -54.0)]:
		_batch.disc(base + c, 15.0, leaf, 10)
	for k in 7:
		var at: Vector2 = base + Vector2(-22.0 + _n(float(k), base.x, salt) * 44.0, -66.0 + _n(base.x, float(k), salt) * 22.0)
		_batch.disc(at, 2.0, PERSIMMON.darkened(0.15), 6)


func _jars(base: Vector2, salt: int) -> void:
	_batch.rect(Rect2(base.x - 4.0, base.y - 4.0, 46.0, 4.0), STONE)
	var glaze: Color = Color(0.15, 0.10, 0.08)
	for k in 3:
		var r: float = 6.0 + _n(base.x, float(k), salt) * 3.0
		var at := Vector2(base.x + 6.0 + k * 14.0, base.y - 4.0 - r)
		_batch.disc(at, r, glaze, 10)
		_batch.rect(Rect2(at.x - r * 0.5, at.y - r - 2.0, r, 3.0), glaze.darkened(0.3))
		_batch.rect(Rect2(at.x - r * 0.4, at.y - r * 0.5, 2.0, 2.0), glaze.lightened(0.25))


func _lanterns(size: Vector2, ground: float, salt: int) -> void:
	var x: float = 200.0 + _n(5.0, 34.0, salt) * 80.0
	while x < size.x - 60.0:
		_batch.rect(Rect2(x, ground - 62.0, 2.0, 62.0), TIMBER)
		_batch.rect(Rect2(x - 6.0, ground - 62.0, 14.0, 2.0), TIMBER)
		_batch.disc(Vector2(x + 1.0, ground - 52.0), 22.0, Color(WINDOW_LIGHT, 0.06), 12)
		_batch.rect(Rect2(x - 4.0, ground - 59.0, 10.0, 13.0), LANTERN_RED)
		_batch.rect(Rect2(x - 2.0, ground - 56.0, 6.0, 7.0), WINDOW_LIGHT.darkened(0.1))
		_lamp(Vector2(x + 1.0, ground - 52.0), 92.0, 0.9, 0.22)
		x += 300.0 + _n(x, 35.0, salt) * 160.0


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
		_batch.disc(Vector2(lx, drop + 6.0), 16.0, Color(0.95, 0.55, 0.25, 0.06), 12)
		_lamp(Vector2(lx, drop + 6.0), 84.0, 0.85, 0.2)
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
		_torches(x, width, top, size, salt)
		x += width + 60.0 + n * 120.0


## 성벽에 박힌 횃불. 눈 오는 낮에도 벽 그늘을 따뜻하게 밝힌다.
func _torches(x: float, width: float, top: float, size: Vector2, salt: int) -> void:
	var y: float = top + 72.0
	if y > size.y - 50.0:
		return
	var tx: float = x + 50.0 + _n(x, 14.0, salt) * 40.0
	while tx < x + width - 30.0:
		_batch.rect(Rect2(tx - 1.0, y, 2.0, 9.0), TIMBER)
		_batch.rect(Rect2(tx - 3.0, y - 2.0, 6.0, 3.0), Color(0.16, 0.12, 0.10))
		_batch.disc(Vector2(tx, y - 4.0), 18.0, Color(1.0, 0.6, 0.3, 0.07), 12)
		_batch.convex(PackedVector2Array([Vector2(tx - 3.0, y - 2.0), Vector2(tx, y - 10.0), Vector2(tx + 3.0, y - 2.0)]), Color(1.0, 0.52, 0.18))
		_batch.disc(Vector2(tx, y - 4.0), 1.5, Color(1.0, 0.9, 0.55), 6)
		_lamp(Vector2(tx, y - 5.0), 96.0, 1.0, 0.3)
		tx += 170.0 + _n(tx, 15.0, salt) * 90.0


## 안개 협곡: 안개에 흐려진 바위 기둥과 꼭대기의 굽은 소나무, 기둥 사이의 깃발 줄
func _canyon(size: Vector2, salt: int, look: TerrainLook) -> void:
	# 하늘 셰이더가 먼 기둥을 이미 그리므로, 여기 기둥은 하늘빛에 가까운 실루엣으로 좁게 세워 앞 발판과 헷갈리지 않게 한다
	var rock: Color = ZoneMood.of(look.zone).mid_ink.lerp(look.body_top, 0.2)
	var tops: Array[Vector2] = []
	var x: float = _n(2.0, 2.0, salt) * 50.0
	while x < size.x:
		var n: float = _n(x, 4.0, salt)
		var width: float = 26.0 + n * 40.0
		var top: float = 60.0 + n * 160.0
		_batch.convex(PackedVector2Array([Vector2(x + 6.0, top), Vector2(x + width - 4.0, top + 4.0), Vector2(x + width, size.y), Vector2(x, size.y)]), rock)
		_batch.rect(Rect2(x + 6.0, top, width - 10.0, 1.0), rock.lightened(0.05))
		# 해가 왼쪽 위에 있어 오른쪽 반이 그늘진다. 가로 금은 쌓인 지층이다.
		_batch.convex(PackedVector2Array([Vector2(x + width * 0.6, top + 2.0), Vector2(x + width - 4.0, top + 4.0), Vector2(x + width, size.y), Vector2(x + width * 0.62, size.y)]), rock.darkened(0.2))
		if n > 0.55:
			var at := Vector2(x + width * 0.5, top)
			_batch.limb(at, at + Vector2(10.0, -18.0), 3.0, 1.5, Color(0.12, 0.10, 0.10))
			_batch.convex(PackedVector2Array([at + Vector2(-6.0, -16.0), at + Vector2(24.0, -22.0), at + Vector2(20.0, -14.0)]), Color(0.14, 0.18, 0.14))
		tops.append(Vector2(x + width * 0.5, top + 10.0))
		x += width + 90.0 + n * 140.0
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


## 수묵화처럼 배경 소품의 아랫도리가 안개에 잠기게 한다
func _mist(size: Vector2, mood: ZoneMood) -> void:
	if mood.back_mist_alpha <= 0.0:
		return
	var from: float = size.y * mood.back_mist_from
	var band: float = (size.y - from) / MIST_BANDS
	for i in MIST_BANDS:
		var alpha: float = mood.back_mist_alpha * float(i + 1) / MIST_BANDS
		_batch.rect(Rect2(0.0, from + band * i, size.x, band + 1.0), Color(mood.mist, alpha))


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
			_lamp(base + Vector2(6.0, -10.0), 70.0, 0.75, 0.1)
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
		if n > 0.62:
			# 갈라진 틈으로 붉은 빛이 새는 바위
			_batch.limb(at + Vector2(-r * 0.5, r * 0.1), at + Vector2(r * 0.4, r * 0.4), 1.5, 0.5, look.accent)
			_batch.disc(at, r * 1.4, Color(look.accent, 0.05), 10)
			_lamp(at, 60.0 + r * 2.0, 0.7, 0.25)
		x += 90.0 + n * 150.0
