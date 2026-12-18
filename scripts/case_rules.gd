class_name CaseRules
extends RefCounted
## 사건 규칙 — UI·씬과 분리된 순수 함수 모음 (headless 테스트 대상)
## 조합·시험·모순·지목·별·해금·힌트·체크리스트를 모두 여기서 판정한다.

const DEFAULT_ORDER := ["case-1", "case-2", "case-3"]
const CHECK_KINDS := ["test", "combination", "contradiction"]
const KIND_LABELS := {
	"observation": "관찰",
	"rule": "규칙",
	"test": "시험",
	"combination": "조합",
	"contradiction": "모순",
}
const HINT_ORDER := [
	"tests_exhausted",
	"no_test",
	"no_required_test",
	"has_test_no_combo",
	"has_combo_no_contradiction",
	"has_contradiction",
]

## owned: Dictionary(집합) 또는 Array 모두 허용
static func owns(owned: Variant, id: String) -> bool:
	if id.is_empty() or owned == null:
		return false
	if owned is Dictionary:
		return (owned as Dictionary).has(id)
	if owned is Array:
		return (owned as Array).has(id)
	if owned is PackedStringArray:
		return (owned as PackedStringArray).has(id)
	return false

## 카드 두 장(a_id, b_id)에 해당하는 조합 규칙. 없으면 {}.
static func find_combination_rule(case_data: Dictionary, a_id: String, b_id: String) -> Dictionary:
	if a_id.is_empty() or b_id.is_empty() or a_id == b_id:
		return {}
	for raw in case_data.get("combinations", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = raw
		var ca: String = str(c.get("a", ""))
		var cb: String = str(c.get("b", ""))
		if (ca == a_id and cb == b_id) or (ca == b_id and cb == a_id):
			return c
	return {}

## 조합 성공 시 만들어지는 evidence id. 보유하지 않은 카드거나 조합이 없으면 "".
static func find_combination(case_data: Dictionary, owned: Variant, a_id: String, b_id: String) -> String:
	if not owns(owned, a_id) or not owns(owned, b_id):
		return ""
	var rule: Dictionary = find_combination_rule(case_data, a_id, b_id)
	if rule.is_empty():
		return ""
	return str(rule.get("result", ""))

## 시험 실행 가능 여부: tests_left > 0
static func can_run_test(tests_left: int) -> bool:
	return tests_left > 0

## 모순 판정: 용의자·제시 증거·현재 플래그 → 매칭 규칙 또는 {}
static func find_contradiction(case_data: Dictionary, suspect_id: String, evidence_id: String, flags: Dictionary) -> Dictionary:
	for raw in case_data.get("contradictions", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = raw
		if str(rule.get("suspect", "")) != suspect_id or str(rule.get("evidence", "")) != evidence_id:
			continue
		var ok := true
		for f in rule.get("requires_flags", []):
			if not bool(flags.get(str(f), false)):
				ok = false
				break
		if ok:
			return rule
	return {}

## 어떤 모순 규칙이든 (suspect, evidence)가 같으면 requires_flags와 무관하게 존재하는지 (힌트·로그용)
static func has_contradiction_entry(case_data: Dictionary, suspect_id: String, evidence_id: String) -> bool:
	for raw in case_data.get("contradictions", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = raw
		if str(rule.get("suspect", "")) == suspect_id and str(rule.get("evidence", "")) == evidence_id:
			return true
	return false

## 시험 옵션 찾기 (없으면 {})
static func find_test_option(case_data: Dictionary, option_id: String) -> Dictionary:
	var tests: Dictionary = case_data.get("tests", {})
	for raw in tests.get("options", []):
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == option_id:
			return raw
	return {}

## 지목 판정.
## 반환: {"ok": bool, "reason": "culprit"|"place"|"evidence"|"", "message": String}
## 판정 순서: 범인 → 숨긴 곳 → 증거 (첫 번째 실패 축 하나만 반환)
static func judge_accusation(case_data: Dictionary, culprit: String, place: String, evidence_picked: Array) -> Dictionary:
	var acc: Dictionary = case_data.get("accusation", {})
	var ans: Dictionary = acc.get("answer", {})
	var msgs: Dictionary = acc.get("wrong_messages", {})
	if culprit != str(ans.get("culprit", "")):
		return {"ok": false, "reason": "culprit", "message": str(msgs.get("culprit", "범인이 달라요."))}
	if place != str(ans.get("place", "")):
		return {"ok": false, "reason": "place", "message": str(msgs.get("place", "숨긴 곳이 달라요."))}
	var slots: int = int(acc.get("evidence_slots", 3))
	var picked := {}
	for raw in evidence_picked:
		var eid: String = str(raw)
		if eid.is_empty():
			continue
		if picked.has(eid):
			return {"ok": false, "reason": "evidence", "message": str(msgs.get("evidence", "증거가 부족해요."))}
		picked[eid] = true
	if picked.size() != slots or evidence_picked.size() != slots:
		return {"ok": false, "reason": "evidence", "message": str(msgs.get("evidence", "증거가 부족해요."))}
	var req: Array = acc.get("required_evidence", [])
	if picked.size() != req.size():
		return {"ok": false, "reason": "evidence", "message": str(msgs.get("evidence", "증거가 부족해요."))}
	for raw in req:
		if not picked.has(str(raw)):
			return {"ok": false, "reason": "evidence", "message": str(msgs.get("evidence", "증거가 부족해요."))}
	return {"ok": true, "reason": "", "message": ""}

## 별 계산: ★ 해결 / ★★ 해결+오답 0 / ★★★ 해결+오답 0+최적 시험 횟수 이하
static func stars_for(case_data: Dictionary, wrong: int, tests_used: int) -> int:
	if wrong == 0 and tests_used <= int(case_data.get("optimal_tests", 2)):
		return 3
	if wrong == 0:
		return 2
	return 1

## 해금: 첫 사건은 항상, 이후 사건은 앞 사건 best_stars >= 1
## progress: {"case-1": {"best_stars": 3}, ...} 또는 {"case-1": 3}
static func is_unlocked(case_id: String, progress: Dictionary, order: Array = DEFAULT_ORDER) -> bool:
	var idx: int = order.find(case_id)
	if idx < 0:
		return false
	if idx == 0:
		return true
	var prev: String = str(order[idx - 1])
	if not progress.has(prev):
		return false
	var rec: Variant = progress[prev]
	var stars: int = 0
	if rec is Dictionary:
		stars = int((rec as Dictionary).get("best_stars", 0))
	elif rec is int or rec is float:
		stars = int(rec)
	return stars >= 1

## 다음에 해금되는 사건 id 목록 — 사건 순서대로 이어서 열린다 (앞 사건이 열려 있고 ★1 이상이어야 다음 사건이 열림)
static func unlocked_ids(progress: Dictionary, order: Array = DEFAULT_ORDER) -> Array:
	var out: Array = []
	for i in range(order.size()):
		var cid: String = str(order[i])
		if i == 0:
			out.append(cid)
			continue
		if not out.has(str(order[i - 1])):
			break
		if is_unlocked(cid, progress, order):
			out.append(cid)
		else:
			break
	return out

## 필수 증거 3종(시험·조합·모순) 체크리스트
## 반환: {"test": bool, "combination": bool, "contradiction": bool, "count": int, "total": int}
static func checklist(case_data: Dictionary, owned: Variant) -> Dictionary:
	var ev_map: Dictionary = {}
	for raw in case_data.get("evidence", []):
		if typeof(raw) == TYPE_DICTIONARY:
			var e: Dictionary = raw
			ev_map[str(e.get("id", ""))] = e
	var acc: Dictionary = case_data.get("accusation", {})
	var out := {"test": false, "combination": false, "contradiction": false, "count": 0, "total": 0}
	for raw in acc.get("required_evidence", []):
		var eid: String = str(raw)
		out["total"] = int(out["total"]) + 1
		if not owns(owned, eid):
			continue
		out["count"] = int(out["count"]) + 1
		var kind: String = str((ev_map.get(eid, {}) as Dictionary).get("kind", ""))
		if CHECK_KINDS.has(kind):
			out[kind] = true
	return out

## 현재 상태에 맞는 힌트 키
static func hint_key(case_data: Dictionary, tests_left: int, tests_used: int, owned: Variant) -> String:
	var check: Dictionary = checklist(case_data, owned)
	var has_test: bool = bool(check.get("test", false))
	if tests_left <= 0 and not has_test:
		return "tests_exhausted"
	if tests_used <= 0:
		return "no_test"
	if not has_test:
		return "no_required_test"
	if not bool(check.get("combination", false)):
		return "has_test_no_combo"
	if not bool(check.get("contradiction", false)):
		return "has_combo_no_contradiction"
	return "has_contradiction"

## 상태에 맞는 루페 힌트 한 줄 (정답을 직접 말하지 않음)
static func pick_hint(case_data: Dictionary, tests_left: int, tests_used: int, owned: Variant) -> String:
	var key: String = hint_key(case_data, tests_left, tests_used, owned)
	var hints: Array = case_data.get("hints", [])
	for raw in hints:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("when", "")) == key:
			return str((raw as Dictionary).get("text", ""))
	for raw in hints:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("when", "")) == "default":
			return str((raw as Dictionary).get("text", ""))
	if not hints.is_empty() and typeof(hints[0]) == TYPE_DICTIONARY:
		return str((hints[0] as Dictionary).get("text", ""))
	return "노트북의 증거를 하나씩 다시 살펴보자."

## 증거 종류의 한국어 배지 문구
static func kind_label(kind: String) -> String:
	return str(KIND_LABELS.get(kind, "관찰"))
