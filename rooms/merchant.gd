@tool
class_name Merchant
extends Usable
## 쉼터 곁의 봇짐장수. 영석과 단심환, 부적을 엽전으로 판다. (GDD 3.7)


func hint_text() -> String:
	return "거래"


func use(user: Player) -> void:
	_busy = true
	_hint.visible = false
	var menu: ShopMenu = ShopMenu.open_for(self, user)
	await menu.closed
	_busy = false
	_rest = REOPEN_GUARD


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	draw_rect(Rect2(base + Vector2(5.0, -26.0), Vector2(12.0, 18.0)), Color(0.45, 0.30, 0.18))
	draw_rect(Rect2(base + Vector2(5.0, -20.0), Vector2(12.0, 2.0)), Color(0.25, 0.16, 0.10))
	draw_person(base, Color(0.36, 0.40, 0.30), Color(0.62, 0.52, 0.30))
