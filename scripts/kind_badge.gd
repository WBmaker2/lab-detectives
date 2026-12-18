class_name KindBadge
extends Control
## 증거 종류 배지 — 종류 색 둥근 사각형 + 벡터 아이콘 (관찰 돋보기·규칙 책·시험 플라스크·조합 두 원·모순 번개)

var kind: String = "observation"
var badge_size: float = 26.0

func _init(k: String = "observation", s: float = 26.0) -> void:
	kind = k
	badge_size = s
	custom_minimum_size = Vector2(s, s)
	size = Vector2(s, s)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	queue_redraw()

func set_kind(k: String) -> void:
	kind = k
	queue_redraw()

func _draw() -> void:
	var s: float = badge_size
	var col: Color = UiKit.kind_color(kind)
	var r := Rect2(0, 0, s, s)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(s * 0.32))
	draw_style_box(sb, r)
	var c := Vector2(s * 0.5, s * 0.5)
	var u: float = s / 26.0
	var ink := Color("fff4d6")
	match kind:
		"observation":
			draw_arc(c + Vector2(-1.4, -1.4) * u, 4.6 * u, 0.0, TAU, 18, ink, 2.2 * u, true)
			draw_line(c + Vector2(2.4, 2.4) * u, c + Vector2(6.4, 6.4) * u, ink, 2.6 * u, true)
		"rule":
			draw_rect(Rect2(c.x - 6 * u, c.y - 5.5 * u, 12 * u, 11 * u), Color(0, 0, 0, 0), false)
			draw_rect(Rect2(c.x - 6 * u, c.y - 5.5 * u, 12 * u, 11 * u), ink, false, 1.8 * u)
			draw_line(c + Vector2(-2.8, 0) * u, c + Vector2(4.2, 0) * u, ink, 1.8 * u, true)
			draw_line(c + Vector2(0, -2.8) * u, c + Vector2(0, 3.6 * u), ink, 1.8 * u, true)
		"test":
			var pts := PackedVector2Array([
				c + Vector2(-2.2, -6) * u, c + Vector2(2.2, -6) * u, c + Vector2(2.2, -1.6) * u,
				c + Vector2(6.4, 5.4) * u, c + Vector2(-6.4, 5.4) * u, c + Vector2(-2.2, -1.6) * u,
			])
			draw_colored_polygon(pts, Color(ink.r, ink.g, ink.b, 0.25))
			draw_polyline(PackedVector2Array([pts[0], pts[2], pts[3], pts[4], pts[5], pts[1]]), ink, 2.0 * u, true)
			draw_line(c + Vector2(-3.4, 2.6) * u, c + Vector2(3.4, 2.6) * u, ink, 2.2 * u, true)
		"combination":
			draw_arc(c + Vector2(-3.2, 0) * u, 4.6 * u, 0.0, TAU, 16, ink, 2.2 * u, true)
			draw_arc(c + Vector2(3.2, 0) * u, 4.6 * u, 0.0, TAU, 16, ink, 2.2 * u, true)
		"contradiction":
			var bolt := PackedVector2Array([
				c + Vector2(1.8, -7) * u, c + Vector2(-4.4, 0.8) * u, c + Vector2(-0.4, 0.8) * u,
				c + Vector2(-2.0, 7) * u, c + Vector2(4.6, -1.2) * u, c + Vector2(0.6, -1.2) * u,
			])
			draw_colored_polygon(bolt, ink)
		_:
			draw_circle(c, 4.5 * u, ink)
