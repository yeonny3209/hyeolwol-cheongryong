class_name AmbienceBank
extends Resource
## 합성해 둔 구역 환경음을 담는 파일. SfxBank, MusicBank와 같은 까닭으로 합성 코드가 바뀌었을 때만 다시 만든다.
## 효과음 합성기의 악기를 빌려 쓰므로 두 합성 코드를 함께 지문으로 삼는다.

const PATH: String = "res://data/ambience_bank.res"
const SOURCES: Array[String] = ["res://autoload/ambience_synth.gd", "res://autoload/sfx_synth.gd"]

@export var fingerprint: String = ""
@export var streams: Dictionary = {}


static func open() -> Dictionary:
	var bank: AmbienceBank = null
	if ResourceLoader.exists(PATH):
		bank = load(PATH) as AmbienceBank
	if bank == null or bank._is_stale():
		bank = _rebuild()
	return bank.streams


## 내보낸 게임에는 합성 코드의 원문이 없고 파일을 새로 쓸 수도 없으므로, 프로젝트에서 실행할 때만 확인한다.
func _is_stale() -> bool:
	return OS.has_feature("editor") and fingerprint != _source_fingerprint()


static func _rebuild() -> AmbienceBank:
	var bank := AmbienceBank.new()
	bank.streams = AmbienceSynth.build_all()
	bank.fingerprint = _source_fingerprint()
	var error: Error = ResourceSaver.save(bank, PATH, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_warning("환경음 파일을 저장하지 못했다: %s" % error_string(error))
	return bank


## 줄바꿈 문자는 git이 컴퓨터마다 바꿀 수 있어 빼고 계산한다.
static func _source_fingerprint() -> String:
	var text: String = ""
	for source in SOURCES:
		text += FileAccess.get_file_as_string(source).replace("\r", "")
	return text.md5_text()
