class_name WorldMap
extends RefCounted
## 세계 지도 자료. tools/world_gen.py가 만든다. 손으로 고치지 말고 생성기를 고친다.

## 지도 한 칸의 크기 (방 크기는 이 칸의 배수다)
const CELL: Vector2 = Vector2(320, 180)
const ZONE_NAMES: Array[String] = ["설송암", "풍령촌과 낙엽 고개", "월죽림", "경호 수몰 사원", "적월성", "천수문 옛터", "천문"]

## 방 이름 → 구역, 이름, 칸 위치 [x, y, 너비, 높이], 문 [방향, 몇 번째, 이어진 방], 쉼터/보스/체력 아이템 여부, 보스 번호
const ROOMS: Dictionary = {
	"z0_01": {"zone": 0, "name": "설송암 앞마당", "cell": [0, 20, 6, 2], "doors": [["R", 1, "z0_02"]], "shelter": false, "boss": false, "item": false, "boss_id": 0},
	"z0_02": {"zone": 0, "name": "산길", "cell": [6, 19, 8, 3], "doors": [["L", 2, "z0_01"], ["R", 0, "z0_03"]], "shelter": false, "boss": false, "item": false, "boss_id": 0},
	"z0_03": {"zone": 0, "name": "바람집", "cell": [14, 18, 4, 2], "doors": [["L", 1, "z0_02"], ["R", 1, "z1_01"]], "shelter": true, "boss": false, "item": false, "boss_id": 0},
	"z1_01": {"zone": 1, "name": "풍령촌 어귀", "cell": [18, 18, 8, 2], "doors": [["L", 1, "z0_03"], ["R", 1, "z1_02"]], "shelter": true, "boss": false, "item": false, "boss_id": 1},
	"z1_02": {"zone": 1, "name": "종탑 마당", "cell": [26, 16, 6, 4], "doors": [["L", 3, "z1_01"], ["R", 0, "z1_03"], ["R", 3, "z1_04"], ["B", 2, "z1_10"]], "shelter": false, "boss": false, "item": false, "boss_id": 1},
	"z1_03": {"zone": 1, "name": "마을 뒤 들길", "cell": [32, 15, 8, 2], "doors": [["L", 1, "z1_02"], ["R", 1, "z1_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 1},
	"z1_04": {"zone": 1, "name": "덩굴 샛길", "cell": [32, 18, 8, 2], "doors": [["L", 1, "z1_02"], ["R", 1, "z1_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 1},
	"z1_05": {"zone": 1, "name": "낙엽 비탈", "cell": [40, 16, 4, 4], "doors": [["L", 0, "z1_03"], ["L", 3, "z1_04"], ["R", 1, "z1_06"]], "shelter": false, "boss": false, "item": false, "boss_id": 1},
	"z1_06": {"zone": 1, "name": "멧돼지 언덕", "cell": [44, 16, 8, 2], "doors": [["L", 1, "z1_05"], ["R", 1, "z1_07"]], "shelter": false, "boss": false, "item": false, "boss_id": 1},
	"z1_07": {"zone": 1, "name": "고갯길 사당", "cell": [52, 16, 6, 2], "doors": [["L", 1, "z1_06"], ["R", 1, "z1_08"]], "shelter": true, "boss": false, "item": false, "boss_id": 1},
	"z1_08": {"zone": 1, "name": "낙엽 고개 마루", "cell": [58, 16, 6, 2], "doors": [["L", 1, "z1_07"], ["R", 1, "z1_09"]], "shelter": false, "boss": false, "item": false, "boss_id": 1},
	"z1_09": {"zone": 1, "name": "사당 앞 종귀의 터", "cell": [64, 15, 6, 3], "doors": [["L", 2, "z1_08"], ["R", 2, "z2_01"]], "shelter": false, "boss": true, "item": false, "boss_id": 1},
	"z1_10": {"zone": 1, "name": "마른 우물", "cell": [27, 20, 4, 2], "doors": [["T", 1, "z1_02"]], "shelter": false, "boss": false, "item": true, "boss_id": 1},
	"z2_01": {"zone": 2, "name": "월죽림 어귀", "cell": [70, 16, 8, 2], "doors": [["L", 1, "z1_09"], ["R", 1, "z2_02"]], "shelter": true, "boss": false, "item": false, "boss_id": 2},
	"z2_02": {"zone": 2, "name": "달빛 대숲", "cell": [78, 14, 6, 4], "doors": [["L", 3, "z2_01"], ["R", 0, "z2_03"], ["R", 3, "z2_04"], ["B", 2, "z2_10"]], "shelter": false, "boss": false, "item": false, "boss_id": 2},
	"z2_03": {"zone": 2, "name": "검로", "cell": [84, 13, 8, 2], "doors": [["L", 1, "z2_02"], ["R", 1, "z2_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 2},
	"z2_04": {"zone": 2, "name": "대숲 샛길", "cell": [84, 16, 8, 2], "doors": [["L", 1, "z2_02"], ["R", 1, "z2_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 2},
	"z2_05": {"zone": 2, "name": "바람 우는 비탈", "cell": [92, 14, 4, 4], "doors": [["L", 0, "z2_03"], ["L", 3, "z2_04"], ["R", 1, "z2_06"]], "shelter": false, "boss": false, "item": false, "boss_id": 2},
	"z2_06": {"zone": 2, "name": "검귀의 무덤", "cell": [96, 14, 8, 2], "doors": [["L", 1, "z2_05"], ["R", 1, "z2_07"]], "shelter": false, "boss": false, "item": false, "boss_id": 2},
	"z2_07": {"zone": 2, "name": "대숲 쉼터", "cell": [104, 14, 6, 2], "doors": [["L", 1, "z2_06"], ["R", 1, "z2_08"]], "shelter": true, "boss": false, "item": false, "boss_id": 2},
	"z2_08": {"zone": 2, "name": "안개 골짜기", "cell": [110, 14, 6, 2], "doors": [["L", 1, "z2_07"], ["R", 1, "z2_09"]], "shelter": false, "boss": false, "item": false, "boss_id": 2},
	"z2_09": {"zone": 2, "name": "소랑의 대숲", "cell": [116, 13, 6, 3], "doors": [["L", 2, "z2_08"], ["R", 2, "z3_01"]], "shelter": false, "boss": true, "item": false, "boss_id": 2},
	"z2_10": {"zone": 2, "name": "숨은 검총", "cell": [79, 18, 4, 2], "doors": [["T", 1, "z2_02"]], "shelter": false, "boss": false, "item": true, "boss_id": 2},
	"z3_01": {"zone": 3, "name": "호숫가 나루", "cell": [122, 14, 8, 2], "doors": [["L", 1, "z2_09"], ["R", 1, "z3_02"]], "shelter": true, "boss": false, "item": false, "boss_id": 3},
	"z3_02": {"zone": 3, "name": "연꽃 법당", "cell": [130, 12, 6, 4], "doors": [["L", 3, "z3_01"], ["R", 0, "z3_03"], ["R", 3, "z3_04"], ["B", 2, "z3_10"]], "shelter": false, "boss": false, "item": false, "boss_id": 3},
	"z3_03": {"zone": 3, "name": "물에 잠긴 회랑", "cell": [136, 11, 8, 2], "doors": [["L", 1, "z3_02"], ["R", 1, "z3_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 3},
	"z3_04": {"zone": 3, "name": "잠긴 샛문", "cell": [136, 14, 8, 2], "doors": [["L", 1, "z3_02"], ["R", 1, "z3_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 3},
	"z3_05": {"zone": 3, "name": "사원 탑", "cell": [144, 12, 4, 4], "doors": [["L", 0, "z3_03"], ["L", 3, "z3_04"], ["R", 1, "z3_06"]], "shelter": false, "boss": false, "item": false, "boss_id": 3},
	"z3_06": {"zone": 3, "name": "깊은 물길", "cell": [148, 12, 8, 2], "doors": [["L", 1, "z3_05"], ["R", 1, "z3_07"]], "shelter": false, "boss": false, "item": false, "boss_id": 3},
	"z3_07": {"zone": 3, "name": "수몰 쉼터", "cell": [156, 12, 6, 2], "doors": [["L", 1, "z3_06"], ["R", 1, "z3_08"]], "shelter": true, "boss": false, "item": false, "boss_id": 3},
	"z3_08": {"zone": 3, "name": "거북 샘 회랑", "cell": [162, 12, 6, 2], "doors": [["L", 1, "z3_07"], ["R", 1, "z3_09"]], "shelter": false, "boss": false, "item": false, "boss_id": 3},
	"z3_09": {"zone": 3, "name": "청연의 호수", "cell": [168, 11, 8, 3], "doors": [["L", 2, "z3_08"], ["R", 2, "z4_01"]], "shelter": false, "boss": true, "item": false, "boss_id": 3},
	"z3_10": {"zone": 3, "name": "물밑 사리탑", "cell": [131, 16, 4, 2], "doors": [["T", 1, "z3_02"]], "shelter": false, "boss": false, "item": true, "boss_id": 3},
	"z4_01": {"zone": 4, "name": "적월성 성문", "cell": [176, 12, 8, 2], "doors": [["L", 1, "z3_09"], ["R", 1, "z4_02"]], "shelter": true, "boss": false, "item": false, "boss_id": 4},
	"z4_02": {"zone": 4, "name": "성벽 위", "cell": [184, 10, 6, 4], "doors": [["L", 3, "z4_01"], ["R", 0, "z4_03"], ["R", 3, "z4_04"], ["B", 2, "z4_10"]], "shelter": false, "boss": false, "item": false, "boss_id": 4},
	"z4_03": {"zone": 4, "name": "노을 성루", "cell": [190, 9, 8, 2], "doors": [["L", 1, "z4_02"], ["R", 1, "z4_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 4},
	"z4_04": {"zone": 4, "name": "무너진 성벽 샛길", "cell": [190, 12, 8, 2], "doors": [["L", 1, "z4_02"], ["R", 1, "z4_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 4},
	"z4_05": {"zone": 4, "name": "서쪽 망루", "cell": [198, 10, 4, 4], "doors": [["L", 0, "z4_03"], ["L", 3, "z4_04"], ["R", 1, "z4_06"]], "shelter": false, "boss": false, "item": false, "boss_id": 4},
	"z4_06": {"zone": 4, "name": "병영 마당", "cell": [202, 10, 8, 2], "doors": [["L", 1, "z4_05"], ["R", 1, "z4_07"]], "shelter": false, "boss": false, "item": false, "boss_id": 4},
	"z4_07": {"zone": 4, "name": "성 안 쉼터", "cell": [210, 10, 6, 2], "doors": [["L", 1, "z4_06"], ["R", 1, "z4_08"]], "shelter": true, "boss": false, "item": false, "boss_id": 4},
	"z4_08": {"zone": 4, "name": "철퇴 부장의 방", "cell": [216, 10, 6, 2], "doors": [["L", 1, "z4_07"], ["R", 1, "z4_09"]], "shelter": false, "boss": false, "item": false, "boss_id": 4},
	"z4_09": {"zone": 4, "name": "염무의 대전", "cell": [222, 9, 8, 3], "doors": [["L", 2, "z4_08"], ["R", 2, "z5_01"]], "shelter": false, "boss": true, "item": false, "boss_id": 4},
	"z4_10": {"zone": 4, "name": "바람 기둥 탑", "cell": [185, 14, 4, 4], "doors": [["T", 1, "z4_02"]], "shelter": false, "boss": false, "item": true, "boss_id": 4},
	"z5_01": {"zone": 5, "name": "눈 덮인 산문", "cell": [230, 10, 8, 2], "doors": [["L", 1, "z4_09"], ["R", 1, "z5_02"]], "shelter": true, "boss": false, "item": false, "boss_id": 5},
	"z5_02": {"zone": 5, "name": "옛 연무장", "cell": [238, 8, 6, 4], "doors": [["L", 3, "z5_01"], ["R", 0, "z5_03"], ["R", 3, "z5_04"], ["B", 2, "z5_10"]], "shelter": false, "boss": false, "item": false, "boss_id": 5},
	"z5_03": {"zone": 5, "name": "무너진 서고", "cell": [244, 7, 8, 2], "doors": [["L", 1, "z5_02"], ["R", 1, "z5_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 5},
	"z5_04": {"zone": 5, "name": "눈 덮인 샛길", "cell": [244, 10, 8, 2], "doors": [["L", 1, "z5_02"], ["R", 1, "z5_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 5},
	"z5_05": {"zone": 5, "name": "눈바람 절벽", "cell": [252, 8, 4, 4], "doors": [["L", 0, "z5_03"], ["L", 3, "z5_04"], ["R", 1, "z5_06"]], "shelter": false, "boss": false, "item": false, "boss_id": 5},
	"z5_06": {"zone": 5, "name": "얼어붙은 다리", "cell": [256, 8, 8, 2], "doors": [["L", 1, "z5_05"], ["R", 1, "z5_07"]], "shelter": false, "boss": false, "item": false, "boss_id": 5},
	"z5_07": {"zone": 5, "name": "옛터 쉼터", "cell": [264, 8, 6, 2], "doors": [["L", 1, "z5_06"], ["R", 1, "z5_08"]], "shelter": true, "boss": false, "item": false, "boss_id": 5},
	"z5_08": {"zone": 5, "name": "풍백의 봉우리", "cell": [270, 8, 6, 2], "doors": [["L", 1, "z5_07"], ["R", 1, "z5_09"]], "shelter": false, "boss": false, "item": false, "boss_id": 5},
	"z5_09": {"zone": 5, "name": "묵설의 뜰", "cell": [276, 7, 6, 3], "doors": [["L", 2, "z5_08"], ["R", 2, "z6_01"]], "shelter": false, "boss": true, "item": false, "boss_id": 5},
	"z5_10": {"zone": 5, "name": "얼음 동굴", "cell": [239, 12, 4, 2], "doors": [["T", 1, "z5_02"]], "shelter": false, "boss": false, "item": true, "boss_id": 5},
	"z6_01": {"zone": 6, "name": "구름 계단", "cell": [282, 8, 8, 2], "doors": [["L", 1, "z5_09"], ["R", 1, "z6_02"]], "shelter": true, "boss": false, "item": false, "boss_id": 6},
	"z6_02": {"zone": 6, "name": "떠도는 섬", "cell": [290, 6, 6, 4], "doors": [["L", 3, "z6_01"], ["R", 0, "z6_03"], ["R", 3, "z6_04"]], "shelter": false, "boss": false, "item": false, "boss_id": 6},
	"z6_03": {"zone": 6, "name": "금빛 구름다리", "cell": [296, 5, 8, 2], "doors": [["L", 1, "z6_02"], ["R", 1, "z6_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 6},
	"z6_04": {"zone": 6, "name": "등불 회랑", "cell": [296, 8, 8, 2], "doors": [["L", 1, "z6_02"], ["R", 1, "z6_05"]], "shelter": false, "boss": false, "item": false, "boss_id": 6},
	"z6_05": {"zone": 6, "name": "하늘 기둥", "cell": [304, 6, 4, 4], "doors": [["L", 0, "z6_03"], ["L", 3, "z6_04"], ["R", 1, "z6_06"]], "shelter": false, "boss": false, "item": false, "boss_id": 6},
	"z6_06": {"zone": 6, "name": "금빛 구름길", "cell": [308, 6, 8, 2], "doors": [["L", 1, "z6_05"], ["R", 1, "z6_07"]], "shelter": false, "boss": false, "item": false, "boss_id": 6},
	"z6_07": {"zone": 6, "name": "그림자 장수의 터", "cell": [316, 6, 6, 2], "doors": [["L", 1, "z6_06"], ["R", 1, "z6_08"]], "shelter": false, "boss": false, "item": false, "boss_id": 6},
	"z6_08": {"zone": 6, "name": "천관의 문", "cell": [322, 5, 8, 3], "doors": [["L", 2, "z6_07"], ["R", 2, "z6_09"]], "shelter": false, "boss": true, "item": false, "boss_id": 6},
	"z6_09": {"zone": 6, "name": "마지막 쉼터", "cell": [330, 6, 4, 2], "doors": [["L", 1, "z6_08"], ["R", 1, "z6_10"]], "shelter": true, "boss": false, "item": false, "boss_id": 6},
	"z6_10": {"zone": 6, "name": "천공", "cell": [334, 4, 8, 4], "doors": [["L", 3, "z6_09"]], "shelter": false, "boss": true, "item": false, "boss_id": 7},
}


## 방 씬 경로로 방 이름을 찾는다.
static func room_of(scene_path: String) -> String:
	return scene_path.get_file().get_basename()
