class_name DamagePopup
extends Node2D
## 맞은 피해 숫자. 기본 글꼴은 640×360에서 흐려 보여 도트 숫자를 직접 찍는다.

const GLYPH_WIDTH: int = 5
const GLYPH_HEIGHT: int = 7
const GLYPHS: Array[String] = [
	".###.##.####.####.####.####.##.###.",
	"..##..###...##...##...##...##..####",
	"####....##...##..##..##..##...#####",
	"####....##...##.###....##...######.",
	"...##..###.######.#######...##...##",
	"#######...####....##...####.##.###.",
	".###.##...##...####.##.####.##.###.",
	"#####...##...##..##..##...##...##..",
	".###.##.####.##.###.##.####.##.###.",
	".###.##.####.##.####...##...##.###.",
]
const RISE: float = 24.0
const LIFE: float = 0.75
const POP_TIME: float = 0.12
const POP_SCALE: float = 1.9
const FADE_FROM: float = 0.62
const Z: int = 12

const NORMAL_COLOR: Color = Color(1.0, 0.97, 0.92)
const BONUS_COLOR: Color = Color(1.0, 0.33, 0.25)
const BIG_COLOR: Color = Color(1.0, 0.68, 0.34)
## 이 피해부터 두 배 크기로 보여 준다 (표시 기준일 뿐 게임 규칙이 아니다)
const BIG_AMOUNT: float = 24.0
const BONUS_DELAY: float = 0.07

static var _textures: Array[ImageTexture] = []

var _text: String
var _pixel: float = 1.0
var _age: float = 0.0
var _delay: float = 0.0
var _start: Vector2


static func spawn(host: Node, at: Vector2, amount: float, is_bonus: bool) -> void:
	var popup := DamagePopup.new()
	popup._text = str(roundi(amount))
	popup._pixel = 2.0 if amount >= BIG_AMOUNT else 1.0
	popup._delay = BONUS_DELAY if is_bonus else 0.0
	popup._start = at
	popup.modulate = BONUS_COLOR if is_bonus else (BIG_COLOR if amount >= BIG_AMOUNT else NORMAL_COLOR)
	popup.material = FxKit.unshaded()
	popup.z_index = Z
	popup.visible = not is_bonus
	popup.add_to_group(ScreenFx.HIDDEN_GROUP)
	host.add_child(popup)
	popup.global_position = at


## 숫자 하나를 검은 테두리까지 포함해 텍스처로 굽는다. 아래로 갈수록 살짝 어두워 입체감이 난다.
static func _glyph(digit: int) -> ImageTexture:
	if _textures.is_empty():
		for pattern in GLYPHS:
			_textures.append(_bake(pattern))
	return _textures[digit]


static func _bake(pattern: String) -> ImageTexture:
	var image := Image.create(GLYPH_WIDTH + 2, GLYPH_HEIGHT + 2, false, Image.FORMAT_RGBA8)
	for pass_index in 2:
		for i in pattern.length():
			if pattern[i] != "#":
				continue
			var at := Vector2i(i % GLYPH_WIDTH + 1, i / GLYPH_WIDTH + 1)
			if pass_index == 0:
				image.fill_rect(Rect2i(at - Vector2i.ONE, Vector2i(3, 3)), Color(0.04, 0.0, 0.015))
			else:
				var shade: float = lerpf(1.0, 0.72, float(at.y - 1) / (GLYPH_HEIGHT - 1))
				image.set_pixelv(at, Color(shade, shade, shade))
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	_age += delta
	var t: float = _age - _delay
	if t < 0.0:
		return
	visible = true
	var k: float = minf(t / LIFE, 1.0)
	global_position = (_start - Vector2(0.0, RISE * (1.0 - pow(1.0 - k, 3.0)))).round()
	scale = Vector2.ONE * lerpf(POP_SCALE, 1.0, minf(t / POP_TIME, 1.0))
	modulate.a = 1.0 - smoothstep(FADE_FROM, 1.0, k)
	if k >= 1.0:
		queue_free()


func _draw() -> void:
	var advance: float = (GLYPH_WIDTH + 1) * _pixel
	var size := Vector2(GLYPH_WIDTH + 2, GLYPH_HEIGHT + 2) * _pixel
	var from := Vector2(-advance * _text.length() * 0.5, -size.y * 0.5).round()
	for i in _text.length():
		draw_texture_rect(_glyph(int(_text[i])), Rect2(from + Vector2(advance * i, 0.0), size), false)
