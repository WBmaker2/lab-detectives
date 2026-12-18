class_name CaseFlow
extends RefCounted
## 사건 진행 상태 — 브리핑 → 수사(조사·시험·조합·심문) → 지목 → 엔딩 → 결과
## 규칙 판정은 CaseRules, 데이터 조회는 CaseDB에 맡기고 여기서는 상태와 기록만 다룬다.
## (Godot State Charts 노드는 UI 쪽 CaseStateChart가 이 흐름을 거울처럼 반영한다.)

enum State { BRIEFING, INVESTIGATING, ACCUSING, ENDING, RESULT }

const STATE_KEYS := ["BRIEFING", "INVESTIGATING", "ACCUSING", "ENDING", "RESULT"]
const MSG_NO_TESTS := "시험을 다 썼어요. 가진 증거로 추리해요."
const MSG_NO_COMBO := "이 두 증거로는 새로운 사실을 알 수 없어요."
const MSG_ALREADY_KNOWN := "이미 알고 있는 사실이에요."
const MSG_COMBO_SAME := "서로 다른 증거 카드 두 장을 골라 주세요."
const MSG_NOT_OWNED := "가진 증거 카드만 사용할 수 있어요."
const MSG_TEST_MISSING_HINT := "결정적 증거를 얻지 못했어요 — '사건 다시 하기'로 다시 도전할 수 있어요."

signal state_changed(from_state: int, to_state: int)
signal evidence_added(evidence_id: String, source: String)
signal test_used(option_id: String, unlocked: String)
signal contradiction_found(suspect_id: String, evidence_id: String, objection: bool, unlocked: String)
signal flag_changed(flag: String, value: bool)
signal wrong_accusation(result: Dictionary)
signal solved(summary: Dictionary)

var case_data: Dictionary = {}
var state: int = State.BRIEFING
var evidence_owned: Array = []
var evidence_set: Dictionary = {}
var tests_left: int = 0
var tests_used: int = 0
var test_log: Array = []
var flags: Dictionary = {}
var wrong_accusations: int = 0
var visited_hotspots: Dictionary = {}
var contradiction_log: Array = []
var last_objection: Dictionary = {}
var notice: String = ""

func _init(data: Dictionary = {}) -> void:
	setup(data)

## 같은 사건 데이터로 처음 상태부터 다시 시작한다.
func setup(data: Dictionary) -> void:
	var prev: int = state
	case_data = data
	state = State.BRIEFING
	evidence_owned = []
	evidence_set = {}
	tests_left = int(case_data.get("tests_limit", 3))
	tests_used = 0
	test_log = []
	flags = {}
	wrong_accusations = 0
	visited_hotspots = {}
	contradiction_log = []
	last_objection = {}
	notice = ""
	if prev != state:
		state_changed.emit(prev, state)

## "사건 다시 하기" — 증거·시험·플래그·오답·방문 기록을 모두 초기화한다.
func restart() -> void:
	setup(case_data.duplicate(true))

static func state_name(s: int) -> String:
	if s >= 0 and s < STATE_KEYS.size():
		return STATE_KEYS[s]
	return "UNKNOWN"

func _set_state(next: int) -> void:
	if state == next:
		return
	var prev: int = state
	state = next
	state_changed.emit(prev, next)

# --- 브리핑 ---

func finish_briefing() -> bool:
	if state != State.BRIEFING:
		return false
	_set_state(State.INVESTIGATING)
	return true

func in_investigation() -> bool:
	return state == State.INVESTIGATING

# --- 조사 ---

func investigate(hotspot_id: String) -> Dictionary:
	if state != State.INVESTIGATING:
		return {"ok": false, "reason": "state", "message": "지금은 조사할 수 없어요."}
	var h: Dictionary = CaseDB.hotspot_by_id(case_data, hotspot_id)
	if h.is_empty():
		return {"ok": false, "reason": "unknown", "message": "없는 장소예요."}
	var already: bool = visited_hotspots.has(hotspot_id)
	visited_hotspots[hotspot_id] = true
	var text: String = str(h.get("text", ""))
	if h.has("text_if_owned") and evidence_set.has("e_bottle"):
		text = str(h.get("text_if_owned", text))
	var gives: String = str(h.get("gives", ""))
	var card: Dictionary = {}
	var is_new := false
	if not gives.is_empty():
		card = CaseDB.evidence_by_id(case_data, gives)
		if not evidence_set.has(gives):
			is_new = add_evidence(gives, "hotspot")
	return {
		"ok": true,
		"hotspot": h,
		"text": text,
		"card": card,
		"gives": gives,
		"new": is_new,
		"already_visited": already,
	}

func add_evidence(evidence_id: String, source: String = "") -> bool:
	if evidence_id.is_empty() or evidence_set.has(evidence_id):
		return false
	if CaseDB.evidence_by_id(case_data, evidence_id).is_empty():
		return false
	evidence_owned.append(evidence_id)
	evidence_set[evidence_id] = true
	evidence_added.emit(evidence_id, source)
	return true

func is_visited(hotspot_id: String) -> bool:
	return visited_hotspots.has(hotspot_id)

# --- 시험 ---

func run_test(option_id: String) -> Dictionary:
	if state != State.INVESTIGATING:
		return {"ok": false, "reason": "state", "message": "지금은 시험할 수 없어요."}
	var option: Dictionary = CaseDB.test_option_by_id(case_data, option_id)
	if option.is_empty():
		return {"ok": false, "reason": "unknown", "message": "없는 시험이에요."}
	if not CaseRules.can_run_test(tests_left):
		notice = MSG_NO_TESTS
		return {
			"ok": false,
			"reason": "no_tests_left",
			"option": option,
			"message": MSG_NO_TESTS,
			"tests_left": tests_left,
			"tests_used": tests_used,
		}
	tests_left -= 1
	tests_used += 1
	var raw_unlocks: Variant = option.get("unlocks", null)
	var unlocks: String = "" if raw_unlocks == null else str(raw_unlocks)
	var newly := false
	if not unlocks.is_empty() and not evidence_set.has(unlocks):
		newly = add_evidence(unlocks, "test")
	var entry: Dictionary = {
		"option_id": option_id,
		"name": str(option.get("name", "")),
		"result_md": str(option.get("result_md", "")),
		"unlocked": unlocks,
		"newly_unlocked": newly,
	}
	test_log.append(entry)
	test_used.emit(option_id, unlocks)
	var message: String = str(option.get("result_md", ""))
	if tests_left <= 0:
		var check: Dictionary = checklist()
		if not bool(check.get("test", false)):
			notice = MSG_TEST_MISSING_HINT
		else:
			notice = MSG_NO_TESTS
	return {
		"ok": true,
		"option": option,
		"result_md": message,
		"unlocks": unlocks,
		"newly_unlocked": newly,
		"tests_left": tests_left,
		"tests_used": tests_used,
		"entry": entry,
	}

func can_run_test() -> bool:
	return CaseRules.can_run_test(tests_left)

# --- 조합 ---

func combine(a_id: String, b_id: String) -> Dictionary:
	if state != State.INVESTIGATING:
		return {"ok": false, "reason": "state", "message": "지금은 조합할 수 없어요."}
	if a_id == b_id:
		return {"ok": false, "reason": "same", "message": MSG_COMBO_SAME}
	if not evidence_set.has(a_id) or not evidence_set.has(b_id):
		return {"ok": false, "reason": "not_owned", "message": MSG_NOT_OWNED}
	var rule: Dictionary = CaseRules.find_combination_rule(case_data, a_id, b_id)
	if rule.is_empty():
		return {"ok": false, "reason": "not_found", "message": MSG_NO_COMBO}
	var result_id: String = str(rule.get("result", ""))
	var card: Dictionary = CaseDB.evidence_by_id(case_data, result_id)
	if evidence_set.has(result_id):
		return {"ok": false, "reason": "already_owned", "message": MSG_ALREADY_KNOWN, "result": result_id, "result_card": card, "rule": rule}
	var newly: bool = add_evidence(result_id, "combination")
	return {
		"ok": newly,
		"reason": "" if newly else "missing_result",
		"message": "새 사실을 알아냈어요!" if newly else "조합 결과를 찾지 못했어요.",
		"result": result_id,
		"result_card": card,
		"rule": rule,
		"newly_unlocked": newly,
	}

# --- 심문·증거 제시 ---

func present_evidence(suspect_id: String, evidence_id: String) -> Dictionary:
	if state != State.INVESTIGATING:
		return {"ok": false, "reason": "state", "matched": false, "objection": false, "message": "지금은 심문할 수 없어요."}
	var suspect: Dictionary = CaseDB.suspect_by_id(case_data, suspect_id)
	if suspect.is_empty():
		return {"ok": false, "reason": "unknown_suspect", "matched": false, "objection": false, "message": "없는 용의자예요."}
	if not evidence_set.has(evidence_id):
		return {"ok": false, "reason": "not_owned", "matched": false, "objection": false, "message": MSG_NOT_OWNED}
	var rule: Dictionary = CaseRules.find_contradiction(case_data, suspect_id, evidence_id, flags)
	if rule.is_empty():
		var needs_flag: bool = CaseRules.has_contradiction_entry(case_data, suspect_id, evidence_id)
		var default_dialogue: String = str(suspect.get("default_dialogue_id", ""))
		contradiction_log.append({
			"suspect": suspect_id, "evidence": evidence_id, "matched": false,
			"objection": false, "unlocked": "", "dialogue_id": default_dialogue,
		})
		return {
			"ok": false,
			"reason": "needs_flag" if needs_flag else "no_contradiction",
			"matched": false,
			"objection": false,
			"rule": {},
			"unlocked": "",
			"newly_unlocked": false,
			"dialogue_id": default_dialogue,
			"needs_flag": needs_flag,
			"message": "그 증거로는 모순이 없어요." + (" 먼저 다른 증거로 물어봐야 해요." if needs_flag else ""),
		}
	for raw_flag in rule.get("sets_flags", []):
		var flag: String = str(raw_flag)
		if not bool(flags.get(flag, false)):
			flags[flag] = true
			flag_changed.emit(flag, true)
	var raw_unlocked: Variant = rule.get("unlock_evidence", null)
	var unlocked: String = "" if raw_unlocked == null else str(raw_unlocked)
	var newly := false
	if not unlocked.is_empty() and not evidence_set.has(unlocked):
		newly = add_evidence(unlocked, "contradiction")
	var objection: bool = bool(rule.get("objection", false))
	var did: String = str(rule.get("dialogue_id", ""))
	contradiction_log.append({
		"suspect": suspect_id, "evidence": evidence_id, "matched": true,
		"objection": objection, "unlocked": unlocked, "dialogue_id": did,
	})
	contradiction_found.emit(suspect_id, evidence_id, objection, unlocked)
	if objection:
		last_objection = {
			"suspect": suspect_id, "evidence": evidence_id, "unlocked": unlocked,
			"dialogue_id": did, "newly_unlocked": newly,
		}
	return {
		"ok": true,
		"reason": "",
		"matched": true,
		"objection": objection,
		"rule": rule,
		"unlocked": unlocked,
		"newly_unlocked": newly,
		"dialogue_id": did,
		"message": "이의 있습니다!" if objection else "모순을 찾았어요!",
	}

# --- 체크리스트·힌트 ---

func checklist() -> Dictionary:
	return CaseRules.checklist(case_data, evidence_set)

func hint_key() -> String:
	return CaseRules.hint_key(case_data, tests_left, tests_used, evidence_set)

func pick_hint() -> String:
	return CaseRules.pick_hint(case_data, tests_left, tests_used, evidence_set)

# --- 지목 ---

func can_accuse() -> bool:
	return state == State.INVESTIGATING

func begin_accusation() -> bool:
	if state != State.INVESTIGATING:
		return false
	_set_state(State.ACCUSING)
	return true

func cancel_accusation() -> bool:
	if state != State.ACCUSING:
		return false
	_set_state(State.INVESTIGATING)
	return true

func submit_accusation(culprit: String, place: String, evidence_picked: Array) -> Dictionary:
	if state != State.ACCUSING:
		return {"ok": false, "reason": "state", "message": "지금은 지목할 수 없어요."}
	var result: Dictionary = CaseRules.judge_accusation(case_data, culprit, place, evidence_picked)
	if not bool(result.get("ok", false)):
		wrong_accusations += 1
		result["wrong_accusations"] = wrong_accusations
		_set_state(State.INVESTIGATING)
		wrong_accusation.emit(result)
		return result
	var stars: int = CaseRules.stars_for(case_data, wrong_accusations, tests_used)
	result["stars"] = stars
	result["wrong_accusations"] = wrong_accusations
	result["tests_used"] = tests_used
	result["tests_left"] = tests_left
	_set_state(State.ENDING)
	return result

func summary() -> Dictionary:
	var stars: int = CaseRules.stars_for(case_data, wrong_accusations, tests_used)
	return {
		"case_id": str(case_data.get("id", "")),
		"stars": stars,
		"wrong_accusations": wrong_accusations,
		"tests_used": tests_used,
		"tests_left": tests_left,
		"optimal_tests": int(case_data.get("optimal_tests", 2)),
		"evidence_count": evidence_owned.size(),
		"total_evidence": case_data.get("evidence", []).size(),
		"evidence_owned": evidence_owned.duplicate(),
		"test_log": test_log.duplicate(true),
		"contradiction_log": contradiction_log.duplicate(true),
	}

func finish_ending() -> Dictionary:
	if state != State.ENDING:
		return {}
	_set_state(State.RESULT)
	var s: Dictionary = summary()
	solved.emit(s)
	return s

func to_dict() -> Dictionary:
	return {
		"state": state_name(state),
		"tests_left": tests_left,
		"tests_used": tests_used,
		"wrong_accusations": wrong_accusations,
		"evidence_owned": evidence_owned.duplicate(),
		"flags": flags.duplicate(),
		"visited_hotspots": visited_hotspots.keys(),
	}
