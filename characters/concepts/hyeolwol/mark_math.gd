class_name MarkMath
extends RefCounted
## 표식 폭발 피해 계산. 씬과 무관한 순수 함수라 값만으로 검증할 수 있다.


## 터뜨린 표식 개수 기준 폭발 피해. 보스면 최대 체력의 cap_ratio를 넘지 못한다. (GDD 7.2, 7.6)
static func burst_damage(count: int, per_mark: float, base: float, is_boss: bool, max_hp: float, cap_ratio: float) -> float:
	var damage: float = count * per_mark * base
	if is_boss:
		damage = minf(damage, max_hp * cap_ratio)
	return damage


## 가상 커서에서 range_px 안에 있는 후보 중 가장 가까운 것의 인덱스. 없으면 -1.
static func nearest_within(points: Array[Vector2], cursor: Vector2, range_px: float) -> int:
	var index: int = RedMove.nearest_index(points, cursor)
	if index < 0 or points[index].distance_to(cursor) > range_px:
		return -1
	return index
