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


## 패드: 스틱 방향과 이루는 각이 가장 작은 후보. 각이 같으면 가까운 쪽. (GDD 4장)
static func nearest_to_direction(points: Array[Vector2], from: Vector2, direction: Vector2) -> int:
	var best: int = -1
	var best_angle: float = INF
	var best_dist: float = INF
	for i in points.size():
		var offset: Vector2 = points[i] - from
		var angle: float = absf(direction.angle_to(offset))
		var dist: float = offset.length()
		if angle < best_angle - 0.001 or (angle < best_angle + 0.001 and dist < best_dist):
			best = i
			best_angle = angle
			best_dist = dist
	return best


## 패드에서 스틱 입력이 없을 때: 바라보는 쪽에 있는 가장 가까운 후보. 그쪽에 없으면 -1. (GDD 4장)
static func nearest_in_front(points: Array[Vector2], from: Vector2, facing: int) -> int:
	var best: int = -1
	var best_dist: float = INF
	for i in points.size():
		var offset: Vector2 = points[i] - from
		if offset.x * facing >= 0.0 and offset.length() < best_dist:
			best = i
			best_dist = offset.length()
	return best


static func path_length(line: PackedVector2Array) -> float:
	var total: float = 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	return total


## 꺾인 길을 같은 간격의 점 count + 1개로 다시 나눈다. 잔상과 검기가 고르게 놓인다.
static func resample(line: PackedVector2Array, count: int) -> PackedVector2Array:
	var result := PackedVector2Array([line[0]])
	var step: float = path_length(line) / count
	var walked: float = 0.0
	var index: int = 1
	for i in range(1, count):
		var goal: float = step * i
		while index < line.size() - 1 and walked + line[index].distance_to(line[index - 1]) < goal:
			walked += line[index].distance_to(line[index - 1])
			index += 1
		var length: float = maxf(line[index].distance_to(line[index - 1]), 0.001)
		result.append(line[index - 1].lerp(line[index], (goal - walked) / length))
	result.append(line[-1])
	return result
