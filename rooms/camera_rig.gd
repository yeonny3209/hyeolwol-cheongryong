class_name CameraRig
extends Camera2D
## 주인공을 따라가는 카메라. 바라보는 쪽을 조금 앞서 비추고(달리면 더), 빠르게 떨어질 때는 아래를 더 보여 준다.
## 홱 돌지 않게 부드럽게 따라간다. 흔들림과 밀림(ScreenFx)은 offset을 쓰므로 여기서는 position만 움직인다.
## 주인공의 자식이라 순간이동(Q, 문)에는 그대로 붙어 간다.

## 플레이어 몸 중심이 발보다 이만큼 위라 카메라도 그만큼 올려 잡는다
const LIFT: float = -20.0
## 바라보는 쪽으로 앞서 비추는 거리. 서 있을 때는 STAND_SHARE만큼만 앞선다.
const LOOK_AHEAD: float = 36.0
const STAND_SHARE: float = 0.4
const AHEAD_RATE: float = 2.4
## 이 속도(px/s)보다 빨리 떨어지면 아래를 더 본다 (떨어질 곳을 미리 보여 준다)
const FALL_FROM: float = 220.0
const FALL_LOOK: float = 0.16
const FALL_LOOK_MAX: float = 48.0
const FALL_RATE: float = 4.0
const RISE_RATE: float = 2.0
const FULL_RUN: float = 120.0

var _ahead: float = 0.0
var _below: float = 0.0


func _ready() -> void:
	position = Vector2(0.0, LIFT)


func _process(delta: float) -> void:
	var player := get_parent() as Player
	if player == null:
		return
	var run: float = clampf(absf(player.velocity.x) / FULL_RUN, 0.0, 1.0)
	var ahead_goal: float = player.facing * LOOK_AHEAD * lerpf(STAND_SHARE, 1.0, run)
	_ahead = lerpf(_ahead, ahead_goal, 1.0 - exp(-AHEAD_RATE * delta))
	var falling: float = player.velocity.y - FALL_FROM if not player.is_on_floor() else 0.0
	var below_goal: float = clampf(falling * FALL_LOOK, 0.0, FALL_LOOK_MAX)
	var rate: float = FALL_RATE if below_goal > _below else RISE_RATE
	_below = lerpf(_below, below_goal, 1.0 - exp(-rate * delta))
	position = Vector2(roundf(_ahead), LIFT + roundf(_below))


## 방에 막 들어왔을 때처럼 앞섬 없이 곧바로 제자리에 둔다
func settle() -> void:
	var player := get_parent() as Player
	_ahead = player.facing * LOOK_AHEAD * STAND_SHARE if player != null else 0.0
	_below = 0.0
	position = Vector2(roundf(_ahead), LIFT)
