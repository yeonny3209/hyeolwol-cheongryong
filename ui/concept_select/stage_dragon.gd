class_name StageDragon
extends DragonSerpent
## 선택 화면에서 주인공을 감아 도는 큰 용. 바다에서 솟아 등 뒤로 돌아 오르고, 머리는 주인공의 어깨 너머로 내려다본다.

const BONES: int = 72
const GIRTH: float = 17.0
const LENGTH: float = 760.0
const Z_BACK: int = -3
const Z_FRONT: int = 7
## 몸이 지나는 길 (무대 좌표, 머리부터 꼬리까지). 세 번째 값은 앞(+1)과 뒤(-1)다.
const PATH: Array[Vector3] = [
	Vector3(58.0, -214.0, 1.0), Vector3(88.0, -250.0, 1.0), Vector3(138.0, -236.0, 1.0), Vector3(150.0, -178.0, 0.6),
	Vector3(104.0, -132.0, -0.5), Vector3(20.0, -112.0, -1.0), Vector3(-76.0, -100.0, -1.0), Vector3(-134.0, -60.0, -0.4),
	Vector3(-104.0, -14.0, 0.8), Vector3(-10.0, 8.0, 1.0), Vector3(96.0, 22.0, 1.0), Vector3(170.0, 60.0, 1.0),
]
const SWAY: float = 7.0
const ROAR_TIME: float = 1.1

## 골라진 정도(0~1). 눈빛과 갈기가 거세진다.
var rage: float = 0.0

var _roar_left: float = 0.0


static func coil_around(host: Node) -> StageDragon:
	var serpent := StageDragon.new()
	host.add_child(serpent)
	serpent.setup(GIRTH, LENGTH, Z_BACK, Z_FRONT, CheongryongFx.JADE)
	return serpent


func roar() -> void:
	_roar_left = ROAR_TIME


func _process(delta: float) -> void:
	super(delta)
	_roar_left = maxf(_roar_left - delta, 0.0)
	var cry: float = sin(minf(1.0 - _roar_left / ROAR_TIME, 1.0) * PI) if _roar_left > 0.0 else 0.0
	jaw = maxf(cry, 0.10 + 0.08 * sin(_clock * 1.3) + 0.16 * rage)
	wind = 0.35 + 0.15 * sin(_clock * 0.9) + 0.4 * maxf(cry, rage * 0.5)
	flare = cry * 0.55
	_lay()


func _lay() -> void:
	var line := PackedVector2Array()
	var sides := PackedFloat32Array()
	for i in BONES:
		var t: float = float(i) / (BONES - 1) * (PATH.size() - 1)
		var k: int = mini(int(t), PATH.size() - 2)
		var at: Vector3 = _between(k, t - k)
		# 머리에서 꼬리로 흘러가는 물결만큼 몸이 꿈틀댄다
		var drift := Vector2(sin(_clock * 1.15 - i * 0.13), cos(_clock * 0.95 - i * 0.17)) * SWAY
		line.append(Vector2(at.x, at.y) + drift)
		sides.append(at.z)
	pose(line, sides)


## 이웃한 네 점을 지나는 매끈한 곡선
func _between(k: int, t: float) -> Vector3:
	var a: Vector3 = PATH[maxi(k - 1, 0)]
	var d: Vector3 = PATH[mini(k + 2, PATH.size() - 1)]
	return PATH[k].cubic_interpolate(PATH[k + 1], a, d, t)
