class_name BlockerHint
extends Usable
## 길을 막는 것(쇠살 문, 안개 벽) 앞에서 상호작용(W)하면 여는 방법을 알려 준다.
## 막는 것이 스스로 달아 두므로 방 씬에는 따로 놓지 않는다. 길이 열리면 안내도 사라진다.

## 막는 것 양옆으로 안내가 닿는 거리 (벽에 붙어 서지 않아도 뜨게)
const REACH: float = 36.0
const HINT_LABEL: String = "막힌 길"

var _blocker: Node2D


## blocker 곁에 안내 구역을 만든다. blocker는 Gate나 FogWall이다.
static func attach(blocker: Node2D, blocker_size: Vector2) -> BlockerHint:
	var hint := BlockerHint.new()
	hint._blocker = blocker
	hint.name = &"BlockerHint"
	hint.position = Vector2(-REACH, 0.0)
	hint.size = Vector2(blocker_size.x + REACH * 2.0, blocker_size.y)
	blocker.add_child(hint)
	return hint


func hint_text() -> String:
	return HINT_LABEL if not Story.block_lines(_blocker).is_empty() else ""


func use(_user: Player) -> void:
	_talk(Story.block_lines(_blocker))
