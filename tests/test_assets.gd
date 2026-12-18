# tests/test_assets.gd — 신규 에셋 7종 동작 스모크 테스트 (Phase 1)
# Dialogue Manager · MarkdownLabel · Phantom Camera · Fancy StyleBoxes · ForgeJSONGD · YARD · Godot State Charts
# 실행: Godot --headless --path . -s res://tests/test_assets.gd
extends SceneTree

const CaseDB := preload("res://scripts/case_db.gd")
const CaseFlow := preload("res://scripts/case_flow.gd")
const CaseStateChartScript := preload("res://scripts/case_state_chart.gd")
const SaveDataScript := preload("res://scripts/save_data.gd")
const YardBridgeScript := preload("res://scripts/yard_bridge.gd")
const EvidenceDefScript := preload("res://scripts/evidence_def.gd")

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

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	await _test_dialogue_manager()
	await _test_markdown_label()
	await _test_fancy_styleboxes()
	await _test_phantom_camera()
	_test_forge_json()
	_test_yard()
	await _test_state_charts()
	print("passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)

# 1) Dialogue Manager: .dialogue 리소스 로드 → get_next_dialogue_line으로 타자기 대사 진행
func _test_dialogue_manager() -> void:
	var res: Resource = load("res://dialogues/c1_brief.dialogue")
	check(res != null, "Dialogue Manager: c1_brief.dialogue 로드")
	check(res is DialogueResource, "Dialogue Manager: DialogueResource 타입")
	if not (res is DialogueResource):
		return
	var dm: Node = root.get_node_or_null("DialogueManager")
	if dm == null:
		dm = load("res://addons/dialogue_manager/dialogue_manager.gd").new()
		dm.name = "DialogueManagerTest"
		root.add_child(dm)
		await process_frame
	check(dm.has_method("get_next_dialogue_line"), "Dialogue Manager: get_next_dialogue_line API")
	var line: Variant = await dm.get_next_dialogue_line(res, "c1_brief")
	check(line != null, "Dialogue Manager: 첫 대사 반환")
	if line == null:
		return
	check(str(line.character) == "루페", "Dialogue Manager: 화자 루페")
	var first_text: String = str(line.text)
	check(first_text.contains("루비 지시약"), "Dialogue Manager: 첫 대사 텍스트")
	var count := 1
	var guard := 0
	var last_id: String = str(line.id)
	while guard < 12:
		guard += 1
		var next_key: String = str(line.next_id)
		if next_key.is_empty():
			break
		var nxt: Variant = await dm.get_next_dialogue_line(res, next_key)
		if nxt == null:
			break
		if str(nxt.id) == last_id:
			break
		line = nxt
		last_id = str(line.id)
		count += 1
	check(count >= 4, "Dialogue Manager: c1_brief 4줄 이상 진행 (실제 %d)" % count)
	# 다른 파일/큐도 로드되는지 (1:1 대화 파일)
	var res2: Resource = load("res://dialogues/c1_seoyeon_objection.dialogue")
	check(res2 is DialogueResource, "Dialogue Manager: c1_seoyeon_objection 로드")
	if res2 is DialogueResource:
		var l2: Variant = await dm.get_next_dialogue_line(res2, "c1_seoyeon_objection")
		check(l2 != null and str(l2.text).contains("이의 있습니다"), "Dialogue Manager: 모순 대사 로드")
	# DialogueLabel 노드 클래스 존재
	var label_script: Resource = load("res://addons/dialogue_manager/nodes/dialogue_label/dialogue_label.gd")
	check(label_script != null, "Dialogue Manager: DialogueLabel 스크립트 존재")

# 2) MarkdownLabel: 증거 본문(제목·굵게·목록) 렌더
func _test_markdown_label() -> void:
	var label_script: Resource = load("res://addons/markdownlabel/markdownlabel.gd")
	check(label_script != null, "MarkdownLabel: 스크립트 로드")
	if label_script == null:
		return
	var ml: Control = label_script.new()
	ml.set("automatic_links", false)
	ml.size = Vector2(460, 240)
	ml.set("markdown_text", "# 루비 지시약 색표\n\n- **산성**: 빨강\n- **중성**: 보라\n- **염기성**: 초록")
	root.add_child(ml)
	await process_frame
	await process_frame
	var parsed: String = ml.get_parsed_text()
	check(parsed.contains("루비 지시약 색표"), "MarkdownLabel: 제목 텍스트 변환")
	check(parsed.contains("산성") and parsed.contains("빨강"), "MarkdownLabel: 굵게·목록 항목 변환")
	check(parsed.contains("초록"), "MarkdownLabel: 마지막 목록 항목")
	check(bool(ml.get("bbcode_enabled")), "MarkdownLabel: bbcode_enabled 자동 켜짐")
	check(ml.get_content_height() > 0.0, "MarkdownLabel: 내용 높이 계산")
	check(ml is RichTextLabel, "MarkdownLabel: RichTextLabel 확장")
	ml.queue_free()
	await process_frame

# 3) Fancy StyleBoxes: 둥근 크림 패널 StyleBox
func _test_fancy_styleboxes() -> void:
	var sb := StyleBoxFancy.new()
	sb.color = Color("fff4d6")
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	var border := StyleBorder.new()
	border.color = Color("ffcf5c")
	border.width_left = 3
	border.width_top = 3
	border.width_right = 3
	border.width_bottom = 3
	var borders: Array[StyleBorder] = [border]
	sb.borders = borders
	check(sb is StyleBox, "Fancy StyleBoxes: StyleBoxFancy는 StyleBox")
	check_eq(sb.color, Color("fff4d6"), "Fancy StyleBoxes: 배경색")
	check_eq(sb.borders.size(), 1, "Fancy StyleBoxes: 테두리 1개")
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(40, 40)
	panel.size = Vector2(280, 120)
	var lbl := Label.new()
	lbl.text = "증거 카드"
	panel.add_child(lbl)
	root.add_child(panel)
	await process_frame
	await process_frame
	check(panel.get_theme_stylebox("panel") is StyleBoxFancy, "Fancy StyleBoxes: 패널에 적용")
	check(panel.size.x >= 280.0, "Fancy StyleBoxes: 패널 레이아웃")
	panel.queue_free()
	await process_frame

# 4) Phantom Camera: 우선순위가 높은 PhantomCamera2D로 카메라가 부드럽게 전환
func _test_phantom_camera() -> void:
	# -s 스크립트에서는 오토로드가 자동 생성되지 않으므로 매니저 싱글턴을 직접 준비한다
	if root.get_node_or_null("PhantomCameraManager") == null:
		var mgr: Node = load("res://addons/phantom_camera/scripts/managers/phantom_camera_manager.gd").new()
		mgr.name = "PhantomCameraManager"
		root.add_child(mgr)
		await process_frame
		await process_frame
	check(root.get_node_or_null("PhantomCameraManager") != null, "Phantom Camera: PhantomCameraManager 준비")
	var world := Node2D.new()
	world.name = "PcamSmokeWorld"
	root.add_child(world)
	var cam := Camera2D.new()
	cam.name = "Cam"
	world.add_child(cam)
	var host_script: Resource = load("res://addons/phantom_camera/scripts/phantom_camera_host/phantom_camera_host.gd")
	check(host_script != null, "Phantom Camera: PhantomCameraHost 스크립트 로드")
	if host_script == null:
		return
	var host := Node.new()
	host.name = "PhantomCameraHost"
	host.set_script(host_script)
	host.process_priority = 300
	host.process_physics_priority = 300
	cam.add_child(host)
	var pcam_script: Resource = load("res://addons/phantom_camera/scripts/phantom_camera/phantom_camera_2d.gd")
	var pcam1: PhantomCamera2D = pcam_script.new()
	pcam1.name = "Pcam1"
	pcam1.position = Vector2(300, 200)
	pcam1.priority = 10
	var tw := PhantomCameraTween.new()
	tw.duration = 0.12
	pcam1.tween_resource = tw
	world.add_child(pcam1)
	await create_timer(0.45).timeout
	var pos1: Vector2 = cam.global_position
	check(pos1.distance_to(Vector2(300, 200)) < 60.0, "Phantom Camera: 첫 카메라(300,200)로 이동 (실제 %s)" % str(pos1))
	var pcam2: PhantomCamera2D = pcam_script.new()
	pcam2.name = "Pcam2"
	pcam2.position = Vector2(640, 120)
	pcam2.priority = 20
	pcam2.tween_resource = tw
	world.add_child(pcam2)
	await create_timer(0.45).timeout
	var pos2: Vector2 = cam.global_position
	check(pos2.distance_to(Vector2(640, 120)) < 60.0, "Phantom Camera: 높은 우선순위 카메라(640,120)로 전환 (실제 %s)" % str(pos2))
	check(pcam2.became_active.get_connections().size() >= 0, "Phantom Camera: became_active 신호 존재")
	world.queue_free()
	await process_frame

# 5) ForgeJSONGD: 클래스 ↔ JSON 딕셔너리 라운드트립
func _test_forge_json() -> void:
	var sd: RefCounted = SaveDataScript.new()
	sd.cases = {"case-1": {"solved": true, "best_stars": 3}}
	sd.unlocked_cases = ["case-1", "case-2"]
	sd.compendium = {"case-1": ["e_bottle"]}
	var j: Dictionary = ForgeJSONGD.class_to_json(sd)
	check(j.has("cases") and j.has("unlocked_cases"), "ForgeJSONGD: class_to_json 키")
	var back: Variant = ForgeJSONGD.json_to_class(SaveDataScript, j)
	check(back != null and int(back.cases["case-1"]["best_stars"]) == 3, "ForgeJSONGD: json_to_class 복원")
	var txt: String = ForgeJSONGD.class_to_json_string(sd)
	var back2: Variant = ForgeJSONGD.json_string_to_class(SaveDataScript, txt)
	check(back2 != null and back2.unlocked_cases == ["case-1", "case-2"], "ForgeJSONGD: 문자열 라운드트립")

# 6) YARD: 레지스트리 .tres 로드 → 문자열 id로 EvidenceDef 조회 → cases.json과 일치
func _test_yard() -> void:
	var reg: Registry = YardBridgeScript.load_registry()
	check(reg != null, "YARD: evidence_registry.tres 로드")
	if reg == null:
		return
	check_eq(reg.get_all_string_ids().size(), 32, "YARD: 레지스트리 항목 32개")
	check(reg.has(&"e_powder_baking"), "YARD: 문자열 id 존재")
	var def: EvidenceDef = YardBridgeScript.get_def("e_powder_baking")
	check(def != null, "YARD: load_entry → EvidenceDef")
	if def != null:
		check_eq(def.id, "e_powder_baking", "YARD: def.id")
		check_eq(def.kind, "test", "YARD: def.kind")
		check(def.body_md.contains("베이킹소다"), "YARD: def.body_md")
	check(YardBridgeScript.get_def("no_such_evidence") == null, "YARD: 없는 id는 null")
	var db := CaseDB.new()
	check(db.load_all(), "YARD 검증용 cases.json 로드")
	var mismatches := 0
	var total := 0
	for cid in db.ids():
		var cd: Dictionary = db.get_case(str(cid))
		for e in cd["evidence"]:
			total += 1
			var d: EvidenceDef = YardBridgeScript.get_def(str(e["id"]))
			if d == null or d.title != str(e["title"]) or d.kind != str(e["kind"]) or d.body_md != str(e["body_md"]) or d.hint != str(e.get("hint", "")):
				mismatches += 1
	check_eq(total, 32, "YARD: cases.json 증거 32장")
	check_eq(mismatches, 0, "YARD: 레지스트리 정의가 cases.json과 모두 일치")

# 7) Godot State Charts: CaseFlow 전이를 StateChart로 반영
func _test_state_charts() -> void:
	var db := CaseDB.new()
	db.load_all()
	var cd: Dictionary = db.get_case("case-1")
	var flow: CaseFlow = CaseFlow.new(cd)
	var sch: Node = CaseStateChartScript.new()
	sch.name = "FlowStateChartTest"
	root.add_child(sch)
	await process_frame
	await process_frame
	check_eq(sch.current_state(), "BRIEFING", "State Charts: 초기 상태 BRIEFING")
	check(sch.is_state_active("BRIEFING"), "State Charts: BRIEFING 활성")
	var entered: Array = []
	sch.state_entered.connect(func(key: String) -> void: entered.append(key))
	flow.state_changed.connect(func(a: int, b: int) -> void: sch.notify(CaseFlow.state_name(a), CaseFlow.state_name(b)))
	flow.finish_briefing()
	await process_frame
	check_eq(sch.current_state(), "INVESTIGATING", "State Charts: 브리핑 → 수사")
	flow.begin_accusation()
	await process_frame
	check_eq(sch.current_state(), "ACCUSING", "State Charts: 수사 → 지목")
	flow.cancel_accusation()
	await process_frame
	check_eq(sch.current_state(), "INVESTIGATING", "State Charts: 지목 취소 → 수사")
	flow.begin_accusation()
	await process_frame
	var req: Array = cd["accusation"]["required_evidence"]
	var res: Dictionary = flow.submit_accusation("seoyeon", "beaker-c", req)
	await process_frame
	check(bool(res.get("ok", false)), "State Charts: 정답 지목 성공")
	check_eq(sch.current_state(), "ENDING", "State Charts: 지목 → 엔딩")
	flow.finish_ending()
	await process_frame
	check_eq(sch.current_state(), "RESULT", "State Charts: 엔딩 → 결과")
	flow.restart()
	await process_frame
	check_eq(sch.current_state(), "BRIEFING", "State Charts: 다시 하기 → 브리핑")
	check(entered.has("INVESTIGATING") and entered.has("ACCUSING") and entered.has("ENDING") and entered.has("RESULT") and entered.has("BRIEFING"), "State Charts: state_entered 신호 경로")
	sch.queue_free()
	await process_frame
