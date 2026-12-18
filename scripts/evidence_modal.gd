class_name EvidenceModal
extends Control
## 증거 카드/관찰 메모 팝업 — 크림 종이 카드(Fancy StyleBoxes) + MarkdownLabel 본문
## 카드 획득 시 "새 증거!" 태그, 핫스팟 관찰 메모는 어두운 메모 패널로 표시한다.

signal closed

var _panel: PanelContainer
var _body: MarginContainer
var _box: VBoxContainer
var _badge: KindBadge
var _kind_lbl: Label
var _tag_lbl: Label
var _title_lbl: Label
var _scroll: ScrollContainer
var _md: RichTextLabel
var _note_lbl: Label
var _ok_btn: Button
var _open: bool = false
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
	UiKit.add_backdrop(self, "Dim", 0.7)
	_panel = UiKit.make_panel(0, UiKit.PAPER, UiKit.GOLD, 3, 24, true)
	_panel.name = "CardPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -320.0
	_panel.offset_right = 320.0
	_panel.offset_top = -222.0
	_panel.offset_bottom = 222.0
	add_child(_panel)
	_body = UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		_body.add_theme_constant_override("margin_" + side, 20)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_body.add_child(_box)
	# 헤더
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_box.add_child(head)
	_badge = KindBadge.new("observation", 34.0)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_badge)
	_kind_lbl = UiKit.make_label("관찰", 18, UiKit.INK_SOFT)
	_kind_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kind_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_kind_lbl)
	_tag_lbl = UiKit.make_label("새 증거!", 17, UiKit.GOLD_DEEP)
	_tag_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tag_lbl)
	_title_lbl = UiKit.make_wrapped_label("", 30, UiKit.INK)
	_box.add_child(_title_lbl)
	# 본문 (MarkdownLabel + 스크롤)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(590, 176)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	var md_holder := VBoxContainer.new()
	md_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(md_holder)
	_md = UiKit.make_markdown("", 20, UiKit.INK)
	_md.custom_minimum_size = Vector2(560, 0)
	_md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	md_holder.add_child(_md)
	_note_lbl = UiKit.make_wrapped_label("", 15, UiKit.INK_SOFT)
	_box.add_child(_note_lbl)
	# 버튼
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 10)
	_box.add_child(footer)
	_ok_btn = UiKit.make_button("확인", "primary", 20, Vector2(180, 48))
	_ok_btn.name = "OkButton"
	_ok_btn.pressed.connect(_on_ok)
	footer.add_child(_ok_btn)
	UiKit.add_pulse(_ok_btn)

func open_card(ev: Dictionary, is_new: bool = false, note: String = "") -> void:
	_open = true
	visible = true
	var kind: String = str(ev.get("kind", "observation"))
	_badge.visible = true
	_badge.set_kind(kind)
	_kind_lbl.visible = true
	_kind_lbl.text = UiKit.kind_label(kind)
	_kind_lbl.add_theme_color_override("font_color", UiKit.kind_color(kind).darkened(0.05))
	_tag_lbl.text = "새 증거!" if is_new else "증거 카드"
	_tag_lbl.add_theme_color_override("font_color", UiKit.GOLD_DEEP if is_new else UiKit.INK_SOFT)
	_title_lbl.text = str(ev.get("title", "?"))
	_title_lbl.add_theme_color_override("font_color", UiKit.INK)
	UiKit.set_markdown(_md, str(ev.get("body_md", "")))
	_md.add_theme_color_override("default_color", UiKit.INK)
	_note_lbl.text = note
	_note_lbl.visible = not note.is_empty()
	# 크림 카드 테마
	_panel.add_theme_stylebox_override("panel", UiKit.fancy_panel(UiKit.PAPER, UiKit.kind_color(kind).lightened(0.15), 3, 24, true))
	_ok_btn.text = "노트북에 넣기" if is_new else "확인"
	_ok_btn.grab_focus.call_deferred()

func open_memo(title: String, text: String, note: String = "") -> void:
	_open = true
	visible = true
	_badge.visible = false
	_kind_lbl.visible = true
	_kind_lbl.text = "관찰 메모"
	_kind_lbl.add_theme_color_override("font_color", UiKit.MINT)
	_tag_lbl.text = ""
	_title_lbl.text = title
	_title_lbl.add_theme_color_override("font_color", UiKit.CREAM)
	UiKit.set_markdown(_md, text)
	_md.add_theme_color_override("default_color", UiKit.CREAM)
	_note_lbl.text = note
	_note_lbl.visible = not note.is_empty()
	_note_lbl.add_theme_color_override("font_color", UiKit.MUTED)
	_panel.add_theme_stylebox_override("panel", UiKit.fancy_panel(UiKit.PANEL_BG, UiKit.MINT_DARK, 3, 24, true))
	_ok_btn.text = "확인"
	_ok_btn.grab_focus.call_deferred()

func is_open() -> bool:
	return _open

func _on_ok() -> void:
	close()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if k == KEY_ESCAPE or k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
			get_viewport().set_input_as_handled()
			close()
