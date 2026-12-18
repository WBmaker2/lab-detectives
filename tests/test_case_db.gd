# tests/test_case_db.gd — cases.json 로드·구조·참조 무결성 검증 테스트 (Phase 0 Step 0.5)
# 실행: Godot --headless --path . -s res://tests/test_case_db.gd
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

func _case_summary(cd: Dictionary) -> Dictionary:
	var hotspots: int = 0
	for loc in cd["locations"]:
		hotspots += loc["hotspots"].size()
	return {
		"locations": cd["locations"].size(),
		"hotspots": hotspots,
		"evidence": cd["evidence"].size(),
		"tests": cd["tests"]["options"].size(),
		"combos": cd["combinations"].size(),
		"contradictions": cd["contradictions"].size(),
		"required": cd["accusation"]["required_evidence"].size(),
		"suspects": cd["suspects"].size(),
		"places": cd["accusation"]["places"].size(),
	}

func _run() -> void:
	var db := CaseDB.new()
	var ok: bool = db.load_all()
	check(ok, "기본 cases.json 로드 성공")
	check_eq(db.last_errors.size(), 0, "로드 오류 0")
	check_eq(db.cases.size(), 3, "사건 3개 로드")
	check_eq(db.ids(), ["case-1", "case-2", "case-3"], "사건 id 순서")
	check_eq(db.total_evidence_count(), 32, "전체 증거 카드 32장")

	# --- 사건 1 ---
	var c1: Dictionary = db.get_case("case-1")
	check(not c1.is_empty(), "case-1 조회")
	check_eq(c1["title"], "사라진 루비 용액", "case-1 제목")
	check_eq(int(c1["tests_limit"]), 3, "case-1 tests_limit 3")
	check_eq(int(c1["optimal_tests"]), 2, "case-1 optimal_tests 2")
	var s1: Dictionary = _case_summary(c1)
	check_eq(s1, {"locations": 3, "hotspots": 10, "evidence": 12, "tests": 4, "combos": 1, "contradictions": 2, "required": 3, "suspects": 3, "places": 3}, "case-1 구성 요약")
	check_eq(c1["accusation"]["answer"], {"culprit": "seoyeon", "place": "beaker-c"}, "case-1 정답")
	check_eq(c1["accusation"]["required_evidence"], ["e_powder_baking", "e_green_indicator", "e_seoyeon_contradiction"], "case-1 필수 증거 3장")
	var kinds := {}
	for rid in c1["accusation"]["required_evidence"]:
		kinds[CaseDB.evidence_by_id(c1, rid)["kind"]] = true
	check_eq(kinds.size(), 3, "필수 증거 종류 3가지")
	check(kinds.has("test") and kinds.has("combination") and kinds.has("contradiction"), "필수 증거 = 시험·조합·모순 각 1장")
	# 핫스팟 카드 9장 + 특수 증거 3장 = 12
	var give_cards := {}
	for loc in c1["locations"]:
		for h in loc["hotspots"]:
			if not str(h["gives"]).is_empty():
				give_cards[h["gives"]] = true
	check_eq(give_cards.size(), 9, "case-1 핫스팟이 주는 카드 9장")
	# 색표와 비커 C가 모두 핫스팟으로 얻어지는지
	check(give_cards.has("e_color_chart") and give_cards.has("e_beaker_c"), "조합 재료가 핫스팟에서 획득 가능")
	check_eq(CaseDB.hotspot_by_id(c1, "h_empty")["gives"], "", "빈 칸 핫스팟은 카드 없음(관찰 메모)")
	check_eq(CaseDB.hotspot_by_id(c1, "h_empty")["location_id"], "cabinet", "빈 칸은 시약장 소속")
	check_eq(CaseRules.find_combination(c1, {"e_color_chart": true, "e_beaker_c": true}, "e_color_chart", "e_beaker_c"), "e_green_indicator", "case-1 조합 결과 일치")
	check_eq(str(c1["contradictions"][1]["requires_flags"][0]), "yeon_admitted_baking", "case-1 모순 플래그 연결")

	# --- 사건 2 ---
	var c2: Dictionary = db.get_case("case-2")
	var s2: Dictionary = _case_summary(c2)
	check_eq(s2, {"locations": 2, "hotspots": 8, "evidence": 10, "tests": 4, "combos": 1, "contradictions": 1, "required": 3, "suspects": 3, "places": 3}, "case-2 구성 요약")
	check_eq(c2["accusation"]["answer"], {"culprit": "minjun", "place": "bottle-c"}, "case-2 정답")
	check_eq(c2["accusation"]["required_evidence"], ["e2_egg_result", "e2_place_c", "e2_contradiction"], "case-2 필수 증거")
	check_eq(CaseRules.find_combination(c2, {"e2_density_table": true, "e2_bead_result": true}, "e2_bead_result", "e2_density_table"), "e2_place_c", "case-2 조합(역순)")
	check_eq(CaseDB.test_option_by_id(c2, "egg")["unlocks"], "e2_egg_result", "case-2 달걀 시험 unlocks")
	check_eq(CaseDB.test_option_by_id(c2, "bead")["unlocks"], "e2_bead_result", "case-2 구슬 시험 unlocks")

	# --- 사건 3 ---
	var c3: Dictionary = db.get_case("case-3")
	var s3: Dictionary = _case_summary(c3)
	check_eq(s3, {"locations": 2, "hotspots": 8, "evidence": 10, "tests": 4, "combos": 1, "contradictions": 1, "required": 3, "suspects": 3, "places": 3}, "case-3 구성 요약")
	check_eq(c3["accusation"]["answer"], {"culprit": "doyoon", "place": "bottle-a"}, "case-3 정답")
	check_eq(c3["accusation"]["required_evidence"], ["e3_litmus_result", "e3_identified", "e3_contradiction"], "case-3 필수 증거")
	check_eq(CaseRules.find_combination(c3, {"e3_color_chart": true, "e3_bottle_a": true}, "e3_bottle_a", "e3_color_chart"), "e3_identified", "case-3 조합(역순)")

	# --- 대화 파일 1:1 존재 ---
	for cid in db.ids():
		var cd: Dictionary = db.get_case(str(cid))
		var ids: Array = CaseDB.dialogue_ids(cd)
		check(ids.size() >= 8, "%s 대화 id 목록 있음 (%d)" % [str(cid), ids.size()])
		for did in ids:
			var path: String = "res://dialogues/%s.dialogue" % str(did)
			check(FileAccess.file_exists(path), "대화 파일 존재: " + path)

	# --- 모든 증거 카드 kind 유효 ---
	for cid in db.ids():
		var cd: Dictionary = db.get_case(str(cid))
		for e in cd["evidence"]:
			check(CaseDB.EVIDENCE_KINDS.has(str(e["kind"])), "%s/%s kind 유효" % [str(cid), str(e["id"])])

	# --- 일부러 깨진 사본: 참조 무결성 위반 거부 ---
	var base: Dictionary = c1.duplicate(true)

	# 1) 핫스팟 gives가 없는 증거
	var b1: Dictionary = base.duplicate(true)
	b1["locations"][0]["hotspots"][0]["gives"] = "e_missing"
	check(not CaseDB.validate_case(b1).is_empty(), "없는 증거를 가리키는 hotspot 거부")
	# 2) 시험 unlocks가 없는 증거
	var b2: Dictionary = base.duplicate(true)
	b2["tests"]["options"][3]["unlocks"] = "e_nope"
	check(not CaseDB.validate_case(b2).is_empty(), "없는 증거를 가리키는 test.unlocks 거부")
	# 3) 조합 result가 없는 증거
	var b3: Dictionary = base.duplicate(true)
	b3["combinations"][0]["result"] = "e_nope"
	check(not CaseDB.validate_case(b3).is_empty(), "없는 조합 결과 거부")
	# 4) 모순 unlock_evidence 없음
	var b4: Dictionary = base.duplicate(true)
	b4["contradictions"][1]["unlock_evidence"] = "e_nope"
	check(not CaseDB.validate_case(b4).is_empty(), "없는 모순 보상 거부")
	# 5) 필수 증거 개수 ≠ 슬롯
	var b5: Dictionary = base.duplicate(true)
	b5["accusation"]["required_evidence"] = ["e_powder_baking", "e_green_indicator"]
	check(not CaseDB.validate_case(b5).is_empty(), "필수 증거 개수 불일치 거부")
	# 6) 필수 증거 종류 중복 (모두 test)
	var b6: Dictionary = base.duplicate(true)
	b6["accusation"]["required_evidence"] = ["e_powder_baking", "e_powder_baking", "e_powder_baking"]
	check(not CaseDB.validate_case(b6).is_empty(), "필수 증거 종류 중복 거부")
	# 7) 만들 수 없는 플래그 요구
	var b7: Dictionary = base.duplicate(true)
	b7["contradictions"][1]["requires_flags"] = ["never_produced"]
	check(not CaseDB.validate_case(b7).is_empty(), "생산되지 않는 플래그 요구 거부")
	# 8) optimal_tests > tests_limit
	var b8: Dictionary = base.duplicate(true)
	b8["optimal_tests"] = 4
	check(not CaseDB.validate_case(b8).is_empty(), "optimal_tests > tests_limit 거부")
	# 9) 정답이 places에 없음
	var b9: Dictionary = base.duplicate(true)
	b9["accusation"]["answer"]["place"] = "beaker-z"
	check(not CaseDB.validate_case(b9).is_empty(), "정답 place 미존재 거부")
	# 10) 정답 culprit이 culprits에 없음(용의자는 존재)
	var b10: Dictionary = base.duplicate(true)
	b10["accusation"]["answer"]["culprit"] = "seoyeon"
	b10["accusation"]["culprits"] = ["minjun", "doyoon"]
	check(not CaseDB.validate_case(b10).is_empty(), "정답 culprit이 culprits 밖 거부")
	# 11) 중복 evidence id
	var b11: Dictionary = base.duplicate(true)
	b11["evidence"].append((b11["evidence"][0] as Dictionary).duplicate(true))
	check(not CaseDB.validate_case(b11).is_empty(), "중복 evidence id 거부")
	# 12) 조합 a == b
	var b12: Dictionary = base.duplicate(true)
	b12["combinations"][0]["b"] = b12["combinations"][0]["a"]
	check(not CaseDB.validate_case(b12).is_empty(), "조합 a==b 거부")
	# 정상 사본은 오류 0
	check_eq(CaseDB.validate_case(base).size(), 0, "정상 사본은 오류 0")

	# --- 깨진 사건 하나가 섞여도 나머지는 정상 로드 ---
	var db2 := CaseDB.new()
	var loaded: bool = db2.load_candidates([b1, c2, c3])
	check(not loaded, "깨진 사건이 있으면 load_candidates는 false")
	check_eq(db2.cases.size(), 2, "정상 사건 2개는 유지")
	check_eq(db2.ids(), ["case-2", "case-3"], "거부된 사건만 빠짐")
	check(db2.get_case("case-1").is_empty(), "거부된 사건은 조회 안 됨")
	check(db2.last_errors.size() >= 1, "거부 사유 기록")
	# 중복 사건 id
	var db3 := CaseDB.new()
	check(not db3.load_candidates([c1, base]), "중복 사건 id 거부")
	check_eq(db3.cases.size(), 1, "중복 중 첫 사건만 로드")

	# --- 파싱 오류 처리 ---
	var bad: Dictionary = CaseDB.parse_json("{ this is not json")
	check(not bool(bad["ok"]), "깨진 JSON 파싱 실패")
	check(not str(bad["error"]).is_empty(), "파싱 오류 메시지")
	var db4 := CaseDB.new()
	check(not db4.load_all("res://data/does_not_exist.json"), "없는 파일 로드 실패")
	check_eq(db4.cases.size(), 0, "없는 파일이면 빈 DB")
