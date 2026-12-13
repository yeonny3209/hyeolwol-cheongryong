@tool
class_name SecretGate
extends Usable
## 숨은 틈. 시련의 방으로 들어가거나 거기서 돌아 나온다. 지도에는 나오지 않는다. (GDD 3.10)

const CRACK: Color = Color(0.70, 0.60, 1.0)

@export_file("*.tscn") var target_scene: String = ""
@export var target_mark: StringName = &""
@export var label: String = "틈으로 들어가기"


func hint_text() -> String:
	return label


func use(_user: Player) -> void:
	var here: Room = room()
	if here != null:
		Sfx.play(&"cr_reset", 0.7)
		here.travel(target_scene, target_mark)


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	var pulse: float = 0.45 + 0.35 * sin(_clock * 2.0)
	draw_circle(base + Vector2(0.0, -18.0), 16.0, Color(CRACK, 0.07 + 0.05 * pulse))
	draw_polyline(PackedVector2Array([base + Vector2(1.0, -34.0), base + Vector2(-3.0, -25.0), base + Vector2(3.0, -17.0), base + Vector2(-2.0, -9.0), base + Vector2(1.0, 0.0)]), Color(CRACK, pulse), 2.0)
