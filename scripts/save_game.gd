extends Node
## SaveGame — 사건 기록·해금·증거 도감 로컬 저장 (자동 로드)
## 파일: user://lab_detectives_save.json — 서버·계정 없음, 기기 로컬에만 저장
## ForgeJSONGD의 class_to_json / json_to_class로 SaveData를 직렬화하고,
## 실패하거나 손상된 JSON이면 경고 후 기본값으로 복구한다.

const SAVE_PATH := "user://lab_detectives_save.json"
const SAVE_VERSION := 1
const MAX_STARS := 3

var save_path: String = SAVE_PATH
var data: SaveData = SaveData.new()
var last_save_ok: bool = true
var last_load_ok: bool = false

func _ready() -> void:
	load_from(save_path)

static func default_case_record() -> Dictionary:
	return {
		"attempts": 0,
		"solved": false,
		"best_stars": 0,
		"best_tests_used": 0,
		"first_try": false,
		"ending_seen": false,
	}

## 메모리 기록을 기본값으로 되돌린다 (파일도 지우려면 save_now=true)
func reset_progress(save_now: bool = true, path: String = "") -> void:
	data = SaveData.new()
	last_load_ok = false
	if save_now:
		save_to(path)

## 파일에서 기록을 읽는다. 없음·손상·버전 불일치면 기본값 유지 후 false.
func load_from(path: String) -> bool:
	data = SaveData.new()
	last_load_ok = false
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("SaveGame: 세이브 파일을 열지 못했습니다: %s" % path)
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Dictionary = CaseDB.parse_json(text)
	if not bool(parsed.get("ok", false)):
		push_warning("SaveGame: 손상된 세이브 JSON — 기본값으로 복구합니다. (%s)" % str(parsed.get("error", "?")))
		return false
	var d: Dictionary = parsed.get("data", {})
	if int(d.get("version", 0)) != SAVE_VERSION:
		push_warning("SaveGame: 알 수 없는 세이브 버전(%s) — 기본값으로 복구합니다." % str(d.get("version", "?")))
		return false
	var loaded: SaveData = _dict_to_data(d)
	if loaded == null:
		push_warning("SaveGame: 세이브 형식이 올바르지 않아 기본값으로 복구합니다.")
		return false
	data = loaded
	last_load_ok = true
	return true

## 현재 기록을 파일에 저장한다. 성공 여부를 돌려준다.
func save_to(path: String = "") -> bool:
	var target: String = path if not path.is_empty() else save_path
	var d: Dictionary = _data_to_dict()
	last_save_ok = bool(ForgeJSONGD.store_json_file(target, d))
	if not last_save_ok:
		push_warning("SaveGame: 저장하지 못했습니다: %s" % target)
	return last_save_ok

func progress_dict() -> Dictionary:
	return data.cases

func case_record(case_id: String) -> Dictionary:
	return _sanitize_record(data.cases.get(case_id, {}))

func best_stars(case_id: String) -> int:
	return int(case_record(case_id).get("best_stars", 0))

func is_solved(case_id: String) -> bool:
	return bool(case_record(case_id).get("solved", false))

func unlocked_cases() -> Array:
	var out: Array = []
	for cid in data.unlocked_cases:
		out.append(str(cid))
	if out.is_empty():
		out.append("case-1")
	return out

func is_case_unlocked(case_id: String, order: Array = CaseRules.DEFAULT_ORDER) -> bool:
	if data.unlocked_cases.has(case_id):
		return true
	return CaseRules.unlocked_ids(data.cases, order).has(case_id)

func compendium_for(case_id: String) -> Array:
	var raw: Variant = data.compendium.get(case_id, [])
	var out: Array = []
	if raw is Array:
		for e in (raw as Array):
			out.append(str(e))
	return out

func has_evidence(case_id: String, evidence_id: String) -> bool:
	return compendium_for(case_id).has(evidence_id)

## 사건 해결 기록. 별·최소 시험 횟수·첫 시도 성공·도감·해금을 갱신하고 저장한다.
## 반환: {"new_unlocked": [..], "new_evidence": [..], "record": {...}, "saved": bool}
func record_result(case_id: String, stars: int, tests_used: int, wrong: int, evidence_owned: Array, case_order: Array = CaseRules.DEFAULT_ORDER, path: String = "") -> Dictionary:
	var rec: Dictionary = case_record(case_id)
	var was_solved: bool = bool(rec.get("solved", false))
	rec["attempts"] = mini(int(rec.get("attempts", 0)) + 1, 1_000_000)
	rec["solved"] = true
	rec["best_stars"] = maxi(int(rec.get("best_stars", 0)), clampi(stars, 0, MAX_STARS))
	var prev_best: int = int(rec.get("best_tests_used", 0))
	var used: int = maxi(0, tests_used)
	if not was_solved or used < prev_best:
		rec["best_tests_used"] = used
	if int(rec.get("attempts", 0)) == 1:
		rec["first_try"] = (wrong == 0)
	rec["ending_seen"] = true
	data.cases[case_id] = rec

	var before_unlocked: Array = unlocked_cases()
	var before_comp: Array = compendium_for(case_id)
	var comp: Array = before_comp.duplicate()
	for raw in evidence_owned:
		var eid: String = str(raw)
		if not eid.is_empty() and not comp.has(eid):
			comp.append(eid)
	data.compendium[case_id] = comp
	var new_evidence: Array = []
	for eid in comp:
		if not before_comp.has(eid):
			new_evidence.append(eid)

	# 해금 목록을 progress 기준으로 다시 계산 (기존 해금은 유지)
	var unlocked: Array = before_unlocked.duplicate()
	for cid in CaseRules.unlocked_ids(data.cases, case_order):
		if not unlocked.has(str(cid)):
			unlocked.append(str(cid))
	data.unlocked_cases = unlocked
	var new_unlocked: Array = []
	for cid in unlocked:
		if not before_unlocked.has(cid):
			new_unlocked.append(cid)

	var saved: bool = save_to(path)
	return {
		"new_unlocked": new_unlocked,
		"new_evidence": new_evidence,
		"record": rec.duplicate(true),
		"saved": saved,
	}

# --- 직렬화 ---

func _data_to_dict() -> Dictionary:
	# ForgeJSONGD로 클래스를 JSON 딕셔너리로 변환 (실패 시 순수 딕셔너리 폴백)
	var d: Dictionary = {}
	var converted: Variant = ForgeJSONGD.class_to_json(data)
	if converted is Dictionary and (converted as Dictionary).has("cases"):
		d = converted as Dictionary
	else:
		push_warning("SaveGame: ForgeJSONGD 변환 실패 — 순수 JSON으로 저장합니다.")
		d = _plain_dict()
	d["version"] = SAVE_VERSION
	if not d.has("cases") or not (d["cases"] is Dictionary):
		d["cases"] = {}
	if not d.has("unlocked_cases") or not (d["unlocked_cases"] is Array):
		d["unlocked_cases"] = ["case-1"]
	if not d.has("compendium") or not (d["compendium"] is Dictionary):
		d["compendium"] = {}
	return d

func _plain_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"cases": data.cases.duplicate(true),
		"unlocked_cases": data.unlocked_cases.duplicate(),
		"compendium": data.compendium.duplicate(true),
	}

func _dict_to_data(d: Dictionary) -> SaveData:
	var cases_raw: Variant = d.get("cases", {})
	if typeof(cases_raw) != TYPE_DICTIONARY:
		return null
	var unlocked_raw: Variant = d.get("unlocked_cases", [])
	if typeof(unlocked_raw) != TYPE_ARRAY:
		return null
	var comp_raw: Variant = d.get("compendium", {})
	if typeof(comp_raw) != TYPE_DICTIONARY:
		return null
	var out := SaveData.new()
	out.version = SAVE_VERSION
	out.cases = {}
	for cid in (cases_raw as Dictionary).keys():
		var r: Variant = (cases_raw as Dictionary)[cid]
		if typeof(r) == TYPE_DICTIONARY:
			out.cases[str(cid)] = _sanitize_record(r)
		else:
			out.cases[str(cid)] = default_case_record()
	out.unlocked_cases = ["case-1"]
	for cid in (unlocked_raw as Array):
		var s: String = str(cid)
		if not s.is_empty() and not out.unlocked_cases.has(s):
			out.unlocked_cases.append(s)
	out.compendium = {}
	for cid in (comp_raw as Dictionary).keys():
		var arr: Variant = (comp_raw as Dictionary)[cid]
		var clean: Array = []
		if arr is Array:
			for e in (arr as Array):
				var eid: String = str(e)
				if not eid.is_empty() and not clean.has(eid):
					clean.append(eid)
		out.compendium[str(cid)] = clean
	return out

func _sanitize_record(raw: Variant) -> Dictionary:
	var rec: Dictionary = default_case_record()
	if not (raw is Dictionary):
		return rec
	var r: Dictionary = raw
	rec["attempts"] = clampi(int(r.get("attempts", 0)), 0, 1_000_000)
	rec["solved"] = bool(r.get("solved", false))
	rec["best_stars"] = clampi(int(r.get("best_stars", 0)), 0, MAX_STARS)
	rec["best_tests_used"] = clampi(int(r.get("best_tests_used", 0)), 0, 99)
	rec["first_try"] = bool(r.get("first_try", false))
	rec["ending_seen"] = bool(r.get("ending_seen", false))
	return rec
