class_name StarDisplay
extends Control
## 결과 화면 별 3개 표시 — 획득한 별은 금색으로 통통 튀며 나타난다 (움직임 줄이기면 즉시)

const MAX_STARS := 3
var stars: int = 0
var _progress: Array[float] = [0.0, 0.0, 0.0]
var _animating: bool = false
var _t: float = 0.0

func _init() -> void:
	custom_minimum_size = Vector2(300, 110)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func set_stars(value: int, animate: bool = true) -> void:
	stars = clampi(value, 0, MAX_STARS)
	_t = 0.0
	if animate and not SettingsData.reduced_motion and stars > 0:
		_progress = [0.0, 0.0, 0.0]
		_animating = true
		set_process(true)
	else:
		_progress = [1.0, 1.0, 1.0]
		_animating = false
		set_process(false)
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if _animating:
		var all_done := true
		for i in range(MAX_STARS):
			var target: float = 1.0 if i < stars else 1.0
			var start: float = float(i) * 0.22 + (0.0 if i < stars else 0.0)
			var p: float = clampf((_t - start) / 0.34, 0.0, 1.0)
			_progress[i] = p
			if p < 1.0:
				all_done = false
		if all_done:
			_animating = false
			set_process(false)
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cy: float = h * 0.52
	var spacing: float = minf(96.0, w / 3.2)
	var cx: float = w * 0.5
	for i in range(MAX_STARS):
		var earned: bool = i < stars
		var p: float = clampf(_progress[i], 0.0, 1.0)
		var x: float = cx + (float(i) - 1.0) * spacing
		var center := Vector2(x, cy + (1.0 - p) * 14.0)
		var scale_p: float = 0.6 + 0.4 * p
		if earned and p > 0.72:
			# 통통 튀는 오버슛
			scale_p += sin((p - 0.72) / 0.28 * PI) * 0.22
		var r: float = 30.0 * (scale_p if earned else 1.0)
		var col: Color = UiKit.GOLD if earned else Color("2a3160")
		if earned:
			draw_circle(center, r * 1.45, Color(1.0, 0.81, 0.36, 0.10 + 0.10 * p))
			draw_circle(center, r * 1.2, Color(1.0, 0.81, 0.36, 0.12))
		_draw_star(center, r, col, earned)
		if not earned:
			_draw_star_outline(center, r, Color("454f8c"))
		# 반짝임
		if earned and p >= 1.0 and not SettingsData.reduced_motion:
			var tw: float = 0.5 + 0.5 * sin(_t * 3.0 + float(i) * 1.7)
			var sp := center + Vector2(r * 0.92, -r * 0.86)
			var arm: float = 5.0 + 4.0 * tw
			draw_line(sp + Vector2(-arm, 0), sp + Vector2(arm, 0), Color(1, 0.95, 0.8, 0.8), 2.4, true)
			draw_line(sp + Vector2(0, -arm), sp + Vector2(0, arm), Color(1, 0.95, 0.8, 0.8), 2.4, true)

func _star_points(c: Vector2, r: float, inner: float = 0.46) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(10):
		var rr: float = r if i % 2 == 0 else r * inner
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

func _draw_star(c: Vector2, r: float, col: Color, _earned: bool) -> void:
	var pts: PackedVector2Array = _star_points(c, r)
	draw_colored_polygon(pts, col)
	# 위쪽 하이라이트
	var hi: PackedVector2Array = _star_points(c + Vector2(-r * 0.08, -r * 0.1), r * 0.55)
	draw_colored_polygon(hi, Color(1.0, 0.96, 0.8, 0.45))
	draw_polyline(PackedVector2Array(Array(pts) + [pts[0]]), Color("8a6a1f"), 2.6, true)

func _draw_star_outline(c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = _star_points(c, r)
	draw_polyline(PackedVector2Array(Array(pts) + [pts[0]]), col, 3.0, true)
