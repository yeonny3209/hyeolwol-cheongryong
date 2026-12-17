class_name FxKit
extends RefCounted
## 연출이 함께 쓰는 재료 창고. 텍스처를 코드로 한 번만 만들어 돌려쓴다.
## 그림 파일을 쓰지 않으므로 GDD 12장의 에셋 정책과 부딪히지 않는다.

const NOISE_SIZE: int = 128
const NOISE_FREQUENCY: float = 0.035
const NOISE_SEED: int = 20
const GLOW_SIZE: int = 128
## 주인공 이름(단풍)에서 따온 잎 모양. 혈월의 조각은 꽃잎 대신 단풍잎으로 흩날린다.
const LEAF_PATTERN: Array[String] = [
	"....#....",
	"...###...",
	"#..###..#",
	"##.###.##",
	".#######.",
	"..#####..",
	".#######.",
	"...###...",
	"....#....",
]

## 청룡이 움직일 때 떨어지는 비늘. 위가 둥글고 아래가 뾰족하다.
const SCALE_PATTERN: Array[String] = [
	"..###..",
	".#####.",
	"#######",
	"#######",
	".#####.",
	"..###..",
	"...#...",
]

## 장식의 양·화면 주기가 달라도 전투 추첨은 같은 순서여야 한다.
static var art_rng := RandomNumberGenerator.new()
static var _white: ImageTexture
static var _noise: ImageTexture
static var _glow: GradientTexture2D
static var _leaf: ImageTexture
static var _scale: ImageTexture
static var _additive: CanvasItemMaterial
static var _unshaded: CanvasItemMaterial


## 셰이더 조각이 UV를 얻으려고 까는 흰 점
static func white() -> Texture2D:
	if _white == null:
		var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	return _white


## 이어 붙여도 이음매가 없는 잡음. 붓결, 불꽃, 구름, 침식이 모두 이 한 장을 다르게 읽는다.
static func noise() -> Texture2D:
	if _noise == null:
		var source := FastNoiseLite.new()
		source.seed = NOISE_SEED
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.frequency = NOISE_FREQUENCY
		source.fractal_octaves = 4
		_noise = ImageTexture.create_from_image(source.get_seamless_image(NOISE_SIZE, NOISE_SIZE))
	return _noise


## 가운데가 밝고 가장자리로 부드럽게 사라지는 빛. 조명과 번짐에 쓴다.
static func glow() -> Texture2D:
	if _glow == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.72, 1.0])
		ramp.colors = PackedColorArray([
			Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.0),
		])
		_glow = GradientTexture2D.new()
		_glow.gradient = ramp
		_glow.width = GLOW_SIZE
		_glow.height = GLOW_SIZE
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
	return _glow


static func leaf() -> Texture2D:
	if _leaf == null:
		_leaf = _bake(LEAF_PATTERN)
	return _leaf


static func dragon_scale() -> Texture2D:
	if _scale == null:
		_scale = _bake(SCALE_PATTERN)
	return _scale


static func _bake(pattern: Array[String]) -> ImageTexture:
	var side: int = pattern.size()
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			if pattern[y][x] == "#":
				image.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(image)


## 빛처럼 겹칠수록 밝아지는 재질
static func additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _additive


## 밤 배경의 어두운 조명에 묻히면 안 되는 그림(표식, 숫자)에 쓰는 재질
static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## 부드러운 빛 덩어리를 그린다. 호출하는 노드의 재질이 additive()여야 빛처럼 보인다.
static func draw_glow(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(glow(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)
