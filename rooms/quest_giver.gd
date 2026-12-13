@tool
class_name QuestGiver
extends Usable
## 부탁을 하는 주민 (GDD 3.9). 처음 말을 걸면 부탁을 받고, 다 해 오면 보상을 준다.

const MARK: Color = Color(1.0, 0.85, 0.35)

@export var quest: StringName = &""


func hint_text() -> String:
	return "이야기"


func use(_user: Player) -> void:
	var data: QuestData = Quests.data(quest)
	if data == null:
		return
	match Quests.state(quest):
		Quests.State.NONE:
			Quests.accept(quest)
			_talk(_lines(data, data.offer))
		Quests.State.ACTIVE:
			if Quests.complete(quest):
				var lines: Array = _lines(data, data.thanks)
				lines.append(["", _reward_text(data)])
				Sfx.play(&"cr_reset")
				_talk(lines)
			else:
				var lines: Array = _lines(data, data.waiting)
				lines.append(["", "%s  %d / %d" % [data.target_name, Quests.progress(quest), data.count]])
				_talk(lines)
		Quests.State.DONE:
			_talk(_lines(data, data.thanks.slice(0, 1)))


func _lines(data: QuestData, texts: PackedStringArray) -> Array:
	var lines: Array = []
	for text in texts:
		lines.append([data.giver, text])
	return lines


func _reward_text(data: QuestData) -> String:
	var parts: PackedStringArray = []
	if data.reward_coins > 0:
		parts.append("엽전 %d닢" % data.reward_coins)
	if data.reward_stones > 0:
		parts.append("영석 %d개" % data.reward_stones)
	if data.reward_charm != &"":
		parts.append(Loadout.charm(data.reward_charm).display_name)
	return "받았다: " + ", ".join(parts)


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	var hue: float = fmod(absf(float(quest.hash())) * 0.000137, 1.0)
	draw_person(base, Color.from_hsv(hue, 0.35, 0.5), Color(0.20, 0.18, 0.20))
	if Engine.is_editor_hint():
		return
	# 새 부탁은 느낌표, 다 해 온 부탁은 동그라미가 머리 위에 뜬다
	var top: Vector2 = base + Vector2(0.0, -48.0 + sin(_clock * 3.0) * 1.5)
	if Quests.state(quest) == Quests.State.NONE:
		draw_rect(Rect2(top + Vector2(-1.5, -7.0), Vector2(3.0, 7.0)), MARK)
		draw_rect(Rect2(top + Vector2(-1.5, 2.0), Vector2(3.0, 3.0)), MARK)
	elif Quests.ready_to_report(quest):
		draw_arc(top, 4.0, 0.0, TAU, 16, MARK, 2.0)
