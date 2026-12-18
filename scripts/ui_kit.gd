class_name UiKit
extends RefCounted
## 공통 UI 팔레트·스타일·버튼·아이콘 도우미 (과학 수사대: 사라진 용액)
## 밤 과학실 남보라 + 크림 종이 + 따뜻한 금색 + 루비/민트 포인트.
## 패널·증거 카드는 Fancy StyleBoxes(StyleBoxFancy)로, 버튼은 StyleBoxFlat으로 그린다.

const BG_COLOR := Color("171a35")
const BG_DEEP := Color("10122a")
const PANEL_BG := Color("232849")
const PANEL_DARK := Color("161b35")
const CARD_BG := Color("2a3057")
const CREAM := Color("fff4d6")
const PAPER := Color("fff4d6")
const PAPER_SHADE := Color("f1e2bb")
const INK := Color("2a2340")
const INK_SOFT := Color("665d80")
const GOLD := Color("ffcf5c")
const GOLD_SOFT := Color("ffe08a")
const GOLD_DEEP := Color("8a6a1f")
const MINT := Color("7ef0c0")
const MINT_DARK := Color("1f7a5c")
const MINT_DEEP := Color("155e47")
const RUBY := Color("e05252")
const BASE_GREEN := Color("2fa866")
const ACID_BLUE := Color("3b82f6")
const PURPLE := Color("8f7bf0")
const CORAL := Color("ff8f7a")
const DANGER := Color("ef6b6b")
const DANGER_DEEP := Color("b83b3b")
const MUTED := Color("9aa0c0")
const SOFT_TEXT := Color("cfd3ea")
const LOCKED := Color("6f76a0")
const TEAL := Color("2b9aa0")
const NIGHT_BLUE := Color("3b4d9e")

const VIRTUAL_LAB_NOTE := "이 게임의 실험은 화면 속 가상 실험입니다. 실제 약품을 섞거나 먹지 마세요."
const LAB_NOTE_SHORT := "※ 화면 속 가상 실험입니다. 실제 약품을 섞거나 먹지 마세요."

const KIND_COLORS := {
	"observation": Color("2f6fb3"),
	"rule": Color("b07a1f"),
	"test": Color("1f7a5c"),
	"combination": Color("6a52c7"),
	"contradiction": Color("c0392b"),
}
const KIND_GLYPHS := {
	"observation": "?",
	"rule": "!",
	"test": "T",
	"combination": "+",
	"contradiction": "!",
}

static func kind_color(kind: String) -> Color:
	return KIND_COLORS.get(kind, Color("2f6fb3"))

static func kind_label(kind: String) -> String:
	return CaseRules.kind_label(kind)

# --- Fancy StyleBoxes ---

## Fancy StyleBox 패널 (실패 시 StyleBoxFlat 폴백). 반환: StyleBox
static func fancy_panel(bg: Color, border: Color = GOLD, border_width: int = 3, radius: int = 20, shadow: bool = false) -> StyleBox:
	if ClassDB.class_exists(&"StyleBoxFancy") or true:
		var sb := StyleBoxFancy.new()
		sb.color = bg
		sb.corner_radius_top_left = radius
		sb.corner_radius_top_right = radius
		sb.corner_radius_bottom_left = radius
		sb.corner_radius_bottom_right = radius
		sb.corner_detail = 12
		if border_width > 0:
			var b := StyleBorder.new()
			b.color = border
			b.width_left = border_width
			b.width_top = border_width
			b.width_right = border_width
			b.width_bottom = border_width
			var arr: Array[StyleBorder] = [b]
			sb.borders = arr
		if shadow:
			sb.shadow_enabled = true
			sb.shadow_color = Color(0.02, 0.02, 0.08, 0.45)
			sb.shadow_blur = 6
			sb.shadow_offset = Vector2(0, 4)
		return sb
	return flat_style(bg, border, border_width, radius)

static func flat_style(bg: Color, border: Color = Color.TRANSPARENT, border_width: int = 0, radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	return sb

## PanelContainer를 만들고 Fancy StyleBox를 적용한다. 내용은 MarginContainer(margin) 안에 넣는다.
static func make_panel(margin: int = 14, bg: Color = PANEL_BG, border: Color = GOLD, border_width: int = 3, radius: int = 20, shadow: bool = false) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", fancy_panel(bg, border, border_width, radius, shadow))
	var m := MarginContainer.new()
	m.name = "Margin"
	var mg: int = maxi(0, margin)
	m.add_theme_constant_override("margin_left", mg)
	m.add_theme_constant_override("margin_right", mg)
	m.add_theme_constant_override("margin_top", mg)
	m.add_theme_constant_override("margin_bottom", mg)
	panel.add_child(m)
	return panel

## make_panel로 만든 패널의 내용 컨테이너(MarginContainer)를 돌려준다
static func panel_body(panel: PanelContainer) -> MarginContainer:
	return panel.get_node("Margin") as MarginContainer

static func panel_style(bg: Color, border: Color = GOLD, border_width: int = 3, radius: int = 20) -> StyleBox:
	return fancy_panel(bg, border, border_width, radius)

# --- 버튼 ---

static func button_style(bg: Color, radius: int = 14, border: Color = Color.TRANSPARENT, border_width: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

## tone: "primary"(금색) / "secondary"(남보라) / "mint"(민트) / "danger"(루비) / "ghost"(어두운 패널)
static func style_button(button: Button, tone: String = "secondary", font_size: int = 19) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	match tone:
		"primary":
			button.add_theme_stylebox_override("normal", button_style(GOLD, 14))
			button.add_theme_stylebox_override("hover", button_style(GOLD_SOFT, 14))
			button.add_theme_stylebox_override("pressed", button_style(Color("e0b24a"), 14))
			button.add_theme_stylebox_override("focus", button_style(Color("ffe9ad"), 14, Color.WHITE, 3))
			button.add_theme_stylebox_override("disabled", button_style(Color("6b6f8c"), 14))
			button.add_theme_color_override("font_color", INK)
			button.add_theme_color_override("font_hover_color", INK)
			button.add_theme_color_override("font_pressed_color", INK)
			button.add_theme_color_override("font_focus_color", INK)
			button.add_theme_color_override("font_disabled_color", Color("2a2d45"))
			button.add_theme_color_override("icon_normal_color", INK)
		"mint":
			button.add_theme_stylebox_override("normal", button_style(MINT_DARK, 14, MINT, 2))
			button.add_theme_stylebox_override("hover", button_style(Color("278a69"), 14, MINT, 2))
			button.add_theme_stylebox_override("pressed", button_style(MINT_DEEP, 14, MINT, 2))
			button.add_theme_stylebox_override("focus", button_style(Color("278a69"), 14, Color.WHITE, 3))
			button.add_theme_stylebox_override("disabled", button_style(Color("2a3b45"), 14, Color("3d5560"), 2))
			button.add_theme_color_override("font_color", CREAM)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", MINT)
			button.add_theme_color_override("font_focus_color", CREAM)
			button.add_theme_color_override("font_disabled_color", Color("73828c"))
		"danger":
			button.add_theme_stylebox_override("normal", button_style(Color("8f2f3c"), 14, CORAL, 2))
			button.add_theme_stylebox_override("hover", button_style(Color("a63a48"), 14, Color("ffb3a0"), 2))
			button.add_theme_stylebox_override("pressed", button_style(Color("74232f"), 14, CORAL, 2))
			button.add_theme_stylebox_override("focus", button_style(Color("a63a48"), 14, Color.WHITE, 3))
			button.add_theme_stylebox_override("disabled", button_style(Color("3c2c3a"), 14, Color("5a4454"), 2))
			button.add_theme_color_override("font_color", CREAM)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", Color("ffd0c4"))
			button.add_theme_color_override("font_focus_color", CREAM)
			button.add_theme_color_override("font_disabled_color", Color("827080"))
		"ghost":
			button.add_theme_stylebox_override("normal", button_style(Color("1b2142"), 12, Color("3a4370"), 1))
			button.add_theme_stylebox_override("hover", button_style(Color("2b3360"), 12, GOLD, 2))
			button.add_theme_stylebox_override("pressed", button_style(CARD_BG, 12, GOLD, 2))
			button.add_theme_stylebox_override("focus", button_style(Color("2b3360"), 12, GOLD, 2))
			button.add_theme_stylebox_override("disabled", button_style(Color("1a1e38"), 12, Color("2a3050"), 1))
			button.add_theme_color_override("font_color", SOFT_TEXT)
			button.add_theme_color_override("font_hover_color", CREAM)
			button.add_theme_color_override("font_pressed_color", GOLD)
			button.add_theme_color_override("font_focus_color", CREAM)
			button.add_theme_color_override("font_disabled_color", Color("67709a"))
		_:
			button.add_theme_stylebox_override("normal", button_style(CARD_BG, 14, Color("3a4370"), 1))
			button.add_theme_stylebox_override("hover", button_style(Color("3b4378"), 14, GOLD, 2))
			button.add_theme_stylebox_override("pressed", button_style(Color("232a55"), 14, GOLD, 2))
			button.add_theme_stylebox_override("focus", button_style(Color("3b4378"), 14, GOLD, 2))
			button.add_theme_stylebox_override("disabled", button_style(Color("222744"), 14, Color("30365a"), 1))
			button.add_theme_color_override("font_color", CREAM)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", GOLD)
			button.add_theme_color_override("font_focus_color", CREAM)
			button.add_theme_color_override("font_disabled_color", Color("7f86aa"))

static func make_button(text: String, tone: String = "secondary", font_size: int = 19, min_size: Vector2 = Vector2(0, 48)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_button(b, tone, font_size)
	return b

static func apply_icon(button: Button, icon_name: String, max_width: int = 24) -> void:
	var path := "res://art/icons/%s.svg" % icon_name
	if ResourceLoader.exists(path):
		button.icon = load(path)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", max_width)

static func make_label(text: String, font_size: int, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func make_wrapped_label(text: String, font_size: int, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := make_label(text, font_size, color, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## MarkdownLabel 생성 (없으면 RichTextLabel BBCode 폴백). automatic_links=false로 원격 요청 방지.
static func make_markdown(text: String = "", font_size: int = 17, color: Color = CREAM) -> RichTextLabel:
	var script_res: Resource = load("res://addons/markdownlabel/markdownlabel.gd")
	var label: RichTextLabel
	if script_res != null:
		label = script_res.new()
		label.set("automatic_links", false)
		label.set("markdown_text", text)
		label.add_theme_font_size_override("normal_font_size", font_size)
	else:
		label = RichTextLabel.new()
		label.bbcode_enabled = true
		label.text = text
	label.fit_content = true
	label.scroll_active = false
	label.selection_enabled = false
	label.add_theme_color_override("default_color", color)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.add_theme_font_size_override("italics_font_size", font_size)
	return label

static func set_markdown(label: RichTextLabel, text: String) -> void:
	if label.has_method("display_file"):
		label.set("markdown_text", text)
		return
	label.text = text

static func add_pulse(button: Button) -> void:
	for child in button.get_children():
		if child.name == "PulseRing":
			return
	var ring := Control.new()
	ring.name = "PulseRing"
	ring.set_script(load("res://scripts/pulse_ring.gd"))
	button.add_child(ring)
	ring.clip_contents = false

static func add_backdrop(root: Control, name: String = "Backdrop", alpha: float = 0.88) -> ColorRect:
	var bg := ColorRect.new()
	bg.name = name
	bg.color = Color(0.04, 0.05, 0.12, alpha)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)
	return bg

static func stars_text(stars: int, max_stars: int = 3) -> String:
	var s := clampi(stars, 0, max_stars)
	return "★".repeat(s) + "☆".repeat(max_stars - s)

## 실험대·시약병 등에 쓰는 둥근 병 모양 포인트 (아트 도우미)
static func bottle_points(cx: float, bottom_y: float, w: float, h: float, neck_w: float, neck_h: float) -> PackedVector2Array:
	var hw := w * 0.5
	var nw := neck_w * 0.5
	var shoulder_y := bottom_y - h + neck_h + h * 0.16
	var neck_top := bottom_y - h
	var pts := PackedVector2Array([
		Vector2(cx - nw, neck_top), Vector2(cx + nw, neck_top),
		Vector2(cx + nw, neck_top + neck_h), Vector2(cx + hw, shoulder_y),
		Vector2(cx + hw, bottom_y - 6), Vector2(cx + hw - 6, bottom_y),
		Vector2(cx - hw + 6, bottom_y), Vector2(cx - hw, bottom_y - 6),
		Vector2(cx - hw, shoulder_y), Vector2(cx - nw, neck_top + neck_h),
	])
	return pts
