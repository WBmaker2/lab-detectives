class_name CompendiumPanel
extends Control
## 증거 도감 — 사건별 증거 카드 목록(획득: 크림 카드 / 미획득: 실루엣 + 획득 조건 힌트 한 줄)
## 타이틀·사건 선택에서 열린다. 수집 현황은 SaveGame.compendium_for(case_id)에서 읽는다.

signal closed

const KIND_ORDER := ["observation", "rule", "test", "combination", "contradiction"]

var _db: CaseDB
var _save: Node
var _panel: PanelContainer
var _count_lbl: Label
var _tab_row: HBoxContainer
var _tab_buttons: Dictionary = {}
var _grid: GridContainer
var _scroll: ScrollContainer
var _close_btn: Button
var _current_case: String = ""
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
	UiKit.add_backdrop(self, "Dim", 0.86)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 24, true)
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
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	margin.add_child(outer)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	outer.add_child(head)
	var title := UiKit.make_label("증거 도감", 30, UiKit.GOLD)
	head.add_child(title)
	_count_lbl = UiKit.make_label("", 19, UiKit.GOLD_SOFT)
	_count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count_lbl)
	_close_btn = UiKit.make_button("닫기", "primary", 20, Vector2(150, 46))
	_close_btn.name = "CloseButton"
	_close_btn.pressed.connect(_close)
	head.add_child(_close_btn)
	UiKit.add_pulse(_close_btn)
	var note := UiKit.make_label(UiKit.VIRTUAL_LAB_NOTE + "  ·  모은 증거는 이 기기에만 기록됩니다.", 15, UiKit.MINT)
	outer.add_child(note)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 10)
	outer.add_child(_tab_row)
	var content_panel := UiKit.make_panel(12, UiKit.PANEL_DARK, Color("3a4370"), 1, 16)
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(content_panel)
	var cbody := UiKit.panel_body(content_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cbody.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)

func open(db: CaseDB, save: Node) -> void:
	_db = db
	_save = save
	visible = true
	_build_tabs()
	var first: String = ""
	if _db != null and not _db.cases.is_empty():
		first = str(_db.cases[0].get("id", ""))
	_show_case(first)
	_close_btn.grab_focus.call_deferred()

func _build_tabs() -> void:
	for c in _tab_row.get_children():
		c.queue_free()
	_tab_buttons.clear()
	if _db == null:
		return
	var idx := 1
	for raw in _db.cases:
		var cd: Dictionary = raw
		var cid: String = str(cd.get("id", ""))
		var owned: int = _save.compendium_for(cid).size() if _save != null else 0
		var total: int = cd.get("evidence", []).size()
		var b := UiKit.make_button("사건 %d · %d/%d" % [idx, owned, total], "secondary", 18, Vector2(200, 44))
		b.name = "CompendiumTab_%s" % cid
		b.pressed.connect(_show_case.bind(cid))
		_tab_row.add_child(b)
		_tab_buttons[cid] = b
		idx += 1

func _show_case(case_id: String) -> void:
	_current_case = case_id
	for cid in _tab_buttons.keys():
		UiKit.style_button(_tab_buttons[cid] as Button, "primary" if str(cid) == case_id else "secondary", 18)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	if _db == null:
		return
	var cd: Dictionary = _db.get_case(case_id)
	if cd.is_empty():
		return
	var owned_arr: Array = _save.compendium_for(case_id) if _save != null else []
	var owned: Dictionary = {}
	for e in owned_arr:
		owned[str(e)] = true
	var total_owned: int = 0
	var total_all: int = 0
	for raw in _db.cases:
		var c: Dictionary = raw
		var cid2: String = str(c.get("id", ""))
		total_owned += _save.compendium_for(cid2).size() if _save != null else 0
		total_all += c.get("evidence", []).size()
	_count_lbl.text = "이 사건 %d / %d장  ·  전체 %d / %d장" % [owned_arr.size(), cd.get("evidence", []).size(), total_owned, total_all]
	# 종류 순서대로 정렬
	var evs: Array = (cd.get("evidence", []) as Array).duplicate()
	evs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia: int = KIND_ORDER.find(str(a.get("kind", "")))
		var ib: int = KIND_ORDER.find(str(b.get("kind", "")))
		return ia < ib
	)
	for raw in evs:
		var ev: Dictionary = raw
		var got: bool = owned.has(str(ev.get("id", "")))
		_grid.add_child(_make_cell(ev, got))
	# 탭 라벨 갱신
	for cid3 in _tab_buttons.keys():
		var cd2: Dictionary = _db.get_case(str(cid3))
		var b: Button = _tab_buttons[cid3]
		var idx: int = _db.ids().find(str(cid3)) + 1
		b.text = "사건 %d · %d/%d" % [idx, _save.compendium_for(str(cid3)).size() if _save != null else 0, cd2.get("evidence", []).size()]
	_scroll.scroll_vertical = 0

func _make_cell(ev: Dictionary, got: bool) -> Control:
	var kind: String = str(ev.get("kind", "observation"))
	var kc: Color = UiKit.kind_color(kind)
	if got:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(346, 132)
		panel.add_theme_stylebox_override("panel", UiKit.fancy_panel(UiKit.PAPER, kc.lightened(0.2), 2, 14, true))
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 10)
		panel.add_child(margin)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		margin.add_child(box)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		box.add_child(head)
		var badge := KindBadge.new(kind, 22.0)
		head.add_child(badge)
		var kl := UiKit.make_label(UiKit.kind_label(kind), 13, kc.darkened(0.08))
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(kl)
		var chk := UiKit.make_label("획득", 13, UiKit.MINT_DEEP)
		head.add_child(chk)
		var title := UiKit.make_label(str(ev.get("title", "")), 17, UiKit.INK)
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(title)
		var body: String = str(ev.get("body_md", "")).replace("#", "").replace("**", "").replace("\n", " ")
		var preview := UiKit.make_label(body.strip_edges(), 13, UiKit.INK_SOFT)
		preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preview.max_lines_visible = 2
		preview.clip_text = true
		preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(preview)
		return panel
	# 미획득: 어두운 실루엣 + 획득 조건 힌트
	var panel2 := PanelContainer.new()
	panel2.custom_minimum_size = Vector2(346, 132)
	panel2.add_theme_stylebox_override("panel", UiKit.fancy_panel(Color("1a2044"), Color("3a4370"), 2, 14))
	var margin2 := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin2.add_theme_constant_override("margin_" + side, 10)
	panel2.add_child(margin2)
	var box2 := VBoxContainer.new()
	box2.add_theme_constant_override("separation", 3)
	margin2.add_child(box2)
	var head2 := HBoxContainer.new()
	head2.add_theme_constant_override("separation", 8)
	box2.add_child(head2)
	var q := UiKit.make_label("?", 26, Color("4a5490"))
	q.custom_minimum_size = Vector2(30, 0)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head2.add_child(q)
	var un := UiKit.make_label("아직 발견하지 못한 증거", 16, Color("6f79a8"))
	un.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head2.add_child(un)
	var hint := UiKit.make_wrapped_label(str(ev.get("hint", "아직 획득 조건이 없어요.")), 14, UiKit.MUTED)
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box2.add_child(hint)
	return panel2

func _close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
