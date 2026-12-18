class_name ResultOverlay
extends Control
## 결과 오버레이 — 별 1~3개 팝, 시험 N/3회·오답 횟수·모은 증거 N/총, 새 사건 해금,
## "다음 사건"(해금 시 펄스) · "사건 다시 하기" · "사건 선택" · "타이틀"

signal retry_requested
signal next_case_requested(case_id: String)
signal case_select_requested
signal title_requested

var _panel: PanelContainer
var _title_lbl: Label
var _case_lbl: Label
var _stars: StarDisplay
var _stats_grid: GridContainer
var _unlock_panel: PanelContainer
var _unlock_lbl: Label
var _advice_lbl: Label
var _next_btn: Button
var _retry_btn: Button
var _select_btn: Button
var _title_btn: Button
var _next_case_id: String = ""
var _built: bool = false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	UiKit.add_backdrop(self, "Dim", 0.84)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 26, true)
	_panel.name = "ResultPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -392.0
	_panel.offset_right = 392.0
	_panel.offset_top = -350.0
	_panel.offset_bottom = 350.0
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	margin.add_child(col)

	_title_lbl = UiKit.make_label("사건 해결!", 36, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_title_lbl)
	_case_lbl = UiKit.make_label("", 18, UiKit.SOFT_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_case_lbl)
	_stars = StarDisplay.new()
	_stars.custom_minimum_size = Vector2(340, 96)
	_stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_stars)

	var stats_panel := UiKit.make_panel(8, UiKit.PANEL_DARK, Color("3a4370"), 1, 16)
	col.add_child(stats_panel)
	var sbody := UiKit.panel_body(stats_panel)
	sbody.add_theme_constant_override("margin_left", 12)
	sbody.add_theme_constant_override("margin_right", 12)
	sbody.add_theme_constant_override("margin_top", 4)
	sbody.add_theme_constant_override("margin_bottom", 4)
	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 18)
	_stats_grid.add_theme_constant_override("v_separation", 3)
	sbody.add_child(_stats_grid)

	_unlock_panel = UiKit.make_panel(6, Color("2a2a1f"), UiKit.GOLD, 2, 14)
	_unlock_panel.visible = false
	col.add_child(_unlock_panel)
	var ubody := UiKit.panel_body(_unlock_panel)
	ubody.add_theme_constant_override("margin_left", 14)
	ubody.add_theme_constant_override("margin_right", 14)
	_unlock_lbl = UiKit.make_wrapped_label("", 17, UiKit.GOLD_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	ubody.add_child(_unlock_lbl)

	_advice_lbl = UiKit.make_wrapped_label("", 16, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_advice_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	# 버튼
	_next_btn = UiKit.make_button("다음 사건 →", "primary", 20, Vector2(0, 48))
	_next_btn.name = "NextCaseButton"
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.pressed.connect(_on_next)
	col.add_child(_next_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	_retry_btn = UiKit.make_button("사건 다시 하기", "primary", 19, Vector2(0, 48))
	_retry_btn.name = "RetryButton"
	_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retry_btn.pressed.connect(_on_retry)
	row.add_child(_retry_btn)
	_select_btn = UiKit.make_button("사건 선택", "secondary", 18, Vector2(0, 48))
	_select_btn.name = "CaseSelectButton"
	_select_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_btn.pressed.connect(_on_select)
	row.add_child(_select_btn)
	_title_btn = UiKit.make_button("타이틀", "ghost", 18, Vector2(0, 48))
	_title_btn.name = "TitleButton"
	_title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_btn.pressed.connect(_on_title)
	row.add_child(_title_btn)

func show_result(summary: Dictionary, case_data: Dictionary, record: Dictionary, unlock_info: Dictionary, next_case: Dictionary) -> void:
	visible = true
	var stars: int = int(summary.get("stars", 1))
	_title_lbl.text = "사건 해결!"
	_case_lbl.text = "%s — %s" % [str(case_data.get("title", "")), str(case_data.get("subtitle", ""))]
	_stars.set_stars(stars, true)
	# 통계
	for c in _stats_grid.get_children():
		c.queue_free()
	var tests_used: int = int(summary.get("tests_used", 0))
	var optimal: int = int(summary.get("optimal_tests", 2))
	var wrong: int = int(summary.get("wrong_accusations", 0))
	var ev_count: int = int(summary.get("evidence_count", 0))
	var ev_total: int = int(summary.get("total_evidence", 0))
	_add_stat("시험 사용", "%d회 (최적 %d회 이하)" % [tests_used, optimal], UiKit.MINT if tests_used <= optimal else UiKit.CREAM)
	_add_stat("오답 지목", "%d회" % wrong, UiKit.MINT if wrong == 0 else UiKit.CORAL)
	_add_stat("모은 증거", "%d / %d장" % [ev_count, ev_total], UiKit.CREAM)
	var first_try: bool = bool(record.get("first_try", false))
	_add_stat("이번 기록", "첫 시도 성공!" if first_try else "재도전 성공", UiKit.GOLD_SOFT if first_try else UiKit.CREAM)
	_add_stat("최고 별", UiKit.stars_text(int(record.get("best_stars", stars))), UiKit.GOLD)
	_add_stat("최소 시험", "%d회" % int(record.get("best_tests_used", tests_used)), UiKit.CREAM)
	# 해금
	var new_unlocked: Array = unlock_info.get("new_unlocked", [])
	var new_evidence: Array = unlock_info.get("new_evidence", [])
	if not new_unlocked.is_empty():
		_unlock_panel.visible = true
		var lines: Array = []
		var titles: Dictionary = unlock_info.get("titles", {})
		for cid in new_unlocked:
			var tname: String = str(titles.get(str(cid), str(cid)))
			lines.append("새 사건 해금!  %s" % tname)
		if not new_evidence.is_empty():
			lines.append("증거 도감에 %d장을 새로 기록했어요." % new_evidence.size())
		_unlock_lbl.text = "\n".join(lines)
	else:
		_unlock_panel.visible = false
	# 조언
	if stars >= 3:
		_advice_lbl.text = "완벽한 수사! 오답 0회 + 시험 %d회 이하로 해결했어요." % optimal
	elif stars == 2:
		_advice_lbl.text = "아쉽게 별 하나를 놓쳤어요 — 오답 0회 + 시험 %d회 이하로 해결하면 별 3개!" % optimal
	else:
		_advice_lbl.text = "오답 없이 해결하면 별 2개, 거기에 시험 %d회 이하까지 아끼면 별 3개를 받아요." % optimal
	# 다음 사건 버튼
	_next_case_id = str(next_case.get("id", ""))
	var has_next: bool = not _next_case_id.is_empty()
	_next_btn.visible = has_next
	if has_next:
		_next_btn.text = "다음 사건 →  %s" % _describe_next(next_case)
		_add_pulse_once(_next_btn)
		_retry_btn.remove_theme_stylebox_override("normal")
		# 다음 사건이 있으면 그쪽을 기본 추천으로
		UiKit.style_button(_retry_btn, "secondary", 20)
		_next_btn.grab_focus.call_deferred()
	else:
		_add_pulse_once(_retry_btn)
		_retry_btn.grab_focus.call_deferred()
	# 즉시 축하 연출
	Feel.solve(stars, Vector2(640, 320))

func _describe_next(nc: Dictionary) -> String:
	var cid: String = str(nc.get("id", ""))
	var title: String = str(nc.get("title", ""))
	match cid:
		"case-2": return "뜨는 달걀과 사라진 소금물"
		"case-3": return "색이 변한 세 병"
	return title

func _add_pulse_once(btn: Button) -> void:
	for child in btn.get_children():
		if child.name == "PulseRing":
			return
	UiKit.add_pulse(btn)

func _add_stat(label_text: String, value_text: String, value_color: Color) -> void:
	var l := UiKit.make_label(label_text, 17, UiKit.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_grid.add_child(l)
	var v := UiKit.make_label(value_text, 18, value_color, HORIZONTAL_ALIGNMENT_RIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_grid.add_child(v)

func _on_next() -> void:
	if _next_case_id.is_empty():
		return
	visible = false
	next_case_requested.emit(_next_case_id)

func _on_retry() -> void:
	visible = false
	retry_requested.emit()

func _on_select() -> void:
	visible = false
	case_select_requested.emit()

func _on_title() -> void:
	visible = false
	title_requested.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_select()
