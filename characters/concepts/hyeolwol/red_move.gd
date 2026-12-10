class_name RedMove
extends RefCounted
## Q 붉은 이동(GDD 7.4)의 순수 계산. 씬과 물리에 의존하지 않아 값만으로 검증할 수 있다.


## 후보 중심점들 가운데 커서에 가장 가까운 것의 위치(인덱스)를 돌려준다. 후보가 없으면 -1.
## 거리는 월드 좌표 기준이다. (GDD 7.4)
static func nearest_index(points: Array[Vector2], cursor: Vector2) -> int:
	var best: int = -1
	var best_dist: float = INF
	for i in points.size():
		var dist: float = points[i].distance_squared_to(cursor)
		if dist < best_dist:
			best_dist = dist
			best = i
	return best


## 대상 앞(이동해 온 쪽) offset만큼 떨어진 도착 x. 같은 x에 있으면 바라보던 쪽의 반대편에서 온 것으로 본다.
## last_side가 0이 아니면(직전 Q가 있으면) 그 반대편에 도착한다. 좌우를 번갈아 넘나들게 하려는 요청 사항이다.
static func arrival_side(player_x: float, target_x: float, player_facing: int, last_side: int = 0) -> int:
	if last_side != 0:
		return -last_side
	var side: int = int(signf(player_x - target_x))
	return side if side != 0 else -player_facing
