class_name EvidenceCard
extends Button
## 증거 카드 — 크림 종이 카드(Fancy StyleBoxes) + 종류 배지 + 제목 + 본문 미리보기
## 선택 시 금색 테두리와 순서 번호(1/2/3)가 붙는다. 노트북·지목·심문·도감에서 공용.

var evidence: Dictionary = {}
var compact: bool = true
var selected: bool = false
var order: int = 0
var disabled_look: bool = false

var _badge: KindBadge
var _kind_lbl: Label
var _title_lbl: Label
var _preview_lbl: Label
var _order_lbl: Label
var _row: HBoxContainer

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(224, 84)
	_build()

func _build() -> void:
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_row.offset_left = 10
	_row.offset_top = 8
	_row.offset_right = -10
	_row.offset_bottom = -8
	_row.add_theme_constant_override("separation", 9)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	var col := VBoxContainer.new()
	col.name = "TextCol"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_badge = KindBadge.new("observation", 24.0)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_badge)
	_kind_lbl = UiKit.make_label("관찰", 13, UiKit.INK_SOFT)
	_kind_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kind_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kind_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_kind_lbl)
	_order_lbl = UiKit.make_label("", 14, UiKit.INK)
	_order_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_order_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_order_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_order_lbl)
	_title_lbl = UiKit.make_label("", 17, UiKit.INK)
	_title_lbl.clip_text = true
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_title_lbl)
	_preview_lbl = UiKit.make_label("", 13, UiKit.INK_SOFT)
	_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_lbl.max_lines_visible = 2
	_preview_lbl.clip_text = true
	_preview_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_preview_lbl)
	_apply_style()

func setup(ev: Dictionary, is_compact: bool = true) -> void:
	evidence = ev
	compact = is_compact
	var kind: String = str(ev.get("kind", "observation"))
	_badge.set_kind(kind)
	_kind_lbl.text = UiKit.kind_label(kind)
	_kind_lbl.add_theme_color_override("font_color", UiKit.kind_color(kind).darkened(0.05))
	_title_lbl.text = str(ev.get("title", "?"))
	var body: String = str(ev.get("body_md", ""))
	body = body.replace("#", "").replace("**", "").replace("\n", " ").replace("- ", "· ")
	_preview_lbl.text = body.strip_edges()
	custom_minimum_size = Vector2(224, 84) if compact else Vector2(280, 112)
	if not compact:
		_title_lbl.add_theme_font_size_override("font_size", 19)
		_preview_lbl.max_lines_visible = 3
	_apply_style()

func set_selected(value: bool, order_num: int = 0) -> void:
	selected = value
	order = order_num
	_order_lbl.text = str(order_num) if value and order_num > 0 else ""
	_apply_style()

func set_disabled_look(value: bool) -> void:
	disabled_look = value
	_apply_style()

func _apply_style() -> void:
	var kind: String = str(evidence.get("kind", "observation"))
	var kc: Color = UiKit.kind_color(kind)
	var border: Color = kc.lightened(0.25) if not disabled_look else Color("8d8672")
	var bw := 2
	if selected:
		border = UiKit.GOLD
		bw = 4
	var normal: StyleBox = UiKit.fancy_panel(UiKit.PAPER if not disabled_look else Color("e9dfc6"), border, bw, 14, true)
	var hover_border: Color = UiKit.GOLD if not disabled_look else Color("8d8672")
	var hover: StyleBox = UiKit.fancy_panel(Color("fffaf0") if not disabled_look else Color("e9dfc6"), hover_border, 3, 14, true)
	var pressed_sb: StyleBox = UiKit.fancy_panel(Color("f6e8c6") if not disabled_look else Color("e0d5ba"), UiKit.GOLD, 4, 14, false)
	var focus_sb: StyleBox = UiKit.fancy_panel(Color(1, 1, 1, 0), UiKit.GOLD_SOFT, 3, 14, false)
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed_sb)
	add_theme_stylebox_override("focus", focus_sb)
	add_theme_stylebox_override("disabled", normal)
	add_theme_stylebox_override("hover_pressed", pressed_sb)

func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		_apply_style()
