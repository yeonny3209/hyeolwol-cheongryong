class_name SfxBank
extends Resource
## 합성해 둔 효과음을 담는 파일. 합성은 느린 컴퓨터에서 2초 넘게 걸려 게임을 켤 때마다 하면 시작이 멈춘다.
## 그래서 저장해 둔 것을 읽고, 합성 코드(SfxSynth)가 바뀌었을 때만 다시 만든다.

const PATH: String = "res://data/sfx_bank.res"
const SOURCE: String = "res://autoload/sfx_synth.gd"

## 이 소리들을 만든 합성 코드의 지문. 지금 코드와 다르면 낡은 것이다.
@export var fingerprint: String = ""
@export var streams: Dictionary = {}


static func open() -> Dictionary:
	var bank: SfxBank = null
	if ResourceLoader.exists(PATH):
		bank = load(PATH) as SfxBank
	if bank == null or bank._is_stale():
		bank = _rebuild()
	return bank.streams


## 내보낸 게임에는 합성 코드의 원문이 없고 파일을 새로 쓸 수도 없으므로, 프로젝트에서 실행할 때만 확인한다.
func _is_stale() -> bool:
	return OS.has_feature("editor") and fingerprint != _source_fingerprint()


static func _rebuild() -> SfxBank:
	var bank := SfxBank.new()
	bank.streams = SfxSynth.build_all()
	bank.fingerprint = _source_fingerprint()
	var error: Error = ResourceSaver.save(bank, PATH, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_warning("효과음 파일을 저장하지 못했다: %s" % error_string(error))
	return bank


## 줄바꿈 문자는 git이 컴퓨터마다 바꿀 수 있어 빼고 계산한다.
static func _source_fingerprint() -> String:
	return FileAccess.get_file_as_string(SOURCE).replace("\r", "").md5_text()
