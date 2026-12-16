class_name StoryArt
extends RefCounted
## 프롤로그와 엔딩의 수묵 그림. 하늘 그러데이션, 겹겹의 능선, 안개, 하늘의 금, 인물 실루엣으로 장면마다 한 장씩 그린다.
## 모두 코드로 그린 임시 그림이다 (GDD 12장 에셋 정책). 화면은 640×360 기준이다.

const SCREEN: Vector2 = Vector2(640.0, 360.0)
const INK: Color = Color(0.035, 0.03, 0.045)
const RED: Color = Color(0.86, 0.20, 0.16)
const AZURE: Color = Color(0.55, 0.92, 0.95)
const RIFT_RED: Color = Color(1.0, 0.25, 0.20)
const MOON: Color = Color(0.92, 0.90, 0.82)
const BEARD: Color = Color(0.85, 0.85, 0.80)
const LEAF_COUNT: int = 22


static func paint(c: CanvasItem, shot: StringName, clock: float) -> void:
	match shot:
		&"rift": rift(c, clock)
		&"cliff": cliff(c, clock)
		&"hermitage": hermitage(c, clock)
		&"wind": wind(c, clock)
		&"manuals": manuals(c, clock)
		&"rift_open": rift_open(c, clock, 1.0)
		&"epilogue_hyeolwol": epilogue_red(c, clock)
		&"epilogue_cheongryong": epilogue_blue(c, clock)
		_: sky(c, Color(0.02, 0.02, 0.03), Color(0.05, 0.04, 0.06))


# --- 장면 ---

static func rift(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.02, 0.015, 0.04), Color(0.13, 0.03, 0.06))
	stars(c, 70, 1.0, 0.7)
	crack(c, Vector2(30.0, 70.0), Vector2(610.0, 118.0), 2.0, 3.0, RIFT_RED, clock)
	glow_band(c, 240.0, 90.0, Color(0.55, 0.08, 0.10, 0.35))
	ridge(c, 272.0, 70.0, 1.0, Color(0.07, 0.025, 0.045))
	ridge(c, 304.0, 44.0, 3.0, INK)
	rising(c, clock, 26, Color(1.0, 0.35, 0.22, 0.8), 3.0, 18.0)


static func cliff(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.10, 0.12, 0.25), Color(0.88, 0.50, 0.33))
	c.draw_circle(Vector2(180.0, 246.0), 60.0, Color(1.0, 0.75, 0.5, 0.12))
	c.draw_circle(Vector2(180.0, 246.0), 26.0, Color(1.0, 0.82, 0.62, 0.95))
	ridge(c, 272.0, 62.0, 5.0, Color(0.34, 0.21, 0.30))
	mist(c, 250.0, 40.0, Color(0.95, 0.70, 0.60, 0.25))
	ridge(c, 300.0, 48.0, 7.0, Color(0.17, 0.10, 0.16))
	c.draw_colored_polygon(PackedVector2Array([Vector2(420.0, 360.0), Vector2(432.0, 262.0), Vector2(470.0, 253.0), Vector2(522.0, 257.0), Vector2(640.0, 248.0), Vector2(640.0, 360.0)]), INK)
	InkFigures.swordsman(c, Vector2(490.0, 255.0), 1.6, -1, clock, INK, RED)
	leaves(c, clock, Color(0.85, 0.25, 0.12), 2.0)


static func hermitage(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.02, 0.03, 0.07), Color(0.10, 0.12, 0.20))
	stars(c, 50, 4.0, 0.6)
	c.draw_circle(Vector2(476.0, 82.0), 70.0, Color(MOON, 0.06))
	c.draw_circle(Vector2(476.0, 82.0), 34.0, MOON)
	ridge(c, 252.0, 70.0, 2.0, Color(0.06, 0.07, 0.11))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 300.0), Vector2(160.0, 272.0), Vector2(480.0, 270.0), Vector2(640.0, 292.0), Vector2(640.0, 360.0), Vector2(0.0, 360.0)]), INK)
	_pavilion(c, clock)
	InkFigures.master(c, Vector2(290.0, 262.0), 1.25, 1, INK, BEARD)
	InkFigures.kneeling(c, Vector2(358.0, 262.0), 1.25, -1, INK, RED)


static func wind(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.03, 0.08, 0.10), Color(0.13, 0.25, 0.27))
	ridge(c, 292.0, 44.0, 4.0, Color(0.05, 0.10, 0.11))
	for i in 9:
		var points := PackedVector2Array()
		var y0: float = 60.0 + i * 26.0
		var x: float = -20.0
		while x <= SCREEN.x + 20.0:
			points.append(Vector2(x, y0 + sin(x * 0.02 + clock * 1.4 + i) * 10.0))
			x += 16.0
		c.draw_polyline(points, Color(AZURE, 0.07 + 0.03 * (i % 3)), 1.0)
	leaves(c, clock, Color(0.40, 0.70, 0.45), 5.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 300.0), Vector2(640.0, 296.0), Vector2(640.0, 360.0), Vector2(0.0, 360.0)]), INK)
	InkFigures.swordsman(c, Vector2(214.0, 298.0), 2.0, 1, clock, INK, RED)
	InkFigures.boy(c, Vector2(340.0, 298.0), 2.4, -1, clock, INK, AZURE)


static func manuals(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.03, 0.025, 0.03), Color(0.09, 0.065, 0.05))
	var pulse: float = 0.75 + 0.25 * sin(clock * 2.0)
	c.draw_circle(Vector2(236.0, 270.0), 80.0, Color(1.0, 0.2, 0.15, 0.10 * pulse))
	c.draw_circle(Vector2(404.0, 270.0), 80.0, Color(0.3, 0.6, 1.0, 0.10 * (1.75 - pulse)))
	c.draw_colored_polygon(PackedVector2Array([Vector2(80.0, 296.0), Vector2(560.0, 296.0), Vector2(610.0, 360.0), Vector2(30.0, 360.0)]), Color(0.20, 0.13, 0.08))
	c.draw_rect(Rect2(80.0, 296.0, 480.0, 2.0), Color(0.34, 0.23, 0.14))
	_book(c, Rect2(190.0, 258.0, 92.0, 36.0), Color(0.45, 0.06, 0.07), true)
	_book(c, Rect2(358.0, 258.0, 92.0, 36.0), Color(0.06, 0.18, 0.40), false)
	rising_from(c, clock, Vector2(236.0, 258.0), 12, Color(1.0, 0.35, 0.3, 0.8), 1.0)
	rising_from(c, clock, Vector2(404.0, 258.0), 12, Color(0.55, 0.85, 1.0, 0.8), 2.0)


## 엔딩: 틈이 활짝 열린 하늘. open이 0이면 틈이 거의 사라진 모습이다.
static func rift_open(c: CanvasItem, clock: float, open: float) -> void:
	sky(c, Color(0.06, 0.0, 0.03), Color(0.26, 0.04, 0.06).lerp(Color(0.10, 0.08, 0.14), 1.0 - open))
	stars(c, 40, 6.0, 0.5)
	if open > 0.01:
		for ring in 4:
			var r: float = 40.0 + ring * 34.0 + fmod(clock * 18.0, 34.0)
			c.draw_arc(Vector2(320.0, 120.0), r, 0.0, TAU, 48, Color(RIFT_RED, 0.10 * open * (1.0 - ring / 4.0)), 2.0)
		crack(c, Vector2(20.0, 108.0), Vector2(620.0, 138.0), 9.0, 2.0 + 5.0 * open, RIFT_RED, clock)
	ridge(c, 300.0, 56.0, 8.0, INK)


## 혈월 결말: 몇 해 뒤 새 하늘 아래 풍령촌. 단풍나무 밑에서 뛰노는 소년과, 붉은 달 아래 돌아서는 검객
static func epilogue_red(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.14, 0.05, 0.10), Color(0.92, 0.52, 0.38))
	c.draw_circle(Vector2(520.0, 70.0), 50.0, Color(0.95, 0.30, 0.26, 0.12))
	c.draw_circle(Vector2(520.0, 70.0), 24.0, Color(0.92, 0.30, 0.26, 0.85))
	ridge(c, 274.0, 58.0, 2.5, Color(0.36, 0.13, 0.15))
	mist(c, 258.0, 40.0, Color(1.0, 0.75, 0.6, 0.22))
	ridge(c, 304.0, 36.0, 6.0, Color(0.13, 0.04, 0.06))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 330.0), Vector2(200.0, 318.0), Vector2(420.0, 322.0), Vector2(640.0, 312.0), Vector2(640.0, 360.0), Vector2(0.0, 360.0)]), INK)
	maple(c, Vector2(186.0, 320.0), 1.0, clock)
	InkFigures.boy(c, Vector2(232.0, 321.0 - absf(sin(clock * 3.2)) * 6.0), 1.35, 1, clock, INK, Color(0.85, 0.35, 0.2))
	InkFigures.swordsman(c, Vector2(560.0, 314.0), 1.25, 1, clock, INK, RED)
	leaves(c, clock, Color(0.80, 0.18, 0.12), 3.0)


## 청룡 결말: 몇 해 뒤 가을, 봉천암 앞마당. 검을 닦는 사내의 어깨에 하늬바람이 붉은 잎을 얹는다
static func epilogue_blue(c: CanvasItem, clock: float) -> void:
	sky(c, Color(0.05, 0.10, 0.22), Color(0.70, 0.82, 0.88))
	for i in 3:
		crack(c, Vector2(90.0 + i * 170.0, 54.0 + i * 9.0), Vector2(190.0 + i * 170.0, 60.0 + i * 7.0), 5.0 + i, 0.6, Color(0.55, 0.85, 1.0, 0.7), clock)
	ridge(c, 270.0, 60.0, 1.5, Color(0.21, 0.33, 0.46))
	mist(c, 256.0, 44.0, Color(0.85, 0.95, 1.0, 0.25))
	ridge(c, 304.0, 38.0, 4.0, Color(0.08, 0.14, 0.22))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 326.0), Vector2(640.0, 318.0), Vector2(640.0, 360.0), Vector2(0.0, 360.0)]), INK)
	_pavilion(c, clock)
	InkFigures.kneeling(c, Vector2(332.0, 322.0), 1.45, 1, INK, Color(0.3, 0.6, 0.95))
	# 바람을 타고 내려와 어깨에 앉는 붉은 잎 하나
	var t: float = fmod(clock * 0.18, 1.0)
	var leaf := Vector2(lerpf(120.0, 336.0, t), lerpf(120.0, 270.0, t * t) + sin(clock * 2.4) * 10.0 * (1.0 - t))
	c.draw_circle(leaf, 2.6, Color(0.90, 0.25, 0.14))
	for i in 5:
		var points := PackedVector2Array()
		var x: float = -20.0
		while x <= SCREEN.x + 20.0:
			points.append(Vector2(x, 150.0 + i * 22.0 + sin(x * 0.015 + clock + i * 1.3) * 8.0))
			x += 16.0
		c.draw_polyline(points, Color(AZURE, 0.10), 1.0)


## 단풍나무 한 그루: 먹빛 줄기와 붉은 잎 무더기
static func maple(c: CanvasItem, base: Vector2, s: float, clock: float) -> void:
	c.draw_line(base, base + Vector2(4.0, -62.0) * s, INK, 5.0 * s)
	c.draw_line(base + Vector2(2.0, -40.0) * s, base + Vector2(-22.0, -60.0) * s, INK, 2.5 * s)
	c.draw_line(base + Vector2(3.0, -48.0) * s, base + Vector2(26.0, -66.0) * s, INK, 2.5 * s)
	for i in 26:
		var angle: float = i * 2.39996
		var r: float = (8.0 + fmod(i * 7.3, 30.0)) * s
		var at: Vector2 = base + Vector2(4.0, -72.0) * s + Vector2(cos(angle) * r * 1.3, sin(angle) * r * 0.7)
		var sway: float = sin(clock * 1.4 + i) * 1.5
		c.draw_circle(at + Vector2(sway, 0.0), (5.0 + fmod(i * 3.1, 4.0)) * s, Color(0.78 + fmod(i * 0.13, 0.15), 0.18 + fmod(i * 0.07, 0.12), 0.10, 0.85))


# --- 조각 ---

static func sky(c: CanvasItem, top: Color, bottom: Color) -> void:
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(SCREEN.x, 0.0), SCREEN, Vector2(0.0, SCREEN.y)]), PackedColorArray([top, top, bottom, bottom]))


## 사인 두 개를 겹친 능선. salt가 다르면 다른 산줄기가 된다.
static func ridge(c: CanvasItem, base: float, amp: float, salt: float, color: Color) -> void:
	var points := PackedVector2Array()
	var x: float = 0.0
	while x <= SCREEN.x:
		points.append(Vector2(x, base - amp * (0.55 + 0.3 * sin(x * 0.011 + salt) + 0.15 * sin(x * 0.043 + salt * 2.3))))
		x += 10.0
	points.append(SCREEN)
	points.append(Vector2(0.0, SCREEN.y))
	c.draw_colored_polygon(points, color)


static func mist(c: CanvasItem, y: float, height: float, color: Color) -> void:
	var clear := Color(color, 0.0)
	var half: float = height * 0.5
	c.draw_polygon(PackedVector2Array([Vector2(0.0, y), Vector2(SCREEN.x, y), Vector2(SCREEN.x, y + half), Vector2(0.0, y + half)]), PackedColorArray([clear, clear, color, color]))
	c.draw_polygon(PackedVector2Array([Vector2(0.0, y + half), Vector2(SCREEN.x, y + half), Vector2(SCREEN.x, y + height), Vector2(0.0, y + height)]), PackedColorArray([color, color, clear, clear]))


static func glow_band(c: CanvasItem, y: float, height: float, color: Color) -> void:
	var clear := Color(color, 0.0)
	c.draw_polygon(PackedVector2Array([Vector2(0.0, y), Vector2(SCREEN.x, y), Vector2(SCREEN.x, y + height), Vector2(0.0, y + height)]), PackedColorArray([clear, clear, color, color]))


static func stars(c: CanvasItem, count: int, salt: float, alpha: float) -> void:
	for i in count:
		var x: float = fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0) * SCREEN.x
		var y: float = fposmod(sin(i * 78.233 + salt) * 12345.678, 1.0) * SCREEN.y * 0.6
		c.draw_rect(Rect2(x, y, 1.0, 1.0), Color(1.0, 1.0, 1.0, alpha * (0.4 + 0.6 * fposmod(i * 0.37, 1.0))))


## 하늘의 금: 들쭉날쭉한 선을 넓은 빛부터 가는 심까지 여러 겹으로 그린다.
static func crack(c: CanvasItem, from: Vector2, to: Vector2, salt: float, width: float, color: Color, clock: float) -> void:
	var points := PackedVector2Array()
	var steps: int = 18
	for i in steps + 1:
		var t: float = float(i) / steps
		var offset: float = (sin(i * 7.31 + salt) * 0.6 + sin(i * 2.17 + salt * 3.0) * 0.4) * 14.0 * sin(t * PI)
		points.append(from.lerp(to, t) + Vector2(0.0, offset))
	var pulse: float = 0.8 + 0.2 * sin(clock * 2.0)
	for layer: Vector2 in [Vector2(5.0, 0.06), Vector2(2.6, 0.16), Vector2(1.4, 0.5), Vector2(0.6, 1.0)]:
		c.draw_polyline(points, Color(color, layer.y * pulse), maxf(width * layer.x, 1.0))
	c.draw_polyline(points, Color(1.0, 0.92, 0.88, 0.8 * pulse), maxf(width * 0.25, 1.0))


## 바람에 비스듬히 흘러가는 잎
static func leaves(c: CanvasItem, clock: float, color: Color, salt: float) -> void:
	for i in LEAF_COUNT:
		var h1: float = fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)
		var h2: float = fposmod(sin(i * 39.346 + salt) * 24634.6345, 1.0)
		var x: float = fposmod(h1 * SCREEN.x - clock * (24.0 + h2 * 18.0), SCREEN.x + 40.0) - 20.0
		var y: float = fposmod(h2 * SCREEN.y + clock * (12.0 + h1 * 10.0), SCREEN.y + 20.0) - 10.0
		var a: float = clock * (1.5 + h1) + i
		var d := Vector2(cos(a), sin(a)) * 2.5
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, y) + d, Vector2(x, y) + d.orthogonal() * 0.5, Vector2(x, y) - d, Vector2(x, y) - d.orthogonal() * 0.5]), Color(color, 0.85))


## 아래에서 위로 떠오르는 불티나 물방울
static func rising(c: CanvasItem, clock: float, count: int, color: Color, salt: float, speed: float) -> void:
	for i in count:
		var h1: float = fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)
		var h2: float = fposmod(sin(i * 39.346 + salt) * 24634.6345, 1.0)
		var y: float = SCREEN.y - fposmod(clock * (speed + h2 * speed) + h1 * SCREEN.y, SCREEN.y)
		var x: float = h1 * SCREEN.x + sin(clock + i) * 6.0
		c.draw_rect(Rect2(x, y, 1.5, 1.5), Color(color, color.a * (y / SCREEN.y)))


static func rising_from(c: CanvasItem, clock: float, at: Vector2, count: int, color: Color, salt: float) -> void:
	for i in count:
		var h1: float = fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)
		var life: float = fposmod(clock * (0.3 + h1 * 0.2) + h1, 1.0)
		var p: Vector2 = at + Vector2((h1 - 0.5) * 70.0 + sin(clock * 2.0 + i) * 6.0, -life * 120.0)
		c.draw_rect(Rect2(p, Vector2(2.0, 2.0)), Color(color, color.a * (1.0 - life)))


static func _pavilion(c: CanvasItem, clock: float) -> void:
	c.draw_rect(Rect2(198.0, 262.0, 244.0, 8.0), INK)
	c.draw_rect(Rect2(212.0, 190.0, 6.0, 72.0), INK)
	c.draw_rect(Rect2(422.0, 190.0, 6.0, 72.0), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(184.0, 192.0), Vector2(238.0, 164.0), Vector2(402.0, 164.0), Vector2(456.0, 192.0)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(170.0, 182.0), Vector2(196.0, 192.0), Vector2(184.0, 194.0)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(470.0, 182.0), Vector2(444.0, 192.0), Vector2(456.0, 194.0)]), INK)
	var flicker: float = 0.85 + 0.15 * sin(clock * 9.0) * sin(clock * 3.7)
	c.draw_line(Vector2(320.0, 192.0), Vector2(320.0, 202.0), INK, 1.0)
	c.draw_circle(Vector2(320.0, 210.0), 54.0, Color(1.0, 0.68, 0.32, 0.10 * flicker))
	c.draw_rect(Rect2(315.0, 202.0, 10.0, 13.0), Color(0.92, 0.56, 0.24, flicker))


## 비급 한 권: 표지, 묶은 실, 제목 띠, 문양 (혈월은 초승달, 청룡은 물결)
static func _book(c: CanvasItem, area: Rect2, cover: Color, moon: bool) -> void:
	c.draw_rect(Rect2(area.position + Vector2(3.0, 4.0), area.size), Color(0.0, 0.0, 0.0, 0.4))
	c.draw_rect(area, cover)
	c.draw_rect(Rect2(area.position, Vector2(area.size.x, 3.0)), cover.lightened(0.25))
	for k in 4:
		c.draw_rect(Rect2(area.position + Vector2(5.0, 6.0 + k * 8.0), Vector2(3.0, 1.0)), Color(0.9, 0.85, 0.7, 0.8))
	c.draw_rect(Rect2(area.position + Vector2(14.0, 8.0), Vector2(10.0, 22.0)), Color(0.93, 0.88, 0.76))
	var center: Vector2 = area.position + Vector2(area.size.x * 0.62, area.size.y * 0.5)
	if moon:
		c.draw_circle(center, 9.0, Color(1.0, 0.35, 0.30))
		c.draw_circle(center + Vector2(4.0, -2.0), 8.0, cover)
	else:
		var points := PackedVector2Array()
		for i in 13:
			var t: float = float(i) / 12.0
			points.append(center + Vector2(-14.0 + t * 28.0, sin(t * TAU * 1.5) * 5.0))
		c.draw_polyline(points, Color(0.6, 0.9, 1.0), 2.0)
		c.draw_circle(points[points.size() - 1], 2.5, Color(0.6, 0.9, 1.0))
