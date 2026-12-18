class_name YardBridge
extends RefCounted
## YARD 레지스트리(data/yard_registries/evidence_registry.tres) 조회 도우미.
## 런타임 원본은 cases.json(CaseDB)이며, YARD는 증거 정의 표의 편집·미러용이다.
## (웹 빌드에서는 addons/yard 와 이 파일을 제외한다 — build_web.py 참고)

const REGISTRY_PATH := "res://data/yard_registries/evidence_registry.tres"

static func load_registry() -> Registry:
	if not ResourceLoader.exists(REGISTRY_PATH):
		return null
	return load(REGISTRY_PATH) as Registry

static func get_def(evidence_id: String) -> EvidenceDef:
	var reg: Registry = load_registry()
	if reg == null:
		return null
	var res: Resource = reg.load_entry(StringName(evidence_id))
	return res as EvidenceDef

static func all_defs() -> Dictionary:
	var out: Dictionary = {}
	var reg: Registry = load_registry()
	if reg == null:
		return out
	for id in reg.get_all_string_ids():
		var res: Resource = reg.load_entry(id)
		if res is EvidenceDef:
			out[str(id)] = res
	return out
