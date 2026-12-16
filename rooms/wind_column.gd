@tool
class_name WindColumn
extends Ladder
## 바람 기둥 (GDD 3.3): 4구역의 병사 영혼들이 하늬 곁에 남긴 바람 계단. 바람 계단을 얻어야 기둥 안에서
## 위아래 키로 오르내린다. 얻기 전에는 희미한 바람 무늬로만 보이고 아무 힘이 없다.

const SPIRAL: Color = Color(0.72, 0.96, 0.92)
const RISE_SPEED: float = 34.0
const STREAKS: int = 7

var _clock: float = 0.0
var _active: bool = true


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		_active = GameState.has_ability(GameState.ABILITY_WIND_STEPS)
		# 얻기 전에는 사다리로 찾히지도 않는다 (위 문으로 들어와도 기둥에 매달리지 않게)
		if not _active:
			remove_from_group(GROUP)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _player_entered(player: Player) -> void:
	if _active:
		super(player)


func _player_exited(player: Player) -> void:
	player.clear_ladder(self)


func _draw() -> void:
	var cx: float = size.x * 0.5
	var top: float = GRAB_ABOVE - 10.0
	var strength: float = 1.0 if _active else 0.22
	draw_rect(Rect2(cx - HALF_WIDTH - 2.0, top, HALF_WIDTH * 2.0 + 4.0, size.y - top), Color(SPIRAL, 0.05 * strength))
	for i in STREAKS:
		var t: float = fmod(_clock * RISE_SPEED / maxf(size.y, 1.0) + float(i) / STREAKS, 1.0)
		var y: float = lerpf(size.y, top, t)
		var sway: float = sin(_clock * 3.0 + i * 1.7) * HALF_WIDTH
		draw_line(Vector2(cx + sway - 4.0, y + 6.0), Vector2(cx + sway + 4.0, y - 6.0), Color(SPIRAL, 0.5 * strength * sin(t * PI)), 1.2)
