class_name TerrainLook
extends RefCounted
## 구역마다 다른 지형의 빛깔과 무늬. RoomTerrain이 사각형마다 불러 ShapeBatch에 조각을 쌓는다.
## 그림 에셋이 생기기 전까지 코드로 그리는 임시 그림이다. 무늬는 위치로 정해지는 값을 써서 다시 그려도 바뀌지 않는다.
## 0 설송암, 1 풍령촌과 낙엽 고개, 2 월죽림, 3 경호 수몰 사원, 4 적월성, 5 천수문 옛터, 6 천문 (GDD 3.2)
## 구역마다 빛깔(_palette)과 그림 갈래(_styles)를 고른다. 그림 갈래는 대숲, 사원, 성채, 벼랑, 동굴, 갈라진 하늘 가운데서 섞는다.

enum Pattern { STONE, EARTH, BRICK, MASONRY, STRATA, CAVE, OBSIDIAN }

const BANDS: Array[float] = [3.0, 7.0, 13.0, 22.0, 36.0]
## 무늬는 표면에서 이 깊이까지만 촘촘하게 그린다. 더 깊은 곳은 어둡게 깔고 드문드문 찍는다.
const DETAIL_DEPTH: float = 72.0
const CELL: float = 16.0
## 드러난 가장자리를 두르는 먹 선. 밝은 하늘(눈, 안개) 앞에서도 땅의 윤곽이 또렷하다.
const INK: Color = Color(0.035, 0.03, 0.045)

static var _cache: Dictionary = {}

var zone: int = 0
## 그림 갈래 (_styles 참고)
var style: int = 0
var top_style: int = 0
var under_style: int = 0
var platform_style: int = 0
var jar: int = 1
## 발밑에서 이는 먼지의 빛깔
var dust: Color = Color(0, 0, 0, 0)
var pattern: Pattern = Pattern.STONE
var body_top: Color
var body_deep: Color
var seam: Color
var speck: Color
var rim: Color
var cover: Color
var cover_dark: Color
var accent: Color
var plank: Color
var plank_lit: Color
var plank_dark: Color
var screen: Color
var screen_frame: Color


static func of(zone_id: int) -> TerrainLook:
	if not _cache.has(zone_id):
		_cache[zone_id] = _make(zone_id)
	return _cache[zone_id]


static func _make(zone_id: int) -> TerrainLook:
	var look := TerrainLook.new()
	look.zone = zone_id
	match zone_id:
		0:
			# 설송암: 늦가을 새벽 산길. 흙과 붉게 물든 풀
			look._palette(Pattern.EARTH, Color(0.28, 0.22, 0.18), Color(0.07, 0.06, 0.07), Color(0.14, 0.10, 0.09), Color(0.40, 0.32, 0.26), Color(0.60, 0.46, 0.30), Color(0.86, 0.46, 0.20), Color(0.52, 0.22, 0.12), Color(0.98, 0.78, 0.42))
			look._wood(Color(0.52, 0.38, 0.24), Color(0.70, 0.54, 0.34), Color(0.26, 0.18, 0.11), Color(0.86, 0.78, 0.62, 0.82), Color(0.36, 0.24, 0.14))
			look._styles(1, 1, 0, 1, 1)
		1:
			# 풍령촌과 낙엽 고개: 주홍 단풍과 나무 발판
			look._palette(Pattern.EARTH, Color(0.30, 0.22, 0.17), Color(0.08, 0.06, 0.06), Color(0.15, 0.10, 0.08), Color(0.42, 0.32, 0.24), Color(0.66, 0.44, 0.26), Color(0.92, 0.40, 0.16), Color(0.56, 0.18, 0.10), Color(1.0, 0.74, 0.36))
			look._wood(Color(0.56, 0.34, 0.20), Color(0.74, 0.50, 0.30), Color(0.28, 0.16, 0.10), Color(0.92, 0.82, 0.64, 0.82), Color(0.42, 0.20, 0.12))
			look._styles(1, 1, 0, 3, 1)
		2:
			# 월죽림: 밤 대숲. 푸른 안개에 젖은 흙과 대나무 발판
			look._palette(Pattern.EARTH, Color(0.18, 0.22, 0.26), Color(0.03, 0.05, 0.07), Color(0.08, 0.11, 0.13), Color(0.26, 0.32, 0.36), Color(0.36, 0.48, 0.56), Color(0.26, 0.46, 0.40), Color(0.12, 0.24, 0.22), Color(0.70, 0.86, 1.0))
			look._wood(Color(0.30, 0.46, 0.36), Color(0.46, 0.64, 0.50), Color(0.14, 0.22, 0.18), Color(0.50, 0.62, 0.70, 0.80), Color(0.18, 0.26, 0.30))
			look._styles(1, 1, 0, 1, 1)
		3:
			# 경호 수몰 사원: 물에 잠긴 벽돌, 이끼, 물방울 맺힌 천장
			look._palette(Pattern.BRICK, Color(0.26, 0.32, 0.34), Color(0.05, 0.07, 0.08), Color(0.10, 0.13, 0.14), Color(0.36, 0.44, 0.46), Color(0.44, 0.56, 0.56), Color(0.30, 0.56, 0.46), Color(0.14, 0.30, 0.26), Color(0.45, 0.95, 0.90))
			look._wood(Color(0.36, 0.44, 0.46), Color(0.52, 0.64, 0.66), Color(0.16, 0.20, 0.22), Color(0.80, 0.88, 0.84, 0.80), Color(0.26, 0.34, 0.32))
			look._styles(2, 2, 5, 2, 2)
		4:
			# 적월성: 노을에 붉게 물든 성벽 돌, 마른 풀, 나무 비계
			look._palette(Pattern.MASONRY, Color(0.36, 0.24, 0.22), Color(0.08, 0.05, 0.05), Color(0.16, 0.10, 0.10), Color(0.48, 0.34, 0.30), Color(0.64, 0.44, 0.38), Color(0.62, 0.40, 0.26), Color(0.38, 0.20, 0.14), Color(1.0, 0.42, 0.22))
			look._wood(Color(0.46, 0.30, 0.20), Color(0.64, 0.42, 0.28), Color(0.24, 0.14, 0.10), Color(0.58, 0.30, 0.22, 0.85), Color(0.30, 0.14, 0.10))
			look._styles(3, 4, 0, 3, 3)
		5:
			# 천수문 옛터: 눈 덮인 먹빛 벼랑과 출렁다리. 거의 흑백이다
			look._palette(Pattern.STRATA, Color(0.30, 0.30, 0.31), Color(0.07, 0.07, 0.08), Color(0.12, 0.12, 0.13), Color(0.42, 0.42, 0.42), Color(0.62, 0.62, 0.64), Color(0.92, 0.94, 0.98), Color(0.66, 0.70, 0.78), Color(0.80, 0.86, 0.92))
			look._wood(Color(0.40, 0.36, 0.32), Color(0.56, 0.52, 0.46), Color(0.20, 0.18, 0.16), Color(0.60, 0.58, 0.54, 0.80), Color(0.30, 0.28, 0.26))
			look._styles(4, 3, 3, 4, 4)
			look.dust = Color(0.92, 0.95, 1.0, 0.55)
		6:
			# 천문: 금빛 하늘 앞에서 묻히지 않게 몸은 따뜻한 잿빛, 가장자리는 금빛으로 그린다
			look._palette(Pattern.OBSIDIAN, Color(0.42, 0.36, 0.32), Color(0.12, 0.10, 0.10), Color(0.22, 0.18, 0.16), Color(0.58, 0.50, 0.40), Color(0.98, 0.84, 0.50), Color(0.96, 0.88, 0.62), Color(0.64, 0.54, 0.34), Color(1.0, 0.80, 0.30))
			look._wood(Color(0.70, 0.56, 0.30), Color(0.98, 0.84, 0.50), Color(0.30, 0.22, 0.12), Color(1.0, 0.86, 0.50, 0.70), Color(0.50, 0.36, 0.14))
			look._styles(6, 6, 6, 6, 2)
		_:
			look._palette(Pattern.STONE, Color(0.24, 0.23, 0.31), Color(0.08, 0.08, 0.12), Color(0.10, 0.10, 0.14), Color(0.30, 0.29, 0.38), Color(0.36, 0.35, 0.45), Color(0.32, 0.36, 0.40), Color(0.20, 0.22, 0.28), Color(0.9, 0.8, 0.6))
			look._wood(Color(0.30, 0.38, 0.36), Color(0.42, 0.55, 0.50), Color(0.15, 0.19, 0.18), Color(0.50, 0.55, 0.60, 0.8), Color(0.25, 0.28, 0.32))
			look._styles(0, 0, 0, 0, 1)
	if look.dust.a <= 0.0:
		look.dust = Color(look.speck.lightened(0.35), 0.4)
	if zone_id == 3:
		look.dust = Color(0.55, 0.85, 0.95, 0.35)
	return look


## 그림 갈래: 몸통과 배경 소품(1 대숲, 2 사원, 3 성채, 4 벼랑, 5 동굴, 6 갈라진 하늘), 윗면 덮개, 천장 아래,
## 얇은 발판(1 대나무, 2 석판, 3 비계, 4 출렁다리, 5 수정, 6 떠 있는 파편), 항아리 모양
func _styles(body: int, top: int, under: int, platform: int, jar_style: int) -> void:
	style = body
	top_style = top
	under_style = under
	platform_style = platform
	jar = jar_style


func _palette(new_pattern: Pattern, top: Color, deep: Color, new_seam: Color, new_speck: Color, new_rim: Color, new_cover: Color, new_cover_dark: Color, new_accent: Color) -> void:
	pattern = new_pattern
	body_top = top
	body_deep = deep
	seam = new_seam
	speck = new_speck
	rim = new_rim
	cover = new_cover
	cover_dark = new_cover_dark
	accent = new_accent


func _wood(new_plank: Color, lit: Color, dark: Color, new_screen: Color, frame: Color) -> void:
	plank = new_plank
	plank_lit = lit
	plank_dark = dark
	screen = new_screen
	screen_frame = frame


## 위치로 정해지는 0~1 값
static func noise(x: float, y: float, salt: int) -> float:
	var h: int = (int(floor(x)) * 73856093) ^ (int(floor(y)) * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0


# --- 땅 덩어리 ---

## 위에서 빛을 받아 깊을수록 어두워지는 몸통과 구역별 무늬
func paint_body(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	var top: float = area.position.y
	batch.rect(area, body_deep)
	var previous: float = 0.0
	for i in BANDS.size():
		var depth: float = BANDS[i]
		var band := Rect2(area.position.x, top + previous, area.size.x, minf(depth, area.size.y) - previous)
		if band.size.y > 0.0:
			batch.rect(band, body_top.lerp(body_deep, float(i) / BANDS.size()))
		previous = minf(depth, area.size.y)
	match pattern:
		Pattern.EARTH: _earth(batch, area, salt)
		Pattern.BRICK: _bricks(batch, area, salt, Vector2(24, 12))
		Pattern.MASONRY: _bricks(batch, area, salt, Vector2(32, 16))
		Pattern.STRATA: _strata(batch, area, salt)
		Pattern.CAVE: _cave(batch, area, salt)
		Pattern.OBSIDIAN: _obsidian(batch, area, salt)
		_: _bricks(batch, area, salt, Vector2(32, 16))


func _cells(area: Rect2, step: Vector2) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var limit: float = area.position.y + minf(area.size.y, DETAIL_DEPTH)
	var y: float = area.position.y
	while y < area.end.y:
		var x: float = area.position.x
		while x < area.end.x:
			if y < limit or noise(x, y, 7) < 0.18:
				found.append(Vector2(x, y))
			x += step.x
		y += step.y
	return found


func _depth_color(base: Color, area: Rect2, y: float) -> Color:
	return base.lerp(body_deep, clampf((y - area.position.y) / DETAIL_DEPTH, 0.0, 1.0) * 0.7)


## 흙: 자갈과 뿌리
func _earth(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	for at in _cells(area, Vector2(CELL, CELL)):
		var n: float = noise(at.x, at.y, salt)
		if n < 0.45:
			var spot := Vector2(at.x + n * 14.0, at.y + 4.0 + noise(at.y, at.x, salt) * 9.0)
			if spot.x + 3.0 < area.end.x and spot.y + 2.0 < area.end.y:
				batch.rect(Rect2(spot, Vector2(2.0 + floor(n * 4.0), 1.0 + floor(n * 2.5))), _depth_color(speck if n < 0.25 else seam, area, spot.y))
	var x: float = area.position.x + 5.0
	while x < area.end.x - 2.0:
		var n: float = noise(x, area.position.y, salt + 3)
		if n < 0.3:
			var length: float = minf(4.0 + n * 30.0, area.size.y - 3.0)
			batch.limb(Vector2(x, area.position.y + 3.0), Vector2(x + (n - 0.15) * 20.0, area.position.y + 3.0 + length), 1.2, 0.5, seam)
		x += 11.0
	_pebbles(batch, area, salt)
	_cun(batch, area, salt, seam.darkened(0.2), 0.12, 7.0)


## 흙에 박힌 둥근 돌. 위쪽에 빛 한 줄을 얹어 도드라져 보이게 한다.
func _pebbles(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	for at in _cells(area, Vector2(CELL * 1.25, CELL)):
		var n: float = noise(at.x + 5.0, at.y, salt + 33)
		if n >= 0.16:
			continue
		var r: float = 1.5 + n * 12.0
		var c: Vector2 = at + Vector2(5.0 + n * 20.0, 5.0 + noise(at.y, at.x + 5.0, salt) * 6.0)
		if c.x - r < area.position.x + 2.0 or c.x + r > area.end.x - 2.0 or c.y - r < area.position.y + 4.0 or c.y + r > area.end.y - 2.0:
			continue
		batch.disc(c, r, _depth_color(speck.darkened(0.15), area, c.y), 8)
		batch.rect(Rect2(c + Vector2(-r * 0.5, -r * 0.7), Vector2(maxf(r * 0.7, 1.0), 1.0)), _depth_color(speck.lightened(0.2), area, c.y))


## 준법(皴法): 바위의 결을 붓으로 비스듬히 찍은 짧은 획. 두세 획이 나란히 모여 수묵화의 바위처럼 보인다.
func _cun(batch: ShapeBatch, area: Rect2, salt: int, color: Color, chance: float, length: float) -> void:
	var inside: Rect2 = area.grow(-2.0)
	for at in _cells(area, Vector2(CELL * 1.5, CELL * 1.25)):
		var n: float = noise(at.x, at.y, salt + 31)
		if n >= chance:
			continue
		var dir: Vector2 = Vector2.from_angle(PI * 0.5 + 0.55 + noise(at.y, at.x, salt) * 0.4)
		for k in 3:
			var from: Vector2 = at + Vector2(6.0 + k * 3.0, 3.0 + k * 1.5)
			var to: Vector2 = from + dir * length * (1.0 - k * 0.2)
			if inside.has_point(from) and inside.has_point(to):
				batch.limb(from, to, 1.6, 0.4, _depth_color(color, area, from.y))


## 벽돌과 석재: 엇갈려 쌓은 돌과 줄눈. 돌마다 빛깔이 조금씩 다르다.
func _bricks(batch: ShapeBatch, area: Rect2, salt: int, brick: Vector2) -> void:
	var row: int = 0
	var y: float = area.position.y + 3.0
	var limit: float = area.position.y + minf(area.size.y, DETAIL_DEPTH * 1.5)
	while y < minf(area.end.y, limit):
		var shift: float = brick.x * 0.5 if row % 2 == 1 else 0.0
		var x: float = area.position.x - shift
		while x < area.end.x:
			var from: float = maxf(x, area.position.x)
			var to: float = minf(x + brick.x - 1.0, area.end.x)
			var bottom: float = minf(y + brick.y - 1.0, area.end.y)
			if to - from > 1.0 and bottom - y > 1.0:
				var n: float = noise(x, y, salt)
				var face: Color = _depth_color(body_top.lerp(speck, n * 0.5).darkened(0.1 + n * 0.15), area, y)
				if pattern == Pattern.BRICK and n < 0.045 and y > area.position.y + 6.0:
					# 빠져나간 벽돌 자리: 안쪽이 어둡게 파였다
					batch.rect(Rect2(from, y, to - from, bottom - y), INK.lerp(body_deep, 0.5))
					x += brick.x
					continue
				batch.rect(Rect2(from, y, to - from, bottom - y), face)
				batch.rect(Rect2(from, y, to - from, 1.0), face.lightened(0.12))
				if n > 0.86 and to - from > 8.0:
					batch.limb(Vector2(from + 3.0, y + 2.0), Vector2(from + 8.0, bottom - 1.0), 1.0, 0.6, seam)
				if pattern == Pattern.BRICK and n > 0.6 and n < 0.68 and y < area.position.y + 30.0:
					# 위쪽 벽돌에 낀 이끼
					batch.disc(Vector2(from + (to - from) * 0.5, y + 2.0), 2.5 + (n - 0.6) * 40.0, cover_dark.darkened(0.1), 7)
			x += brick.x
		y += brick.y
		row += 1


## 지층: 굵기가 다른 가로 띠가 번갈아 쌓인 절벽
func _strata(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	var y: float = area.position.y + 4.0
	var i: int = 0
	while y < area.end.y:
		var thick: float = 5.0 + noise(float(i), area.position.x, salt) * 10.0
		var tint: Color = speck if i % 2 == 0 else seam
		var x: float = area.position.x
		while x < area.end.x:
			var wobble: float = floor(noise(x, y, salt) * 3.0) - 1.0
			var w: float = minf(12.0, area.end.x - x)
			var h: float = minf(2.0, area.end.y - (y + wobble))
			if h > 0.0:
				batch.rect(Rect2(x, y + wobble, w, h), _depth_color(tint, area, y))
			x += 12.0
		y += thick
		i += 1
	_cun(batch, area, salt, INK.lerp(seam, 0.4), 0.3, 10.0)


## 동굴 암반: 덩어리진 어둠과 표면 가까이의 푸른 반짝임
func _cave(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	for at in _cells(area, Vector2(CELL * 1.5, CELL)):
		var n: float = noise(at.x, at.y, salt)
		var center := Vector2(at.x + n * 20.0, at.y + 6.0 + n * 6.0)
		if center.x + 4.0 < area.end.x and center.y + 4.0 < area.end.y and n < 0.55:
			batch.disc(center, 2.0 + n * 5.0, _depth_color(seam, area, center.y), 6)
		if n > 0.9 and at.y - area.position.y < 24.0:
			batch.rect(Rect2(at.x + 4.0, at.y + 3.0, 1.0, 1.0), accent)
		elif n > 0.62 and n < 0.66:
			# 바위 속을 흐르는 푸른 물줄기
			var vein_to: Vector2 = (center + Vector2(8.0 + n * 10.0, 5.0)).clamp(area.position + Vector2.ONE * 2.0, area.end - Vector2.ONE * 2.0)
			batch.limb(center, vein_to, 1.0, 0.5, accent.darkened(0.35))


## 흑요석: 검은 바위를 가로지르는 붉은 금
func _obsidian(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	for at in _cells(area, Vector2(CELL * 2.0, CELL * 1.5)):
		var n: float = noise(at.x, at.y, salt)
		if n < 0.35:
			var from := Vector2(at.x + n * 30.0, at.y + 3.0)
			var to := from + Vector2(6.0 + n * 14.0, 5.0 + n * 10.0)
			to = to.clamp(area.position + Vector2.ONE, area.end - Vector2.ONE)
			# 몇몇 금은 속에서 붉게 달아올라 있다
			var glow: float = 0.1 if n < 0.06 else 0.35 + n
			batch.limb(from, to, 1.4, 0.5, accent.darkened(glow))
		elif n < 0.6:
			batch.rect(Rect2(at.x + 6.0, at.y + 5.0, 3.0, 2.0), speck.darkened(0.3))


## 위가 드러난 가장자리: 테두리와 구역별 덮개 (풀, 이끼, 눈, 마른풀, 빛 이끼, 재)
## 흔들리는 것(풀잎, 고사리, 갈대, 버섯)은 foliage에 쌓아 바람에 흔들리게 하고, 붙어 있는 것(이끼, 눈, 재)은 batch에 그린다.
func paint_top(batch: ShapeBatch, foliage: FoliageBatch, span: Rect2, salt: int) -> void:
	var y: float = span.position.y
	batch.rect(Rect2(span.position.x, y - 1.0, span.size.x, 1.0), INK)
	batch.rect(Rect2(span.position.x, y, span.size.x, 2.0), rim.lerp(ZoneMood.of(zone).rim, 0.45))
	match top_style:
		1:
			_grass(batch, foliage, span, salt, cover, cover_dark, 4.0, true)
			_ferns(foliage, span, salt, cover_dark.darkened(0.25), cover, 0.1, 7.0)
		2:
			_moss(batch, span, salt)
			_ferns(foliage, span, salt, Color(0.20, 0.22, 0.16), Color(0.46, 0.42, 0.30), 0.06, 5.0)
		3:
			_snow(batch, span, salt)
			_reeds(foliage, span, salt, Color(0.30, 0.26, 0.22), Color(0.58, 0.52, 0.42), 0.05)
		4:
			_grass(batch, foliage, span, salt, cover, cover_dark, 3.0, false)
			_reeds(foliage, span, salt, cover_dark, cover.lightened(0.15), 0.12)
		5:
			_glow_moss(batch, span, salt)
			_mushrooms(foliage, span, salt)
		6:
			_ash(batch, span, salt)
			_reeds(foliage, span, salt, Color(0.12, 0.06, 0.07), Color(0.34, 0.16, 0.16), 0.05)
		_: _grass(batch, foliage, span, salt, cover.darkened(0.2), cover_dark, 2.0, false)


func _grass(batch: ShapeBatch, foliage: FoliageBatch, span: Rect2, salt: int, light: Color, dark: Color, tall: float, flowers: bool) -> void:
	var x: float = span.position.x + 1.0
	while x < span.end.x - 1.0:
		var n: float = noise(x, span.position.y, salt)
		if n < 0.7:
			var h: float = 1.0 + floor(n * tall * 1.4)
			foliage.blade(Vector2(x + 0.5, span.position.y), h, 0.0, 1.0, dark, light if n < 0.35 else dark)
		if flowers and n > 0.965:
			foliage.bud(Vector2(x + 1.0, span.position.y - 3.5), 1.0, 3.0, accent)
		x += 2.0
	batch.rect(Rect2(span.position.x, span.position.y, span.size.x, 1.0), dark)


## 고사리와 잡초 포기: 한 밑동에서 부채꼴로 퍼진다. chance는 4px마다 포기가 설 확률이다.
func _ferns(foliage: FoliageBatch, span: Rect2, salt: int, root: Color, tip: Color, chance: float, tall: float) -> void:
	var x: float = span.position.x + 4.0
	while x < span.end.x - 4.0:
		var n: float = noise(x, span.position.y, salt + 21)
		if n < chance:
			foliage.tuft(Vector2(x, span.position.y), 5, tall * (0.7 + n / chance * 0.6), 3.0, root, tip)
			x += 10.0
		x += 4.0


## 갈대와 마른 풀대: 가늘고 길게 두세 대가 선다. 끝에 이삭이 달린다.
func _reeds(foliage: FoliageBatch, span: Rect2, salt: int, root: Color, tip: Color, chance: float) -> void:
	var x: float = span.position.x + 3.0
	while x < span.end.x - 3.0:
		var n: float = noise(x, span.position.y, salt + 23)
		if n < chance:
			var tall: float = 7.0 + n / chance * 6.0
			for k in 3:
				var h: float = tall * (1.0 - k * 0.22)
				foliage.blade(Vector2(x + k * 2.0 - 2.0, span.position.y), h, (k - 1) * 1.5, 1.0, root, tip)
				foliage.bud(Vector2(x + k * 2.0 - 2.0 + (k - 1) * 1.5, span.position.y - h - 1.0), 0.8, h + 1.0, tip.lightened(0.1))
			x += 8.0
		x += 3.0


## 동굴 버섯: 짧은 대와 빛나는 갓
func _mushrooms(foliage: FoliageBatch, span: Rect2, salt: int) -> void:
	var x: float = span.position.x + 4.0
	while x < span.end.x - 4.0:
		var n: float = noise(x, span.position.y, salt + 25)
		if n < 0.05:
			for k in 2:
				var h: float = 3.0 + k * 2.0 + n * 20.0
				var at := Vector2(x + k * 4.0, span.position.y)
				foliage.blade(at, h, 0.0, 1.0, seam.lightened(0.2), speck.lightened(0.3))
				foliage.bud(at + Vector2(0.0, -h - 1.0), 1.5, h + 1.0, cover.lightened(0.2))
			x += 12.0
		x += 4.0


func _moss(batch: ShapeBatch, span: Rect2, salt: int) -> void:
	var x: float = span.position.x
	while x < span.end.x - 2.0:
		var n: float = noise(x, span.position.y, salt)
		if n < 0.55:
			var w: float = minf(3.0 + floor(n * 8.0), span.end.x - x)
			batch.rect(Rect2(x, span.position.y - 1.0, w, 2.0 + floor(n * 2.0)), cover if n < 0.3 else cover_dark)
		x += 4.0


func _snow(batch: ShapeBatch, span: Rect2, salt: int) -> void:
	batch.rect(Rect2(span.position.x, span.position.y - 2.0, span.size.x, 3.0), cover)
	var x: float = span.position.x
	while x < span.end.x - 3.0:
		var n: float = noise(x, span.position.y, salt)
		if n < 0.4:
			batch.rect(Rect2(x, span.position.y - 3.0, minf(4.0 + n * 8.0, span.end.x - x), 1.0), cover)
		x += 5.0
	batch.rect(Rect2(span.position.x, span.position.y + 1.0, span.size.x, 1.0), cover_dark)


func _glow_moss(batch: ShapeBatch, span: Rect2, salt: int) -> void:
	var x: float = span.position.x + 1.0
	while x < span.end.x - 1.0:
		var n: float = noise(x, span.position.y, salt)
		if n < 0.3:
			batch.rect(Rect2(x, span.position.y - 1.0, 2.0, 1.0), cover)
		elif n < 0.45:
			batch.rect(Rect2(x, span.position.y - 1.0, 1.0, 1.0), cover_dark)
		x += 3.0


func _ash(batch: ShapeBatch, span: Rect2, salt: int) -> void:
	batch.rect(Rect2(span.position.x, span.position.y - 1.0, span.size.x, 1.0), cover_dark)
	batch.rect(Rect2(span.position.x, span.position.y + 2.0, span.size.x, 1.0), Color(accent, 0.45))
	var x: float = span.position.x
	while x < span.end.x - 1.0:
		var n: float = noise(x, span.position.y, salt)
		if n > 0.92:
			batch.rect(Rect2(x, span.position.y - 1.0, 1.0, 1.0), accent)
		elif n < 0.3:
			batch.rect(Rect2(x, span.position.y - 2.0, 3.0, 1.0), cover)
		x += 3.0


## 아래가 드러난 가장자리(천장): 늘어진 뿌리, 이끼, 고드름, 종유석
func paint_under(batch: ShapeBatch, span: Rect2, salt: int) -> void:
	var y: float = span.position.y
	batch.rect(Rect2(span.position.x, y - 2.0, span.size.x, 2.0), body_deep.darkened(0.3))
	batch.rect(Rect2(span.position.x, y, span.size.x, 1.0), INK)
	var x: float = span.position.x + 2.0
	while x < span.end.x - 2.0:
		var n: float = noise(x, y, salt + 11)
		if n < 0.22:
			var length: float = 3.0 + n * 40.0
			match under_style:
				3:
					batch.convex(PackedVector2Array([Vector2(x - 1.5, y), Vector2(x + 1.5, y), Vector2(x, y + length * 0.5)]), cover.darkened(0.1))
				5:
					batch.convex(PackedVector2Array([Vector2(x - 3.0, y), Vector2(x + 3.0, y), Vector2(x, y + length)]), seam.lightened(0.05))
				6:
					batch.rect(Rect2(x, y, 1.0, length * 0.3), accent.darkened(0.4))
				_:
					batch.limb(Vector2(x, y), Vector2(x + (n - 0.1) * 12.0, y + length * 0.5), 1.2, 0.5, cover_dark.darkened(0.2))
		x += 7.0


## 옆이 드러난 가장자리: 안쪽으로 어두운 테두리
func paint_side(batch: ShapeBatch, span: Rect2, side: float) -> void:
	var x: float = span.position.x - (2.0 if side > 0.0 else 0.0)
	batch.rect(Rect2(x, span.position.y, 2.0, span.size.y), body_deep.darkened(0.25))
	batch.rect(Rect2(span.position.x + (-3.0 if side > 0.0 else 2.0), span.position.y + 2.0, 1.0, maxf(span.size.y - 4.0, 0.0)), rim.darkened(0.45))
	batch.rect(Rect2(span.position.x - (1.0 if side > 0.0 else 0.0), span.position.y, 1.0, span.size.y), INK)
	# 깎인 듯 들쭉날쭉한 가장자리: 군데군데 안으로 파인 홈
	var y: float = span.position.y + 4.0
	while y < span.end.y - 6.0:
		var n: float = noise(span.position.x, y, 41)
		if n < 0.3:
			var deep: float = 1.0 + floor(n * 8.0)
			var tall: float = 2.0 + floor(n * 14.0)
			var from: float = span.position.x - deep if side > 0.0 else span.position.x
			batch.rect(Rect2(from, y, deep, tall), INK.lerp(body_deep, 0.3))
		y += 6.0 + n * 10.0


# --- 발판과 벽 ---

## 얇은 발판. 구역마다 대나무 묶음, 석판, 비계, 출렁다리, 수정 바위, 떠 있는 파편이다.
func paint_platform(batch: ShapeBatch, area: Rect2) -> void:
	var p: Vector2 = area.position
	var w: float = area.size.x
	var h: float = area.size.y
	match platform_style:
		1:
			for i in 2:
				var tube := Rect2(p.x, p.y + i * 4.0, w, 4.0)
				batch.rect(tube, plank if i == 0 else plank.darkened(0.2))
				batch.rect(Rect2(p.x, tube.position.y, w, 1.0), plank_lit)
			var x: float = p.x + 9.0
			while x < p.x + w - 2.0:
				batch.rect(Rect2(x, p.y, 1.0, 8.0), plank_dark)
				x += 18.0
			for side: float in [p.x + 3.0, p.x + w - 6.0]:
				batch.rect(Rect2(side, p.y - 1.0, 3.0, 10.0), Color(0.55, 0.20, 0.16))
		3:
			batch.rect(Rect2(p.x, p.y, w, 5.0), plank)
			batch.rect(Rect2(p.x, p.y, w, 1.0), plank_lit)
			batch.rect(Rect2(p.x, p.y + 5.0, w, 1.0), plank_dark)
			var x: float = p.x + 6.0
			while x < p.x + w - 4.0:
				batch.rect(Rect2(x, p.y + 6.0, 3.0, h + 6.0), plank_dark)
				x += 30.0
			batch.limb(Vector2(p.x + 6.0, p.y + h + 10.0), Vector2(p.x + w - 6.0, p.y + 6.0), 1.5, 1.5, plank_dark.darkened(0.2))
		4:
			var x: float = p.x
			while x < p.x + w:
				batch.rect(Rect2(x, p.y + 1.0, minf(7.0, p.x + w - x), 4.0), plank if int(x) % 3 != 0 else plank.darkened(0.15))
				batch.rect(Rect2(x, p.y + 1.0, minf(7.0, p.x + w - x), 1.0), plank_lit)
				x += 9.0
			batch.rect(Rect2(p.x, p.y, w, 1.0), screen_frame.lightened(0.3))
			batch.rect(Rect2(p.x, p.y + 6.0, w, 1.0), screen_frame)
		5:
			batch.convex(PackedVector2Array([p, p + Vector2(w, 0.0), p + Vector2(w - 6.0, h), p + Vector2(6.0, h)]), plank)
			batch.rect(Rect2(p.x, p.y, w, 2.0), plank_lit)
			var x: float = p.x + 8.0
			while x < p.x + w - 8.0:
				batch.convex(PackedVector2Array([Vector2(x, p.y), Vector2(x + 3.0, p.y - 4.0 - fmod(x, 5.0)), Vector2(x + 6.0, p.y)]), accent.darkened(0.25))
				x += 26.0
		6: _floating_rock(batch, area)
		_:
			batch.rect(area, plank)
			batch.rect(Rect2(p.x, p.y, w, 2.0), plank_lit)
			batch.rect(Rect2(p.x, p.y + h - 2.0, w, 2.0), plank_dark)


## 무너진 벽 뒤로 드러난 숨은 방의 안벽: 어둡고, 위에서 스미는 빛이 아래로 갈수록 옅어진다.
func paint_hollow(batch: ShapeBatch, area: Rect2, salt: int) -> void:
	batch.rect(area, INK.lerp(body_deep, 0.6))
	batch.rect(Rect2(area.position, Vector2(area.size.x, 6.0)), INK)
	for at in _cells(area, Vector2(CELL, CELL * 0.75)):
		var n: float = noise(at.x, at.y, salt + 51)
		if n < 0.3 and area.grow(-3.0).has_point(at + Vector2(6.0, 4.0)):
			batch.rect(Rect2(at + Vector2(4.0 + n * 10.0, 4.0), Vector2(3.0 + n * 8.0, 1.0)), body_deep.lerp(seam, 0.5))
	batch.rect(Rect2(area.position.x, area.end.y - 3.0, area.size.x, 3.0), body_deep.lerp(speck, 0.25))


## 균열에 떠 있는 바위: 윗면은 평평하게 깎였고 아래는 부서져 뾰족하다. 먹 선이 두르고 속에서 붉은 금이 빛난다.
func _floating_rock(batch: ShapeBatch, area: Rect2) -> void:
	var p: Vector2 = area.position
	var w: float = area.size.x
	var h: float = area.size.y
	var salt: int = int(p.x) * 3 + int(p.y)
	var core := PackedVector2Array([p + Vector2(0.0, h), p + Vector2(w, h), p + Vector2(w * 0.8, h + 8.0), p + Vector2(w * 0.2, h + 8.0)])
	var shards: Array[PackedVector2Array] = []
	var count: int = maxi(2, int(w / 14.0))
	for i in count:
		# 가운데 조각이 가장 길게 늘어진다
		var t: float = (float(i) + 0.5) / count
		var x: float = p.x + w * (0.12 + t * 0.76)
		var reach: float = 6.0 + sin(t * PI) * 12.0 + noise(x, p.y, salt) * 8.0
		var half: float = w / count * 0.5 + 1.0
		var top_y: float = p.y + h + (4.0 if t > 0.2 and t < 0.8 else 0.0)
		var tip := Vector2(x + (noise(x, p.y, salt + 1) - 0.5) * 4.0, top_y + 4.0 + reach)
		shards.append(PackedVector2Array([Vector2(x - half, top_y), Vector2(x + half, top_y), tip]))
	for offset: Vector2 in [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]:
		batch.rect(Rect2(p + offset - Vector2(0.0, 1.0), area.size + Vector2(0.0, 1.0)), INK)
		batch.convex(_shifted(core, offset), INK)
		for shard in shards:
			batch.convex(_shifted(shard, offset), INK)
	batch.rect(area, plank)
	batch.convex(core, plank.darkened(0.25))
	for shard in shards:
		batch.convex(shard, plank.darkened(0.45))
	batch.rect(Rect2(p.x, p.y, w, 1.0), plank_lit)
	batch.rect(Rect2(p.x, p.y + 1.0, w, 1.0), rim.darkened(0.35))
	var crack := Vector2(p.x + w * (0.3 + noise(p.x, p.y, salt + 2) * 0.4), p.y + h)
	batch.limb(crack, crack + Vector2(3.0, 5.0), 1.2, 0.5, accent)
	batch.limb(crack + Vector2(3.0, 5.0), crack + Vector2(1.0, 7.0), 0.8, 0.3, accent.darkened(0.3))


static func _shifted(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point in points:
		moved.append(point + offset)
	return moved


## 혈월 Shift로만 지나는 얇은 벽은 틈이 보이는 울타리나 창호로 그려 "지나갈 수 있을 것 같은" 느낌을 준다.
func paint_thin_wall(batch: ShapeBatch, area: Rect2) -> void:
	batch.rect(area, Color(screen, screen.a * 0.35))
	var p: Vector2 = area.position
	if style == 2 or style == 0:
		batch.rect(area.grow(-2.0), screen)
		var y: float = p.y + 10.0
		while y < area.end.y - 2.0:
			batch.rect(Rect2(p.x + 1.0, y, area.size.x - 2.0, 1.0), screen_frame)
			y += 14.0
		batch.rect(Rect2(p.x + area.size.x * 0.5 - 0.5, p.y, 1.0, area.size.y), screen_frame)
	else:
		var x: float = p.x
		while x < area.end.x:
			var w: float = minf(4.0, area.end.x - x)
			batch.rect(Rect2(x, p.y + 3.0, w, area.size.y - 3.0), screen)
			batch.convex(PackedVector2Array([Vector2(x, p.y + 3.0), Vector2(x + w * 0.5, p.y), Vector2(x + w, p.y + 3.0)]), screen)
			x += 6.0
		var y: float = p.y + 12.0
		while y < area.end.y - 4.0:
			batch.rect(Rect2(p.x, y, area.size.x, 2.0), screen_frame)
			y += 36.0
	batch.rect(Rect2(p.x, p.y, area.size.x, 1.0), screen_frame.lightened(0.2))


## 진행 차단 벽: 쇠살 문에 붉은 봉인 부적. 어느 구역이든 같은 모양이라 "못 지난다"가 한눈에 읽힌다.
static func paint_story_wall(batch: ShapeBatch, area: Rect2) -> void:
	var iron := Color(0.16, 0.15, 0.19)
	var iron_lit := Color(0.36, 0.34, 0.42)
	batch.rect(area, Color(0.05, 0.04, 0.07))
	var x: float = area.position.x + 2.0
	while x < area.end.x - 2.0:
		batch.rect(Rect2(x, area.position.y, 4.0, area.size.y), iron)
		batch.rect(Rect2(x, area.position.y, 1.0, area.size.y), iron_lit)
		x += 8.0
	var y: float = area.position.y + 10.0
	while y < area.end.y:
		batch.rect(Rect2(area.position.x, y, area.size.x, 3.0), iron.lightened(0.08))
		y += 48.0
	var center: Vector2 = area.get_center()
	var paper := Rect2(center + Vector2(-5.0, -14.0), Vector2(10.0, 28.0))
	batch.rect(paper, Color(0.92, 0.84, 0.62))
	batch.rect(Rect2(paper.position + Vector2(2.0, 3.0), Vector2(6.0, 2.0)), Color(0.78, 0.08, 0.10))
	batch.rect(Rect2(paper.position + Vector2(4.0, 6.0), Vector2(2.0, 16.0)), Color(0.78, 0.08, 0.10))
	batch.rect(Rect2(paper.position + Vector2(2.0, 13.0), Vector2(6.0, 2.0)), Color(0.78, 0.08, 0.10))
