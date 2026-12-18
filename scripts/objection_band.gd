extends Control
## "이의 있습니다!" 배너의 사선 띠 장식 — 남보라 띠 + 금색 테두리 + 붉은 강조선

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 8.0 or h < 8.0:
		return
	var cy: float = h * 0.5
	var band_h: float = 178.0
	var skew: float = 150.0
	var top := cy - band_h * 0.5
	var bot := cy + band_h * 0.5
	# 띠 그림자
	draw_colored_polygon(PackedVector2Array([
		Vector2(-skew - 10, top + 12), Vector2(w + skew - 10, top - 10), Vector2(w + skew + 20, bot + 14), Vector2(-skew + 20, bot + 34),
	]), Color(0.02, 0.02, 0.08, 0.5))
	# 메인 띠
	draw_colored_polygon(PackedVector2Array([
		Vector2(-skew, top), Vector2(w + skew, top - 22), Vector2(w + skew + 30, bot - 22), Vector2(-skew + 30, bot),
	]), Color("1c2450"))
	# 띠 안쪽 그라데이션 느낌의 밝은 띠
	draw_colored_polygon(PackedVector2Array([
		Vector2(-skew + 6, top + 10), Vector2(w + skew - 6, top - 10), Vector2(w + skew + 10, top + 16), Vector2(-skew + 22, top + 36),
	]), Color("2c3a7a"))
	# 금색 테두리
	var gold := Color("ffcf5c")
	draw_polyline(PackedVector2Array([Vector2(-skew, top), Vector2(w + skew, top - 22)]), gold, 6.0, true)
	draw_polyline(PackedVector2Array([Vector2(-skew + 30, bot), Vector2(w + skew + 30, bot - 22)]), gold, 6.0, true)
	# 붉은 강조선
	var ruby := Color("e05252")
	draw_line(Vector2(-skew + 14, top + 24), Vector2(w + skew + 6, top + 2), ruby, 4.0, true)
	draw_line(Vector2(-skew + 18, bot - 26), Vector2(w + skew + 22, bot - 48), ruby, 4.0, true)
	# 양 끝 별 장식
	for sx in [w * 0.11, w * 0.89]:
		_draw_star(Vector2(sx, cy), 26.0, Color(1.0, 0.81, 0.36, 0.9))
		_draw_star(Vector2(sx - 54, cy - 8), 11.0, Color(1.0, 0.88, 0.55, 0.55))
		_draw_star(Vector2(sx + 54, cy + 8), 11.0, Color(0.49, 0.94, 0.75, 0.55))

func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var rr: float = r if i % 2 == 0 else r * 0.45
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
