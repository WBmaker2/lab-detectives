# tests/test_save_game.gd — 세이브(해금·도감·최고 별·최소 시험·손상 복구) 테스트 (Phase 2 Step 2.6)
# 실행: Godot --headless --path . -s res://tests/test_save_game.gd
extends SceneTree

const SaveGameScript := preload("res://scripts/save_game.gd")
const SaveDataScript := preload("res://scripts/save_data.gd")

const TEST_PATH := "user://test_ld_save.json"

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

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _new_sg(path: String) -> Node:
	var sg: Node = SaveGameScript.new()
	sg.save_path = path
	root.add_child(sg)
	# _init 단계에서는 root가 아직 트리에 들어가기 전이라 _ready가 늦게 불릴 수 있어 명시적으로 읽는다
	sg.load_from(path)
	return sg

func _init() -> void:
	_run()
	print("passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _run() -> void:
	_remove(TEST_PATH)

	# ===== 1. 파일 없음 → 기본값 =====
	var sg: Node = _new_sg(TEST_PATH)
	check_eq(sg.last_load_ok, false, "파일 없으면 load false")
	check_eq(sg.best_stars("case-1"), 0, "기본 별 0")
	check_eq(sg.unlocked_cases(), ["case-1"], "기본 해금 case-1")
	check(sg.is_case_unlocked("case-1") and not sg.is_case_unlocked("case-2") and not sg.is_case_unlocked("case-3"), "기본 잠금 상태")
	check_eq(sg.compendium_for("case-1").size(), 0, "기본 도감 비어 있음")
	check_eq(sg.case_record("case-1"), {"attempts": 0, "solved": false, "best_stars": 0, "best_tests_used": 0, "first_try": false, "ending_seen": false}, "기본 사건 기록")

	# ===== 2. 사건 1 별 3 클리어 → 저장·해금·도감 =====
	var ev1: Array = ["e_powder_raw", "e_powder_baking", "e_green_indicator", "e_seoyeon_contradiction"]
	var res1: Dictionary = sg.record_result("case-1", 3, 1, 0, ev1)
	check(bool(res1["saved"]), "사건 1 결과 저장 성공")
	check(FileAccess.file_exists(TEST_PATH), "세이브 파일 생성")
	check_eq(res1["new_unlocked"], ["case-2"], "★1 이상 → 사건 2 해금")
	check_eq(res1["new_evidence"], ev1, "새 도감 증거 4장")
	var rec1: Dictionary = sg.case_record("case-1")
	check_eq(rec1["solved"], true, "solved true")
	check_eq(rec1["best_stars"], 3, "best_stars 3")
	check_eq(rec1["best_tests_used"], 1, "best_tests_used 1")
	check_eq(rec1["first_try"], true, "first_try true (오답 0)")
	check_eq(rec1["ending_seen"], true, "ending_seen true")
	check_eq(rec1["attempts"], 1, "attempts 1")
	check(sg.is_case_unlocked("case-2") and not sg.is_case_unlocked("case-3"), "사건 2 해금·사건 3 잠김")

	# 파일 내용 확인 (JSON 자체가 읽히는지)
	var raw_text: String = FileAccess.get_file_as_string(TEST_PATH)
	var parsed: Dictionary = JSON.parse_string(raw_text)
	check(typeof(parsed) == TYPE_DICTIONARY, "세이브 파일은 유효한 JSON")
	check_eq(int((parsed as Dictionary).get("version", 0)), 1, "저장 version 1")
	check((parsed as Dictionary).has("cases") and (parsed as Dictionary).has("unlocked_cases") and (parsed as Dictionary).has("compendium"), "저장 키 3종 존재")

	# ===== 3. 새 인스턴스로 복원 =====
	var sg2: Node = _new_sg(TEST_PATH)
	check_eq(sg2.last_load_ok, true, "새 인스턴스 load true")
	check_eq(sg2.best_stars("case-1"), 3, "복원 best_stars 3")
	check_eq(sg2.case_record("case-1")["best_tests_used"], 1, "복원 best_tests_used 1")
	check(sg2.is_case_unlocked("case-2"), "복원 후 사건 2 해금 유지")
	check_eq(sg2.compendium_for("case-1"), ev1, "복원 도감 유지")

	# ===== 4. 재도전: 최고 기록 유지·최소 시험 갱신·도감 합집합 =====
	var res2: Dictionary = sg2.record_result("case-1", 2, 2, 1, ["e_beaker_c", "e_powder_baking"])
	var rec2: Dictionary = sg2.case_record("case-1")
	check_eq(rec2["best_stars"], 3, "낮은 별은 최고 별 유지")
	check_eq(rec2["best_tests_used"], 1, "많은 시험 횟수는 최소 기록 유지")
	check_eq(rec2["first_try"], true, "첫 시도 성공 유지")
	check_eq(rec2["attempts"], 2, "attempts 2")
	check_eq(res2["new_evidence"], ["e_beaker_c"], "도감 새 증거 1장")
	check_eq(sg2.compendium_for("case-1"), ["e_powder_raw", "e_powder_baking", "e_green_indicator", "e_seoyeon_contradiction", "e_beaker_c"], "도감 합집합(중복 없음)")
	# 더 적은 시험 횟수는 갱신
	sg2.record_result("case-1", 3, 1, 0, [])
	sg2.record_result("case-1", 3, 0, 0, [])
	check_eq(sg2.case_record("case-1")["best_tests_used"], 0, "0회는 0으로 갱신")
	sg2.record_result("case-1", 3, 2, 0, [])
	check_eq(sg2.case_record("case-1")["best_tests_used"], 0, "더 많은 시험은 최소 기록 유지")

	# ===== 5. 사건 2 클리어 → 사건 3 해금, 첫 시도 실패 기록 =====
	_remove(TEST_PATH)
	var sg3: Node = _new_sg(TEST_PATH)
	var r_a: Dictionary = sg3.record_result("case-2", 2, 3, 1, ["e2_egg_result", "e2_place_c", "e2_contradiction"])
	check_eq(r_a["new_unlocked"], [], "사건 1 미클리어 상태에서 사건 2만 하면 해금 없음")
	check_eq(sg3.case_record("case-2")["first_try"], false, "오답 1회 → first_try false")
	check_eq(sg3.case_record("case-2")["best_stars"], 2, "사건 2 별 2")
	check_eq(sg3.case_record("case-2")["best_tests_used"], 3, "사건 2 최소 시험 3")
	check(not sg3.is_case_unlocked("case-3"), "사건 2만으로는 사건 3 잠김(사건 1도 필요)")
	var r_b: Dictionary = sg3.record_result("case-1", 1, 2, 0, ["e_powder_baking"])
	check(r_b["new_unlocked"].has("case-2") and r_b["new_unlocked"].has("case-3"), "사건 1 클리어 시 사건 2·3 해금")
	check(sg3.is_case_unlocked("case-3"), "사건 3 해금")

	# ===== 6. 손상 JSON 복구 =====
	_write_text(TEST_PATH, "{ broken json !!!")
	var sg4: Node = _new_sg(TEST_PATH)
	check_eq(sg4.last_load_ok, false, "손상 JSON → load false")
	check_eq(sg4.best_stars("case-1"), 0, "손상 JSON → 기본값 복구")
	check_eq(sg4.unlocked_cases(), ["case-1"], "손상 JSON → 기본 해금")
	# 알 수 없는 버전
	_write_text(TEST_PATH, JSON.stringify({"version": 99, "cases": {"case-1": {"best_stars": 3}}, "unlocked_cases": ["case-1", "case-2"], "compendium": {}}))
	var sg5: Node = _new_sg(TEST_PATH)
	check_eq(sg5.last_load_ok, false, "알 수 없는 버전 → load false")
	check_eq(sg5.best_stars("case-1"), 0, "알 수 없는 버전 → 기본값")
	# 필드 타입 오류
	_write_text(TEST_PATH, JSON.stringify({"version": 1, "cases": [], "unlocked_cases": "nope", "compendium": {}}))
	var sg6: Node = _new_sg(TEST_PATH)
	check_eq(sg6.last_load_ok, false, "필드 타입 오류 → load false")
	check_eq(sg6.best_stars("case-1"), 0, "필드 타입 오류 → 기본값")
	# 값 범위 보정 (별 99 → 3, 음수 시도 → 0)
	_write_text(TEST_PATH, JSON.stringify({"version": 1, "cases": {"case-1": {"solved": true, "best_stars": 99, "best_tests_used": -5, "first_try": true, "ending_seen": true, "attempts": -2}}, "unlocked_cases": ["case-1"], "compendium": {"case-1": ["e_a", "e_a", "e_b"]}}))
	var sg7: Node = _new_sg(TEST_PATH)
	check_eq(sg7.last_load_ok, true, "보정 가능한 값은 로드")
	check_eq(sg7.case_record("case-1")["best_stars"], 3, "별 99 → 3 클램프")
	check_eq(sg7.case_record("case-1")["best_tests_used"], 0, "음수 시험 → 0 클램프")
	check_eq(sg7.compendium_for("case-1"), ["e_a", "e_b"], "도감 중복 제거")
	# 손상 후 다시 기록하면 정상 저장
	sg4.record_result("case-1", 2, 2, 0, ["e_x"])
	var sg8: Node = _new_sg(TEST_PATH)
	check_eq(sg8.best_stars("case-1"), 2, "손상 복구 후 새 기록 저장·복원")

	# ===== 7. ForgeJSONGD 직접 라운드트립 =====
	var sd: RefCounted = SaveDataScript.new()
	sd.version = 1
	sd.cases = {"case-1": {"solved": true, "best_stars": 3, "best_tests_used": 2, "first_try": true, "ending_seen": true, "attempts": 1}}
	sd.unlocked_cases = ["case-1", "case-2"]
	sd.compendium = {"case-1": ["e_powder_baking"]}
	var json_dict: Dictionary = ForgeJSONGD.class_to_json(sd)
	check(typeof(json_dict) == TYPE_DICTIONARY and json_dict.has("cases"), "ForgeJSONGD class_to_json 결과")
	var back: Variant = ForgeJSONGD.json_to_class(SaveDataScript, json_dict)
	check(back != null and back is RefCounted, "ForgeJSONGD json_to_class 복원")
	check_eq(int(back.version), 1, "ForgeJSONGD version 복원")
	check_eq(int(back.cases["case-1"]["best_stars"]), 3, "ForgeJSONGD 중첩 Dictionary 복원")
	check_eq(back.unlocked_cases, ["case-1", "case-2"], "ForgeJSONGD Array 복원")
	check_eq(back.compendium["case-1"], ["e_powder_baking"], "ForgeJSONGD 도감 복원")
	# 파일 저장·복원 (ForgeJSONGD)
	var tmp_fg := "user://test_ld_forge.json"
	ForgeJSONGD.store_json_file(tmp_fg, json_dict)
	check(FileAccess.file_exists(tmp_fg), "ForgeJSONGD.store_json_file 파일 생성")
	var back2: Variant = ForgeJSONGD.json_file_to_class(SaveDataScript, tmp_fg)
	check_eq(int(back2.cases["case-1"]["attempts"]), 1, "ForgeJSONGD.json_file_to_class 복원")
	_remove(tmp_fg)
	_remove(TEST_PATH)
