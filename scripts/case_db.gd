class_name CaseDB
extends RefCounted
## 사건 데이터베이스 — data/cases.json 로더 + 참조 무결성 검증
## 잘못된 사건은 push_warning 후 거부하고, 나머지 정상 사건은 그대로 싣는다.

const DEFAULT_PATH := "res://data/cases.json"
const EVIDENCE_KINDS := ["observation", "rule", "test", "combination", "contradiction"]
const HINT_WHENS := [
	"tests_exhausted", "no_test", "no_required_test", "has_test_no_combo",
	"has_combo_no_contradiction", "has_contradiction", "default",
]

var cases: Array = []
var by_id: Dictionary = {}
var last_errors: Array = []

## 파일에서 모든 사건을 읽는다. 거부된 사건이 하나라도 있으면 false.
func load_all(path: String = DEFAULT_PATH) -> bool:
	cases.clear()
	by_id.clear()
	last_errors.clear()
	if not FileAccess.file_exists(path):
		_warn("사건 파일이 없습니다: %s" % path)
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_warn("사건 파일을 열지 못했습니다: %s" % path)
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Dictionary = parse_json(text)
	if not bool(parsed.get("ok", false)):
		_warn("사건 JSON 파싱 오류: %s" % str(parsed.get("error", "?")))
		return false
	var data: Dictionary = parsed.get("data", {})
	if not data.has("cases") or typeof(data["cases"]) != TYPE_ARRAY:
		_warn("사건 JSON에 cases 배열이 없습니다.")
		return false
	return load_candidates(data["cases"])

## 메모리상의 사건 후보 배열을 검증해 싣는다 (테스트·임베디드용)
func load_candidates(candidates: Array) -> bool:
	cases.clear()
	by_id.clear()
	last_errors.clear()
	for raw in candidates:
		if typeof(raw) != TYPE_DICTIONARY:
			_reject("(사건 아님)", ["사건 항목이 Dictionary가 아닙니다."])
			continue
		var cd: Dictionary = raw
		var id: String = str(cd.get("id", ""))
		if by_id.has(id):
			_reject(id, ["사건 id가 중복되었습니다: %s" % id])
			continue
		var errors: Array = validate_case(cd)
		if errors.is_empty():
			cases.append(cd)
			by_id[id] = cd
		else:
			_reject(id, errors)
	return last_errors.is_empty()

func get_case(id: String) -> Dictionary:
	return by_id.get(id, {})

func ids() -> Array:
	var out: Array = []
	for c in cases:
		out.append(str((c as Dictionary).get("id", "")))
	return out

func total_evidence_count() -> int:
	var total: int = 0
	for c in cases:
		total += (c as Dictionary).get("evidence", []).size()
	return total

func _reject(id: String, errors: Array) -> void:
	for e in errors:
		last_errors.append("%s: %s" % [id, str(e)])
	_warn("사건 '%s' 거부 — %s" % [id, "; ".join(errors)])

func _warn(message: String) -> void:
	push_warning("CaseDB: " + message)

## JSON 문자열 파싱 → {"ok", "data", "error"}
static func parse_json(text: String) -> Dictionary:
	var json := JSON.new()
	var err: int = json.parse(text)
	if err != OK:
		return {"ok": false, "data": {}, "error": "줄 %d: %s" % [json.get_error_line(), json.get_error_message()]}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "data": {}, "error": "최상위가 객체가 아닙니다."}
	return {"ok": true, "data": json.data, "error": ""}

static func _is_text(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and not str(v).strip_edges().is_empty()

static func _is_id(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var s: String = str(v)
	if s.is_empty() or s != s.strip_edges():
		return false
	for ch in s:
		if not ((ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-"):
			return false
	return true

static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

## 사건 하나의 구조·타입·참조 무결성을 검사해 오류 목록을 돌려준다. 빈 배열이면 정상.
static func validate_case(cd: Dictionary) -> Array:
	var errors: Array = []
	if not _is_id(cd.get("id", "")):
		errors.append("id가 없거나 형식이 잘못됨")
	for key in ["title", "subtitle", "summary", "brief_dialogue_id"]:
		if not _is_text(cd.get(key, "")):
			errors.append("%s가 비어 있음" % key)
	var tests_limit: Variant = cd.get("tests_limit", null)
	var optimal: Variant = cd.get("optimal_tests", null)
	if not (typeof(tests_limit) == TYPE_INT or typeof(tests_limit) == TYPE_FLOAT) or int(tests_limit) < 1:
		errors.append("tests_limit는 1 이상의 정수여야 함")
	if not (typeof(optimal) == TYPE_INT or typeof(optimal) == TYPE_FLOAT) or int(optimal) < 0:
		errors.append("optimal_tests는 0 이상의 정수여야 함")
	elif (typeof(tests_limit) == TYPE_INT or typeof(tests_limit) == TYPE_FLOAT) and int(optimal) > int(tests_limit):
		errors.append("optimal_tests가 tests_limit보다 큼")

	# --- evidence ---
	var ev_ids := {}
	var ev_kinds := {}
	if typeof(cd.get("evidence", null)) != TYPE_ARRAY or (cd.get("evidence", []) as Array).is_empty():
		errors.append("evidence 배열이 비어 있음")
	else:
		for raw in cd["evidence"]:
			if typeof(raw) != TYPE_DICTIONARY:
				errors.append("evidence 항목이 Dictionary가 아님")
				continue
			var e: Dictionary = raw
			var eid: Variant = e.get("id", "")
			if not _is_id(eid):
				errors.append("evidence id 형식 오류: %s" % str(eid))
				continue
			if ev_ids.has(str(eid)):
				errors.append("evidence id 중복: %s" % str(eid))
			ev_ids[str(eid)] = e
			var kind: String = str(e.get("kind", ""))
			if not EVIDENCE_KINDS.has(kind):
				errors.append("evidence %s kind 오류: %s" % [str(eid), kind])
			ev_kinds[str(eid)] = kind
			for key in ["title", "body_md", "hint", "icon"]:
				if not _is_text(e.get(key, "")):
					errors.append("evidence %s의 %s가 비어 있음" % [str(eid), key])

	# --- locations / hotspots ---
	var loc_ids := {}
	var hotspot_ids := {}
	if typeof(cd.get("locations", null)) != TYPE_ARRAY or (cd.get("locations", []) as Array).is_empty():
		errors.append("locations 배열이 비어 있음")
	else:
		for raw in cd["locations"]:
			if typeof(raw) != TYPE_DICTIONARY:
				errors.append("location 항목이 Dictionary가 아님")
				continue
			var loc: Dictionary = raw
			var lid: Variant = loc.get("id", "")
			if not _is_id(lid):
				errors.append("location id 형식 오류: %s" % str(lid))
			elif loc_ids.has(str(lid)):
				errors.append("location id 중복: %s" % str(lid))
			loc_ids[str(lid)] = true
			for key in ["name", "bg"]:
				if not _is_text(loc.get(key, "")):
					errors.append("location %s의 %s가 비어 있음" % [str(lid), key])
			if typeof(loc.get("hotspots", null)) != TYPE_ARRAY or (loc.get("hotspots", []) as Array).is_empty():
				errors.append("location %s에 hotspots가 없음" % str(lid))
				continue
			for hraw in loc["hotspots"]:
				if typeof(hraw) != TYPE_DICTIONARY:
					errors.append("hotspot 항목이 Dictionary가 아님")
					continue
				var h: Dictionary = hraw
				var hid: Variant = h.get("id", "")
				if not _is_id(hid):
					errors.append("hotspot id 형식 오류: %s" % str(hid))
					continue
				if hotspot_ids.has(str(hid)):
					errors.append("hotspot id 중복: %s" % str(hid))
				hotspot_ids[str(hid)] = loc
				for key in ["name", "text"]:
					if not _is_text(h.get(key, "")):
						errors.append("hotspot %s의 %s가 비어 있음" % [str(hid), key])
				var pos: Variant = h.get("pos", null)
				if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 2 or not _is_num((pos as Array)[0]) or not _is_num((pos as Array)[1]):
					errors.append("hotspot %s의 pos는 숫자 2개여야 함" % str(hid))
				var gives: Variant = h.get("gives", "")
				if typeof(gives) != TYPE_STRING:
					errors.append("hotspot %s의 gives는 문자열이어야 함" % str(hid))
				elif not str(gives).is_empty() and not ev_ids.has(str(gives)):
					errors.append("hotspot %s의 gives가 없는 증거: %s" % [str(hid), str(gives)])

	# --- tests ---
	if typeof(cd.get("tests", null)) != TYPE_DICTIONARY:
		errors.append("tests가 Dictionary가 아님")
	else:
		var tests: Dictionary = cd["tests"]
		if not _is_text(tests.get("target_name", "")):
			errors.append("tests.target_name이 비어 있음")
		if typeof(tests.get("options", null)) != TYPE_ARRAY or (tests.get("options", []) as Array).is_empty():
			errors.append("tests.options가 비어 있음")
		else:
			var opt_ids := {}
			for raw in tests["options"]:
				if typeof(raw) != TYPE_DICTIONARY:
					errors.append("test option이 Dictionary가 아님")
					continue
				var o: Dictionary = raw
				var oid: Variant = o.get("id", "")
				if not _is_id(oid):
					errors.append("test option id 형식 오류: %s" % str(oid))
					continue
				if opt_ids.has(str(oid)):
					errors.append("test option id 중복: %s" % str(oid))
				opt_ids[str(oid)] = true
				for key in ["name", "result_md", "fx"]:
					if not _is_text(o.get(key, "")):
						errors.append("test option %s의 %s가 비어 있음" % [str(oid), key])
				var unlocks: Variant = o.get("unlocks", null)
				if unlocks != null and typeof(unlocks) != TYPE_STRING:
					errors.append("test option %s의 unlocks 타입 오류" % str(oid))
				elif typeof(unlocks) == TYPE_STRING and not str(unlocks).is_empty() and not ev_ids.has(str(unlocks)):
					errors.append("test option %s의 unlocks가 없는 증거: %s" % [str(oid), str(unlocks)])

	# --- combinations ---
	if typeof(cd.get("combinations", null)) != TYPE_ARRAY:
		errors.append("combinations가 배열이 아님")
	else:
		for raw in cd["combinations"]:
			if typeof(raw) != TYPE_DICTIONARY:
				errors.append("combination 항목이 Dictionary가 아님")
				continue
			var c: Dictionary = raw
			for key in ["a", "b", "result"]:
				if not _is_id(c.get(key, "")):
					errors.append("combination %s 형식 오류" % key)
				elif not ev_ids.has(str(c[key])):
					errors.append("combination %s가 없는 증거: %s" % [key, str(c[key])])
			if _is_id(c.get("a", "")) and str(c.get("a", "")) == str(c.get("b", "")):
				errors.append("combination의 a와 b가 같음: %s" % str(c.get("a", "")))
			if typeof(c.get("result", "")) == TYPE_STRING and str(c.get("result", "")) == str(c.get("a", "")):
				errors.append("combination result가 재료와 같음: %s" % str(c.get("result", "")))

	# --- suspects ---
	var suspect_ids := {}
	if typeof(cd.get("suspects", null)) != TYPE_ARRAY or (cd.get("suspects", []) as Array).is_empty():
		errors.append("suspects가 비어 있음")
	else:
		for raw in cd["suspects"]:
			if typeof(raw) != TYPE_DICTIONARY:
				errors.append("suspect 항목이 Dictionary가 아님")
				continue
			var s: Dictionary = raw
			var sid: Variant = s.get("id", "")
			if not _is_id(sid):
				errors.append("suspect id 형식 오류: %s" % str(sid))
				continue
			if suspect_ids.has(str(sid)):
				errors.append("suspect id 중복: %s" % str(sid))
			suspect_ids[str(sid)] = s
			for key in ["name", "role", "dialogue_id", "default_dialogue_id"]:
				if not _is_text(s.get(key, "")):
					errors.append("suspect %s의 %s가 비어 있음" % [str(sid), key])

	# --- contradictions ---
	var produced_flags := {}
	if typeof(cd.get("contradictions", null)) != TYPE_ARRAY:
		errors.append("contradictions가 배열이 아님")
	else:
		for raw in cd["contradictions"]:
			if typeof(raw) != TYPE_DICTIONARY:
				errors.append("contradiction 항목이 Dictionary가 아님")
				continue
			var r: Dictionary = raw
			if not suspect_ids.has(str(r.get("suspect", ""))):
				errors.append("contradiction의 suspect가 없음: %s" % str(r.get("suspect", "")))
			if not ev_ids.has(str(r.get("evidence", ""))):
				errors.append("contradiction의 evidence가 없음: %s" % str(r.get("evidence", "")))
			if not _is_text(r.get("dialogue_id", "")):
				errors.append("contradiction의 dialogue_id가 비어 있음")
			var unlock: Variant = r.get("unlock_evidence", null)
			if unlock != null and typeof(unlock) != TYPE_STRING:
				errors.append("contradiction unlock_evidence 타입 오류")
			elif typeof(unlock) == TYPE_STRING and not str(unlock).is_empty() and not ev_ids.has(str(unlock)):
				errors.append("contradiction unlock_evidence가 없는 증거: %s" % str(unlock))
			if typeof(r.get("requires_flags", [])) != TYPE_ARRAY:
				errors.append("contradiction requires_flags가 배열이 아님")
			if typeof(r.get("sets_flags", [])) != TYPE_ARRAY:
				errors.append("contradiction sets_flags가 배열이 아님")
			if r.has("objection") and typeof(r.get("objection")) != TYPE_BOOL:
				errors.append("contradiction objection은 bool이어야 함")
			for f in r.get("sets_flags", []):
				if _is_text(f):
					produced_flags[str(f)] = true
		for raw in cd["contradictions"]:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			for f in (raw as Dictionary).get("requires_flags", []):
				if not produced_flags.has(str(f)):
					errors.append("contradiction이 만들 수 없는 플래그를 요구: %s" % str(f))

	# --- accusation ---
	if typeof(cd.get("accusation", null)) != TYPE_DICTIONARY:
		errors.append("accusation이 Dictionary가 아님")
	else:
		var acc: Dictionary = cd["accusation"]
		var culprits: Array = acc.get("culprits", []) if typeof(acc.get("culprits", [])) == TYPE_ARRAY else []
		var places: Array = acc.get("places", []) if typeof(acc.get("places", [])) == TYPE_ARRAY else []
		if culprits.is_empty():
			errors.append("accusation.culprits가 비어 있음")
		for cid in culprits:
			if not suspect_ids.has(str(cid)):
				errors.append("accusation.culprits에 없는 용의자: %s" % str(cid))
		var place_ids := {}
		if places.is_empty():
			errors.append("accusation.places가 비어 있음")
		for raw in places:
			if typeof(raw) != TYPE_DICTIONARY or not _is_id((raw as Dictionary).get("id", "")) or not _is_text((raw as Dictionary).get("name", "")):
				errors.append("accusation.places 항목 형식 오류")
				continue
			var pid: String = str((raw as Dictionary).get("id", ""))
			if place_ids.has(pid):
				errors.append("accusation.places id 중복: %s" % pid)
			place_ids[pid] = true
		var slots: Variant = acc.get("evidence_slots", 0)
		if not _is_num(slots) or int(slots) < 1:
			errors.append("accusation.evidence_slots는 1 이상이어야 함")
		var req: Array = acc.get("required_evidence", []) if typeof(acc.get("required_evidence", [])) == TYPE_ARRAY else []
		if req.is_empty():
			errors.append("accusation.required_evidence가 비어 있음")
		if _is_num(slots) and req.size() != int(slots):
			errors.append("required_evidence 개수(%d)가 evidence_slots(%d)와 다름" % [req.size(), int(slots)])
		var req_seen := {}
		var req_kind_seen := {}
		for raw in req:
			var rid: String = str(raw)
			if req_seen.has(rid):
				errors.append("required_evidence 중복: %s" % rid)
			req_seen[rid] = true
			if not ev_ids.has(rid):
				errors.append("required_evidence가 없는 증거: %s" % rid)
				continue
			var rk: String = str(ev_kinds.get(rid, ""))
			if CaseRules.CHECK_KINDS.has(rk):
				req_kind_seen[rk] = int(req_kind_seen.get(rk, 0)) + 1
			else:
				errors.append("required_evidence %s의 kind(%s)가 시험·조합·모순이 아님" % [rid, rk])
		for kind in CaseRules.CHECK_KINDS:
			if int(req_kind_seen.get(kind, 0)) != 1:
				errors.append("required_evidence에 %s 종류가 정확히 1장이어야 함 (현재 %d장)" % [kind, int(req_kind_seen.get(kind, 0))])
		var ans: Dictionary = acc.get("answer", {}) if typeof(acc.get("answer", {})) == TYPE_DICTIONARY else {}
		if not suspect_ids.has(str(ans.get("culprit", ""))):
			errors.append("answer.culprit이 용의자에 없음: %s" % str(ans.get("culprit", "")))
		elif not culprits.has(str(ans.get("culprit", ""))):
			errors.append("answer.culprit이 culprits 목록에 없음")
		if not place_ids.has(str(ans.get("place", ""))):
			errors.append("answer.place가 places에 없음: %s" % str(ans.get("place", "")))
		var wm: Variant = acc.get("wrong_messages", null)
		if typeof(wm) != TYPE_DICTIONARY:
			errors.append("accusation.wrong_messages가 없음")
		else:
			for key in ["culprit", "place", "evidence"]:
				if not _is_text((wm as Dictionary).get(key, "")):
					errors.append("wrong_messages.%s가 비어 있음" % key)
		if not _is_text(acc.get("ending_dialogue_id", "")):
			errors.append("accusation.ending_dialogue_id가 비어 있음")

	# --- hints ---
	if typeof(cd.get("hints", null)) != TYPE_ARRAY or (cd.get("hints", []) as Array).is_empty():
		errors.append("hints가 비어 있음")
	else:
		var seen_when := {}
		for raw in cd["hints"]:
			if typeof(raw) != TYPE_DICTIONARY:
				errors.append("hint 항목이 Dictionary가 아님")
				continue
			var h: Dictionary = raw
			var when: String = str(h.get("when", ""))
			if not HINT_WHENS.has(when):
				errors.append("hint when 값 오류: %s" % when)
			elif seen_when.has(when):
				errors.append("hint when 중복: %s" % when)
			seen_when[when] = true
			if not _is_text(h.get("text", "")):
				errors.append("hint %s의 text가 비어 있음" % when)
	return errors

# --- 조회 도우미 ---

static func evidence_map(cd: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for raw in cd.get("evidence", []):
		if typeof(raw) == TYPE_DICTIONARY:
			out[str((raw as Dictionary).get("id", ""))] = raw
	return out

static func evidence_by_id(cd: Dictionary, evidence_id: String) -> Dictionary:
	for raw in cd.get("evidence", []):
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == evidence_id:
			return raw
	return {}

static func suspect_map(cd: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for raw in cd.get("suspects", []):
		if typeof(raw) == TYPE_DICTIONARY:
			out[str((raw as Dictionary).get("id", ""))] = raw
	return out

static func suspect_by_id(cd: Dictionary, suspect_id: String) -> Dictionary:
	var m: Dictionary = suspect_map(cd)
	return m.get(suspect_id, {})

static func location_by_id(cd: Dictionary, location_id: String) -> Dictionary:
	for raw in cd.get("locations", []):
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == location_id:
			return raw
	return {}

## 모든 장소의 핫스팟을 평탄한 배열로. 각 항목에 location_id·location_name을 붙인 사본을 돌려준다.
static func all_hotspots(cd: Dictionary) -> Array:
	var out: Array = []
	for raw in cd.get("locations", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var loc: Dictionary = raw
		for hraw in loc.get("hotspots", []):
			if typeof(hraw) != TYPE_DICTIONARY:
				continue
			var h: Dictionary = (hraw as Dictionary).duplicate(true)
			h["location_id"] = str(loc.get("id", ""))
			h["location_name"] = str(loc.get("name", ""))
			out.append(h)
	return out

static func hotspot_by_id(cd: Dictionary, hotspot_id: String) -> Dictionary:
	for h in all_hotspots(cd):
		if str((h as Dictionary).get("id", "")) == hotspot_id:
			return h
	return {}

static func test_option_by_id(cd: Dictionary, option_id: String) -> Dictionary:
	return CaseRules.find_test_option(cd, option_id)

## 사건 하나의 모든 dialogue_id (대화 파일 존재 검사용)
static func dialogue_ids(cd: Dictionary) -> Array:
	var out: Array = []
	var add := func(id: Variant) -> void:
		if typeof(id) == TYPE_STRING and not str(id).is_empty() and not out.has(str(id)):
			out.append(str(id))
	add.call(cd.get("brief_dialogue_id", ""))
	for raw in cd.get("suspects", []):
		if typeof(raw) == TYPE_DICTIONARY:
			add.call((raw as Dictionary).get("dialogue_id", ""))
			add.call((raw as Dictionary).get("default_dialogue_id", ""))
	for raw in cd.get("contradictions", []):
		if typeof(raw) == TYPE_DICTIONARY:
			add.call((raw as Dictionary).get("dialogue_id", ""))
	var acc: Dictionary = cd.get("accusation", {})
	add.call(acc.get("ending_dialogue_id", ""))
	return out
