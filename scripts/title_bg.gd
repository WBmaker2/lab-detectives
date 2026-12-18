class_name TitleBackdrop
extends Control
## 타이틀 배경 — 밤의 과학실 파노라마 (코드 벡터, 1280×720 논리 좌표를 화면 크기에 맞춰 그림)
## 창밖 별·달, 실험대 위 루비 지시약 플라스크와 초록 비커, 은은한 반짝임. 움직임 줄이기면 정지.

var _t: float = 0.0
var _stars: Array = []
var _sparks: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	set_process(not SettingsData.reduced_motion)
	if not SettingsData.changed.is_connected(_on_settings_changed):
		SettingsData.changed.connect(_on_settings_changed)
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)
	queue_redraw()

func _on_settings_changed() -> void:
	set_process(not SettingsData.reduced_motion)
	queue_redraw()

func _build() -> void:
	_stars.clear()
	_sparks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1218
	for i in range(110):
		_stars.append({
			"x": rng.randf(), "y": rng.randf_range(0.0, 0.72), "r": rng.randf_range(0.8, 2.6),
			"phase": rng.randf_range(0.0, TAU), "speed": rng.randf_range(0.5, 1.8), "kind": i % 5, "big": i % 13 == 0,
		})
	for i in range(16):
		_sparks.append({
			"x": rng.randf_range(0.62, 0.94), "y": rng.randf_range(0.36, 0.8),
			"phase": rng.randf_range(0.0, TAU), "speed": rng.randf_range(0.8, 1.8), "size": rng.randf_range(4.0, 9.0),
			"color": [Color("ffcf5c"), Color("7ef0c0"), Color("ffe08a"), Color("bfe9ff")][i % 4],
		})

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 32.0 or h < 32.0:
		return
	var sc: float = maxf(w / 1280.0, h / 720.0)
	var off := Vector2((w - 1280.0 * sc) * 0.5, (h - 720.0 * sc) * 0.5)
	draw_set_transform(off, 0.0, Vector2(sc, sc))
	var motion_on: bool = not SettingsData.reduced_motion

	# 1) 밤하늘 그라데이션
	for i in range(16):
		var y0: float = 720.0 * float(i) / 16.0
		var c: Color = Color("0c0f28").lerp(Color("1d2452"), float(i) / 15.0)
		draw_rect(Rect2(0, y0, 1280, 46), c)
	# 2) 큰 창 (중앙 오른쪽)
	var win := Rect2(560, 54, 640, 400)
	draw_rect(win.grow(16), Color("2e2a4e"))
	draw_rect(win.grow(8), Color("8c7fa8"))
	draw_rect(win, Color("101538"))
	# 별
	for s in _stars:
		var sx: float = win.position.x + float(s["x"]) * win.size.x
		var sy: float = win.position.y + float(s["y"]) * win.size.y
		var tw: float = 0.7
		if motion_on:
			tw = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * float(s["speed"]) + float(s["phase"])))
		var col: Color = Color("fff4d6")
		match int(s["kind"]):
			1: col = Color("ffe3a3")
			2: col = Color("bfe9ff")
			3: col = Color("7ef0c0")
			4: col = Color("d7c8ff")
		col.a = 0.3 + 0.65 * tw
		var sr: float = float(s["r"]) * 1.25
		draw_circle(Vector2(sx, sy), sr, col)
		if bool(s["big"]):
			var arm: float = sr * 4.0
			var c2 := Color(col.r, col.g, col.b, col.a * 0.5)
			draw_line(Vector2(sx - arm, sy), Vector2(sx + arm, sy), c2, 1.6, true)
			draw_line(Vector2(sx, sy - arm), Vector2(sx, sy + arm), c2, 1.6, true)
	# 달
	var moon := Vector2(1010, 160)
	draw_circle(moon, 96.0, Color(1.0, 0.81, 0.36, 0.07))
	draw_circle(moon, 62.0, Color(1.0, 0.81, 0.36, 0.08))
	draw_circle(moon, 42.0, Color("fff1c4"))
	draw_circle(moon + Vector2(18, -10), 36.0, Color("101538"))
	# 창살
	draw_line(Vector2(880, 54), Vector2(880, 454), Color("2e2a4e"), 12.0)
	draw_line(Vector2(560, 250), Vector2(1200, 250), Color("2e2a4e"), 10.0)
	# 커튼
	draw_colored_polygon(PackedVector2Array([Vector2(532, 44), Vector2(600, 44), Vector2(574, 300), Vector2(548, 462), Vector2(520, 462)]), Color("5a3f6b"))
	draw_colored_polygon(PackedVector2Array([Vector2(1218, 44), Vector2(1160, 44), Vector2(1184, 300), Vector2(1206, 462), Vector2(1234, 462)]), Color("5a3f6b"))
	# 3) 왼쪽 벽 선반과 시약병 실루엣
	draw_rect(Rect2(60, 250, 380, 16), Color("3a2f56"))
	for i in range(5):
		var bx: float = 94.0 + float(i) * 72.0
		var cols := [Color("7ef0c0"), Color("b7a4ff"), Color("ffcf5c"), Color("e05252"), Color("3b82f6")]
		var bh: float = [92.0, 74.0, 104.0, 84.0, 96.0][i]
		draw_rect(Rect2(bx - 22, 250 - bh, 44, bh), Color(0.85, 0.9, 1.0, 0.12))
		draw_rect(Rect2(bx - 17, 250 - bh * 0.55, 34, bh * 0.55 - 4), Color(cols[i].r, cols[i].g, cols[i].b, 0.65))
		draw_rect(Rect2(bx - 10, 250 - bh - 14, 20, 14), Color(0.85, 0.9, 1.0, 0.22))
	# 4) 실험대 (아래 전체)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 560), Vector2(1280, 560), Vector2(1280, 604), Vector2(0, 604)]), Color("c9b48a"))
	draw_line(Vector2(0, 560), Vector2(1280, 560), Color("f0e0bd"), 6.0)
	draw_rect(Rect2(0, 604, 1280, 116), Color("1c2246"))
	for i in range(4):
		draw_rect(Rect2(40 + i * 320, 628, 264, 70), Color("161b3a"))
		draw_rect(Rect2(40 + i * 320, 628, 264, 70), Color("2f3764"), false, 2.0)
	# 5) 중앙 히어로: 루비 지시약 플라스크 (큰 원뿔 플라스크)
	var flask_c := Vector2(820, 520)
	var glow_pulse: float = 0.5 + 0.5 * sin(_t * 1.4) if motion_on else 0.7
	draw_circle(Vector2(flask_c.x, 470), 170.0, Color(0.88, 0.32, 0.32, 0.05 + 0.035 * glow_pulse))
	draw_circle(Vector2(flask_c.x, 470), 118.0, Color(0.88, 0.32, 0.32, 0.08 + 0.04 * glow_pulse))
	# 플라스크 목
	draw_rect(Rect2(flask_c.x - 22, 320, 44, 76), Color(0.86, 0.92, 1.0, 0.22))
	draw_rect(Rect2(flask_c.x - 30, 314, 60, 12), Color("d6d9ef"))
	# 플라스크 몸통 (둥근 삼각)
	var body := PackedVector2Array([
		Vector2(flask_c.x - 22, 392), Vector2(flask_c.x + 22, 392),
		Vector2(flask_c.x + 38, 430), Vector2(flask_c.x + 112, 536),
		Vector2(flask_c.x + 92, 566), Vector2(flask_c.x - 92, 566),
		Vector2(flask_c.x - 112, 536), Vector2(flask_c.x - 38, 430),
	])
	draw_colored_polygon(body, Color(0.86, 0.92, 1.0, 0.16))
	# 루비 액체 (아래 58% 클리핑 느낌으로 다각형)
	var liq := PackedVector2Array([
		Vector2(flask_c.x - 66, 474), Vector2(flask_c.x + 66, 474),
		Vector2(flask_c.x + 110, 534), Vector2(flask_c.x + 92, 562), Vector2(flask_c.x - 92, 562),
		Vector2(flask_c.x - 110, 534),
	])
	draw_colored_polygon(liq, Color(0.88, 0.32, 0.32, 0.92))
	draw_line(Vector2(flask_c.x - 64, 474), Vector2(flask_c.x + 64, 474), Color("ff9d9d"), 5.0, true)
	# 거품
	for i in range(5):
		var by: float = 548.0 - float(i % 3) * 16.0 + (sin(_t * 2.0 + i) * 3.0 if motion_on else 0.0)
		draw_circle(Vector2(flask_c.x - 44 + i * 22, by), 5.0 + (i % 2) * 2.0, Color(1.0, 0.72, 0.72, 0.55))
	draw_polyline(body, Color("d6d9ef"), 5.0, true)
	draw_line(Vector2(flask_c.x - 98, 520), Vector2(flask_c.x - 78, 488), Color(1, 1, 1, 0.32), 6.0, true)
	# 6) 초록 비커 (왼쪽)
	var beaker_x := 470.0
	draw_rect(Rect2(beaker_x - 64, 452, 128, 110), Color(0.86, 0.93, 1.0, 0.14))
	draw_rect(Rect2(beaker_x - 58, 492, 116, 66), Color(0.49, 0.9, 0.72, 0.85))
	draw_line(Vector2(beaker_x - 72, 452), Vector2(beaker_x + 72, 452), Color("d6d9ef"), 7.0, true)
	draw_polyline(PackedVector2Array([Vector2(beaker_x - 64, 452), Vector2(beaker_x - 64, 556), Vector2(beaker_x - 54, 562), Vector2(beaker_x + 54, 562), Vector2(beaker_x + 64, 556), Vector2(beaker_x + 64, 452)]), Color("d6d9ef"), 4.5, true)
	for i in range(3):
		draw_line(Vector2(beaker_x + 44, 474 + i * 24), Vector2(beaker_x + 62, 474 + i * 24), Color(1, 1, 1, 0.5), 3.0)
	# 거품
	for i in range(4):
		var bx2: float = beaker_x - 34 + i * 20
		var by2: float = 492.0 - (abs(sin(_t * 1.8 + i * 1.3)) * 10.0 if motion_on else 0.0)
		draw_circle(Vector2(bx2, by2), 5.0, Color(0.78, 1.0, 0.9, 0.75))
	# 7) 작은 소품: 흰 가루 접시와 비커 A·B
	draw_colored_polygon(_ellipse(Vector2(250, 590), 74, 18), Color(0.86, 0.93, 1.0, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(196, 588), Vector2(216, 566), Vector2(250, 552), Vector2(284, 564), Vector2(304, 588)]), Color("fffaf0"))
	for i in range(2):
		var bxx: float = 330.0 + i * 70.0
		draw_rect(Rect2(bxx - 26, 514, 52, 74), Color(0.86, 0.93, 1.0, 0.16))
		draw_rect(Rect2(bxx - 21, 548, 42, 36), Color(0.75, 0.91, 1.0, 0.75))
		draw_polyline(PackedVector2Array([Vector2(bxx - 26, 514), Vector2(bxx - 26, 584), Vector2(bxx + 26, 584), Vector2(bxx + 26, 514)]), Color("d6d9ef"), 3.5, true)
		draw_line(Vector2(bxx - 30, 514), Vector2(bxx + 30, 514), Color("d6d9ef"), 4.5, true)
	# 8) 반짝임 (플라스크 주변)
	for s in _sparks:
		var px: float = float(s["x"]) * 1280.0
		var py: float = float(s["y"]) * 720.0
		var tw2: float = 0.5 + 0.5 * sin(_t * float(s["speed"]) + float(s["phase"])) if motion_on else 0.7
		var col2: Color = s["color"]
		var sz: float = float(s["size"]) * (0.6 + 0.6 * tw2)
		col2.a = 0.25 + 0.6 * tw2
		draw_line(Vector2(px - sz, py), Vector2(px + sz, py), col2, 2.6, true)
		draw_line(Vector2(px, py - sz), Vector2(px, py + sz), col2, 2.6, true)
		draw_circle(Vector2(px, py), sz * 0.28, col2)
	# 9) 가장자리 비네트 (위·좌우 어둡게)
	for i in range(8):
		var a: float = 0.05
		draw_rect(Rect2(0, float(i) * 10.0, 1280, 10), Color(0.04, 0.05, 0.12, a * (8 - i)))
		draw_rect(Rect2(float(i) * 16.0, 0, 16, 720), Color(0.04, 0.05, 0.12, a * (8 - i) * 0.8))
		draw_rect(Rect2(1280 - float(i + 1) * 16.0, 0, 16, 720), Color(0.04, 0.05, 0.12, a * (8 - i) * 0.8))
	# 10) 왼쪽 제목 가독성을 위한 부드러운 어두운 판
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(620, 0), Vector2(520, 720), Vector2(0, 720)]), Color(0.04, 0.05, 0.12, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _ellipse(c: Vector2, rx: float, ry: float, count: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(count):
		var a: float = float(i) / float(count) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
