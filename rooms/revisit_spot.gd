@tool
class_name RevisitSpot
extends RoomArea
## 다시 찾았을 때의 장면 (GDD 2.6). 그 보스를 쓰러뜨린 뒤에만 나타나고, 다가가면 한 번 이야기가 흐른다.
## stele: 소랑이 쓰러진 자리의 '일류 검사 소랑' 석비, scale: 호수 위의 푸른 비늘,
## flag: 병사가 사라진 성벽에 홀로 흔들리는 깃발, son: 돌아와 종탑 앞에 선 종지기의 아들

const STONE: Color = Color(0.46, 0.47, 0.50)
const STONE_LIT: Color = Color(0.62, 0.63, 0.66)
const CARVE: Color = Color(0.20, 0.20, 0.24)
const SCALE_BLUE: Color = Color(0.36, 0.78, 0.92)
const POLE: Color = Color(0.30, 0.22, 0.16)
const BANNER: Color = Color(0.72, 0.16, 0.14)
const ROBE: Color = Color(0.40, 0.33, 0.27)
const SKIN: Color = Color(0.86, 0.72, 0.60)
const HAIR: Color = Color(0.10, 0.09, 0.10)

@export var key: StringName = &""

var _clock: float = 0.0
var _shown: bool = true
var _inside: bool = false
var _playing: bool = false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_shown = GameState.boss_defeated(Story.revisit_boss(key))
	visible = _shown


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not _shown or _playing or not _inside or SaveManager.data == null:
		return
	if SaveManager.data.has_seen(Story.SEEN_REVISIT % key):
		return
	_play()


func _play() -> void:
	_playing = true
	var box: DialogueBox = DialogueBox.play(self, Story.revisit(key, GameState.concept))
	await box.finished
	SaveManager.data.see(Story.SEEN_REVISIT % key)
	SaveManager.save()
	_playing = false


func _player_entered(_player: Player) -> void:
	_inside = true


func _player_exited(_player: Player) -> void:
	_inside = false


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	match key:
		&"stele": _draw_stele(base)
		&"scale": _draw_scale(base)
		&"flag": _draw_flag(base)
		&"son": _draw_son(base)


## 작은 석비. 세로로 새긴 글자 줄이 보인다.
func _draw_stele(base: Vector2) -> void:
	draw_rect(Rect2(base + Vector2(-12.0, -5.0), Vector2(24.0, 5.0)), STONE.darkened(0.3))
	draw_rect(Rect2(base + Vector2(-8.0, -38.0), Vector2(16.0, 33.0)), STONE)
	draw_rect(Rect2(base + Vector2(-8.0, -38.0), Vector2(2.0, 33.0)), STONE_LIT)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-8.0, -38.0), base + Vector2(0.0, -43.0), base + Vector2(8.0, -38.0)]), STONE_LIT)
	for i in 6:
		draw_rect(Rect2(base + Vector2(-1.0, -34.0 + i * 4.6), Vector2(2.5, 3.0)), CARVE)


## 물 위에 떠서 천천히 숨 쉬는 푸른 비늘
func _draw_scale(base: Vector2) -> void:
	var at: Vector2 = base + Vector2(0.0, -14.0 + sin(_clock * 1.6) * 2.0)
	draw_circle(at, 14.0 + sin(_clock * 2.0) * 2.0, Color(SCALE_BLUE, 0.12))
	draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -7.0), at + Vector2(6.0, -1.0), at + Vector2(3.0, 6.0), at + Vector2(-3.0, 6.0), at + Vector2(-6.0, -1.0)]), SCALE_BLUE)
	draw_line(at + Vector2(0.0, -5.0), at + Vector2(0.0, 5.0), SCALE_BLUE.lightened(0.4), 1.0)


## 홀로 흔들리는 깃발
func _draw_flag(base: Vector2) -> void:
	draw_rect(Rect2(base + Vector2(-1.5, -70.0), Vector2(3.0, 70.0)), POLE)
	var points := PackedVector2Array()
	for i in 8:
		var t: float = float(i) / 7.0
		points.append(base + Vector2(1.5 + t * 34.0, -68.0 + sin(_clock * 2.6 - t * 4.0) * 3.0 * t))
	for i in range(7, -1, -1):
		var t: float = float(i) / 7.0
		points.append(base + Vector2(1.5 + t * 34.0, -48.0 + sin(_clock * 2.6 - t * 4.0) * 3.0 * t))
	draw_colored_polygon(points, BANNER)


## 종탑 앞에 선 사내: 낡은 봇짐을 멘 나그네 차림
func _draw_son(base: Vector2) -> void:
	draw_line(base + Vector2(-2.5, -12.0), base + Vector2(-3.0, 0.0), ROBE.darkened(0.3), 3.0)
	draw_line(base + Vector2(2.5, -12.0), base + Vector2(3.0, 0.0), ROBE.darkened(0.3), 3.0)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-5.0, -30.0), base + Vector2(5.0, -30.0), base + Vector2(7.0, -10.0), base + Vector2(-7.0, -10.0)]), ROBE)
	draw_rect(Rect2(base + Vector2(-10.0, -28.0), Vector2(6.0, 12.0)), ROBE.lightened(0.2))
	draw_circle(base + Vector2(0.5, -34.0), 4.4, SKIN)
	draw_circle(base + Vector2(-0.5, -37.0), 3.6, HAIR)
	draw_circle(base + Vector2(-0.5, -40.5), 1.6, HAIR)
