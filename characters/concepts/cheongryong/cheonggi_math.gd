class_name CheonggiMath
extends RefCounted
## 청룡(GDD 8장)의 순수 계산. 씬과 무관해 값만으로 검증할 수 있다.

## 프레임 시간을 더하다 생기는 미세한 오차로 한 프레임 늦게 줄어드는 것을 막는다.
const TIME_EPSILON: float = 0.0001


## 마지막 스킬 뒤 idle초가 지났을 때 남은 청기. 유지 시간이 끝나면 decay초마다 하나씩 줄어든다. (8.2)
static func remaining(count: int, idle: float, hold: float, decay: float) -> int:
	if idle <= hold or decay <= 0.0:
		return count
	return maxi(count - int((idle - hold) / decay + TIME_EPSILON), 0)


## 스킬을 쓰는 순간의 청기가 가득이면 쿨타임 초기화가 터진다. 그 스킬의 적립은 없다. (8.2)
static func triggers_reset(count_before: int, maximum: int) -> bool:
	return count_before >= maximum


## 청기 1개마다 늘어나는 배율 (Q의 피해, 용 상태의 터뜨림)
static func scaled(base: float, per_cheonggi: float, cheonggi: int) -> float:
	return base + per_cheonggi * cheonggi


## 푸른 용의 각성 중에는 모든 스킬의 쿨타임이 cut만큼 짧아지고 floor_time보다 짧아지지는 않는다. (8.4 R)
static func cooldown(base: float, cut: float, floor_time: float) -> float:
	return maxf(base - cut, minf(floor_time, base))


## 커서가 사거리 밖이면 사거리 끝으로 당긴다. (8.4 Shift)
static func clamp_to_range(from: Vector2, cursor: Vector2, reach: float) -> Vector2:
	return from + (cursor - from).limit_length(reach)


## 가장 먼저 닿는 후보의 번호. distances는 물줄기가 나가는 쪽(옆이나 위)으로 잰 거리(px)다. 후보가 없으면 -1.
static func nearest(distances: Array[float]) -> int:
	var best: int = -1
	for i in distances.size():
		if best < 0 or distances[i] < distances[best]:
			best = i
	return best
