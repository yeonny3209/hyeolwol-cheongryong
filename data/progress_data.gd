class_name ProgressData
extends Resource
## 엽전, 부적 자리, 스킬 강화의 수치. 실제 값은 data/progress.tres에만 둔다. (GDD 3.7, 3.8)

## 적 체력 이만큼마다 엽전 1닢, 가장 적게는 COIN_MIN닢
@export var COIN_HP_PER_COIN: float
@export var COIN_MIN: int
@export var COIN_ELITE: int
@export var COIN_BOSS: int
## 부적 자리: 처음 개수와 최대 개수 (부탁을 SLOT_QUESTS개 마치면 하나 늘어난다)
@export var CHARM_SLOTS: int
@export var CHARM_SLOTS_MAX: int
@export var SLOT_QUESTS: int
## 스킬 단계별로 드는 영석 (배열 길이가 최대 단계)
@export var UPGRADE_COSTS: PackedInt32Array
## 한 단계마다 늘어나는 피해와 줄어드는 쿨타임의 비율
@export var UPGRADE_DAMAGE_STEP: float
@export var UPGRADE_COOLDOWN_STEP: float
## 봇짐장수의 영석 값과, 살 때마다 오르는 값
@export var STONE_PRICE: int
@export var STONE_PRICE_STEP: int
## 모든 봇짐장수가 공유하는 단심환 가격, 한 알의 체력 증가량, 슬롯별 구매 한도
@export var HEALTH_PILL_PRICE: int
@export var HEALTH_PILL_BONUS: int
@export var HEALTH_PILL_LIMIT: int
