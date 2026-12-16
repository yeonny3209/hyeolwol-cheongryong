class_name BossData
extends MonsterData
## 보스 한 명의 정보. 일반 적 정보에 구역, 부제, 단계별 공격, 기믹을 더한다. (GDD 3.5)

## 보스마다 다른 싸움의 규칙 (GDD 3.5 보스별 패턴)
const BEAT: StringName = &"beat"          ## 한백: 종소리 파동이 박자를 두고 번진다
const CLONES: StringName = &"clones"      ## 소랑: 안개 분신, 진짜만 칼이 운다
const WHIRLPOOL: StringName = &"whirlpool" ## 청연: 소용돌이가 몸을 끌어당긴다
const FLAG: StringName = &"flag"          ## 염무: 몸은 칼을 튕겨 내고 군기를 쓰러뜨려야 이긴다
const STANCE: StringName = &"stance"      ## 묵설: 혈월 자세와 청룡 자세가 번갈아 나온다
const CHAINS: StringName = &"chains"      ## 천관: 사슬 세 줄을 끊거나 이어 갑주를 드러낸다
const SKY: StringName = &"sky"            ## 천공: 세 단계, 구름 손, 낮게 내려오는 눈동자

## 구역 번호. 처치하면 이 구역의 보상을 받는다 (GameState.BOSS_REWARDS). 최종 보스는 GameState.FINAL_ID다.
@export var zone: int = 1
## 이름 아래에 뜨는 부제
@export var title: String = ""
## 체력이 이 비율 아래로 내려가면 2단계
@export var phase2_ratio: float = 0.5
@export var phase2_moves: Array[MonsterMove] = []
## 2단계의 예고 시간 배율
@export var phase2_telegraph: float = 0.85
## 체력이 이 비율 아래로 내려가면 3단계 (0이면 3단계가 없다)
@export var phase3_ratio: float = 0.0
@export var phase3_moves: Array[MonsterMove] = []
@export var mechanic: StringName = &""
## 묵설의 청룡 자세 공격. moves(2단계에서는 phase2_moves)가 혈월 자세다.
@export var alt_moves: Array[MonsterMove] = []
## 자세가 바뀌는 간격(초)
@export var alt_period: float = 5.0
## 날아다니는 보스가 플레이어 위에 떠 있는 높이. 단계마다 다르다 (0이면 보통 높이).
@export var hover_heights: PackedFloat32Array = PackedFloat32Array()
## 불러낸 부하가 쓰러질 때 보스가 잃는 체력 (최대 체력 비율). 천공의 구름 손을 베면 눈동자가 다친다.
@export var summon_link: float = 0.0
