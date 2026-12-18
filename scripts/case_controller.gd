extends Control
## 수사 화면 컨트롤러 (scenes/case.tscn)
## 왼쪽: 무대(StageView·Phantom Camera) + 장소 탭 + 핫스팟 목록 + 루페/행동 독
## 오른쪽: 증거 노트북(Fancy StyleBoxes 카드 + MarkdownLabel 상세 + 조합)
## 오버레이: 증거 카드/메모, 시험, 심문, 지목, 대화(브리핑·엔딩), 결과, 일시정지
## 상태 흐름은 CaseFlow(순수) + CaseStateChart(Godot State Charts)가 함께 관리한다.

const HINT_IDLE_SECONDS := 10.0
const TEMP_MESSAGE_SECONDS := 3.2
const TOP_H := 54.0
const STAGE_RECT := Rect2(12, 60, 752, 423)
const NOTEBOOK_RECT := Rect2(772, 60, 496, 652)

var _db: CaseDB
var _case_data: Dictionary = {}
var _case_id: String = ""
var _flow: CaseFlow
var _state_chart: CaseStateChart

# 무대·상단
var _stage: StageView
var _stage_frame: Panel
var _header_lbl: Label
var _header_loc_lbl: Label
var _back_btn: Button
var _hint_btn: Button
var _pause_btn: Button
var _tests_lbl: Label
var _tests_dots: Label
var _location_tabs: HBoxContainer
var _location_buttons: Dictionary = {}
var _hotspot_strip: HBoxContainer
var _hotspot_strip_buttons: Array = []
var _current_location: String = ""

# 독 (루페·행동 버튼)
var _lupe: Lupe
var _bubble_panel: PanelContainer
var _bubble_md: RichTextLabel
var _test_btn: Button
var _interrogate_btn: Button
var _accuse_btn: Button

# 노트북
var _notebook_panel: PanelContainer
var _count_lbl: Label
var _check_labels: Dictionary = {}
var _notebook_scroll: ScrollContainer
var _card_grid: GridContainer
var _card_nodes: Dictionary = {}
var _detail_panel: PanelContainer
var _detail_holder: VBoxContainer
var _detail_badge: KindBadge
var _detail_kind: Label
var _detail_title: Label
var _detail_md: RichTextLabel
var _detail_placeholder: Label
var _select_lbl: Label
var _combine_btn: Button
var _clear_btn: Button
var _selected_cards: Array = []
var _detail_card_id: String = ""

# 오버레이
var _evidence_modal: EvidenceModal
var _test_panel: TestPanel
var _interrogate: InterrogatePanel
var _accuse: AccusePanel
var _dialogue: DialogueBridge
var _result: ResultOverlay
var _pause: PauseOverlay
var _modal_layer: Control

var _hint_idle_t: float = 0.0
var _bubble_temp_left: float = 0.0
var _built: bool = false
var _leaving: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_db = CaseDB.new()
	if not _db.load_all():
		push_warning("사건 데이터를 불러오지 못했습니다: %s" % str(_db.last_errors))
	_assign_case(AppState.pending_case_id)
	_flow = CaseFlow.new(_case_data)
	_build_ui()
	_stage.configure(_case_data)
	_wire_flow()
	_setup_state_chart()
	_refresh_all(true)
	_play_investigation_music()
	Audio.unlock()
	Feel.wire_buttons(self)
	SettingsData.apply_text_scale.call_deferred()
	# 브리핑 대화 → 수사 시작
	_start_briefing()

func _assign_case(case_id: String) -> void:
	var cd: Dictionary = _db.get_case(case_id)
	if cd.is_empty():
		cd = _db.get_case("case-1")
		if cd.is_empty() and not _db.cases.is_empty():
			cd = _db.cases[0]
	_case_data = cd
	_case_id = str(_case_data.get("id", "case-1"))
	AppState.pending_case_id = _case_id

func _play_investigation_music() -> void:
	Audio.play_music(Audio.INVESTIGATION_MUSIC, true, -15.0)

# ============================================================
# UI 구성
# ============================================================

func _build_ui() -> void:
	if _built:
		return
	_built = true
	# 배경
	var bg := ColorRect.new()
	bg.color = Color("10122a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_top_bar()
	_build_stage_area()
	_build_dock()
	_build_notebook()
	_build_overlays()

func _build_top_bar() -> void:
	var bar := ColorRect.new()
	bar.name = "TopBar"
	bar.color = Color("171c3d")
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1280, TOP_H)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.81, 0.36, 0.25)
	line.position = Vector2(0, TOP_H - 2)
	line.size = Vector2(1280, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)

	_back_btn = UiKit.make_button("← 사건 선택", "ghost", 17, Vector2(150, 40))
	_back_btn.name = "BackButton"
	_back_btn.position = Vector2(10, 7)
	_back_btn.pressed.connect(_go_case_select)
	add_child(_back_btn)

	_header_lbl = UiKit.make_label("", 21, UiKit.GOLD)
	_header_lbl.position = Vector2(172, 12)
	_header_lbl.size = Vector2(360, 30)
	_header_lbl.clip_text = true
	_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_header_lbl)
	_header_loc_lbl = UiKit.make_label("", 17, UiKit.SOFT_TEXT)
	_header_loc_lbl.position = Vector2(540, 14)
	_header_loc_lbl.size = Vector2(200, 26)
	_header_loc_lbl.clip_text = true
	_header_loc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_header_loc_lbl)

	_tests_lbl = UiKit.make_label("시험", 17, UiKit.SOFT_TEXT)
	_tests_lbl.position = Vector2(746, 14)
	_tests_lbl.size = Vector2(52, 26)
	add_child(_tests_lbl)
	_tests_dots = UiKit.make_label("●●●", 20, UiKit.GOLD_SOFT)
	_tests_dots.position = Vector2(794, 12)
	_tests_dots.size = Vector2(90, 30)
	add_child(_tests_dots)

	_hint_btn = UiKit.make_button("힌트 (H)", "secondary", 17, Vector2(118, 40))
	_hint_btn.name = "HintButton"
	_hint_btn.position = Vector2(1010, 7)
	_hint_btn.pressed.connect(_on_hint_pressed)
	add_child(_hint_btn)
	_pause_btn = UiKit.make_button("Ⅱ 일시정지", "ghost", 17, Vector2(132, 40))
	_pause_btn.name = "PauseButton"
	_pause_btn.position = Vector2(1136, 7)
	_pause_btn.pressed.connect(_open_pause)
	add_child(_pause_btn)

func _build_stage_area() -> void:
	# 무대 프레임(테두리)
	_stage_frame = Panel.new()
	_stage_frame.position = STAGE_RECT.position
	_stage_frame.size = STAGE_RECT.size
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color("0c0f24")
	frame_sb.border_color = Color("3d467a")
	frame_sb.set_border_width_all(3)
	frame_sb.set_corner_radius_all(14)
	_stage_frame.add_theme_stylebox_override("panel", frame_sb)
	_stage_frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_stage_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_frame)

	_stage = StageView.new()
	_stage.name = "StageView"
	_stage.position = Vector2(3, 3)
	_stage.size = STAGE_RECT.size - Vector2(6, 6)
	_stage.hotspot_pressed.connect(_on_hotspot_pressed)
	_stage.hover_changed.connect(_on_hotspot_hover)
	_stage_frame.add_child(_stage)

	_location_tabs = HBoxContainer.new()
	_location_tabs.name = "LocationTabs"
	_location_tabs.position = Vector2(STAGE_RECT.position.x, STAGE_RECT.end.y + 6)
	_location_tabs.size = Vector2(STAGE_RECT.size.x, 44)
	_location_tabs.add_theme_constant_override("separation", 8)
	add_child(_location_tabs)
	for raw in _case_data.get("locations", []):
		var loc: Dictionary = raw
		var lid: String = str(loc.get("id", ""))
		var b := UiKit.make_button(str(loc.get("name", "")), "ghost", 19, Vector2(0, 44))
		b.name = "LocTab_%s" % lid
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_location_pressed.bind(lid))
		_location_tabs.add_child(b)
		_location_buttons[lid] = b

	_hotspot_strip = HBoxContainer.new()
	_hotspot_strip.name = "HotspotStrip"
	_hotspot_strip.position = Vector2(STAGE_RECT.position.x, STAGE_RECT.end.y + 51)
	_hotspot_strip.size = Vector2(STAGE_RECT.size.x, 36)
	_hotspot_strip.add_theme_constant_override("separation", 6)
	add_child(_hotspot_strip)

func _build_dock() -> void:
	var dock := UiKit.make_panel(0, Color("1a2044"), Color("3a4370"), 2, 18)
	dock.name = "ActionDock"
	dock.position = Vector2(12, 572)
	dock.size = Vector2(752, 142)
	add_child(dock)
	var body := UiKit.panel_body(dock)
	body.add_theme_constant_override("margin_left", 8)
	body.add_theme_constant_override("margin_right", 8)
	body.add_theme_constant_override("margin_top", 2)
	body.add_theme_constant_override("margin_bottom", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)

	_lupe = Lupe.new()
	_lupe.size = Vector2(112, 124)
	_lupe.custom_minimum_size = Vector2(112, 124)
	_lupe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_lupe)
	_lupe.mouse_filter = Control.MOUSE_FILTER_STOP
	_lupe.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_lupe.tooltip_text = "루페에게 힌트 묻기 (H)"
	_lupe.gui_input.connect(_on_lupe_gui_input)

	_bubble_panel = UiKit.make_panel(0, UiKit.CREAM, UiKit.GOLD, 3, 16)
	_bubble_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bubble_panel.custom_minimum_size = Vector2(0, 116)
	_bubble_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_bubble_panel.tooltip_text = "루페에게 힌트 묻기 (H)"
	_bubble_panel.gui_input.connect(_on_lupe_gui_input)
	row.add_child(_bubble_panel)
	var bbody := UiKit.panel_body(_bubble_panel)
	for side in ["left", "right", "top", "bottom"]:
		bbody.add_theme_constant_override("margin_" + side, 10)
	var bbox := VBoxContainer.new()
	bbox.add_theme_constant_override("separation", 2)
	bbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bbody.add_child(bbox)
	var bname := UiKit.make_label("루페의 한마디", 14, UiKit.GOLD_DEEP)
	bname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bbox.add_child(bname)
	var bscroll := ScrollContainer.new()
	bscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bscroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bbox.add_child(bscroll)
	_bubble_md = UiKit.make_markdown("", 16, UiKit.INK)
	_bubble_md.custom_minimum_size = Vector2(300, 0)
	_bubble_md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble_md.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bscroll.add_child(_bubble_md)

	var actions := VBoxContainer.new()
	actions.custom_minimum_size = Vector2(232, 0)
	actions.add_theme_constant_override("separation", 2)
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(actions)
	_test_btn = UiKit.make_button("시험하기", "mint", 18, Vector2(232, 44))
	_test_btn.name = "TestButton"
	_test_btn.pressed.connect(_on_test_pressed)
	actions.add_child(_test_btn)
	_interrogate_btn = UiKit.make_button("용의자 심문", "secondary", 18, Vector2(232, 44))
	_interrogate_btn.name = "InterrogateButton"
	_interrogate_btn.pressed.connect(_on_interrogate_pressed)
	actions.add_child(_interrogate_btn)
	_accuse_btn = UiKit.make_button("지목하기", "danger", 18, Vector2(232, 44))
	_accuse_btn.name = "AccuseButton"
	_accuse_btn.pressed.connect(_on_accuse_pressed)
	actions.add_child(_accuse_btn)
	UiKit.add_pulse(_accuse_btn)

func _build_notebook() -> void:
	_notebook_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 20, true)
	_notebook_panel.name = "NotebookPanel"
	_notebook_panel.position = NOTEBOOK_RECT.position
	_notebook_panel.size = NOTEBOOK_RECT.size
	add_child(_notebook_panel)
	var body := UiKit.panel_body(_notebook_panel)
	for side in ["left", "right", "top", "bottom"]:
		body.add_theme_constant_override("margin_" + side, 12)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	body.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := UiKit.make_label("증거 노트북", 22, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count_lbl = UiKit.make_label("0 / 0", 18, UiKit.GOLD_SOFT)
	_count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count_lbl)

	# 결정 증거 체크리스트 3칸
	var chk_row := HBoxContainer.new()
	chk_row.add_theme_constant_override("separation", 6)
	col.add_child(chk_row)
	var chk_title := UiKit.make_label("결정적 증거", 14, UiKit.MUTED)
	chk_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chk_row.add_child(chk_title)
	for kind in ["test", "combination", "contradiction"]:
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1a2044")
		sb.set_corner_radius_all(9)
		sb.border_color = Color("3a4370")
		sb.set_border_width_all(1)
		pill.add_theme_stylebox_override("panel", sb)
		var lbl := UiKit.make_label("%s ○" % UiKit.kind_label(kind), 15, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		pill.add_child(lbl)
		chk_row.add_child(pill)
		_check_labels[kind] = {"label": lbl, "panel": pill}

	# 카드 그리드
	_notebook_scroll = ScrollContainer.new()
	_notebook_scroll.custom_minimum_size = Vector2(0, 300)
	_notebook_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notebook_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_notebook_scroll)
	_card_grid = GridContainer.new()
	_card_grid.columns = 2
	_card_grid.add_theme_constant_override("h_separation", 7)
	_card_grid.add_theme_constant_override("v_separation", 7)
	_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notebook_scroll.add_child(_card_grid)

	# 상세 보기 (MarkdownLabel)
	_detail_panel = UiKit.make_panel(0, UiKit.PAPER, Color("c9a25c"), 2, 14, true)
	_detail_panel.custom_minimum_size = Vector2(0, 168)
	col.add_child(_detail_panel)
	var dbody := UiKit.panel_body(_detail_panel)
	for side in ["left", "right", "top", "bottom"]:
		dbody.add_theme_constant_override("margin_" + side, 9)
	_detail_placeholder = UiKit.make_wrapped_label("카드를 누르면 여기에 자세히 보여요.\n두 장을 골라 [조합하기]를 누르면 새로운 사실을 알 수 있어요!", 15, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail_placeholder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dbody.add_child(_detail_placeholder)
	_detail_holder = VBoxContainer.new()
	_detail_holder.add_theme_constant_override("separation", 3)
	_detail_holder.visible = false
	dbody.add_child(_detail_holder)
	var dhead := HBoxContainer.new()
	dhead.add_theme_constant_override("separation", 6)
	_detail_holder.add_child(dhead)
	_detail_badge = KindBadge.new("observation", 22.0)
	dhead.add_child(_detail_badge)
	_detail_kind = UiKit.make_label("관찰", 14, UiKit.INK_SOFT)
	dhead.add_child(_detail_kind)
	_detail_title = UiKit.make_label("", 18, UiKit.INK)
	_detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_title.clip_text = true
	_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dhead.add_child(_detail_title)
	var dscroll := ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_holder.add_child(dscroll)
	var dmd_holder := VBoxContainer.new()
	dmd_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(dmd_holder)
	_detail_md = UiKit.make_markdown("", 15, UiKit.INK)
	_detail_md.custom_minimum_size = Vector2(420, 0)
	_detail_md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dmd_holder.add_child(_detail_md)

	# 푸터: 선택 안내 + 조합/해제
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	col.add_child(footer)
	_select_lbl = UiKit.make_label("0 / 2 선택", 15, UiKit.MUTED)
	_select_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_select_lbl)
	_clear_btn = UiKit.make_button("해제", "ghost", 16, Vector2(70, 42))
	_clear_btn.name = "ClearSelectionButton"
	_clear_btn.pressed.connect(_on_clear_selection)
	_clear_btn.visible = false
	footer.add_child(_clear_btn)
	_combine_btn = UiKit.make_button("조합하기", "primary", 18, Vector2(132, 42))
	_combine_btn.name = "CombineButton"
	_combine_btn.disabled = true
	_combine_btn.pressed.connect(_on_combine_pressed)
	footer.add_child(_combine_btn)

func _build_overlays() -> void:
	_modal_layer = Control.new()
	_modal_layer.name = "Modals"
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

	_evidence_modal = EvidenceModal.new()
	_modal_layer.add_child(_evidence_modal)

	_test_panel = TestPanel.new()
	_modal_layer.add_child(_test_panel)
	_test_panel.test_finished.connect(_on_test_finished)
	_test_panel.restart_requested.connect(_restart_case)
	_test_panel.closed.connect(_on_modal_closed)

	_interrogate = InterrogatePanel.new()
	_modal_layer.add_child(_interrogate)
	_interrogate.objection_started.connect(_on_objection_started)
	_interrogate.evidence_gained.connect(_on_evidence_gained)
	_interrogate.closed.connect(_on_modal_closed)

	_accuse = AccusePanel.new()
	_modal_layer.add_child(_accuse)
	_accuse.solved.connect(_on_solved)
	_accuse.closed.connect(_on_modal_closed)

	_dialogue = DialogueBridge.new()
	_dialogue.name = "DialogueBridge"
	_modal_layer.add_child(_dialogue)

	_result = ResultOverlay.new()
	_modal_layer.add_child(_result)
	_result.retry_requested.connect(_restart_case)
	_result.next_case_requested.connect(_go_next_case)
	_result.case_select_requested.connect(_go_case_select)
	_result.title_requested.connect(_go_title)

	_pause = PauseOverlay.new()
	_modal_layer.add_child(_pause)
	_pause.resumed.connect(_on_pause_resumed)
	_pause.restart_requested.connect(_restart_case)
	_pause.case_select_requested.connect(_go_case_select)
	_pause.title_requested.connect(_go_title)

# ============================================================
# 상태 차트 / 흐름 연결
# ============================================================

func _setup_state_chart() -> void:
	_state_chart = CaseStateChart.new()
	_state_chart.name = "CaseStateChart"
	add_child(_state_chart)
	_state_chart.state_entered.connect(_on_chart_state_entered)

func _wire_flow() -> void:
	_flow.state_changed.connect(_on_flow_state_changed)
	_flow.evidence_added.connect(_on_evidence_added)
	_flow.test_used.connect(_on_test_used)

func _on_flow_state_changed(from_s: int, to_s: int) -> void:
	_state_chart.notify(CaseFlow.state_name(from_s), CaseFlow.state_name(to_s))

func _on_chart_state_entered(state_key: String) -> void:
	# Godot State Charts의 state_entered 신호로 HUD·루페 반응을 갱신한다
	match state_key:
		"BRIEFING":
			_lupe.set_base_state("think")
		"INVESTIGATING":
			_lupe.set_base_state("idle")
		"ACCUSING":
			_lupe.set_base_state("think")
		"ENDING":
			_lupe.set_base_state("cheer")
			_lupe.react("cheer", 1.6)
		"RESULT":
			_lupe.set_base_state("cheer")
		_:
			pass
	_refresh_hud()

# ============================================================
# 시작·브리핑
# ============================================================

func _start_briefing() -> void:
	_lupe.set_mood("think")
	_set_bubble("루비 지시약이 사라졌어! 브리핑을 들어 보자.")
	await _dialogue.play_cue(str(_case_data.get("brief_dialogue_id", "")), {"dim": 0.62})
	if not is_inside_tree():
		return
	if _flow.state == CaseFlow.State.BRIEFING:
		_flow.finish_briefing()
	_hint_idle_t = 0.0
	_refresh_all(true)

# ============================================================
# 무대·장소·핫스팟
# ============================================================

func _on_location_pressed(loc_id: String) -> void:
	if not _flow.in_investigation() or _any_modal_open():
		return
	if loc_id == _current_location:
		return
	_switch_location(loc_id)
	Feel.sfx(&"transition", -10.0)
	_hint_idle_t = 0.0

func _switch_location(loc_id: String) -> void:
	_current_location = loc_id
	_stage.show_location(loc_id)
	var loc: Dictionary = CaseDB.location_by_id(_case_data, loc_id)
	_header_loc_lbl.text = "· %s" % str(loc.get("name", ""))
	for lid in _location_buttons.keys():
		UiKit.style_button(_location_buttons[lid] as Button, "primary" if str(lid) == loc_id else "ghost", 19)
	_update_hotspot_strip()

func _update_hotspot_strip() -> void:
	for c in _hotspot_strip.get_children():
		_hotspot_strip.remove_child(c)
		c.queue_free()
	_hotspot_strip_buttons.clear()
	var loc: Dictionary = CaseDB.location_by_id(_case_data, _current_location)
	var hotspots: Array = loc.get("hotspots", [])
	var prefix := UiKit.make_label("조사:", 15, UiKit.MUTED)
	prefix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hotspot_strip.add_child(prefix)
	for raw in hotspots:
		var h: Dictionary = raw
		var hid: String = str(h.get("id", ""))
		var visited: bool = _flow.is_visited(hid)
		var b := UiKit.make_button(("✓ " if visited else "") + str(h.get("name", "")), "ghost", 14, Vector2(0, 36))
		b.name = "HotspotBtn_%s" % hid
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.tooltip_text = "%s 조사 (Enter)" % str(h.get("name", ""))
		if visited:
			b.add_theme_color_override("font_color", UiKit.MINT)
		b.pressed.connect(_on_hotspot_pressed.bind(hid))
		_hotspot_strip.add_child(b)
		_hotspot_strip_buttons.append(b)

func _on_hotspot_hover(hotspot_id: String) -> void:
	# hover는 힌트 idle 타이머를 초기화하지 않는다 (선행 패턴)
	if not hotspot_id.is_empty():
		pass

func _on_hotspot_pressed(hotspot_id: String) -> void:
	if not _flow.in_investigation() or _any_modal_open() or _leaving:
		return
	_hint_idle_t = 0.0
	_investigate(hotspot_id)

func _investigate(hotspot_id: String) -> void:
	var res: Dictionary = _flow.investigate(hotspot_id)
	if not bool(res.get("ok", false)):
		return
	_stage.mark_visited(hotspot_id)
	_update_hotspot_strip()
	_refresh_hud()
	var is_new: bool = bool(res.get("new", false))
	var gives: String = str(res.get("gives", ""))
	if is_new:
		# 카메라 줌인 → 카드 팝업
		_stage.focus_hotspot(hotspot_id)
		await get_tree().create_timer(0.01 if SettingsData.reduced_motion else 0.26).timeout
		if not is_inside_tree():
			return
		var card: Dictionary = res.get("card", {})
		_evidence_modal.open_card(card, true, "노트북에 추가했어요. 카드를 눌러 자세히 읽어 보세요.")
		await _wait_modal_closed(_evidence_modal)
		_stage.release_hotspot_focus()
	elif gives.is_empty():
		# 관찰 메모
		_stage.focus_hotspot(hotspot_id)
		await get_tree().create_timer(0.01 if SettingsData.reduced_motion else 0.22).timeout
		if not is_inside_tree():
			return
		var already: bool = bool(res.get("already_visited", false))
		if already:
			Feel.revisit(Vector2(640, 420))
		else:
			Feel.sfx(&"notification", -10.0)
		var note: String = "이미 조사한 곳이에요." if already else "관찰 메모 — 증거 카드에는 담기지 않았어요."
		_evidence_modal.open_memo(str(res.get("hotspot", {}).get("name", "")), str(res.get("text", "")), note)
		await _wait_modal_closed(_evidence_modal)
		_stage.release_hotspot_focus()
	else:
		# 이미 얻은 카드의 핫스팟 재조사
		_stage.focus_hotspot(hotspot_id)
		await get_tree().create_timer(0.01 if SettingsData.reduced_motion else 0.22).timeout
		if not is_inside_tree():
			return
		var card2: Dictionary = res.get("card", {})
		_evidence_modal.open_card(card2, false, "이미 노트북에 있는 증거 카드예요.")
		await _wait_modal_closed(_evidence_modal)
		_stage.release_hotspot_focus()
	_hint_idle_t = 0.0
	_refresh_all()

func _wait_modal_closed(modal: Node) -> void:
	if modal == null or not is_inside_tree():
		return
	await modal.closed

# ============================================================
# 노트북
# ============================================================

func _rebuild_notebook() -> void:
	if _card_grid == null:
		return
	var keep_detail: String = _detail_card_id
	for c in _card_grid.get_children():
		_card_grid.remove_child(c)
		c.queue_free()
	_card_nodes.clear()
	for i in range(_flow.evidence_owned.size()):
		var eid: String = str(_flow.evidence_owned[i])
		var ev: Dictionary = CaseDB.evidence_by_id(_case_data, eid)
		if ev.is_empty():
			continue
		var card := EvidenceCard.new()
		card.setup(ev, true)
		card.custom_minimum_size = Vector2(222, 80)
		var sel_idx: int = _selected_cards.find(eid)
		card.set_selected(sel_idx >= 0, sel_idx + 1)
		card.pressed.connect(_on_notebook_card_pressed.bind(eid))
		_card_grid.add_child(card)
		_card_nodes[eid] = card
	if not keep_detail.is_empty() and not _flow.evidence_set.has(keep_detail):
		keep_detail = ""
	_detail_card_id = keep_detail
	_update_detail_panel()
	_update_notebook_footer()
	_count_lbl.text = "%d / %d장" % [_flow.evidence_owned.size(), _case_data.get("evidence", []).size()]

func _on_notebook_card_pressed(eid: String) -> void:
	if not _flow.in_investigation() or _any_modal_open():
		return
	_hint_idle_t = 0.0
	_detail_card_id = eid
	var idx: int = _selected_cards.find(eid)
	if idx >= 0:
		_selected_cards.remove_at(idx)
	else:
		if _selected_cards.size() >= 2:
			_show_temp_message("조합할 카드는 **두 장까지** 고를 수 있어요. 하나를 해제하고 골라요.", TEMP_MESSAGE_SECONDS)
			_update_detail_panel()
			return
		_selected_cards.append(eid)
	for id in _card_nodes.keys():
		var c: EvidenceCard = _card_nodes[id]
		var si: int = _selected_cards.find(str(id))
		c.set_selected(si >= 0, si + 1 if si >= 0 else 0)
	Feel.sfx(&"button_click", -14.0)
	_update_detail_panel()
	_update_notebook_footer()

func _update_notebook_footer() -> void:
	var n: int = _selected_cards.size()
	_select_lbl.text = "%d / 2 선택" % n
	if n == 0:
		_select_lbl.add_theme_color_override("font_color", UiKit.MUTED)
		_select_lbl.text = "0 / 2 선택 — 두 장을 골라 조합"
	elif n == 1:
		_select_lbl.add_theme_color_override("font_color", UiKit.GOLD_SOFT)
		_select_lbl.text = "1 / 2 선택 — 한 장 더 고르세요"
	else:
		_select_lbl.add_theme_color_override("font_color", UiKit.MINT)
		_select_lbl.text = "2 / 2 선택 — 조합할 수 있어요!"
	_combine_btn.disabled = n != 2 or not _flow.in_investigation()
	_clear_btn.visible = n > 0

func _update_detail_panel() -> void:
	if _detail_card_id.is_empty() or not _flow.evidence_set.has(_detail_card_id):
		_detail_placeholder.visible = true
		_detail_holder.visible = false
		return
	var ev: Dictionary = CaseDB.evidence_by_id(_case_data, _detail_card_id)
	if ev.is_empty():
		_detail_placeholder.visible = true
		_detail_holder.visible = false
		return
	_detail_placeholder.visible = false
	_detail_holder.visible = true
	var kind: String = str(ev.get("kind", "observation"))
	_detail_badge.set_kind(kind)
	_detail_kind.text = UiKit.kind_label(kind)
	_detail_kind.add_theme_color_override("font_color", UiKit.kind_color(kind).darkened(0.05))
	_detail_title.text = str(ev.get("title", ""))
	UiKit.set_markdown(_detail_md, str(ev.get("body_md", "")))
	_detail_panel.add_theme_stylebox_override("panel", UiKit.fancy_panel(UiKit.PAPER, UiKit.kind_color(kind).lightened(0.15), 2, 14, true))

func _on_clear_selection() -> void:
	_selected_cards.clear()
	for id in _card_nodes.keys():
		(_card_nodes[id] as EvidenceCard).set_selected(false, 0)
	_update_notebook_footer()
	_detail_card_id = ""
	_update_detail_panel()

func _on_combine_pressed() -> void:
	if _selected_cards.size() != 2 or not _flow.in_investigation() or _any_modal_open():
		return
	_hint_idle_t = 0.0
	var a: String = str(_selected_cards[0])
	var b: String = str(_selected_cards[1])
	var res: Dictionary = _flow.combine(a, b)
	if bool(res.get("ok", false)):
		_selected_cards.clear()
		_detail_card_id = str(res.get("result", ""))
		_rebuild_notebook()
		_update_detail_panel()
		_refresh_hud()
		var center: Vector2 = _detail_panel.global_position + _detail_panel.size * 0.5
		Feel.combo_made(center)
		_lupe.react("cheer", 1.2)
		_set_bubble("새 사실을 알아냈어요! **%s**" % str((res.get("result_card", {}) as Dictionary).get("title", "")))
		_bubble_temp_left = 0.0
	else:
		var msg: String = str(res.get("message", CaseFlow.MSG_NO_COMBO))
		Feel.wrong_small(_notebook_panel, center_of(_notebook_panel), "조합 실패")
		_show_temp_message(msg, TEMP_MESSAGE_SECONDS)

func center_of(c: Control) -> Vector2:
	return c.global_position + c.size * 0.5

# ============================================================
# 흐름 신호
# ============================================================

func _on_evidence_added(evidence_id: String, source: String) -> void:
	_rebuild_notebook()
	_update_checklist()
	_hint_idle_t = 0.0
	if source == "hotspot" or source == "combination":
		# 노트북 카드 위에서 반짝 + 카드 팝 + "새 증거!" (스파크는 Spark 풀 사용)
		call_deferred("_evidence_pop_by_id", evidence_id, source)
	else:
		# 시험·모순은 해당 패널이 연출을 맡고 여기서는 소리만
		Feel.play_sound(Feel.SFX_PICKUP, 1.08, 0.5)

func _evidence_pop_by_id(evidence_id: String, source: String) -> void:
	if not is_inside_tree():
		return
	var card_node: EvidenceCard = _card_nodes.get(evidence_id, null) as EvidenceCard
	if card_node == null or not is_instance_valid(card_node):
		return
	var pos: Vector2 = card_node.get_global_rect().get_center()
	Feel.evidence_get(card_node, pos, "새 사실!" if source == "combination" else "새 증거!")

func _on_test_used(option_id: String, unlocked: String) -> void:
	_update_checklist()
	_refresh_hud()
	_hint_idle_t = 0.0
	if not unlocked.is_empty():
		_lupe.react("cheer", 1.0)
	else:
		_lupe.react("think", 1.1)

func _on_test_finished(result: Dictionary) -> void:
	_refresh_hud()
	var unlocked: String = str(result.get("unlocks", "")) if result.get("unlocks", null) != null else ""
	if bool(result.get("newly_unlocked", false)) and not unlocked.is_empty():
		_lupe.react("cheer", 1.2)
	else:
		_lupe.react("think", 1.0)

func _on_objection_started(result: Dictionary) -> void:
	var flash_target: Control = _stage
	Feel.objection_boom(_stage.camera, flash_target, center_of(_interrogate))
	_lupe.react("cheer", 1.6)

func _on_evidence_gained(result: Dictionary) -> void:
	_lupe.react("idea", 1.3)
	_update_checklist()
	_refresh_hud()

func _on_modal_closed() -> void:
	_hint_idle_t = 0.0
	_refresh_all()

# ============================================================
# 시험·심문·지목 버튼
# ============================================================

func _on_test_pressed() -> void:
	if not _flow.in_investigation() or _any_modal_open() or _leaving:
		return
	_hint_idle_t = 0.0
	_test_panel.open(_case_data, _flow)

func _on_interrogate_pressed() -> void:
	if not _flow.in_investigation() or _any_modal_open() or _leaving:
		return
	_hint_idle_t = 0.0
	var pre_card: String = str(_selected_cards[0]) if _selected_cards.size() == 1 else ""
	_interrogate.open(_case_data, _flow, "", pre_card)

func _on_accuse_pressed() -> void:
	if not _flow.in_investigation() or _any_modal_open() or _leaving:
		return
	_hint_idle_t = 0.0
	_accuse.open(_case_data, _flow)

# ============================================================
# 결과·세이브
# ============================================================

func _on_solved(result: Dictionary) -> void:
	_lupe.react("cheer", 2.0)
	var ending_id: String = str(_case_data.get("accusation", {}).get("ending_dialogue_id", ""))
	var moods: Dictionary = {}
	# 해결 엔딩 대화
	await _dialogue.play_cue(ending_id, {"dim": 0.72, "moods": moods})
	if not is_inside_tree():
		return
	if _flow.state == CaseFlow.State.ENDING:
		var summary: Dictionary = _flow.finish_ending()
		if summary.is_empty():
			summary = _flow.summary()
		_show_result_after_summary(summary)

func _show_result_after_summary(summary: Dictionary) -> void:
	var save_res: Dictionary = SaveGame.record_result(
		_case_id, int(summary.get("stars", 1)), int(summary.get("tests_used", 0)),
		int(summary.get("wrong_accusations", 0)), _flow.evidence_owned, _db.ids()
	)
	var rec: Dictionary = save_res.get("record", SaveGame.case_record(_case_id))
	var titles: Dictionary = {}
	for cid in save_res.get("new_unlocked", []):
		titles[str(cid)] = str(_db.get_case(str(cid)).get("title", ""))
	var unlock_info: Dictionary = {
		"new_unlocked": save_res.get("new_unlocked", []),
		"new_evidence": save_res.get("new_evidence", []),
		"titles": titles,
	}
	# 다음 사건
	var order: Array = _db.ids()
	var idx: int = order.find(_case_id)
	var next_case: Dictionary = {}
	if idx >= 0 and idx + 1 < order.size():
		var nid: String = str(order[idx + 1])
		if SaveGame.is_case_unlocked(nid):
			var ncd: Dictionary = _db.get_case(nid)
			next_case = {"id": nid, "title": str(ncd.get("title", "")), "subtitle": str(ncd.get("subtitle", ""))}
	_bubble_temp_left = 0.0
	_selected_cards.clear()
	_rebuild_notebook()
	_refresh_hud()
	Audio.play_music(Audio.SOLVED_MUSIC, false, -6.0)
	_result.show_result(summary, _case_data, rec, unlock_info, next_case)

func _go_next_case(case_id: String) -> void:
	if _leaving:
		return
	_leaving = true
	AppState.pending_case_id = case_id
	SceneTransition.change_scene("res://scenes/case.tscn")

func _go_case_select() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	_leaving = true
	_force_close_all()
	SceneTransition.change_scene("res://scenes/case_select.tscn")

func _go_title() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	_leaving = true
	_force_close_all()
	SceneTransition.change_scene("res://scenes/title.tscn")

func _force_close_all() -> void:
	if is_inside_tree() and get_tree().paused:
		get_tree().paused = false

# ============================================================
# 다시 하기·일시정지
# ============================================================

func _restart_case() -> void:
	if _leaving:
		return
	if is_inside_tree() and get_tree().paused:
		get_tree().paused = false
	for overlay in [_evidence_modal, _test_panel, _interrogate, _accuse, _result, _pause]:
		if overlay != null and overlay.visible:
			overlay.visible = false
	_dialogue.visible = false
	_flow.restart()
	_selected_cards.clear()
	_detail_card_id = ""
	_selected_cards.clear()
	_lupe.set_mood("idle")
	_current_location = ""
	_stage.configure(_case_data)
	_rebuild_notebook()
	_refresh_all(true)
	_play_investigation_music()
	if _flow.state == CaseFlow.State.BRIEFING:
		_flow.finish_briefing()
	_hint_idle_t = 0.0
	_refresh_all()

func _open_pause() -> void:
	if _leaving or _pause.visible:
		return
	# 대화 중에도 Esc로 일시정지할 수 있다 (일시정지 중에는 타이머·타이핑이 멈춤)
	if _test_panel.visible or _accuse.visible or _interrogate.visible or _evidence_modal.is_open() or _result.visible:
		return
	_pause.open("%s · %s" % [_case_data.get("title", ""), _case_data.get("subtitle", "")])

func _on_pause_resumed() -> void:
	_hint_idle_t = 0.0
	SettingsData.apply_text_scale.call_deferred()
	_refresh_hud()

# ============================================================
# HUD 갱신
# ============================================================

func _refresh_all(reset_location: bool = false) -> void:
	if reset_location and not _case_data.get("locations", []).is_empty():
		var first_loc: String = str(_case_data["locations"][0]["id"])
		if _current_location.is_empty():
			_switch_location(first_loc)
		elif _current_location != first_loc:
			_switch_location(first_loc)
	_header_lbl.text = "%s · %s" % [_case_title_prefix(), str(_case_data.get("title", ""))]
	_switch_location_labels_only()
	_update_checklist()
	_update_hotspot_strip()
	_refresh_hud()
	_refresh_dialogue_portrait()
	_settings_refresh_children()

func _case_title_prefix() -> String:
	var idx: int = _db.ids().find(_case_id)
	if idx >= 0:
		return "사건 %d" % (idx + 1)
	return "사건"

func _switch_location_labels_only() -> void:
	for lid in _location_buttons.keys():
		UiKit.style_button(_location_buttons[lid] as Button, "primary" if str(lid) == _current_location else "ghost", 19)
	var loc: Dictionary = CaseDB.location_by_id(_case_data, _current_location)
	_header_loc_lbl.text = "· %s" % str(loc.get("name", ""))

func _update_checklist() -> void:
	if _flow == null or _check_labels.is_empty():
		return
	var check: Dictionary = _flow.checklist()
	for kind in ["test", "combination", "contradiction"]:
		var done: bool = bool(check.get(kind, false))
		var entry: Dictionary = _check_labels[kind]
		var lbl: Label = entry["label"]
		var pill: PanelContainer = entry["panel"]
		lbl.text = "%s %s" % [UiKit.kind_label(kind), "✓" if done else "○"]
		lbl.add_theme_color_override("font_color", UiKit.MINT if done else UiKit.MUTED)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1d3a3a") if done else Color("1a2044")
		sb.set_corner_radius_all(9)
		sb.border_color = Color("2f8f76") if done else Color("3a4370")
		sb.set_border_width_all(1)
		pill.add_theme_stylebox_override("panel", sb)

func _refresh_hud() -> void:
	if _flow == null or _tests_lbl == null:
		return
	var limit: int = int(_case_data.get("tests_limit", 3))
	var left: int = _flow.tests_left
	_tests_dots.text = "●".repeat(maxi(0, left)) + "○".repeat(maxi(0, limit - left))
	if left <= 0:
		_tests_dots.add_theme_color_override("font_color", UiKit.CORAL)
	elif left == 1:
		_tests_dots.add_theme_color_override("font_color", UiKit.RUBY.lightened(0.25))
	else:
		_tests_dots.add_theme_color_override("font_color", UiKit.GOLD_SOFT)
	# 시험 버튼
	if left <= 0:
		_test_btn.disabled = true
		_test_btn.text = "시험 소진 (0/%d)" % limit
	else:
		_test_btn.disabled = false
		_test_btn.text = "시험하기 (%d/%d 남음)" % [left, limit]
	# 지목 버튼: 체크리스트 3/3이면 금색(준비 완료)
	var check: Dictionary = _flow.checklist()
	var ready: bool = bool(check.get("test", false)) and bool(check.get("combination", false)) and bool(check.get("contradiction", false))
	if ready:
		_accuse_btn.text = "지목하기 · 준비 완료!"
		if _accuse_btn.get_theme_color("font_color") != UiKit.INK:
			UiKit.style_button(_accuse_btn, "primary", 18)
			_feel_pulse_hint()
	else:
		_accuse_btn.text = "지목하기"
		if _accuse_btn.get_theme_color("font_color") != UiKit.CREAM:
			UiKit.style_button(_accuse_btn, "danger", 18)
	_interrogate_btn.disabled = false
	_update_checklist()
	_update_notebook_footer()
	# 루페 말풍선: 임시 메시지가 없으면 현재 상태 힌트
	if _bubble_temp_left <= 0.0:
		var hint: String = _flow.pick_hint()
		if _flow.tests_left <= 0 and not bool(check.get("test", false)):
			hint = "시험을 다 썼어요. 결정적 증거를 얻지 못했다면 Esc → '사건 다시 하기'로 다시 도전해요!"
		UiKit.set_markdown(_bubble_md, hint)
	_update_tabs_enabled()

func _feel_pulse_hint() -> void:
	Feel.sfx(&"notification", -10.0)

func _update_tabs_enabled() -> void:
	var can_act: bool = _flow.in_investigation()
	for lid in _location_buttons.keys():
		(_location_buttons[lid] as Button).disabled = false
	for b in _hotspot_strip_buttons:
		(b as Button).disabled = not can_act

func _refresh_dialogue_portrait() -> void:
	pass

func _settings_refresh_children() -> void:
	pass

# ============================================================
# 루페 말풍선·힌트·입력
# ============================================================

func _set_bubble(markdown_text: String) -> void:
	UiKit.set_markdown(_bubble_md, markdown_text)

func _show_temp_message(markdown_text: String, seconds: float = TEMP_MESSAGE_SECONDS) -> void:
	UiKit.set_markdown(_bubble_md, markdown_text)
	_bubble_temp_left = seconds

func _on_hint_pressed() -> void:
	if _leaving or _any_modal_open() or _flow == null or not _flow.in_investigation():
		return
	_hint_idle_t = 0.0
	_bubble_temp_left = 0.0
	_set_bubble(_flow.pick_hint())
	_lupe.react("idea", 1.1)
	Feel.hint()

func _on_lupe_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_on_hint_pressed()

func _any_modal_open() -> bool:
	return _dialogue.is_active() or _evidence_modal.is_open() or _test_panel.visible or _interrogate.visible or _accuse.visible or _result.visible or _pause.visible

func _process(delta: float) -> void:
	if _leaving or _flow == null or _flow.state != CaseFlow.State.INVESTIGATING:
		return
	if _bubble_temp_left > 0.0:
		_bubble_temp_left -= delta
		if _bubble_temp_left <= 0.0:
			_refresh_hud()
	if _pause.visible or _test_panel.visible or _accuse.visible or _interrogate.visible or _evidence_modal.is_open() or _dialogue.is_active() or _result.visible:
		return
	if get_tree().paused:
		return
	_hint_idle_t += delta
	if _hint_idle_t >= HINT_IDLE_SECONDS:
		_hint_idle_t = 0.0
		if _flow.in_investigation():
			_bubble_temp_left = 0.0
			_set_bubble(_flow.pick_hint())
			_lupe.react("idea", 1.0)
			Feel.sfx(&"notification", -12.0)

func _unhandled_input(event: InputEvent) -> void:
	if _leaving or not (event is InputEventKey):
		return
	var k: InputEventKey = event
	if not k.pressed or k.echo:
		return
	if k.keycode == KEY_H:
		get_viewport().set_input_as_handled()
		_on_hint_pressed()
	elif k.keycode == KEY_ESCAPE:
		if _pause.visible or _evidence_modal.is_open() or _test_panel.visible or _interrogate.visible or _accuse.visible or _result.visible:
			return
		get_viewport().set_input_as_handled()
		_open_pause()
