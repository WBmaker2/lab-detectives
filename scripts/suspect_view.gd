class_name SuspectView
extends Control
## 과학 도우미 3인(민준·서연·도윤) 코드 벡터 흉상
## 표정: calm(침착) · surprised(놀람) · smile(웃음). 심문 중 말할 때 살짝 밝아진다.

const SUSPECTS := {
	"minjun": {
		"skin": Color("f1c9a5"), "skin_shade": Color("d9a987"), "hair": Color("2b2a3a"),
		"shirt": Color("f3ead2"), "apron": Color("2f7f8c"), "accent": Color("ffcf5c"),
	},
	"seoyeon": {
		"skin": Color("f7d4ba"), "skin_shade": Color("e0b294"), "hair": Color("4a2f2e"),
		"shirt": Color("fbf1de"), "apron": Color("b84a5a"), "accent": Color("ffcf5c"),
	},
	"doyoon": {
		"skin": Color("e8ba90"), "skin_shade": Color("cf9c72"), "hair": Color("1f2238"),
		"shirt": Color("2f3558"), "apron": Color("3d7a5c"), "accent": Color("7ef0c0"),
	},
}

const COL_INK := Color("2a2340")
const COL_GOLD := Color("ffcf5c")
const COL_MINT := Color("7ef0c0")
const COL_WHITE := Color("fffaf0")

var suspect_id: String = "minjun"
var mood: String = "calm"
var speaking: bool = false
var _t: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(180, 210)
	set_process(true)
	queue_redraw()

func set_suspect(id: String, new_mood: String = "calm") -> void:
	if SUSPECTS.has(id):
		suspect_id = id
	mood = new_mood
	queue_redraw()

func set_mood(new_mood: String) -> void:
	mood = new_mood
	queue_redraw()

func set_speaking(value: bool) -> void:
	speaking = value
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if speaking or not SettingsData.reduced_motion:
		queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 16.0 or h < 16.0:
		return
	var data: Dictionary = SUSPECTS.get(suspect_id, SUSPECTS["minjun"])
	var s: float = minf(w / 200.0, h / 230.0)
	var bob: float = 0.0
	if not SettingsData.reduced_motion:
		bob = sin(_t * 1.6 + float(suspect_id.length())) * 1.6
		if speaking:
			bob += sin(_t * 9.0) * 1.2
	var origin := Vector2((w - 200.0 * s) * 0.5, (h - 230.0 * s) * 0.5 + bob * s)
	draw_set_transform(origin, 0.0, Vector2(s, s))
	var skin: Color = data["skin"]
	var skin_shade: Color = data["skin_shade"]
	var hair: Color = data["hair"]
	var shirt: Color = data["shirt"]
	var apron: Color = data["apron"]
	var accent: Color = data["accent"]

	# 뒤 조명 (부드러운 원)
	var glow: float = 0.5 + 0.5 * sin(_t * 1.3) if not SettingsData.reduced_motion else 0.7
	draw_circle(Vector2(100, 104), 92.0, Color(0.49, 0.94, 0.75, 0.055 + 0.02 * glow))
	draw_circle(Vector2(100, 104), 76.0, Color(1.0, 0.81, 0.36, 0.05 + 0.02 * glow))

	# 뒷머리 (서연 bob)
	if suspect_id == "seoyeon":
		draw_colored_polygon(_ellipse(Vector2(100, 116), 58.0, 62.0, 30), hair)
		draw_rect(Rect2(44, 120, 112, 58), hair)
		draw_colored_polygon(_ellipse(Vector2(100, 176), 56.0, 20.0, 24), hair)

	# 어깨·상의
	var torso := PackedVector2Array([
		Vector2(26, 232), Vector2(36, 198), Vector2(58, 178), Vector2(84, 170),
		Vector2(116, 170), Vector2(142, 178), Vector2(164, 198), Vector2(174, 232),
	])
	draw_colored_polygon(torso, shirt)
	draw_polyline(torso, COL_INK, 2.6, true)
	# 목
	draw_rect(Rect2(87, 148, 26, 34), skin_shade)
	draw_rect(Rect2(87, 146, 26, 22), skin_shade.lerp(skin, 0.4))
	# 앞치마 (가슴 부분)
	var bib := PackedVector2Array([
		Vector2(70, 190), Vector2(78, 182), Vector2(122, 182), Vector2(130, 190),
		Vector2(136, 232), Vector2(64, 232),
	])
	draw_colored_polygon(bib, apron)
	draw_polyline(PackedVector2Array([bib[0], bib[1], bib[2], bib[3], bib[4]]), COL_INK, 2.4, true)
	# 멜빵 끈
	draw_line(Vector2(74, 190), Vector2(64, 176), apron, 5.0, true)
	draw_line(Vector2(126, 190), Vector2(136, 176), apron, 5.0, true)
	# 앞치마 주머니 + 펜
	draw_rect(Rect2(84, 204, 32, 18), apron.darkened(0.16))
	draw_rect(Rect2(84, 204, 32, 18), COL_INK, false, 1.8)
	draw_line(Vector2(108, 202), Vector2(110, 192), accent, 3.0, true)
	# 깃 (V 넥)
	draw_polyline(PackedVector2Array([Vector2(84, 170), Vector2(100, 190), Vector2(116, 170)]), COL_INK, 2.4, true)

	# 뒤통수 머리 (민준·도윤)
	if suspect_id != "seoyeon":
		draw_colored_polygon(_ellipse(Vector2(100, 96), 48.0, 52.0, 28), hair)

	# 귀
	draw_circle(Vector2(53, 110), 8.5, skin)
	draw_circle(Vector2(147, 110), 8.5, skin)
	draw_arc(Vector2(53, 110), 8.5, 0.0, TAU, 16, COL_INK, 2.2, true)
	draw_arc(Vector2(147, 110), 8.5, 0.0, TAU, 16, COL_INK, 2.2, true)

	# 얼굴 (계란형)
	var head := _ellipse(Vector2(100, 106), 45.0, 50.0, 32)
	draw_colored_polygon(head, skin)
	draw_polyline(_ellipse_closed(head), COL_INK, 2.6, true)
	# 턱 그늘
	draw_arc(Vector2(100, 108), 42.0, 0.55, 2.5, 20, Color(skin_shade.r, skin_shade.g, skin_shade.b, 0.55), 3.0, true)

	# 앞머리
	match suspect_id:
		"minjun":
			# 단정한 짧은 머리 + 옆 가르마
			var fringe := PackedVector2Array([
				Vector2(55, 100), Vector2(58, 70), Vector2(78, 54), Vector2(104, 50),
				Vector2(128, 58), Vector2(144, 80), Vector2(146, 102), Vector2(132, 82),
				Vector2(112, 76), Vector2(96, 84), Vector2(80, 76), Vector2(64, 86),
			])
			draw_colored_polygon(fringe, hair)
			draw_polyline(PackedVector2Array([fringe[0], fringe[1], fringe[2], fringe[3], fringe[4], fringe[5], fringe[6]]), COL_INK, 2.4, true)
			draw_line(Vector2(100, 54), Vector2(110, 76), hair.lightened(0.16), 2.2, true)
		"seoyeon":
			# 단발 앞머리 (둥근 프린지) + 머리핀
			draw_colored_polygon(_ellipse(Vector2(100, 82), 48.0, 34.0, 28), hair)
			var bang := PackedVector2Array([
				Vector2(56, 106), Vector2(60, 78), Vector2(80, 60), Vector2(104, 58),
				Vector2(126, 66), Vector2(142, 84), Vector2(145, 106), Vector2(132, 88),
				Vector2(128, 98), Vector2(116, 84), Vector2(108, 98), Vector2(98, 84),
				Vector2(86, 98), Vector2(78, 86), Vector2(66, 98),
			])
			draw_colored_polygon(bang, hair)
			draw_polyline(PackedVector2Array([bang[0], bang[1], bang[2], bang[3], bang[4], bang[5], bang[6]]), COL_INK, 2.4, true)
			# 머리핀 (금색 별)
			_draw_star(Vector2(136, 76), 9.0, accent)
			draw_arc(Vector2(136, 76), 9.0, 0.0, TAU, 5, COL_INK, 1.6, true)
		"doyoon":
			# 헝클어진 머리 + 삐친 머리카락
			var messy := PackedVector2Array([
				Vector2(55, 102), Vector2(56, 74), Vector2(68, 56), Vector2(64, 40),
				Vector2(82, 50), Vector2(94, 40), Vector2(102, 54), Vector2(118, 42),
				Vector2(120, 58), Vector2(138, 52), Vector2(134, 72), Vector2(146, 86),
				Vector2(144, 102), Vector2(130, 82), Vector2(112, 78), Vector2(94, 84),
				Vector2(76, 78), Vector2(62, 86),
			])
			draw_colored_polygon(messy, hair)
			draw_polyline(PackedVector2Array([messy[0], messy[1], messy[2], messy[3], messy[4], messy[5], messy[6], messy[7], messy[8], messy[9], messy[10], messy[11]]), COL_INK, 2.4, true)
			# 헤드폰 (목에 걸침)
			draw_arc(Vector2(100, 176), 40.0, 0.25, PI - 0.25, 20, Color("3c4a8c"), 7.0, true)
			for cx in [62.0, 138.0]:
				draw_circle(Vector2(cx, 178), 12.0, Color("3c4a8c"))
				draw_arc(Vector2(cx, 178), 12.0, 0.0, TAU, 20, COL_INK, 2.4, true)
				draw_circle(Vector2(cx, 178), 5.0, accent)

	# 볼터치
	draw_circle(Vector2(70, 128), 8.0, Color(1.0, 0.55, 0.55, 0.22))
	draw_circle(Vector2(130, 128), 8.0, Color(1.0, 0.55, 0.55, 0.22))

	# 눈·눈썹·입 (표정)
	var eye_l := Vector2(80, 108)
	var eye_r := Vector2(120, 108)
	match mood:
		"surprised":
			draw_circle(eye_l, 9.5, COL_WHITE)
			draw_circle(eye_r, 9.5, COL_WHITE)
			draw_arc(eye_l, 9.5, 0.0, TAU, 18, COL_INK, 2.4, true)
			draw_arc(eye_r, 9.5, 0.0, TAU, 18, COL_INK, 2.4, true)
			draw_circle(eye_l, 3.6, COL_INK)
			draw_circle(eye_r, 3.6, COL_INK)
			draw_line(Vector2(67, 90), Vector2(88, 84), COL_INK, 2.8, true)
			draw_line(Vector2(133, 90), Vector2(112, 84), COL_INK, 2.8, true)
			draw_colored_polygon(_ellipse(Vector2(100, 137), 7.0, 9.0, 16), Color("5b2b33"))
			draw_polyline(_ellipse_closed(_ellipse(Vector2(100, 137), 7.0, 9.0, 16)), COL_INK, 2.2, true)
		"smile":
			draw_arc(eye_l + Vector2(0, 2), 8.0, PI + 0.3, TAU - 0.3, 12, COL_INK, 3.0, true)
			draw_arc(eye_r + Vector2(0, 2), 8.0, PI + 0.3, TAU - 0.3, 12, COL_INK, 3.0, true)
			draw_arc(eye_l + Vector2(0, -14), 9.0, PI + 0.2, TAU - 0.2, 10, COL_INK, 2.4, true)
			draw_arc(eye_r + Vector2(0, -14), 9.0, PI + 0.2, TAU - 0.2, 10, COL_INK, 2.4, true)
			draw_arc(Vector2(100, 129), 11.0, 0.25, PI - 0.25, 14, Color("6b2f3a"), 3.0, true)
		_:
			# 침착: 동그란 눈 + 잔잔한 미소
			draw_circle(eye_l, 6.6, COL_WHITE)
			draw_circle(eye_r, 6.6, COL_WHITE)
			draw_arc(eye_l, 6.6, 0.0, TAU, 16, COL_INK, 2.2, true)
			draw_arc(eye_r, 6.6, 0.0, TAU, 16, COL_INK, 2.2, true)
			draw_circle(eye_l + Vector2(0.6, 0.4), 3.6, hair.lerp(COL_INK, 0.35))
			draw_circle(eye_r + Vector2(0.6, 0.4), 3.6, hair.lerp(COL_INK, 0.35))
			draw_circle(eye_l + Vector2(-1.8, -1.8), 1.4, COL_WHITE)
			draw_circle(eye_r + Vector2(-1.8, -1.8), 1.4, COL_WHITE)
			draw_arc(eye_l + Vector2(0, -14), 9.0, PI + 0.25, TAU - 0.25, 10, COL_INK, 2.4, true)
			draw_arc(eye_r + Vector2(0, -14), 9.0, PI + 0.25, TAU - 0.25, 10, COL_INK, 2.4, true)
			draw_arc(Vector2(100, 131), 7.5, 0.35, PI - 0.35, 12, Color("6b2f3a"), 2.8, true)

	# 민준이 안경
	if suspect_id == "minjun":
		for e in [eye_l, eye_r]:
			draw_circle(e, 14.5, Color(0.55, 0.75, 0.95, 0.14))
			draw_arc(e, 14.5, 0.0, TAU, 24, COL_INK, 2.8, true)
			draw_arc(e, 14.5, -2.5, -1.7, 8, Color(1, 1, 1, 0.55), 2.0, true)
		draw_line(Vector2(94.5, 107), Vector2(105.5, 107), COL_INK, 2.6, true)
		draw_line(Vector2(65.5, 106), Vector2(53, 110), COL_INK, 2.4, true)
		draw_line(Vector2(134.5, 106), Vector2(147, 110), COL_INK, 2.4, true)

	# 작은 코
	draw_line(Vector2(100, 118), Vector2(97.5, 123), skin_shade, 2.2, true)
	draw_line(Vector2(100, 118), Vector2(102.5, 123), skin_shade, 2.2, true)

	# 분위기 반짝임 (말할 때 / 웃을 때)
	if speaking and not SettingsData.reduced_motion:
		var tw: float = 0.5 + 0.5 * sin(_t * 6.0)
		_draw_spark(Vector2(160, 70 + 4.0 * tw), 7.0 + 2.0 * tw, accent, 0.8)
		_draw_spark(Vector2(42, 90 - 3.0 * tw), 5.0 + 1.5 * tw, accent, 0.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _ellipse(c: Vector2, rx: float, ry: float, count: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(count):
		var a: float = float(i) / float(count) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _ellipse_closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	if out.size() > 0:
		out.append(out[0])
	return out

func _draw_star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var rr: float = r if i % 2 == 0 else r * 0.45
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, color)

func _draw_spark(c: Vector2, r: float, color: Color, alpha: float) -> void:
	var col := Color(color.r, color.g, color.b, alpha)
	draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), col, 2.2, true)
	draw_line(c + Vector2(0, -r), c + Vector2(0, r), col, 2.2, true)
	draw_circle(c, r * 0.28, col)
