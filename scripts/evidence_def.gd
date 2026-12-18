class_name EvidenceDef
extends Resource
## YARD 레지스트리(data/yard_registries/evidence_registry.tres)에 담기는 증거 정의.
## 런타임 원본은 data/cases.json(CaseDB)이며, 이 리소스는 YARD 표 편집용 미러다.
## test_case_db가 두 정의(제목·종류·본문·힌트)가 모두 일치하는지 검증한다.

@export var id: String = ""
@export var title: String = ""
@export var kind: String = "observation"
@export var icon: String = ""
@export_multiline var body_md: String = ""
@export var hint: String = ""
