class_name InterrogatePanel
extends Control
## 용의자 심문 패널 — 용의자 3인 선택, 말풍선 타자기 진술, 증거 1장 선택 → "이 증거 제시"
## 모순 성공 시 풀스크린 "이의 있습니다!" 배너 + 반응 대사 + 새 모루 증거 카드 획득.

signal closed
signal objection_started(result: Dictionary)
signal evidence_gained(result: Dictionary)

var _case_data: Dictionary = {}
var _flow: CaseFlow
var _suspect_id: String = ""
var _selected_card: String = ""
var _suspects: Array = []
var _suspect_buttons: Dictionary = {}
var _cards: Dictionary = {}
var _card_grid: GridContainer

var _panel: PanelContainer
var _tab_row: HBoxContainer
var _portrait_panel: PanelContainer
var _portrait_holder: Control
var _portrait_halo: Control
var _suspect_view: SuspectView
var _role_lbl: Label
var _mood_lbl: Label
var _speech_panel: PanelContainer
var _speech_speaker_lbl: Label
var _speech_lbl: Label
var _speech_next_lbl: Label
var _hint_lbl: Label
var _pick_title: Label
var _card_scroll: ScrollContainer
var _selected_lbl: Label
var _present_btn: Button
var _close_btn: Button
var _x_btn: Button

# 말풍선 타자기 상태
var _speech_queue: Array = []
var _speech_index: int = 0
var _speech_typing: bool = false
var _speech_active: bool = false
var _speech_tween: Tween
var _speech_done_cb: Callable = Callable()
var _blip_acc: float = 0.0
var _hint_t: float = 0.0
var _sequence_locked: bool = false
var _portrait_mood: String = "calm"

# "이의 있습니다!" 배너
var _banner: Control
var _banner_label: Label
var _banner_active: bool = false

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
	UiKit.add_backdrop(self, "Dim", 0.78)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 24, true)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -592.0
	_panel.offset_right = 592.0
	_panel.offset_top = -336.0
	_panel.offset_bottom = 336.0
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
	var title := UiKit.make_label("용의자 심문", 28, UiKit.GOLD)
	head.add_child(title)
	var sub := UiKit.make_label("진술과 어긋나는 증거를 찾아 제시해!", 18, UiKit.MUTED)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sub)
	_x_btn = UiKit.make_button("✕", "ghost", 18, Vector2(44, 40))
	_x_btn.name = "CloseX"
	_x_btn.pressed.connect(_on_close)
	head.add_child(_x_btn)

	# 본문
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root_box.add_child(body)

	# 왼쪽: 용의자 탭 + 초상화 + 말풍선
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(430, 0)
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 8)
	left.add_child(_tab_row)

	_portrait_panel = UiKit.make_panel(0, Color("1a2044"), Color("3a4370"), 2, 18)
	_portrait_panel.custom_minimum_size = Vector2(430, 322)
	left.add_child(_portrait_panel)
	var pbody := UiKit.panel_body(_portrait_panel)
	_portrait_holder = Control.new()
	_portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbody.add_child(_portrait_holder)
	_portrait_halo = Control.new()
	_portrait_halo.set_script(load("res://scripts/portrait_halo.gd"))
	_portrait_halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_holder.add_child(_portrait_halo)
	_suspect_view = SuspectView.new()
	_suspect_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_suspect_view.offset_left = 32
	_suspect_view.offset_right = -32
	_suspect_view.offset_top = 2
	_suspect_view.offset_bottom = -10
	_portrait_holder.add_child(_suspect_view)
	_role_lbl = UiKit.make_label("", 16, UiKit.SOFT_TEXT)
	_role_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_role_lbl.offset_left = 16
	_role_lbl.offset_top = -38
	_role_lbl.offset_right = 300
	_role_lbl.offset_bottom = -10
	_role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_holder.add_child(_role_lbl)

	_speech_panel = UiKit.make_panel(0, UiKit.CREAM, UiKit.GOLD, 3, 18)
	_speech_panel.custom_minimum_size = Vector2(430, 150)
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_speech_panel.gui_input.connect(_on_speech_gui_input)
	left.add_child(_speech_panel)
	var sbody := UiKit.panel_body(_speech_panel)
	for side in ["left", "right", "top", "bottom"]:
		sbody.add_theme_constant_override("margin_" + side, 12)
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 3)
	sbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sbody.add_child(sbox)
	_speech_speaker_lbl = UiKit.make_label("", 15, UiKit.GOLD_DEEP)
	_speech_speaker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sbox.add_child(_speech_speaker_lbl)
	_speech_lbl = UiKit.make_wrapped_label("", 19, UiKit.INK)
	_speech_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_speech_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sbox.add_child(_speech_lbl)
	_speech_next_lbl = UiKit.make_label("클릭 / Enter ▸", 13, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	_speech_next_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sbox.add_child(_speech_next_lbl)
	_hint_lbl = UiKit.make_wrapped_label("", 16, UiKit.GOLD_SOFT)
	_hint_lbl.custom_minimum_size = Vector2(430, 24)
	left.add_child(_hint_lbl)

	# 오른쪽: 제시할 증거 고르기
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	_pick_title = UiKit.make_label("제시할 증거 고르기 (1장)", 20, UiKit.CREAM)
	right.add_child(_pick_title)
	_card_scroll = ScrollContainer.new()
	_card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_card_scroll)
	_card_grid = GridContainer.new()
	_card_grid.columns = 2
	_card_grid.add_theme_constant_override("h_separation", 10)
	_card_grid.add_theme_constant_override("v_separation", 10)
	_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_scroll.add_child(_card_grid)
	var sel_row := HBoxContainer.new()
	sel_row.add_theme_constant_override("separation", 10)
	right.add_child(sel_row)
	_selected_lbl = UiKit.make_label("증거를 고르세요", 17, UiKit.MUTED)
	_selected_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_lbl.clip_text = true
	_selected_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sel_row.add_child(_selected_lbl)
	_present_btn = UiKit.make_button("이 증거 제시", "primary", 20, Vector2(210, 52))
	_present_btn.name = "PresentButton"
	_present_btn.disabled = true
	_present_btn.pressed.connect(_on_present)
	sel_row.add_child(_present_btn)
	UiKit.add_pulse(_present_btn)

	# "이의 있습니다!" 배너 (패널 위 전체 화면)
	_banner = Control.new()
	_banner.name = "ObjectionBanner"
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	_banner.visible = false
	add_child(_banner)
	var bdim := ColorRect.new()
	bdim.name = "BannerDim"
	bdim.color = Color(0.05, 0.03, 0.10, 0.62)
	bdim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bdim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(bdim)
	var band := Control.new()
	band.name = "BannerBand"
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_script(load("res://scripts/objection_band.gd"))
	_banner.add_child(band)
	_banner_label = UiKit.make_label("이의 있습니다!", 96, UiKit.GOLD_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_banner_label.name = "BannerLabel"
	_banner_label.anchor_left = 0.0
	_banner_label.anchor_right = 1.0
	_banner_label.anchor_top = 0.5
	_banner_label.anchor_bottom = 0.5
	_banner_label.offset_top = -82.0
	_banner_label.offset_bottom = 78.0
	_banner_label.add_theme_color_override("font_outline_color", Color("1a1024"))
	_banner_label.add_theme_constant_override("outline_size", 18)
	_banner_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.08, 0.75))
	_banner_label.add_theme_constant_override("shadow_offset_x", 0)
	_banner_label.add_theme_constant_override("shadow_offset_y", 8)
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_banner_label)

# ---------- 열기/닫기 ----------

func open(case_data: Dictionary, flow: CaseFlow, initial_suspect: String = "", initial_card: String = "") -> void:
	_case_data = case_data
	_flow = flow
	_suspects = case_data.get("suspects", [])
	_suspect_id = initial_suspect if not initial_suspect.is_empty() else (str(_suspects[0].get("id", "")) if not _suspects.is_empty() else "")
	_selected_card = initial_card if flow.evidence_set.has(initial_card) else ""
	_sequence_locked = false
	_banner_active = false
	_banner.visible = false
	_hint_lbl.text = ""
	_build_tabs()
	_rebuild_cards()
	visible = true
	_select_suspect(_suspect_id, true)
	_present_btn.grab_focus.call_deferred()

func close() -> void:
	if not visible:
		return
	_kill_speech()
	_banner.visible = false
	_banner_active = false
	visible = false
	closed.emit()

func _on_close() -> void:
	if _sequence_locked or _banner_active:
		return
	close()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if k == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if _banner_active:
				return
			if _speech_active and _sequence_locked:
				# 모순 연출 중에는 닫지 않는다
				return
			if _speech_active:
				_advance_speech()
			else:
				_on_close()
			return
		if k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
			if _speech_active and not _sequence_locked:
				get_viewport().set_input_as_handled()
				_advance_speech()
				return
			if _speech_active and _sequence_locked:
				get_viewport().set_input_as_handled()
				_advance_speech()
				return
		if not _sequence_locked and not _banner_active:
			var idx := -1
			if k >= KEY_1 and k <= KEY_3:
				idx = k - KEY_1
			if idx >= 0 and idx < _suspects.size():
				get_viewport().set_input_as_handled()
				_select_suspect(str(_suspects[idx].get("id", "")), false)

# ---------- 용의자 탭 ----------

func _build_tabs() -> void:
	for c in _tab_row.get_children():
		c.queue_free()
	_suspect_buttons.clear()
	for raw in _suspects:
		var s: Dictionary = raw
		var sid: String = str(s.get("id", ""))
		var b := Button.new()
		b.name = "SuspectTab_%s" % sid
		b.custom_minimum_size = Vector2(134, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_on_tab_pressed.bind(sid))
		var vb := VBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_top = 7
		vb.offset_bottom = -7
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 0)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(vb)
		var nl := UiKit.make_label(str(s.get("name", "")), 20, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nl)
		var rl := UiKit.make_label(str(s.get("role", "")), 12, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rl.clip_text = true
		vb.add_child(rl)
		_tab_row.add_child(b)
		_suspect_buttons[sid] = {"button": b, "name": nl, "role": rl}

func _style_tabs() -> void:
	for sid in _suspect_buttons.keys():
		var entry: Dictionary = _suspect_buttons[sid]
		var b: Button = entry["button"]
		var selected: bool = str(sid) == _suspect_id
		UiKit.style_button(b, "primary" if selected else "ghost", 17)
		(entry["name"] as Label).add_theme_color_override("font_color", UiKit.INK if selected else UiKit.CREAM)
		(entry["role"] as Label).add_theme_color_override("font_color", Color("6b5a2a") if selected else UiKit.MUTED)

func _on_tab_pressed(sid: String) -> void:
	if _sequence_locked or _banner_active:
		return
	_select_suspect(sid, false)

func _select_suspect(sid: String, initial: bool) -> void:
	if _suspect_id == sid and not initial and _speech_active:
		return
	_suspect_id = sid
	_style_tabs()
	var s: Dictionary = CaseDB.suspect_by_id(_case_data, sid)
	if s.is_empty():
		return
	_role_lbl.text = str(s.get("role", ""))
	_suspect_view.set_suspect(sid, "calm")
	_portrait_mood = "calm"
	_selected_lbl.text = "증거를 고르세요"
	_present_btn.disabled = true
	_update_selected_ui()
	_start_speech(str(s.get("dialogue_id", "")), func() -> void:
		_hint_lbl.text = "노트북에서 제시할 증거를 고르고 [이 증거 제시]를 눌러!"
	)

# ---------- 증거 카드 목록 ----------

func _rebuild_cards() -> void:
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
		card.custom_minimum_size = Vector2(302, 82)
		card.set_selected(eid == _selected_card, 1 if eid == _selected_card else 0)
		card.pressed.connect(_on_card_pressed.bind(eid))
		_card_grid.add_child(card)
		_cards[eid] = card
	_pick_title.text = "제시할 증거 고르기 (1장) · 가진 카드 %d장" % _cards.size()
	_update_selected_ui()

func _on_card_pressed(eid: String) -> void:
	if _sequence_locked or _banner_active:
		return
	if _selected_card == eid:
		_selected_card = ""
	else:
		_selected_card = eid
	for id in _cards.keys():
		var c: EvidenceCard = _cards[id]
		c.set_selected(str(id) == _selected_card, 1 if str(id) == _selected_card else 0)
	_update_selected_ui()

func _update_selected_ui() -> void:
	if _selected_card.is_empty():
		_selected_lbl.text = "증거를 고르세요"
		_selected_lbl.add_theme_color_override("font_color", UiKit.MUTED)
		_present_btn.disabled = true
		_present_btn.text = "이 증거 제시"
	else:
		var ev: Dictionary = CaseDB.evidence_by_id(_case_data, _selected_card)
		_selected_lbl.text = "선택: %s" % str(ev.get("title", ""))
		_selected_lbl.add_theme_color_override("font_color", UiKit.GOLD_SOFT)
		_present_btn.disabled = _sequence_locked or _banner_active
		_present_btn.text = "이 증거 제시"

# ---------- 말풍선 타자기 ----------

func _kill_speech() -> void:
	if _speech_tween != null and _speech_tween.is_valid():
		_speech_tween.kill()
	_speech_typing = false
	_speech_active = false
	_speech_queue.clear()
	_speech_done_cb = Callable()

func _start_speech(dialogue_id: String, done_cb: Callable = Callable()) -> void:
	var lines: Array = await DialogueBridge.load_lines(dialogue_id)
	if not is_inside_tree() or not visible:
		return
	if lines.is_empty():
		_speech_active = false
		if done_cb.is_valid():
			done_cb.call()
		return
	_speech_queue = lines
	_speech_index = 0
	_speech_active = true
	_speech_done_cb = done_cb
	_show_speech_line(0)

func _show_speech_line(i: int) -> void:
	var line: Dictionary = _speech_queue[i]
	var speaker: String = str(line.get("speaker", ""))
	var text: String = str(line.get("text", ""))
	_speech_speaker_lbl.text = speaker if not speaker.is_empty() else "진술"
	if speaker == "루페":
		_speech_speaker_lbl.add_theme_color_override("font_color", UiKit.MINT_DARK)
		_suspect_view.set_speaking(false)
	else:
		_speech_speaker_lbl.add_theme_color_override("font_color", UiKit.GOLD_DEEP)
		_suspect_view.set_speaking(true)
	var mood_for_line: String = _portrait_mood
	if _sequence_locked:
		mood_for_line = "surprised"
	elif _portrait_mood == "calm":
		mood_for_line = "calm"
	_suspect_view.set_mood(mood_for_line)
	_speech_lbl.text = text
	_speech_next_lbl.modulate.a = 0.0
	if _speech_tween != null and _speech_tween.is_valid():
		_speech_tween.kill()
	if SettingsData.is_instant_typewriter():
		_speech_lbl.visible_ratio = 1.0
		_speech_typing = false
		_speech_next_lbl.modulate.a = 1.0
	else:
		_speech_lbl.visible_ratio = 0.0
		_speech_typing = true
		_speech_tween = create_tween()
		_speech_tween.tween_property(_speech_lbl, "visible_ratio", 1.0, SettingsData.typewriter_total(text))
		_speech_tween.finished.connect(_on_speech_typing_done)

func _on_speech_typing_done() -> void:
	_speech_typing = false
	_speech_next_lbl.modulate.a = 1.0

func _advance_speech() -> void:
	if not _speech_active:
		return
	if _speech_typing:
		if _speech_tween != null and _speech_tween.is_valid():
			_speech_tween.kill()
		_speech_lbl.visible_ratio = 1.0
		_speech_typing = false
		_speech_next_lbl.modulate.a = 1.0
		return
	_speech_index += 1
	if _speech_index >= _speech_queue.size():
		_speech_active = false
		_suspect_view.set_speaking(false)
		_suspect_view.set_mood(_portrait_mood)
		var cb: Callable = _speech_done_cb
		_speech_done_cb = Callable()
		if cb.is_valid():
			cb.call()
	else:
		_show_speech_line(_speech_index)

func _on_speech_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _speech_active:
			_advance_speech()

func _process(delta: float) -> void:
	if not visible:
		return
	if _speech_typing:
		_blip_acc += delta
		var interval: float = clampf(SettingsData.char_delay() * 2.2, 0.04, 0.12)
		if _blip_acc >= interval:
			_blip_acc = 0.0
			Feel.blip(1.05 + randf_range(-0.06, 0.06), 0.22)
	_hint_t += delta
	if _speech_active and not _speech_typing:
		_speech_next_lbl.modulate.a = 0.6 + 0.4 * (0.5 + 0.5 * sin(_hint_t * 5.0))

# ---------- 증거 제시 ----------

func _on_present() -> void:
	if _sequence_locked or _banner_active or _selected_card.is_empty() or _suspect_id.is_empty():
		return
	_do_present()

func _do_present() -> void:
	_sequence_locked = true
	_present_btn.disabled = true
	var card_id: String = _selected_card
	_selected_card = ""
	_kill_speech()
	var result: Dictionary = _flow.present_evidence(_suspect_id, card_id)
	for id in _cards.keys():
		var c: EvidenceCard = _cards[id]
		c.set_selected(false, 0)
	_update_selected_ui()
	var objection: bool = bool(result.get("objection", false))
	var matched: bool = bool(result.get("matched", false))
	var dialogue_id: String = str(result.get("dialogue_id", ""))
	if not dialogue_id.is_empty() and not FileAccess.file_exists("res://dialogues/%s.dialogue" % dialogue_id):
		dialogue_id = str(CaseDB.suspect_by_id(_case_data, _suspect_id).get("default_dialogue_id", ""))
	if objection:
		_hint_lbl.text = ""
		_portrait_mood = "surprised"
		_suspect_view.set_mood("surprised")
		objection_started.emit(result)
		await _play_objection_banner()
		if not is_inside_tree() or not visible:
			_sequence_locked = false
			return
		_start_speech(dialogue_id, _after_objection.bind(result))
	elif matched:
		_hint_lbl.text = ""
		_start_speech(dialogue_id, func() -> void:
			_sequence_locked = false
			_hint_lbl.text = "진술을 끌어냈어요! 다른 증거도 제시해 봐."
			_after_present_refresh()
		)
	else:
		_portrait_mood = "calm"
		_start_speech(dialogue_id, func() -> void:
			_sequence_locked = false
			var msg: String = "그 증거로는 모순이 없어요."
			if bool(result.get("needs_flag", false)):
				msg = "루페: 그 증거로는 아직 모순이 없어. 먼저 다른 증거로 물어봐야 할 것 같아!"
			_hint_lbl.text = msg
		)

func _after_objection(result: Dictionary) -> void:
	_sequence_locked = false
	var unlocked: String = str(result.get("unlocked", ""))
	if bool(result.get("newly_unlocked", false)) and not unlocked.is_empty():
		var ev: Dictionary = CaseDB.evidence_by_id(_case_data, unlocked)
		_hint_lbl.text = "새 증거 카드 획득: %s — 노트북에서 확인하세요!" % str(ev.get("title", ""))
		evidence_gained.emit(result)
	else:
		_hint_lbl.text = "모순을 잡아냈어요! 이제 범인·숨긴 곳·증거 3장을 지목할 수 있어요."
	_after_present_refresh()

func _after_present_refresh() -> void:
	if _flow == null:
		return
	_selected_card = ""
	_rebuild_cards()
	_present_btn.disabled = true
	_update_selected_ui()
	# 모순 성공 후에는 놀란 표정 유지, 아니면 차분히
	_suspect_view.set_mood(_portrait_mood)

func _play_objection_banner() -> void:
	_banner_active = true
	_banner.visible = true
	_banner.modulate = Color(1, 1, 1, 1)
	_banner_label.pivot_offset = Vector2(640, 100)
	if SettingsData.reduced_motion:
		_banner_label.scale = Vector2.ONE
		_banner_label.modulate = Color(1, 1, 1, 1)
		await get_tree().create_timer(0.75).timeout
	else:
		_banner_label.scale = Vector2(0.55, 0.55)
		_banner_label.modulate = Color(1, 1, 1, 0)
		var t := create_tween()
		t.set_parallel(true)
		t.tween_property(_banner_label, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_banner_label, "modulate", Color(1, 1, 1, 1), 0.12)
		await t.finished
		var t2 := create_tween()
		t2.tween_property(_banner_label, "scale", Vector2.ONE, 0.1)
		await t2.finished
		await get_tree().create_timer(0.72).timeout
		var t3 := create_tween()
		t3.tween_property(_banner, "modulate", Color(1, 1, 1, 0), 0.16)
		await t3.finished
	_banner.visible = false
	_banner.modulate = Color(1, 1, 1, 1)
	_banner_active = false
