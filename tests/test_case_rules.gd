# tests/test_case_rules.gd — CaseRules 순수 함수 테스트 (Phase 0 Step 0.5)
# 실행: Godot --headless --path . -s res://tests/test_case_rules.gd
extends SceneTree

const CaseDB := preload("res://scripts/case_db.gd")
const CaseRules := preload("res://scripts/case_rules.gd")

var passed := 0
var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: " + msg)

func check_eq(actual: Variant, expected: Variant, msg: String) -> void:
	check(actual == expected, "%s (got %s, want %s)" % [msg, str(actual), str(expected)])

func _init() -> void:
	_run()
	print("passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _run() -> void:
	var db := CaseDB.new()
	check(db.load_all(), "cases.json 로드")
	var c1: Dictionary = db.get_case("case-1")
	var c2: Dictionary = db.get_case("case-2")
	var c3: Dictionary = db.get_case("case-3")

	# ===== find_combination =====
	var owned1 := {"e_color_chart": true, "e_beaker_c": true}
	check_eq(CaseRules.find_combination(c1, owned1, "e_color_chart", "e_beaker_c"), "e_green_indicator", "색표+비커C → 초록 지시약")
	check_eq(CaseRules.find_combination(c1, owned1, "e_beaker_c", "e_color_chart"), "e_green_indicator", "역순도 같은 결과")
	check_eq(CaseRules.find_combination(c1, owned1, "e_color_chart", "e_color_chart"), "", "같은 카드 두 번은 조합 불가")
	check_eq(CaseRules.find_combination(c1, {"e_color_chart": true}, "e_color_chart", "e_beaker_c"), "", "비커 C 미보유면 조합 불가")
	check_eq(CaseRules.find_combination(c1, {"e_powder_raw": true, "e_color_chart": true}, "e_powder_raw", "e_color_chart"), "", "규칙에 없는 쌍")
	check_eq(CaseRules.find_combination(c1, ["e_color_chart", "e_beaker_c"], "e_color_chart", "e_beaker_c"), "e_green_indicator", "Array 보유 목록도 허용")
	check(CaseRules.find_combination_rule(c1, "e_color_chart", "e_color_chart").is_empty(), "같은 카드 규칙 없음")
	check_eq(str(CaseRules.find_combination_rule(c1, "e_beaker_c", "e_color_chart").get("result", "")), "e_green_indicator", "조합 규칙 조회")

	# ===== can_run_test =====
	check(CaseRules.can_run_test(3), "시험 3회 남음 → 가능")
	check(CaseRules.can_run_test(1), "시험 1회 남음 → 가능")
	check(not CaseRules.can_run_test(0), "시험 0회 → 불가")
	check(not CaseRules.can_run_test(-1), "음수 → 불가")

	# ===== find_contradiction (사건 1 서연 2단계) =====
	var r1: Dictionary = CaseRules.find_contradiction(c1, "seoyeon", "e_powder_baking", {})
	check(not r1.is_empty(), "서연+가루: 첫 제시 규칙")
	check_eq(r1.get("sets_flags", []), ["yeon_admitted_baking"], "규칙이 플래그를 세움")
	check_eq(bool(r1.get("objection", false)), false, "첫 제시는 모순 성공 연출 아님")
	check_eq(r1.get("unlock_evidence", "x"), null, "첫 제시는 증거 카드 없음")
	check(CaseRules.find_contradiction(c1, "seoyeon", "e_green_indicator", {}).is_empty(), "플래그 없이 초록 제시 → 모순 없음")
	check(CaseRules.has_contradiction_entry(c1, "seoyeon", "e_green_indicator"), "플래그만 빠진 규칙 존재 표시")
	var r2: Dictionary = CaseRules.find_contradiction(c1, "seoyeon", "e_green_indicator", {"yeon_admitted_baking": true})
	check(not r2.is_empty(), "플래그 후 초록 제시 → 모순 성공")
	check_eq(bool(r2.get("objection", false)), true, "모순 성공 연출")
	check_eq(r2.get("unlock_evidence", ""), "e_seoyeon_contradiction", "모순 카드 획득")
	check(CaseRules.find_contradiction(c1, "minjun", "e_powder_baking", {}).is_empty(), "민준+가루 → 모순 없음")
	check(CaseRules.find_contradiction(c1, "doyoon", "e_powder_baking", {}).is_empty(), "도윤+가루 → 모순 없음")
	check(CaseRules.find_contradiction(c1, "minjun", "e_green_indicator", {"yeon_admitted_baking": true}).is_empty(), "민준+초록 → 모순 없음")
	# 사건 2·3
	var r3: Dictionary = CaseRules.find_contradiction(c2, "minjun", "e2_egg_result", {})
	check_eq(str(r3.get("unlock_evidence", "")), "e2_contradiction", "사건 2 민준+달걀 결과 → 모순")
	check(CaseRules.find_contradiction(c2, "seoyeon", "e2_egg_result", {}).is_empty(), "사건 2 서연+달걀 결과 → 모순 없음")
	var r4: Dictionary = CaseRules.find_contradiction(c3, "doyoon", "e3_identified", {})
	check_eq(str(r4.get("unlock_evidence", "")), "e3_contradiction", "사건 3 도윤+빨간 병 정체 → 모순")
	check(CaseRules.find_contradiction(c3, "minjun", "e3_identified", {}).is_empty(), "사건 3 민준 → 모순 없음")

	# ===== judge_accusation =====
	var req: Array = c1["accusation"]["required_evidence"]
	var msg_bad_evidence: String = str(c1["accusation"]["wrong_messages"]["evidence"])
	var ok_res: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-c", req)
	check_eq(ok_res, {"ok": true, "reason": "", "message": ""}, "정답 지목")
	var bad_culprit: Dictionary = CaseRules.judge_accusation(c1, "minjun", "beaker-c", req)
	check_eq(bool(bad_culprit["ok"]), false, "범인 오답")
	check_eq(bad_culprit["reason"], "culprit", "이유 culprit")
	check_eq(bad_culprit["message"], c1["accusation"]["wrong_messages"]["culprit"], "범인 오답 메시지")
	var bad_both: Dictionary = CaseRules.judge_accusation(c1, "doyoon", "beaker-a", [])
	check_eq(bad_both["reason"], "culprit", "범인+곳+증거 모두 틀리면 범인 우선")
	check_eq(bad_both["message"], c1["accusation"]["wrong_messages"]["culprit"], "여러 축 틀림 → 첫 축 하나만")
	var bad_place: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-a", req)
	check_eq(bad_place["reason"], "place", "숨긴 곳 오답")
	check_eq(bad_place["message"], c1["accusation"]["wrong_messages"]["place"], "숨긴 곳 오답 메시지")
	var bad_place_no_ev: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-b", [])
	check_eq(bad_place_no_ev["reason"], "place", "곳이 틀리면 증거 부족보다 곳 우선")
	var only2: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-c", [req[0], req[1]])
	check_eq(only2["reason"], "evidence", "증거 2장 → 증거 부족")
	check_eq(only2["message"], msg_bad_evidence, "증거 부족 메시지")
	var dup: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-c", [req[0], req[0], req[1]])
	check_eq(dup["reason"], "evidence", "증거 중복 → 증거 부족")
	var wrong_set: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-c", [req[0], req[1], "e_color_chart"])
	check_eq(wrong_set["reason"], "evidence", "엉뚱한 3장 → 증거 부족")
	var empty_res: Dictionary = CaseRules.judge_accusation(c1, "seoyeon", "beaker-c", [])
	check_eq(empty_res["reason"], "evidence", "증거 0장 → 증거 부족")
	# 사건 2·3 정답/오답
	check(bool(CaseRules.judge_accusation(c2, "minjun", "bottle-c", ["e2_egg_result", "e2_place_c", "e2_contradiction"])["ok"]), "사건 2 정답")
	check_eq(CaseRules.judge_accusation(c2, "minjun", "bottle-a", ["e2_egg_result", "e2_place_c", "e2_contradiction"])["reason"], "place", "사건 2 곳 오답")
	check(bool(CaseRules.judge_accusation(c3, "doyoon", "bottle-a", ["e3_litmus_result", "e3_identified", "e3_contradiction"])["ok"]), "사건 3 정답")
	check_eq(CaseRules.judge_accusation(c3, "doyoon", "bottle-c", ["e3_litmus_result", "e3_identified", "e3_contradiction"])["reason"], "place", "사건 3 초록 병 오답")

	# ===== stars_for =====
	check_eq(CaseRules.stars_for(c1, 0, 1), 3, "오답 0·시험 1 → ★★★")
	check_eq(CaseRules.stars_for(c1, 0, 2), 3, "오답 0·시험 2(최적) → ★★★")
	check_eq(CaseRules.stars_for(c1, 0, 3), 2, "오답 0·시험 3 → ★★")
	check_eq(CaseRules.stars_for(c1, 1, 1), 1, "오답 1·시험 1 → ★")
	check_eq(CaseRules.stars_for(c1, 1, 3), 1, "오답 1·시험 3 → ★")
	check_eq(CaseRules.stars_for(c1, 2, 0), 1, "오답 2 → ★")
	check_eq(CaseRules.stars_for(c2, 0, 2), 3, "사건 2 오답 0·시험 2 → ★★★")
	check_eq(CaseRules.stars_for(c2, 0, 3), 2, "사건 2 오답 0·시험 3 → ★★")
	check_eq(CaseRules.stars_for(c3, 0, 1), 3, "사건 3 오답 0·시험 1 → ★★★")

	# ===== is_unlocked =====
	check(CaseRules.is_unlocked("case-1", {}), "사건 1은 항상 열림")
	check(not CaseRules.is_unlocked("case-2", {}), "기본 상태에서 사건 2 잠김")
	check(not CaseRules.is_unlocked("case-2", {"case-1": {"best_stars": 0}}), "사건 1 ★0 → 사건 2 잠김")
	check(CaseRules.is_unlocked("case-2", {"case-1": {"best_stars": 1}}), "사건 1 ★1 → 사건 2 열림")
	check(CaseRules.is_unlocked("case-2", {"case-1": {"best_stars": 3}}), "사건 1 ★3 → 사건 2 열림")
	check(not CaseRules.is_unlocked("case-3", {"case-1": {"best_stars": 3}}), "사건 2 미해결이면 사건 3 잠김")
	check(CaseRules.is_unlocked("case-3", {"case-1": {"best_stars": 3}, "case-2": {"best_stars": 1}}), "사건 2 ★1 → 사건 3 열림")
	check(CaseRules.is_unlocked("case-2", {"case-1": 2}), "정수 stars 형식도 허용")
	check(CaseRules.is_unlocked("case-1", {"case-1": {"best_stars": 0}}, ["case-1", "case-2", "case-3"]), "임의 순서에서 첫 사건은 열림")
	check(not CaseRules.is_unlocked("case-unknown", {}), "없는 사건은 잠김")
	check_eq(CaseRules.unlocked_ids({"case-1": {"best_stars": 2}}), ["case-1", "case-2"], "unlocked_ids 2개")
	check_eq(CaseRules.unlocked_ids({}), ["case-1"], "unlocked_ids 기본")

	# ===== checklist·hint =====
	var req1: Array = c1["accusation"]["required_evidence"]
	var chk0: Dictionary = CaseRules.checklist(c1, {})
	check_eq(chk0, {"test": false, "combination": false, "contradiction": false, "count": 0, "total": 3}, "체크리스트 시작")
	var chk_test: Dictionary = CaseRules.checklist(c1, {req1[0]: true})
	check_eq(chk_test, {"test": true, "combination": false, "contradiction": false, "count": 1, "total": 3}, "시험만 완료")
	var chk_all: Dictionary = CaseRules.checklist(c1, {req1[0]: true, req1[1]: true, req1[2]: true})
	check_eq(chk_all, {"test": true, "combination": true, "contradiction": true, "count": 3, "total": 3}, "체크리스트 완료")
	check_eq(CaseRules.kind_label("test"), "시험", "종류 라벨 시험")
	check_eq(CaseRules.kind_label("contradiction"), "모순", "종류 라벨 모순")

	for cd in [c1, c2, c3]:
		var rq: Array = cd["accusation"]["required_evidence"]
		var owned_test := {rq[0]: true}
		var owned_2 := {rq[0]: true, rq[1]: true}
		var owned_3 := {rq[0]: true, rq[1]: true, rq[2]: true}
		check_eq(CaseRules.hint_key(cd, 3, 0, {}), "no_test", "%s 시작 힌트 키" % cd["id"])
		check_eq(CaseRules.hint_key(cd, 0, 3, {}), "tests_exhausted", "%s 시험 소진 힌트 키" % cd["id"])
		check_eq(CaseRules.hint_key(cd, 2, 1, {}), "no_required_test", "%s 결정 시험 전 힌트 키" % cd["id"])
		check_eq(CaseRules.hint_key(cd, 2, 1, owned_test), "has_test_no_combo", "%s 조합 전 힌트 키" % cd["id"])
		check_eq(CaseRules.hint_key(cd, 2, 1, owned_2), "has_combo_no_contradiction", "%s 모순 전 힌트 키" % cd["id"])
		check_eq(CaseRules.hint_key(cd, 2, 1, owned_3), "has_contradiction", "%s 모순 후 힌트 키" % cd["id"])
		check_eq(CaseRules.hint_key(cd, 0, 3, owned_test), "has_test_no_combo", "%s 시험 소진 뒤에도 결정 증거 있으면 다음 단계 힌트" % cd["id"])
		for state in [{"left": 3, "used": 0, "owned": {}}, {"left": 2, "used": 1, "owned": owned_test}, {"left": 2, "used": 1, "owned": owned_2}, {"left": 2, "used": 1, "owned": owned_3}]:
			var hint: String = CaseRules.pick_hint(cd, int(state["left"]), int(state["used"]), state["owned"])
			check(not hint.is_empty(), "%s 힌트 문장 비어 있지 않음" % cd["id"])
		# 힌트가 정답(범인·필수 증거 id)을 직접 말하지 않는다
		var acc: Dictionary = cd["accusation"]
		for h in cd["hints"]:
			var tx: String = str(h["text"])
			check(not tx.contains(str(acc["answer"]["place"])) and not tx.contains("e_"), "%s 힌트에 정답 id 없음" % cd["id"])
			for rid in acc["required_evidence"]:
				check(not tx.contains(str(rid)), "%s 힌트에 필수 증거 id 없음" % cd["id"])
