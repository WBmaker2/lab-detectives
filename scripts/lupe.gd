class_name Lupe
extends Control
## 실험실 도우미 로봇 루페 — 돋보기 렌즈 얼굴의 작은 둥근 로봇 (코드 벡터)
## 상태: idle(둥둥) · think(렌즈 링 회전) · idea(안테나 전구 번쩍) · cheer(점프) · worry(찡그림·식은땀)

const COL_BODY := Color("f7f1e1")
const COL_BODY_SHADE := Color("d8cfb8")
const COL_INK := Color("2a2340")
const COL_GOLD := Color("ffcf5c")
const COL_MINT := Color("7ef0c0")
const COL_LENS := Color("1b2342")
const COL_LENS_GLOW := Color("4f6bd6")
const COL_RUBY := Color("e05252")
const COL_SWEAT := Color("9fdcff")

var base_state: String = "idle"
var mood: String = "idle"
var _react_left: float = 0.0
var _t: float = 0.0
var _jump: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(110, 110)
	if size.x < 40.0:
		size = Vector2(110, 110)
	set_process(true)
	queue_redraw()
	if not SettingsData.changed.is_connected(_on_settings_changed):
		SettingsData.changed.connect(_on_settings_changed)

func _on_settings_changed() -> void:
	queue_redraw()

func set_mood(state: String) -> void:
	mood = state
	_react_left = 0.0
	queue_redraw()

func set_base_state(state: String) -> void:
	base_state = state
	if _react_left <= 0.0:
		mood = state
	queue_redraw()

## 잠깐 반응했다가 base_state로 돌아간다.
func react(state: String, duration: float = 1.0) -> void:
	mood = state
	_react_left = duration
	if state == "cheer":
		_jump = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if _react_left > 0.0:
		_react_left -= delta
		if _react_left <= 0.0:
			mood = base_state
	_jump = maxf(0.0, _jump - delta * 2.4)
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 8.0 or h < 8.0:
		return
	var s: float = minf(w, h) / 120.0
	var motion_on: bool = not SettingsData.reduced_motion
	var bob: float = sin(_t * TAU / 1.7) * 3.5 if motion_on else 0.0
	var jump_off: float = -sin(_jump * PI) * 14.0 if motion_on else 0.0
	var tilt: float = 0.0
	if mood == "think":
		tilt = -0.07 * sin(_t * 2.2) if motion_on else -0.05
	elif mood == "worry":
		tilt = 0.06
	elif mood == "cheer":
		tilt = 0.05 * sin(_t * 9.0) if motion_on else 0.0
	var c := Vector2(w * 0.5, h * 0.52 + bob + jump_off)
	# 그림자 (바닥)
	var shadow_scale: float = 1.0 - clampf(-jump_off / 30.0, 0.0, 0.35)
	draw_circle(Vector2(w * 0.5, h * 0.93), 30.0 * s * shadow_scale, Color(0.03, 0.04, 0.12, 0.32))
	draw_set_transform(c, tilt, Vector2(s, s))
	# 추진 빛 (아래)
	var hover: float = 0.35 + 0.2 * sin(_t * 4.0) if motion_on else 0.45
	draw_circle(Vector2(0, 40), 17.0, Color(0.49, 0.94, 0.75, 0.16 * hover))
	draw_circle(Vector2(0, 35), 10.0, Color(0.49, 0.94, 0.75, 0.35 * hover))
	# 몸통 (둥근 알 모양)
	var body_pts := _ellipse(Vector2(0, 4), 36.0, 35.0, 36)
	draw_colored_polygon(body_pts, COL_BODY)
	# 아래쪽 음영
	draw_arc(Vector2(0, 3), 33.5, 0.15, 1.45, 20, COL_BODY_SHADE, 4.0, true)
	draw_arc(Vector2(0, 4), 36.0, 0.0, TAU, 44, COL_INK, 3.2, true)
	# 옆 귀 볼트
	for sx in [-1.0, 1.0]:
		draw_circle(Vector2(37.0 * sx, 2.0), 7.0, COL_BODY)
		draw_arc(Vector2(37.0 * sx, 2.0), 7.0, 0.0, TAU, 16, COL_INK, 2.6, true)
		draw_circle(Vector2(37.0 * sx, 2.0), 2.6, COL_MINT)
	# 안테나
	draw_line(Vector2(0, -30), Vector2(3, -42), COL_INK, 3.0, true)
	var bulb_col: Color = COL_GOLD
	if mood == "idea":
		var pulse: float = 0.5 + 0.5 * sin(_t * 9.0) if motion_on else 1.0
		draw_circle(Vector2(4, -47), 13.0, Color(1.0, 0.81, 0.36, 0.22 + 0.22 * pulse))
		bulb_col = Color("fff2b8")
	elif mood == "cheer":
		bulb_col = COL_MINT
	draw_circle(Vector2(4, -45), 5.5, bulb_col)
	draw_arc(Vector2(4, -45), 5.5, 0.0, TAU, 14, COL_INK, 2.2, true)
	if mood == "idea":
		# 반짝이 광선
		for i in range(6):
			var a: float = float(i) / 6.0 * TAU + _t * 1.5
			var p1 := Vector2(4, -47) + Vector2(cos(a), sin(a)) * 11.0
			var p2 := Vector2(4, -47) + Vector2(cos(a), sin(a)) * 16.0
			draw_line(p1, p2, COL_GOLD, 2.2, true)
	# 얼굴 렌즈 (돋보기)
	var lens_c := Vector2(0, -3)
	# 렌즈 테두리(금색 링)
	draw_circle(lens_c, 31.0, COL_GOLD)
	draw_arc(lens_c, 31.0, 0.0, TAU, 44, COL_INK, 3.0, true)
	# 렌즈 유리
	draw_circle(lens_c, 24.0, COL_LENS)
	draw_circle(lens_c + Vector2(0, 1.5), 21.0, COL_LENS_GLOW.lerp(COL_LENS, 0.55))
	# 렌즈 하이라이트
	draw_arc(lens_c, 17.0, -2.55, -1.55, 14, Color(1, 1, 1, 0.34), 3.0, true)
	draw_circle(lens_c + Vector2(-11, -12), 2.4, Color(1, 1, 1, 0.55))
	# think: 둘레를 도는 호
	if mood == "think":
		var a0: float = _t * 3.4 if motion_on else 0.4
		draw_arc(lens_c, 27.5, a0, a0 + 1.15, 16, Color(0.49, 0.94, 0.75, 0.95), 3.0, true)
		draw_arc(lens_c, 27.5, a0 + PI, a0 + PI + 0.55, 10, Color(1.0, 0.81, 0.36, 0.9), 3.0, true)
	# 눈동자 표정
	var eye_l := lens_c + Vector2(-9.0, -2.0)
	var eye_r := lens_c + Vector2(9.0, -2.0)
	match mood:
		"cheer":
			# 웃는 눈 (위로 볼록 아치)
			draw_arc(eye_l + Vector2(0, 3), 5.2, PI + 0.35, TAU - 0.35, 10, Color("fff4d6"), 3.0, true)
			draw_arc(eye_r + Vector2(0, 3), 5.2, PI + 0.35, TAU - 0.35, 10, Color("fff4d6"), 3.0, true)
			draw_arc(lens_c + Vector2(0, 8), 5.5, 0.25, PI - 0.25, 12, Color("fff4d6"), 2.8, true)
		"worry":
			# 찡그린 눈썹 + 작은 눈
			draw_line(eye_l + Vector2(-6, -7), eye_l + Vector2(4, -4), Color("fff4d6"), 2.6, true)
			draw_line(eye_r + Vector2(6, -7), eye_r + Vector2(-4, -4), Color("fff4d6"), 2.6, true)
			draw_circle(eye_l + Vector2(0, 1), 3.6, Color("fff4d6"))
			draw_circle(eye_r + Vector2(0, 1), 3.6, Color("fff4d6"))
			draw_arc(lens_c + Vector2(0, 12), 4.5, PI + 0.4, TAU - 0.4, 10, Color("fff4d6"), 2.6, true)
			# 식은땀
			var sweat_c := Vector2(34, -18)
			draw_circle(sweat_c, 4.2, COL_SWEAT)
			draw_colored_polygon(PackedVector2Array([sweat_c + Vector2(-3.2, -2), sweat_c + Vector2(0, -10), sweat_c + Vector2(3.2, -2)]), COL_SWEAT)
		"idea":
			draw_circle(eye_l, 5.4, Color("fff4d6"))
			draw_circle(eye_r, 5.4, Color("fff4d6"))
			draw_circle(eye_l + Vector2(1.2, -1.2), 2.0, COL_INK)
			draw_circle(eye_r + Vector2(1.2, -1.2), 2.0, COL_INK)
			draw_arc(lens_c + Vector2(0, 8), 5.8, 0.2, PI - 0.2, 12, Color("fff4d6"), 2.8, true)
		"think":
			var look := Vector2(2.5, -3.0)
			draw_circle(eye_l + look, 4.2, Color("fff4d6"))
			draw_circle(eye_r + look, 4.2, Color("fff4d6"))
			draw_circle(eye_l + look + Vector2(1.0, -0.4), 1.9, COL_INK)
			draw_circle(eye_r + look + Vector2(1.0, -0.4), 1.9, COL_INK)
			draw_line(lens_c + Vector2(-3, 10), lens_c + Vector2(4, 9), Color("fff4d6"), 2.6, true)
		_:
			draw_circle(eye_l, 4.8, Color("fff4d6"))
			draw_circle(eye_r, 4.8, Color("fff4d6"))
			draw_circle(eye_l + Vector2(1.3, -1.0), 2.0, COL_INK)
			draw_circle(eye_r + Vector2(1.3, -1.0), 2.0, COL_INK)
			draw_arc(lens_c + Vector2(0, 8), 5.0, 0.35, PI - 0.35, 10, Color("fff4d6"), 2.6, true)
	# 배 패널 (작은 표시등)
	draw_rect(Rect2(-13, 36, 26, 6), Color(0.09, 0.11, 0.24, 0.25))
	draw_circle(Vector2(-7, 39), 2.2, COL_MINT)
	draw_circle(Vector2(0, 39), 2.2, COL_GOLD)
	draw_circle(Vector2(7, 39), 2.2, COL_RUBY if mood == "worry" else Color(0.6, 0.63, 0.78))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _ellipse(c: Vector2, rx: float, ry: float, count: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(count):
		var a: float = float(i) / float(count) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
