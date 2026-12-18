class_name StageArt
extends Node2D
## 수사 무대 배경 코드 벡터 (960×540 논리 좌표)
## variant: bench · bench_density · bench_acid · cabinet · cabinet_acid · corridor

const W := 960.0
const H := 540.0
const INK := Color("2a2340")
const CREAM := Color("fff4d6")
const GOLD := Color("ffcf5c")
const MINT := Color("7ef0c0")
const WOOD := Color("d8c39a")
const WOOD_DARK := Color("6e5a44")
const FRONT := Color("2a3058")
const SHELF := Color("6a567e")
const CABINET_BACK := Color("282348")

var variant: String = "bench"
var _t: float = 0.0
var _stars: Array = []

func _ready() -> void:
	_build_stars()
	set_process(not SettingsData.reduced_motion)
	if not SettingsData.changed.is_connected(_on_settings_changed):
		SettingsData.changed.connect(_on_settings_changed)
	queue_redraw()

func _on_settings_changed() -> void:
	set_process(not SettingsData.reduced_motion)
	queue_redraw()

func set_variant(v: String) -> void:
	variant = v
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _build_stars() -> void:
	_stars.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	for i in range(46):
		_stars.append({
			"x": rng.randf_range(0.03, 0.97), "y": rng.randf_range(0.04, 0.8),
			"r": rng.randf_range(0.9, 2.1), "phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.6, 1.8),
		})

func _draw() -> void:
	match variant:
		"cabinet":
			_draw_cabinet(false)
		"cabinet_acid":
			_draw_cabinet(true)
		"corridor":
			_draw_corridor()
		"bench_density":
			_draw_bench("density")
		"bench_acid":
			_draw_bench("acid")
		_:
			_draw_bench("classic")

# ---------- 공통 도우미 ----------

func _wall(top: Color = Color("14173a"), bottom: Color = Color("212858")) -> void:
	var bands := 12
	for i in range(bands):
		var y0: float = H * float(i) / float(bands)
		var c: Color = top.lerp(bottom, float(i) / float(bands - 1))
		draw_rect(Rect2(0, y0, W, H / float(bands) + 1.0), c)
	# 벽 타일 결
	for i in range(1, 8):
		var x: float = W * float(i) / 8.0
		draw_line(Vector2(x, 0), Vector2(x, H), Color(1, 1, 1, 0.018), 1.0)

func _window(rect: Rect2, with_curtain: bool = true) -> void:
	# 창틀
	draw_rect(rect.grow(10), Color("3a3558"))
	draw_rect(rect.grow(4), Color("8c7fa8"))
	# 밤하늘
	draw_rect(rect, Color("0f1433"))
	var sky_bands := 6
	for i in range(sky_bands):
		var c := Color("0d1230").lerp(Color("1b2554"), float(i) / float(sky_bands - 1))
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y * float(i) / float(sky_bands), rect.size.x, rect.size.y / float(sky_bands) + 1.0), c)
	# 별
	var motion_on: bool = not SettingsData.reduced_motion
	for s in _stars:
		var sx: float = rect.position.x + float(s["x"]) * rect.size.x
		var sy: float = rect.position.y + float(s["y"]) * rect.size.y
		var tw: float = 0.7
		if motion_on:
			tw = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * float(s["speed"]) + float(s["phase"])))
		var sr: float = float(s["r"])
		draw_circle(Vector2(sx, sy), sr, Color(1.0, 0.95, 0.8, 0.35 + 0.55 * tw))
	# 달
	var moon: Vector2 = rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.26)
	var mr: float = clampf(rect.size.y * 0.11, 14.0, 26.0)
	draw_circle(moon, mr * 1.7, Color(1.0, 0.81, 0.36, 0.08))
	draw_circle(moon, mr, Color("fff1c4"))
	draw_circle(moon + Vector2(mr * 0.42, -mr * 0.24), mr * 0.86, Color("12183a"))
	# 창살
	var mid_x: float = rect.position.x + rect.size.x * 0.5
	var mid_y: float = rect.position.y + rect.size.y * 0.48
	draw_line(Vector2(mid_x, rect.position.y), Vector2(mid_x, rect.end.y), Color("3a3558"), 6.0)
	draw_line(Vector2(rect.position.x, mid_y), Vector2(rect.end.x, mid_y), Color("3a3558"), 5.0)
	# 창문 반사
	draw_line(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.12), rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.5), Color(1, 1, 1, 0.08), 5.0)
	draw_line(rect.position + Vector2(rect.size.x * 0.2, rect.size.y * 0.1), rect.position + Vector2(rect.size.x * 0.38, rect.size.y * 0.38), Color(1, 1, 1, 0.05), 3.0)
	if with_curtain:
		draw_rect(Rect2(rect.position.x - 12, rect.position.y - 8, 16, rect.size.y + 22), Color("7d5a7a"))
		draw_rect(Rect2(rect.end.x - 4, rect.position.y - 8, 16, rect.size.y + 22), Color("7d5a7a"))

func _lamp(x: float, y: float, cone_to_y: float = 420.0, cone_width: float = 300.0) -> void:
	draw_line(Vector2(x, 0), Vector2(x, y), Color("2f3560"), 4.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 16, y), Vector2(x + 16, y), Vector2(x + cone_width * 0.5, cone_to_y), Vector2(x - cone_width * 0.5, cone_to_y),
	]), Color(1.0, 0.86, 0.55, 0.055))
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 26, y + 22), Vector2(x - 12, y), Vector2(x + 12, y), Vector2(x + 26, y + 22),
	]), Color("3c4478"))
	draw_circle(Vector2(x, y + 24), 9.0, Color("ffe6a8"))
	draw_circle(Vector2(x, y + 24), 20.0, Color(1.0, 0.86, 0.55, 0.16))

func _bottle(cx: float, base_y: float, w: float, h: float, liquid_color: Color, liquid_frac: float = 0.6, glow: bool = false) -> void:
	var neck_w: float = w * 0.36
	var neck_h: float = h * 0.2
	var hw: float = w * 0.5
	var top: float = base_y - h
	var shoulder: float = top + neck_h + h * 0.12
	if glow:
		draw_circle(Vector2(cx, base_y - h * 0.42), w * 1.05, Color(liquid_color.r, liquid_color.g, liquid_color.b, 0.13))
	var pts := PackedVector2Array([
		Vector2(cx - neck_w * 0.5, top), Vector2(cx + neck_w * 0.5, top),
		Vector2(cx + neck_w * 0.5, top + neck_h), Vector2(cx + hw, shoulder),
		Vector2(cx + hw, base_y - 7), Vector2(cx + hw - 7, base_y),
		Vector2(cx - hw + 7, base_y), Vector2(cx - hw, base_y - 7),
		Vector2(cx - hw, shoulder), Vector2(cx - neck_w * 0.5, top + neck_h),
	])
	draw_colored_polygon(pts, Color(0.85, 0.93, 1.0, 0.16))
	# 액체
	if liquid_frac > 0.0:
		var liq_top: float = base_y - (h * 0.82) * liquid_frac
		var y_start: float = maxf(liq_top, shoulder + 3.0)
		draw_rect(Rect2(cx - hw + 4, y_start, w - 8, base_y - 4 - y_start), Color(liquid_color.r, liquid_color.g, liquid_color.b, 0.82))
		draw_rect(Rect2(cx - hw + 4, y_start, w - 8, 4), liquid_color.lightened(0.35))
		draw_rect(Rect2(cx - hw + 4, y_start, w - 8, base_y - 4 - y_start), Color(liquid_color.r, liquid_color.g, liquid_color.b, 0.15))
	# 유리 하이라이트
	draw_line(Vector2(cx - hw + 8, shoulder + 6), Vector2(cx - hw + 8, base_y - 14), Color(1, 1, 1, 0.35), 2.4, true)
	draw_polyline(PackedVector2Array([pts[0], pts[1]]), Color("cfd3ea"), 3.0, true)
	draw_polyline(pts, Color("d6d9ef"), 2.4, true)
	# 라벨 밴드
	draw_rect(Rect2(cx - hw + 5, base_y - h * 0.34, w - 10, h * 0.17), Color(1.0, 0.96, 0.84, 0.92))
	draw_line(Vector2(cx - hw + 9, base_y - h * 0.27), Vector2(cx + hw - 9, base_y - h * 0.27), INK, 2.0)
	draw_line(Vector2(cx - hw + 9, base_y - h * 0.22), Vector2(cx + hw - 14, base_y - h * 0.22), Color(0.3, 0.3, 0.4, 0.7), 1.6)

func _beaker(cx: float, base_y: float, w: float, h: float, liquid_color: Color, label: String = "", glow: bool = false) -> void:
	var hw: float = w * 0.5
	var top: float = base_y - h
	if glow:
		var pulse: float = 0.10 + (0.04 * sin(_t * 2.2) if not SettingsData.reduced_motion else 0.0)
		draw_circle(Vector2(cx, base_y - h * 0.45), w * 1.15, Color(liquid_color.r, liquid_color.g, liquid_color.b, pulse + 0.05))
	# 유리 몸통
	draw_rect(Rect2(cx - hw, top, w, h), Color(0.86, 0.93, 1.0, 0.12))
	# 액체 (아래 62%)
	var liq_h: float = h * 0.6
	draw_rect(Rect2(cx - hw + 4, base_y - liq_h, w - 8, liq_h - 4), Color(liquid_color.r, liquid_color.g, liquid_color.b, 0.86))
	draw_rect(Rect2(cx - hw + 4, base_y - liq_h, w - 8, 4), liquid_color.lightened(0.35))
	# 눈금
	for i in range(1, 4):
		var yy: float = top + h * float(i) / 4.0
		draw_line(Vector2(cx + hw - 14, yy), Vector2(cx + hw - 2, yy), Color(1, 1, 1, 0.55), 1.8)
	# 입구 굽은 테두리 + 바닥
	draw_line(Vector2(cx - hw - 5, top), Vector2(cx + hw + 5, top), Color("d6d9ef"), 4.0, true)
	draw_polyline(PackedVector2Array([Vector2(cx - hw, top), Vector2(cx - hw, base_y - 6), Vector2(cx - hw + 6, base_y), Vector2(cx + hw - 6, base_y), Vector2(cx + hw, base_y - 6), Vector2(cx + hw, top)]), Color("d6d9ef"), 2.6, true)
	draw_line(Vector2(cx - hw + 7, top + 8), Vector2(cx - hw + 7, base_y - 16), Color(1, 1, 1, 0.35), 2.4, true)
	if not label.is_empty():
		_text_center(Vector2(cx, base_y + 24), label, 19, Color(1.0, 0.96, 0.86, 0.92))

func _paper(rect: Rect2, paper: Color = Color("fff4d6"), pin_color: Color = Color("e05252"), lines: int = 5) -> void:
	draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color(0.02, 0.02, 0.08, 0.35))
	draw_rect(rect, paper)
	draw_rect(rect, Color(0.2, 0.17, 0.3, 0.8), false, 2.0)
	for i in range(lines):
		var yy: float = rect.position.y + 22.0 + float(i) * (rect.size.y - 36.0) / float(maxi(1, lines))
		var wl: float = rect.size.x * (0.78 if i % 3 != 2 else 0.52)
		draw_line(Vector2(rect.position.x + 14, yy), Vector2(rect.position.x + 14 + wl, yy), Color(0.28, 0.25, 0.4, 0.42), 2.6)
	draw_circle(rect.position + Vector2(rect.size.x * 0.5, 9), 5.0, pin_color)
	draw_circle(rect.position + Vector2(rect.size.x * 0.5, 7), 2.2, Color(1, 1, 1, 0.6))

func _text_center(center_top: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = 400.0
	draw_string(font, Vector2(center_top.x - width * 0.5, center_top.y), text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _text(pos: Vector2, text: String, font_size: int, color: Color, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, align, width, font_size, color)

# ---------- 실험대 ----------

func _draw_bench(mode: String) -> void:
	_wall(Color("14173a"), Color("1f2554"))
	# 왼쪽 벽 선반
	draw_rect(Rect2(40, 190, 240, 12), Color("5d4c78"))
	draw_rect(Rect2(40, 310, 210, 12), Color("5d4c78"))
	for i in range(4):
		var bx: float = 70.0 + float(i) * 52.0
		var cols := [Color("7ef0c0"), Color("b7a4ff"), Color("ffcf5c"), Color("e05252")]
		_bottle(bx, 190.0, 34.0, 72.0, cols[i], 0.55)
	_bottle(92, 310, 36, 78, Color("bfe9ff"), 0.5)
	_bottle(142, 310, 36, 86, Color("ffb3a0"), 0.42)
	_bottle(192, 310, 34, 68, Color("b7a4ff"), 0.5)
	# 주기율표 포스터
	draw_rect(Rect2(298, 62, 156, 118), Color("1c2450"))
	draw_rect(Rect2(298, 62, 156, 118), Color("4c5a9a"), false, 3.0)
	_text(Vector2(318, 88), "물질의 성질", 17, Color("ffe08a"))
	for r in range(3):
		for c in range(5):
			var ec := Color("3b82f6") if (r + c) % 3 == 0 else (Color("2fa866") if (r + c) % 3 == 1 else Color("8f7bf0"))
			draw_rect(Rect2(312 + c * 27, 98 + r * 25, 21, 19), Color(ec.r, ec.g, ec.b, 0.75))
	# 창문
	_window(Rect2(590, 42, 300, 168))
	_lamp(486, 26, 380, 330)

	# 실험대 상판
	draw_colored_polygon(PackedVector2Array([Vector2(28, 384), Vector2(932, 384), Vector2(904, 438), Vector2(56, 438)]), Color("d5c096"))
	draw_line(Vector2(28, 384), Vector2(932, 384), Color("f0e0bd"), 5.0)
	draw_line(Vector2(56, 438), Vector2(904, 438), Color("8f7856"), 4.0)
	# 앞판
	draw_rect(Rect2(56, 438, 848, 102), FRONT)
	draw_rect(Rect2(56, 438, 848, 102), Color("3d467a"), false, 3.0)
	for i in range(3):
		var dx: float = 90.0 + float(i) * 270.0
		draw_rect(Rect2(dx, 458, 230, 62), Color("232a52"))
		draw_rect(Rect2(dx, 458, 230, 62), Color("414b85"), false, 2.0)
		draw_line(Vector2(dx + 100, 488), Vector2(dx + 130, 488), GOLD.darkened(0.25), 4.0, true)

	# 책상 위 왼쪽: 시험관 랙
	for i in range(3):
		var tx: float = 92.0 + float(i) * 26.0
		var tc: Color = [Color("9fe6ff"), Color("ffd38a"), Color("b9a6ff")][i]
		draw_rect(Rect2(tx, 322, 18, 56), Color(0.86, 0.93, 1.0, 0.2))
		draw_rect(Rect2(tx + 2, 350, 14, 26), Color(tc.r, tc.g, tc.b, 0.85))
		draw_arc(Vector2(tx + 9, 322), 9.0, PI, TAU, 10, Color("d6d9ef"), 2.4, true)
	draw_rect(Rect2(80, 352, 100, 8), Color("50406a"))
	draw_rect(Rect2(86, 372, 88, 8), Color("50406a"))
	# 작은 저울
	draw_rect(Rect2(860, 356, 44, 24), Color("3a467a"))
	draw_circle(Vector2(882, 352), 16.0, Color("aeb8dd"))
	draw_circle(Vector2(882, 352), 9.0, Color("e8ecff"))

	match mode:
		"density":
			_draw_bench_density()
		"acid":
			_draw_bench_acid()
		_:
			_draw_bench_classic()


func _draw_bench_classic() -> void:
	# 흰 가루 더미 (시계접시 위)
	draw_colored_polygon(_ellipse_pts(Vector2(300, 415), 58, 16), Color(0.78, 0.88, 0.96, 0.35))
	draw_colored_polygon(_ellipse_pts(Vector2(300, 412), 48, 12), Color(0.93, 0.96, 1.0, 0.5))
	var mound := PackedVector2Array([
		Vector2(252, 414), Vector2(266, 396), Vector2(284, 386), Vector2(300, 380),
		Vector2(316, 385), Vector2(334, 396), Vector2(350, 414),
	])
	draw_colored_polygon(mound, Color("fffaf0"))
	draw_polyline(mound, Color(0.75, 0.78, 0.86, 0.9), 2.2, true)
	for i in range(7):
		draw_circle(Vector2(268 + i * 11, 402 - (i % 3) * 4), 1.8, Color(0.82, 0.85, 0.93, 0.9))
	# 비커 A·B·C
	_beaker(452, 388, 58, 92, Color("bfe9ff"), "A")
	_beaker(560, 388, 58, 92, Color("cfeaf5"), "B")
	_beaker(668, 388, 58, 92, Color("8fe8c0"), "C", true)
	# 빈 루비 지시약 병 (받침대 위)
	draw_rect(Rect2(772, 312, 68, 10), Color("5d4c78"))
	draw_rect(Rect2(786, 322, 40, 62), Color("4a3d6a"))
	_bottle(806, 314, 46, 112, Color("e05252"), 0.0, false)
	# 병 속 빈 느낌 + 라벨의 루비 점
	draw_circle(Vector2(806, 262), 30.0, Color(0.88, 0.32, 0.32, 0.10 + (0.04 * sin(_t * 2.0) if not SettingsData.reduced_motion else 0.0)))
	draw_circle(Vector2(797, 268), 4.0, Color("e05252"))
	_text_center(Vector2(806, 346), "빈 병", 16, Color(1.0, 0.96, 0.86, 0.85))

func _draw_bench_density() -> void:
	# 앞쪽 낮은 선반(달걀 판·구슬 통 놓는 곳)
	draw_rect(Rect2(318, 412, 470, 14), Color("c9b48a"))
	draw_rect(Rect2(322, 426, 462, 10), Color("7b6548"))
	# 병 A (연한 노란 액체)
	_bottle(296, 392, 58, 122, Color("ffe08a"), 0.62, true)
	# 병 B·C (맑은 액체)
	_bottle(494, 388, 50, 108, Color("cfeaf5"), 0.58)
	_bottle(548, 388, 50, 108, Color("cfeaf5"), 0.58)
	# 빈 소금물 병 (뒤쪽 선반 위)
	draw_rect(Rect2(706, 292, 108, 10), Color("5d4c78"))
	_bottle(760, 294, 50, 118, Color("cfeaf5"), 0.0)
	draw_rect(Rect2(741, 250, 38, 22), Color(1.0, 0.96, 0.84, 0.92))
	draw_line(Vector2(746, 258), Vector2(774, 258), INK, 2.2)
	draw_line(Vector2(746, 264), Vector2(768, 264), Color(0.3, 0.3, 0.4, 0.7), 1.6)
	# 달걀 판 (계란 4개)
	draw_rect(Rect2(332, 424, 148, 54), Color("8a7458"))
	draw_rect(Rect2(338, 428, 136, 44), Color("b49a76"))
	for i in range(4):
		var ex: float = 360.0 + float(i) * 30.0
		draw_circle(Vector2(ex, 442 + (i % 2) * 8), 14.0, Color("fff1d6"))
		draw_circle(Vector2(ex - 4, 438 + (i % 2) * 8), 4.2, Color(1, 1, 1, 0.75))
		draw_arc(Vector2(ex, 442 + (i % 2) * 8), 14.0, 0.0, TAU, 16, Color("c9a77a"), 1.8, true)
	# 플라스틱 구슬 통
	draw_rect(Rect2(662, 398, 78, 64), Color(0.86, 0.93, 1.0, 0.2))
	draw_rect(Rect2(662, 398, 78, 64), Color("d6d9ef"), false, 2.6)
	draw_rect(Rect2(656, 390, 90, 12), Color("8f7bf0"))
	for i in range(16):
		var bx: float = 672.0 + float(i % 5) * 12.0
		var by: float = 448.0 - float(i / 5) * 11.0
		draw_circle(Vector2(bx, by), 5.0, [Color("7ef0c0"), Color("ffe08a"), Color("b7a4ff"), Color("bfe9ff")][i % 4])

func _draw_bench_acid() -> void:
	# 색이 변한 세 병
	_bottle(296, 392, 58, 122, Color("e05252"), 0.62, true)
	_bottle(496, 392, 58, 122, Color("a98bff"), 0.62, true)
	_bottle(696, 392, 58, 122, Color("3fd08a"), 0.62, true)
	# 색표 액자 (이젤)
	draw_line(Vector2(846, 292), Vector2(812, 372), Color("6e5a44"), 5.0, true)
	draw_line(Vector2(846, 292), Vector2(880, 372), Color("6e5a44"), 5.0, true)
	draw_rect(Rect2(774, 128, 144, 170), Color(0.02, 0.02, 0.08, 0.35))
	draw_rect(Rect2(770, 122, 144, 170), Color("fff4d6"))
	draw_rect(Rect2(770, 122, 144, 170), Color("b07a1f"), false, 3.0)
	_text(Vector2(782, 148), "루비 지시약", 16, INK)
	draw_line(Vector2(782, 156), Vector2(902, 156), Color(0.3, 0.25, 0.4, 0.5), 2.0)
	var dots := [Color("e05252"), Color("8f6fe0"), Color("2fa866")]
	for i in range(3):
		var cy: float = 184.0 + float(i) * 34.0
		draw_circle(Vector2(796, cy), 11.0, dots[i])
		draw_arc(Vector2(796, cy), 11.0, 0.0, TAU, 18, INK, 1.8, true)
		draw_line(Vector2(816, cy - 3), Vector2(886, cy - 3), Color(0.25, 0.22, 0.35, 0.6), 2.4)
		draw_line(Vector2(816, cy + 5), Vector2(864, cy + 5), Color(0.25, 0.22, 0.35, 0.35), 2.0)

# ---------- 시약장 ----------

func _draw_cabinet(acid: bool) -> void:
	_wall(Color("131636"), Color("1d234e"))
	# 바닥
	draw_rect(Rect2(0, 472, W, 68), Color("141830"))
	draw_line(Vector2(0, 472), Vector2(W, 472), Color(0.55, 0.45, 0.3, 0.5), 3.0)
	# 벽면 창문 조각 (오른쪽)
	_window(Rect2(892, 56, 56, 190), false)
	_lamp(480, 14, 250, 260)
	# 시약장 몸체
	draw_rect(Rect2(74, 54, 816, 420), Color("3c3152"))
	draw_rect(Rect2(74, 54, 816, 420), Color("221c36"), false, 5.0)
	draw_rect(Rect2(56, 36, 852, 34), Color("56446f"))
	draw_rect(Rect2(56, 36, 852, 34), Color("221c36"), false, 4.0)
	_text_center(Vector2(482, 61), "시 약 장", 21, Color("ffe6a8"))
	draw_rect(Rect2(94, 74, 776, 380), CABINET_BACK)
	# 선반 4단
	for i in range(4):
		var sy: float = 166.0 + float(i) * 94.0
		draw_rect(Rect2(94, sy, 776, 12), SHELF)
		draw_line(Vector2(94, sy), Vector2(870, sy), SHELF.lightened(0.25), 2.5)
		draw_line(Vector2(94, sy + 12), Vector2(870, sy + 12), Color(0.08, 0.06, 0.16, 0.6), 3.0)
	# 세로 칸막이 (두 곳)
	draw_rect(Rect2(352, 74, 12, 380), Color("4d3f66"))
	draw_rect(Rect2(650, 74, 12, 380), Color("4d3f66"))

	# 병들 (행별 base_y = 선반 위)
	var rows_y: Array = [164.0, 258.0, 352.0, 446.0]
	var bottles := [
		[120, 0, Color("7ef0c0"), 36, 76], [170, 0, Color("ffcf5c"), 34, 66], [222, 0, Color("8f7bf0"), 36, 80],
		[286, 0, Color("bfe9ff"), 34, 68], [700, 0, Color("e08252"), 38, 82], [760, 0, Color("2fa866"), 34, 70],
		[836, 0, Color("e05252"), 38, 84],
		[126, 1, Color("b7a4ff"), 36, 74], [186, 1, Color("ffb3a0"), 34, 64], [402, 1, Color("7ef0c0"), 36, 74],
		[462, 1, Color("ffcf5c"), 34, 78], [530, 1, Color("bfe9ff"), 36, 70], [700, 1, Color("8f7bf0"), 36, 76],
		[766, 1, Color("2fa8c8"), 34, 68],
		[124, 2, Color("e05252"), 34, 70], [180, 2, Color("7ef0c0"), 36, 76], [404, 2, Color("ffcf5c"), 36, 72],
		[466, 2, Color("b7a4ff"), 34, 70], [530, 2, Color("ffb3a0"), 34, 64], [704, 2, Color("7ef0c0"), 36, 74],
		[784, 2, Color("bfe9ff"), 34, 66],
	]
	if acid:
		bottles.append_array([
			[130, 3, Color("8f7bf0"), 34, 66], [196, 3, Color("ffcf5c"), 36, 74], [300, 3, Color("7ef0c0"), 34, 68],
			[420, 3, Color("e08252"), 36, 74], [492, 3, Color("bfe9ff"), 34, 66], [560, 3, Color("b7a4ff"), 36, 72],
			[690, 3, Color("2fa866"), 34, 70], [744, 3, Color("ffcf5c"), 34, 66],
		])
	else:
		bottles.append_array([
			[130, 3, Color("ffcf5c"), 34, 66], [196, 3, Color("7ef0c0"), 36, 74], [300, 3, Color("bfe9ff"), 34, 68],
			[420, 3, Color("b7a4ff"), 36, 74], [500, 3, Color("e08252"), 34, 66], [560, 3, Color("ffcf5c"), 36, 72],
			[690, 3, Color("2fa866"), 34, 70],
		])
	for b in bottles:
		_bottle(float(b[0]), rows_y[int(b[1])], float(b[3]), float(b[4]), b[2], 0.55)

	# 시약 목록표 (클립보드)
	draw_rect(Rect2(188, 174, 128, 172), Color(0.02, 0.02, 0.08, 0.35))
	draw_rect(Rect2(184, 170, 128, 172), Color("e9d7a8"))
	draw_rect(Rect2(184, 170, 128, 172), Color("8a6a1f"), false, 3.0)
	draw_rect(Rect2(216, 162, 64, 20), Color("b0b6d0"))
	draw_rect(Rect2(240, 160, 16, 24), GOLD)
	_text(Vector2(196, 198), "시약 목록", 17, INK)
	draw_line(Vector2(196, 206), Vector2(300, 206), Color(0.3, 0.25, 0.4, 0.5), 2.0)
	for i in range(5):
		var yy: float = 226.0 + float(i) * 20.0
		draw_circle(Vector2(202, yy - 4), 4.0, [Color("e05252"), Color("2fa866"), Color("ffcf5c"), Color("8f7bf0"), Color("3b82f6")][i])
		draw_line(Vector2(212, yy - 4), Vector2(292 - (i % 2) * 20, yy - 4), Color(0.25, 0.22, 0.36, 0.6), 2.4)
	# 지시약 색표 (포스터)
	draw_rect(Rect2(478, 126, 160, 200), Color(0.02, 0.02, 0.08, 0.35))
	draw_rect(Rect2(474, 122, 160, 200), Color("fff4d6"))
	draw_rect(Rect2(474, 122, 160, 200), Color("b07a1f"), false, 3.0)
	_text(Vector2(486, 152), "루비 지시약", 18, INK)
	_text(Vector2(486, 174), "색표", 16, Color("8a6a1f"))
	draw_line(Vector2(486, 182), Vector2(622, 182), Color(0.3, 0.25, 0.4, 0.5), 2.0)
	var dots := [Color("e05252"), Color("8f6fe0"), Color("2fa866")]
	var names := ["산성 · 빨강", "중성 · 보라", "염기성 · 초록"]
	for i in range(3):
		var cy: float = 210.0 + float(i) * 36.0
		draw_circle(Vector2(502, cy), 11.0, dots[i])
		draw_arc(Vector2(502, cy), 11.0, 0.0, TAU, 18, INK, 1.8, true)
		_text(Vector2(522, cy + 5), names[i], 14, INK)
	if acid:
		# 출입 기록 메모 (아래 오른쪽)
		_paper(Rect2(756, 378, 104, 64), Color("fff4d6"), Color("3b82f6"), 2)
	else:
		# 빈 칸 (지시약 자리) — 점선 테두리
		var r := Rect2(760, 298, 92, 52)
		for seg in range(0, 12):
			var a0: float = float(seg) / 12.0
			_dashed_edge(r, a0)
		_bottle(806, 350, 40, 86, Color("e05252"), 0.0)
		_text_center(Vector2(806, 376), "빈 자리", 15, Color(1.0, 0.96, 0.86, 0.75))

func _dashed_edge(r: Rect2, t: float) -> void:
	# 점선 느낌의 반투명 테두리 (단순화: 12조각 짧은 선)
	var c := Color(1.0, 0.85, 0.5, 0.55)
	var per: float = (r.size.x + r.size.y) * 2.0
	var d0: float = t * per
	var d1: float = d0 + per / 24.0
	for seg in [[d0, d1]]:
		var a: Vector2 = _perimeter_point(r, seg[0])
		var b: Vector2 = _perimeter_point(r, seg[1])
		draw_line(a, b, c, 3.0, true)

func _perimeter_point(r: Rect2, d: float) -> Vector2:
	var w: float = r.size.x
	var h: float = r.size.y
	var d2: float = fposmod(d, (w + h) * 2.0)
	if d2 < w:
		return Vector2(r.position.x + d2, r.position.y)
	d2 -= w
	if d2 < h:
		return Vector2(r.end.x, r.position.y + d2)
	d2 -= h
	if d2 < w:
		return Vector2(r.end.x - d2, r.end.y)
	d2 -= w
	return Vector2(r.position.x, r.end.y - d2)

# ---------- 복도 게시판 ----------

func _draw_corridor() -> void:
	_wall(Color("171a3e"), Color("222957"))
	# 바닥 (원근 타일)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 432), Vector2(960, 432), Vector2(960, 540), Vector2(0, 540)]), Color("161a38"))
	draw_line(Vector2(0, 432), Vector2(960, 432), Color(0.95, 0.8, 0.5, 0.4), 3.0)
	for i in range(1, 5):
		var yy: float = 432.0 + float(i * i) * 4.4
		draw_line(Vector2(0, yy), Vector2(960, yy), Color(0.5, 0.55, 0.85, 0.16), 2.0)
	for i in range(-6, 7):
		draw_line(Vector2(480 + i * 46, 432), Vector2(480 + i * 120, 540), Color(0.5, 0.55, 0.85, 0.10), 2.0)
	_lamp(482, 16, 430, 380)
	# 사물함 (왼쪽)
	draw_rect(Rect2(14, 128, 158, 306), Color("2b3568"))
	for r in range(2):
		for c in range(2):
			var lr := Rect2(22 + c * 72, 136 + r * 148, 64, 140)
			draw_rect(lr, Color("3c4a8c"))
			draw_rect(lr, Color("1d2448"), false, 3.0)
			for v in range(3):
				draw_line(Vector2(lr.position.x + 16, lr.position.y + 22 + v * 8), Vector2(lr.end.x - 16, lr.position.y + 22 + v * 8), Color(0.12, 0.15, 0.32, 0.7), 2.4)
			draw_circle(Vector2(lr.position.x + 52, lr.position.y + 76), 4.5, GOLD.darkened(0.2))
	# 교실 문 (오른쪽)
	draw_rect(Rect2(770, 108, 146, 330), Color("3f3660"))
	draw_rect(Rect2(782, 120, 122, 316), Color("56487e"))
	draw_rect(Rect2(782, 120, 122, 316), Color("1d1936"), false, 4.0)
	# 문 유리창 (교실 안 어둠 + 별)
	draw_rect(Rect2(802, 142, 82, 110), Color("0f1433"))
	draw_circle(Vector2(862, 168), 12.0, Color("fff1c4"))
	draw_circle(Vector2(867, 164), 10.0, Color("0f1433"))
	for i in range(5):
		draw_circle(Vector2(812 + i * 14, 196 + (i % 2) * 18), 1.8, Color(1, 0.95, 0.8, 0.8))
	draw_rect(Rect2(802, 142, 82, 110), Color("8c7fa8"), false, 4.0)
	draw_circle(Vector2(878, 300), 6.0, GOLD)
	# 문 위 표찰
	draw_rect(Rect2(806, 86, 74, 22), Color("fff4d6"))
	_text_center(Vector2(843, 103), "과학실", 15, INK)
	# 게시판
	var board := Rect2(196, 112, 532, 268)
	draw_rect(Rect2(board.position + Vector2(6, 8), board.size), Color(0.02, 0.02, 0.08, 0.4))
	draw_rect(board, Color("d9b26a"))
	draw_rect(Rect2(board.position + Vector2(12, 12), board.size - Vector2(24, 24)), Color("7a5a50"))
	# 코르크 질감 점
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in range(60):
		var p := Vector2(board.position.x + 20 + rng.randf() * (board.size.x - 40), board.position.y + 20 + rng.randf() * (board.size.y - 40))
		draw_circle(p, rng.randf_range(1.0, 2.2), Color(0.45, 0.32, 0.28, 0.5))
	# 축제 포스터 (가운데 위)
	draw_rect(Rect2(430, 140, 136, 96), Color("ffe9b8"))
	draw_rect(Rect2(430, 140, 136, 96), Color("8a6a1f"), false, 2.5)
	_text_center(Vector2(498, 172), "과학 축제", 22, Color("8f2f3c"))
	_text_center(Vector2(498, 198), "내일 개막!", 15, INK)
	for i in range(5):
		var px: float = 448.0 + float(i) * 25.0
		draw_circle(Vector2(px, 220), 5.0, [Color("e05252"), Color("ffcf5c"), Color("2fa866"), Color("3b82f6"), Color("8f7bf0")][i])
	draw_circle(Vector2(498, 146), 5.0, Color("e05252"))
	# 도우미 명단 (왼쪽, hotspot h_roster (312,252))
	draw_rect(Rect2(238, 170, 150, 166), Color(0.02, 0.02, 0.08, 0.35))
	draw_rect(Rect2(234, 166, 150, 166), Color("fff4d6"))
	draw_rect(Rect2(234, 166, 150, 166), Color("3b82f6"), false, 3.0)
	_text(Vector2(248, 194), "과학 도우미", 18, INK)
	draw_line(Vector2(248, 202), Vector2(370, 202), Color(0.3, 0.25, 0.4, 0.5), 2.0)
	var row_cols := [Color("3b82f6"), Color("e05252"), Color("2fa866")]
	for i in range(3):
		var yy: float = 226.0 + float(i) * 34.0
		draw_circle(Vector2(260, yy), 10.0, row_cols[i])
		draw_line(Vector2(278, yy - 4), Vector2(362, yy - 4), Color(0.25, 0.22, 0.36, 0.65), 2.6)
		draw_line(Vector2(278, yy + 5), Vector2(334, yy + 5), Color(0.25, 0.22, 0.36, 0.35), 2.0)
	draw_circle(Vector2(309, 171), 5.0, Color("e05252"))
	# 출입 기록 메모 (오른쪽, hotspot h_cctv (640,262))
	draw_rect(Rect2(576, 200, 130, 128), Color(0.02, 0.02, 0.08, 0.35))
	draw_rect(Rect2(572, 196, 130, 128), Color("f3e6c4"))
	draw_rect(Rect2(572, 196, 130, 128), Color("6a567e"), false, 2.5)
	_text(Vector2(584, 220), "출입 기록", 16, INK)
	for i in range(3):
		draw_line(Vector2(584, 238 + i * 18), Vector2(686 - (i % 2) * 18, 238 + i * 18), Color(0.28, 0.25, 0.4, 0.55), 2.2)
	draw_arc(Vector2(664, 296), 17.0, 0.0, TAU, 22, Color(0.88, 0.32, 0.32, 0.8), 3.0, true)
	_text(Vector2(648, 302), "17:20", 13, Color(0.7, 0.2, 0.2))
	draw_circle(Vector2(637, 201), 5.0, Color("2fa866"))
	# 바닥 안내 화살표 / 작은 화분
	draw_rect(Rect2(690, 396, 50, 36), Color("5a4560"))
	draw_colored_polygon(PackedVector2Array([Vector2(700, 396), Vector2(696, 356), Vector2(712, 376), Vector2(720, 344), Vector2(730, 374), Vector2(742, 354), Vector2(734, 396)]), Color("2fa866"))
	draw_colored_polygon(PackedVector2Array([Vector2(740, 470), Vector2(850, 470), Vector2(862, 500), Vector2(728, 500)]), Color("2a3160"))

func _ellipse_pts(c: Vector2, rx: float, ry: float, count: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(count):
		var a: float = float(i) / float(count) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
