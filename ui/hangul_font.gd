class_name HangulFont
extends RefCounted
## 임시 HUD에 쓰는 한글 몇 글자를 직접 찍은 도트 글꼴. 정식 글꼴을 정하면 이 파일은 지운다.
## 웹 브라우저에서는 컴퓨터에 깔린 글꼴을 쓸 수 없어, 엔진 기본 글꼴에 없는 한글이 네모로 나온다.

const CELL: Vector2i = Vector2i(10, 11)
const ADVANCE: float = 11.0
## 한글은 영문보다 키가 커서 기준선 아래로 조금 내려야 옆의 영문과 가운데가 맞는다
const ASCENT: float = 9.0
const DESCENT: float = 2.0
## 한 글자가 한 줄이다. 빗금은 줄바꿈, #은 칠하는 칸이다.
const GLYPHS: Dictionary = {
	"혈": "..##....#./######..#./.####.###./.#..#...#./.####.###./........#./.########./........#./.########./.#......../.########.",
	"월": "..###...#./.#...#..#./..###...#./#######.#./...#..###./...#....#./.########./........#./.########./.#......../.########.",
	"청": "..##....#./######..#./..##..###./.#..#...#./#....#..#./........#./...####.../..#....#../..#....#../..#....#../...####...",
	"룡": ".########./........#./.########./.#......../.########./...#..#.../##########/...####.../..#....#../..#....#../...####...",
	"용": "...####.../..#....#../..#....#../...####.../...#..#.../##########/........../...####.../..#....#../..#....#../...####...",
	"전": "........#./######..#./..##..###./..##....#./.#..#...#./#....#..#./........#./.#......../.#......../.#......../.########.",
	"환": "..##....#./######..#./.####...#./.#..#...##/.####...#./..##....#./#######.#./........#./.#......../.#......../.########.",
	"임": "..###...#./.#...#..#./.#...#..#./.#...#..#./..###...#./........#./.########./.#......#./.#......#./.#......#./.########.",
	"시": "...#....#./...#....#./...#....#./...#....#./..#.#...#./..#.#...#./.#...#..#./.#...#..#./#.....#.#./........#./........#.",
	"각": "#####...#./....#...#./....#...#./...#....##/..#.....#./##......#./........../.########./........#./........#./........#.",
	"성": "..#.....#./..#.....#./..#...###./.#.#....#./#...#...#./........#./...####.../..#....#../..#....#../..#....#../...####...",
}

static var _font: FontFile


## 기본 글꼴에 없는 글자를 여기서 찾게 한다. 여러 번 불러도 한 번만 만든다.
static func install() -> void:
	if _font != null:
		return
	_font = _build()
	ThemeDB.fallback_font.fallbacks = [_font] as Array[Font]


static func _build() -> FontFile:
	var font := FontFile.new()
	var size := Vector2i(CELL.y, 0)
	font.fixed_size = CELL.y
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.set_cache_ascent(0, CELL.y, ASCENT)
	font.set_cache_descent(0, CELL.y, DESCENT)
	font.set_texture_image(0, size, 0, _paint())
	var index: int = 0
	for letter: String in GLYPHS:
		var code: int = letter.unicode_at(0)
		font.set_glyph_advance(0, CELL.y, code, Vector2(ADVANCE, 0.0))
		font.set_glyph_offset(0, size, code, Vector2(0.0, -ASCENT))
		font.set_glyph_size(0, size, code, Vector2(CELL))
		font.set_glyph_uv_rect(0, size, code, Rect2(index * (CELL.x + 1), 0.0, CELL.x, CELL.y))
		font.set_glyph_texture_idx(0, size, code, 0)
		index += 1
	return font


## 모든 글자를 한 줄로 늘어놓은 그림. 글자 사이는 한 칸 띄워 옆 글자가 번져 들지 않게 한다.
static func _paint() -> Image:
	var sheet := Image.create(GLYPHS.size() * (CELL.x + 1), CELL.y, false, Image.FORMAT_LA8)
	sheet.fill(Color(1.0, 1.0, 1.0, 0.0))
	var left: int = 0
	for letter: String in GLYPHS:
		var rows: PackedStringArray = (GLYPHS[letter] as String).split("/")
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					sheet.set_pixel(left + x, y, Color.WHITE)
		left += CELL.x + 1
	return sheet
