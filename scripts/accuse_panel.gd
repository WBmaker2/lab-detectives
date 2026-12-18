class_name AccusePanel
extends Control
## 지목 패널 — ① 범인 3명 ② 숨긴 곳 3곳 ③ 결정적 증거 3장 선택 → "지목하기"
## 오답이면 축별 모순 한 줄을 보여 주고 패널을 유지한 채 즉시 다시 고를 수 있다(상태 유지, 오답 +1).

signal closed
signal solved(result: Dictionary)

var _case_data: Dictionary = {}
var _flow: CaseFlow
var _culprit: String = ""
var _place: String = ""
var _picked: Array = []

var _panel: PanelContainer
var _wrong_lbl: Label
var _culprit_buttons: Dictionary = {}
var _place_buttons: Dictionary = {}
var _culprit_box: VBoxContainer
var _place_box: VBoxContainer
var _cards: Dictionary = {}
var _card_grid: GridContainer
var _slots_lbl: Label
var _msg_panel: PanelContainer
var _msg_lbl: Label
var _hint_lbl: Label
var _submit_btn: Button
var _cancel_btn: Button
var _built: bool = false

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	UiKit.add_backdrop(self, "Dim", 0.8)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.RUBY.lightened(0.15), 3, 24, true)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -590.0
	_panel.offset_right = 590.0
	_panel.offset_top = -338.0
	_panel.offset_bottom = 338.0
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	margin.add_child(root_box)

	# 헤더
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_box.add_child(head)
	var title := UiKit.make_label("범인 지목", 30, UiKit.GOLD)
	head.add_child(title)
	var sub := UiKit.make_label("사건을 빈틈없이 설명하는 범인·숨긴 곳·증거 3장을 고르세요.", 17, UiKit.MUTED)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sub)
	_wrong_lbl = UiKit.make_label("오답 0회", 17, UiKit.CORAL)
	_wrong_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_wrong_lbl)
	var x_btn := UiKit.make_button("×", "ghost", 18, Vector2(44, 40))
	x_btn.name = "CloseX"
	x_btn.pressed.connect(_on_cancel)
	head.add_child(x_btn)

	# 본문
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root_box.add_child(body)

	# 왼쪽: 범인 + 숨긴 곳
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(430, 0)
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	left.add_child(UiKit.make_label("① 범인은 누구인가?", 20, UiKit.CREAM))
	_culprit_box = VBoxContainer.new()
	_culprit_box.add_theme_constant_override("separation", 8)
	left.add_child(_culprit_box)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	left.add_child(gap)
	left.add_child(UiKit.make_label("② 숨긴 곳은 어디인가?", 20, UiKit.CREAM))
	_place_box = VBoxContainer.new()
	_place_box.add_theme_constant_override("separation", 8)
	left.add_child(_place_box)

	# 오른쪽: 증거 3장
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	var ev_head := HBoxContainer.new()
	right.add_child(ev_head)
	var ev_title := UiKit.make_label("③ 결정적 증거 3장", 20, UiKit.CREAM)
	ev_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_head.add_child(ev_title)
	_slots_lbl = UiKit.make_label("0 / 3 선택", 19, UiKit.GOLD_SOFT)
	ev_head.add_child(_slots_lbl)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_card_grid = GridContainer.new()
	_card_grid.columns = 2
	_card_grid.add_theme_constant_override("h_separation", 10)
	_card_grid.add_theme_constant_override("v_separation", 10)
	_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_card_grid)

	# 메시지 박스
	_msg_panel = UiKit.make_panel(0, Color("3a1f2c"), UiKit.CORAL, 2, 14)
	_msg_panel.custom_minimum_size = Vector2(0, 56)
	_msg_panel.visible = false
	root_box.add_child(_msg_panel)
	var mbody := UiKit.panel_body(_msg_panel)
	for side in ["left", "right", "top", "bottom"]:
		mbody.add_theme_constant_override("margin_" + side, 12)
	_msg_lbl = UiKit.make_wrapped_label("", 19, Color("ffe1d8"))
	mbody.add_child(_msg_lbl)

	# 푸터
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	root_box.add_child(footer)
	_hint_lbl = UiKit.make_wrapped_label("범인·숨긴 곳·증거 3장을 모두 고르면 지목할 수 있어요.", 16, UiKit.MUTED)
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_hint_lbl)
	_cancel_btn = UiKit.make_button("취소", "ghost", 19, Vector2(150, 48))
	_cancel_btn.name = "CancelButton"
	_cancel_btn.pressed.connect(_on_cancel)
	footer.add_child(_cancel_btn)
	_submit_btn = UiKit.make_button("지목하기", "primary", 21, Vector2(200, 52))
	_submit_btn.name = "SubmitButton"
	_submit_btn.pressed.connect(_on_submit)
	footer.add_child(_submit_btn)
	UiKit.add_pulse(_submit_btn)

# ---------- 열기/갱신 ----------

func _populate_choices() -> void:
	if not _culprit_buttons.is_empty():
		return
	for c in _culprit_box.get_children():
		c.queue_free()
	for raw in _case_data.get("suspects", []):
		var s: Dictionary = raw
		var sid: String = str(s.get("id", ""))
		var b := Button.new()
		b.name = "Culprit_%s" % sid
		b.custom_minimum_size = Vector2(430, 62)
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_on_culprit.bind(sid))
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 16
		row.offset_right = -16
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		var nl := UiKit.make_label(str(s.get("name", "")), 22, UiKit.CREAM)
		nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(nl)
		var rl := UiKit.make_label(str(s.get("role", "")), 15, UiKit.MUTED)
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(rl)
		_culprit_box.add_child(b)
		_culprit_buttons[sid] = {"button": b, "name": nl, "role": rl}
	for c in _place_box.get_children():
		c.queue_free()
	for raw in _case_data.get("accusation", {}).get("places", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = raw
		var pid: String = str(p.get("id", ""))
		var pb := Button.new()
		pb.name = "Place_%s" % pid
		pb.text = str(p.get("name", ""))
		pb.custom_minimum_size = Vector2(430, 52)
		pb.focus_mode = Control.FOCUS_ALL
		pb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pb.pressed.connect(_on_place.bind(pid))
		_place_box.add_child(pb)
		_place_buttons[pid] = pb

func open(case_data: Dictionary, flow: CaseFlow) -> void:
	_case_data = case_data
	_flow = flow
	if _flow.state != CaseFlow.State.ACCUSING:
		_flow.begin_accusation()
	_populate_choices()
	_culprit = ""
	_place = ""
	_picked = []
	_msg_panel.visible = false
	_hint_lbl.text = "범인·숨긴 곳·증거 3장을 모두 고르면 지목할 수 있어요."
	if _card_grid.get_child_count() == 0:
		_build_cards()
	else:
		_refresh_cards()
	_refresh_selection()
	visible = true
	_focus_first()

func _build_cards() -> void:
	for c in _card_grid.get_children():
		c.queue_free()
	_cards.clear()
	for i in range(_flow.evidence_owned.size()):
		var eid: String = str(_flow.evidence_owned[i])
		var ev: Dictionary = CaseDB.evidence_by_id(_case_data, eid)
		if ev.is_empty():
			continue
		var card := EvidenceCard.new()
		card.setup(ev, true)
		card.custom_minimum_size = Vector2(304, 82)
		card.pressed.connect(_on_card.bind(eid))
		_card_grid.add_child(card)
		_cards[eid] = card
	_refresh_cards()

func _refresh_cards() -> void:
	for id in _cards.keys():
		var c: EvidenceCard = _cards[id]
		var idx: int = _picked.find(str(id))
		c.set_selected(idx >= 0, idx + 1 if idx >= 0 else 0)

func _refresh_selection() -> void:
	for sid in _culprit_buttons.keys():
		var e: Dictionary = _culprit_buttons[sid]
		var sel: bool = str(sid) == _culprit
		var b: Button = e["button"]
		UiKit.style_button(b, "primary" if sel else "secondary", 19)
		(e["name"] as Label).add_theme_color_override("font_color", UiKit.INK if sel else UiKit.CREAM)
		(e["role"] as Label).add_theme_color_override("font_color", Color("6b5a2a") if sel else UiKit.MUTED)
	for pid in _place_buttons.keys():
		var pb: Button = _place_buttons[pid]
		var psel: bool = str(pid) == _place
		UiKit.style_button(pb, "primary" if psel else "secondary", 19)
	refresh_slots()

func refresh_slots() -> void:
	var slots: int = int(_case_data.get("accusation", {}).get("evidence_slots", 3))
	_slots_lbl.text = "%d / %d 선택" % [_picked.size(), slots]
	_refresh_cards()
	var complete: bool = _is_complete()
	_submit_btn.disabled = not complete
	if complete:
		_hint_lbl.text = "준비됐어요! [지목하기]를 누르면 판정합니다."
	else:
		var missing: Array = []
		if _culprit.is_empty():
			missing.append("범인")
		if _place.is_empty():
			missing.append("숨긴 곳")
		if _picked.size() < slots:
			missing.append("증거 %d장" % slots)
		_hint_lbl.text = "아직 고르지 않은 것: " + " · ".join(missing)

func _is_complete() -> bool:
	var slots: int = int(_case_data.get("accusation", {}).get("evidence_slots", 3))
	return not _culprit.is_empty() and not _place.is_empty() and _picked.size() == slots

func _focus_first() -> void:
	for sid in _culprit_buttons.keys():
		var b: Button = _culprit_buttons[sid]["button"]
		if b != null:
			b.grab_focus.call_deferred()
			return

func _on_culprit(sid: String) -> void:
	_culprit = sid
	_refresh_selection()
	_msg_panel.visible = false

func _on_place(pid: String) -> void:
	_place = pid
	_refresh_selection()
	_msg_panel.visible = false

func _on_card(eid: String) -> void:
	var idx: int = _picked.find(eid)
	if idx >= 0:
		_picked.remove_at(idx)
	else:
		var slots: int = int(_case_data.get("accusation", {}).get("evidence_slots", 3))
		if _picked.size() >= slots:
			_hint_lbl.text = "증거는 %d장까지 고를 수 있어요. 하나를 해제한 뒤 다시 골라요." % slots
			return
		_picked.append(eid)
	_msg_panel.visible = false
	refresh_slots()

func _on_submit() -> void:
	if _flow == null or not _is_complete():
		return
	if _flow.state != CaseFlow.State.ACCUSING:
		_flow.begin_accusation()
	var result: Dictionary = _flow.submit_accusation(_culprit, _place, _picked)
	_wrong_lbl.text = "오답 %d회" % _flow.wrong_accusations
	if bool(result.get("ok", false)):
		visible = false
		solved.emit(result)
		return
	# 오답: 축별 모순 한 줄 표시 + 패널 유지(즉시 다시 지목)
	_msg_lbl.text = str(result.get("message", "다시 확인해 보세요."))
	_msg_panel.visible = true
	_msg_panel.modulate = Color(1, 1, 1, 0)
	var t := create_tween()
	t.tween_property(_msg_panel, "modulate", Color(1, 1, 1, 1), 0.12)
	# flow는 오답 후 INVESTIGATING으로 돌아가므로 패널을 연 상태로 다시 ACCUSING
	if _flow.state == CaseFlow.State.INVESTIGATING:
		_flow.begin_accusation()
	Feel.wrong_small(_panel, _panel.global_position + _panel.size * 0.5)
	_hint_lbl.text = "고른 것은 그대로 유지돼요. 틀린 축 하나만 바꿔 바로 다시 지목해 보세요!"
	refresh_slots()

func _on_cancel() -> void:
	if _flow != null and _flow.state == CaseFlow.State.ACCUSING:
		_flow.cancel_accusation()
	close()

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_cancel()
