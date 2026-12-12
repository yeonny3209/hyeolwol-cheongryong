@tool
class_name WaterZone
extends RoomArea
## 깊은 물. 수중 이동을 얻은 뒤에는 헤엄치고, 얻기 전에 빠지면 직전 안전 지점으로 돌아간다. (GDD 3.2: 4구역 보스 보상)
## 사각형 윗변이 수면이다.

const DEEP: Color = Color(0.03, 0.10, 0.20, 0.78)
const SHALLOW: Color = Color(0.10, 0.32, 0.48, 0.55)
const SURFACE: Color = Color(0.62, 0.88, 1.0, 0.85)
const GLINT: Color = Color(0.85, 0.97, 1.0, 0.6)
const WAVE_HEIGHT: float = 1.5
const WAVE_STEP: float = 8.0
const BANDS: int = 6
## 물결은 이 간격(초)으로만 다시 그린다. 도트 그림이라 차이가 보이지 않는다
const REDRAW_STEP: float = 0.08

var _clock: float = 0.0
var _redraw_left: float = 0.0


func _ready() -> void:
	super()
	z_index = 2


func _process(delta: float) -> void:
	_clock += delta
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = REDRAW_STEP
		queue_redraw()


func _player_entered(player: Player) -> void:
	player.enter_water(self)
	Sfx.play(&"cr_apply", 0.8, -4.0)
	if not player.has_swim():
		var owner_room: Room = room()
		if owner_room != null:
			owner_room.sink_in_water()


func _player_exited(player: Player) -> void:
	player.exit_water(self)


func _draw() -> void:
	for i in BANDS:
		var k: float = float(i) / BANDS
		draw_rect(Rect2(0.0, size.y * k, size.x, size.y / BANDS + 1.0), SHALLOW.lerp(DEEP, k))
	var x: float = 0.0
	while x < size.x:
		var y: float = sin(x * 0.11 + _clock * 2.4) * WAVE_HEIGHT
		draw_rect(Rect2(x, y - 1.0, WAVE_STEP, 2.0), SURFACE)
		if int(x / WAVE_STEP + floor(_clock * 2.0)) % 5 == 0:
			draw_rect(Rect2(x + 2.0, y + 3.0, 3.0, 1.0), GLINT)
		x += WAVE_STEP
