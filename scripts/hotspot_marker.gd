class_name HotspotMarker
extends Control
## 무대 위 핫스팟 표식 — 금색 링 + 돋보기 + 이름표 (핫스팟 중심에 링이 오도록 위치를 맞춘다)
## 상태: 기본(은은한 금색 링) · hover(돋보기 커서·밝아짐) · 조사 완료(민트 체크) · 힌트 강조(맥동 링)

const SIZE := Vector2(128, 104)
const RING_CENTER := Vector2(64, 42)
const RING_R := 29.0

var hotspot_id: String = ""
var label_text: String = ""
var accent: Color = Color("ffcf5c")
var visited: bool = false
var emphasized: bool = false
var hovered: bool = false
var _t: float = 0.0
var _font: Font

func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func _ready() -> void:
	_font = ThemeDB.fallback_font
	queue_redraw()

func setup(h: Dictionary) -> void:
	hotspot_id = str(h.get("id", ""))
	label_text = str(h.get("name", ""))
	var a: Variant = h.get("accent", "")
	if typeof(a) == TYPE_STRING and not str(a).is_empty():
		accent = Color(str(a))
	queue_redraw()

func set_visited(v: bool, _animate: bool = false) -> void:
	visited = v
	queue_redraw()

func set_hovered(v: bool) -> void:
	if hovered == v:
		return
	hovered = v
	queue_redraw()

func set_emphasized(v: bool) -> void:
	emphasized = v
	queue_redraw()

func _process(delta: float) -> void:
	if SettingsData.reduced_motion and not hovered:
		return
	_t += delta
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = RING_CENTER
	var motion_on: bool = not SettingsData.reduced_motion
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.2) if motion_on else 0.75
	var ring_col: Color = accent if (hovered or emphasized) else Color("ffcf5c")
	if visited and not hovered:
		ring_col = Color("7ef0c0")
	# 바깥 은은한 빛
	draw_circle(c, RING_R + 12.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.10 + (0.08 * pulse if (hovered or emphasized) else 0.0)))
	# 밝은 링 (hover/강조면 굵게)
	if hovered or emphasized:
		draw_arc(c, RING_R + 5.0 + (2.5 * pulse if motion_on else 0.0), 0.0, TAU, 36, Color(ring_col.r, ring_col.g, ring_col.b, 0.55), 3.0, true)
	# 어두운 유리 바탕
	draw_circle(c, RING_R, Color(0.07, 0.08, 0.18, 0.72))
	draw_circle(c, RING_R - 8.0, Color(accent.r, accent.g, accent.b, 0.16))
	# 링 테두리
	draw_arc(c, RING_R, 0.0, TAU, 40, ring_col, 5.0, true)
	draw_arc(c, RING_R - 4.5, 0.0, TAU, 36, Color(0.05, 0.06, 0.14, 0.6), 1.6, true)
	# 가운데 아이콘: 돋보기 (또는 완료 체크)
	if visited:
		var mint := Color("7ef0c0")
		draw_polyline(PackedVector2Array([c + Vector2(-10, 1), c + Vector2(-3, 8), c + Vector2(11, -8)]), mint, 4.6, true)
	else:
		var glass := Color("fff4d6")
		draw_arc(c + Vector2(-2, -2), 9.5, 0.0, TAU, 24, glass, 3.6, true)
		draw_line(c + Vector2(5, 5), c + Vector2(13, 13), glass, 4.4, true)
		draw_arc(c + Vector2(-2, -2), 9.5, -2.6, -1.7, 8, Color(1, 1, 1, 0.7), 2.0, true)
	# 완료 배지
	if visited:
		var b: Vector2 = c + Vector2(23, -23)
		draw_circle(b, 11.5, Color("1f7a5c"))
		draw_arc(b, 11.5, 0.0, TAU, 20, Color("7ef0c0"), 2.4, true)
		draw_polyline(PackedVector2Array([b + Vector2(-5, 0), b + Vector2(-1.5, 4), b + Vector2(5.5, -4)]), Color("fff4d6"), 2.8, true)
	# 이름표 (아래쪽 알약)
	if _font == null:
		_font = ThemeDB.fallback_font
	var fs: int = 15
	var tw: float = _font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pill_w: float = clampf(tw + 22.0, 56.0, SIZE.x)
	var pill := Rect2(c.x - pill_w * 0.5, 74.0, pill_w, 26.0)
	draw_style_box(_pill_style(ring_col if (hovered or emphasized) else Color(0.35, 0.38, 0.62, 0.9)), pill)
	draw_string(_font, Vector2(pill.position.x, pill.position.y + 19.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, pill_w, fs, Color("fff4d6"))

func _pill_style(border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.18, 0.88)
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	return sb
