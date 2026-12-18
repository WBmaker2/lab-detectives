extends Control
## 사건 선택 화면 — 사건 3개 카드(제목·성질 영역·요약·최고 별·잠금/해금) + 증거 도감
## 해금: 사건 2는 사건 1 ★1 이상, 사건 3은 사건 2 ★1 이상 (CaseRules.is_unlocked / SaveGame)

signal closed_overlay

const SCENE_CASE := "res://scenes/case.tscn"
const SCENE_TITLE := "res://scenes/title.tscn"

var _db: CaseDB
var _cards: Dictionary = {}
var _case_buttons: Dictionary = {}
var _compendium: CompendiumPanel
var _credits: CreditsPanel
var _back_btn: Button
var _compendium_btn: Button
var _updates_btn: Button
var _music_started: bool = false
var _leaving: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.unlock()
	Audio.play_music(Audio.TITLE_MUSIC, true, -10.0)
	_db = CaseDB.new()
	_db.load_all()
	_build()
	Feel.wire_buttons(self)
	SettingsData.apply_text_scale.call_deferred()

func _build() -> void:
	var bg := TitleBackdrop.new()
	bg.name = "Backdrop"
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.12, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# 상단 바
	var bar := ColorRect.new()
	bar.color = Color(0.06, 0.07, 0.16, 0.74)
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1280, 92)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.81, 0.36, 0.28)
	line.position = Vector2(0, 92)
	line.size = Vector2(1280, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)

	_back_btn = UiKit.make_button("← 타이틀", "ghost", 18, Vector2(132, 42))
	_back_btn.name = "BackButton"
	_back_btn.position = Vector2(18, 20)
	_back_btn.pressed.connect(_go_title)
	add_child(_back_btn)
	var title := UiKit.make_label("사건 선택", 34, UiKit.GOLD)
	title.position = Vector2(168, 16)
	title.size = Vector2(300, 46)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	var sub := UiKit.make_label("사건을 해결해 별을 모으고, 다음 사건을 열어 보세요!", 18, UiKit.SOFT_TEXT)
	sub.position = Vector2(372, 26)
	sub.size = Vector2(520, 30)
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(sub)

	_compendium_btn = UiKit.make_button("증거 도감", "secondary", 18, Vector2(132, 42))
	_compendium_btn.name = "CompendiumButton"
	_compendium_btn.position = Vector2(992, 20)
	_compendium_btn.pressed.connect(_on_compendium_pressed)
	add_child(_compendium_btn)
	_updates_btn = UiKit.make_button("업데이트 내역", "ghost", 17, Vector2(134, 42))
	_updates_btn.name = "UpdatesButton"
	_updates_btn.position = Vector2(1132, 20)
	_updates_btn.pressed.connect(_on_updates_pressed)
	add_child(_updates_btn)

	# 사건 카드 3장
	var row := HBoxContainer.new()
	row.name = "CaseCards"
	row.position = Vector2(24, 112)
	row.size = Vector2(1232, 560)
	row.add_theme_constant_override("separation", 22)
	add_child(row)
	var idx := 1
	var recommended: String = ""
	for raw in _db.cases:
		var cd: Dictionary = raw
		var cid: String = str(cd.get("id", ""))
		var unlocked: bool = SaveGame.is_case_unlocked(cid)
		var stars: int = SaveGame.best_stars(cid)
		if unlocked and stars == 0 and recommended.is_empty():
			recommended = cid
		row.add_child(_make_card(idx, cd, unlocked, stars, ""))
		idx += 1
	if recommended.is_empty():
		for raw in _db.cases:
			var cd2: Dictionary = raw
			var cid2: String = str(cd2.get("id", ""))
			if SaveGame.is_case_unlocked(cid2):
				recommended = cid2
				break
	# 추천(다음 단계) 버튼에 펄스 + 기본 포커스
	if _case_buttons.has(recommended):
		UiKit.add_pulse(_case_buttons[recommended] as Button)
		(_case_buttons[recommended] as Button).grab_focus.call_deferred()
	elif _case_buttons.has("case-1"):
		UiKit.add_pulse(_case_buttons["case-1"] as Button)
		(_case_buttons["case-1"] as Button).grab_focus.call_deferred()

	var note := UiKit.make_label(UiKit.LAB_NOTE_SHORT, 14, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	note.anchor_left = 0.0
	note.anchor_right = 1.0
	note.anchor_top = 1.0
	note.anchor_bottom = 1.0
	note.offset_top = -38
	note.offset_bottom = -12
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(note)

	# 오버레이
	_compendium = CompendiumPanel.new()
	add_child(_compendium)
	_compendium.closed.connect(_on_overlay_closed)
	_credits = CreditsPanel.new()
	add_child(_credits)
	_credits.closed.connect(_on_overlay_closed)

func _make_card(index: int, cd: Dictionary, unlocked: bool, stars: int, _unused: String) -> PanelContainer:
	var cid: String = str(cd.get("id", ""))
	var solved: bool = stars >= 1
	var card := UiKit.make_panel(0, UiKit.PANEL_BG if unlocked else Color("1a1f3e"), UiKit.GOLD if unlocked else Color("3a4370"), 3, 22, unlocked)
	card.name = "CaseCard_%s" % cid
	card.custom_minimum_size = Vector2(396, 560)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not unlocked:
		card.modulate = Color(0.78, 0.8, 0.92, 0.92)
	var margin := UiKit.panel_body(card)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	# 헤더
	var head := HBoxContainer.new()
	col.add_child(head)
	var chip_panel := PanelContainer.new()
	var chip_sb := StyleBoxFlat.new()
	chip_sb.bg_color = UiKit.GOLD if unlocked else Color("3a4370")
	chip_sb.set_corner_radius_all(12)
	chip_sb.content_margin_left = 12
	chip_sb.content_margin_right = 12
	chip_sb.content_margin_top = 3
	chip_sb.content_margin_bottom = 3
	chip_panel.add_theme_stylebox_override("panel", chip_sb)
	chip_panel.add_child(UiKit.make_label("사건 %d" % index, 18, UiKit.INK if unlocked else UiKit.SOFT_TEXT))
	head.add_child(chip_panel)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var status := UiKit.make_label("✓ 해결" if solved else ("도전 가능" if unlocked else "잠금"), 17, UiKit.MINT if solved else (UiKit.GOLD_SOFT if unlocked else UiKit.LOCKED))
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(status)

	# 썸네일 그림
	var thumb := CaseThumb.new()
	thumb.case_index = index
	thumb.locked = not unlocked
	thumb.custom_minimum_size = Vector2(360, 148)
	col.add_child(thumb)

	# 제목·부제·요약
	var title := UiKit.make_label(str(cd.get("title", "")), 26, UiKit.CREAM if unlocked else UiKit.SOFT_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(0, 36)
	col.add_child(title)
	var sub := UiKit.make_label(str(cd.get("subtitle", "")), 17, UiKit.GOLD_SOFT if unlocked else UiKit.LOCKED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)
	var summary := UiKit.make_label(str(cd.get("summary", "")), 16, UiKit.SOFT_TEXT if unlocked else UiKit.LOCKED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summary.custom_minimum_size = Vector2(0, 70)
	col.add_child(summary)

	# 정보 줄
	var hotspots: int = 0
	for raw_loc in cd.get("locations", []):
		hotspots += (raw_loc as Dictionary).get("hotspots", []).size()
	var info := "장소 %d · 핫스팟 %d · 증거 %d장 · 시험 %d종" % [cd.get("locations", []).size(), hotspots, cd.get("evidence", []).size(), cd.get("tests", {}).get("options", []).size()]
	col.add_child(UiKit.make_label(info, 14, UiKit.MUTED if unlocked else UiKit.LOCKED))

	# 기록(별)
	var rec_row := HBoxContainer.new()
	col.add_child(rec_row)
	var star_lbl := UiKit.make_label(UiKit.stars_text(stars) if unlocked else "🔒 잠김", 26, UiKit.GOLD if solved else (UiKit.GOLD.darkened(0.35) if unlocked else UiKit.LOCKED))
	rec_row.add_child(star_lbl)
	var rec_sp := Control.new()
	rec_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_row.add_child(rec_sp)
	var rec_text: String = "아직 해결 전" if unlocked and not solved else ""
	if solved:
		var rec: Dictionary = SaveGame.case_record(cid)
		rec_text = "최소 시험 %d회 · 오답 %d회" % [int(rec.get("best_tests_used", 0)), 0 if bool(rec.get("first_try", false)) else 1]
		if bool(rec.get("first_try", false)):
			rec_text = "첫 시도 성공! · 최소 시험 %d회" % int(rec.get("best_tests_used", 0))
	elif not unlocked:
		rec_text = _lock_reason(cid)
	var rec_lbl := UiKit.make_label(rec_text, 14, UiKit.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	rec_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rec_lbl.clip_text = true
	rec_row.add_child(rec_lbl)

	# 버튼
	var btn := Button.new()
	btn.name = "CaseButton_%d" % index
	btn.custom_minimum_size = Vector2(0, 54)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if unlocked:
		btn.text = ("다시 수사하기" if solved else "사건 %d 시작" % index)
		UiKit.style_button(btn, "primary", 21)
	else:
		btn.text = "잠김 — %s" % _lock_short(cid)
		UiKit.style_button(btn, "secondary", 18)
		btn.add_theme_color_override("font_color", UiKit.LOCKED)
		btn.add_theme_color_override("font_hover_color", UiKit.SOFT_TEXT)
	btn.pressed.connect(_on_case_pressed.bind(cid, card))
	col.add_child(btn)
	_cards[cid] = card
	_case_buttons[cid] = btn
	return card

func _lock_reason(cid: String) -> String:
	match cid:
		"case-2": return "사건 1을 별 1개 이상으로 해결하면 열려요"
		"case-3": return "사건 2를 별 1개 이상으로 해결하면 열려요"
	return "앞 사건을 먼저 해결하세요"

func _lock_short(cid: String) -> String:
	match cid:
		"case-2": return "사건 1 ★1 이상 필요"
		"case-3": return "사건 2 ★1 이상 필요"
	return "앞 사건 클리어 필요"

func _on_case_pressed(cid: String, card: PanelContainer) -> void:
	if _leaving or SceneTransition.is_busy():
		return
	if not SaveGame.is_case_unlocked(cid):
		var center: Vector2 = card.global_position + card.size * 0.5
		Feel.wrong_small(card, center, "아직 잠겨 있어요!")
		Audio.play(Feel.SFX_WRONG, false, 1.0, 0.45)
		return
	Audio.unlock()
	Feel.sfx(&"menu_confirm", -5.0)
	_leaving = true
	AppState.pending_case_id = cid
	SceneTransition.change_scene(SCENE_CASE)

func _go_title() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	_leaving = true
	SceneTransition.change_scene(SCENE_TITLE)

func _on_compendium_pressed() -> void:
	_compendium.open(_db, SaveGame)

func _on_updates_pressed() -> void:
	_credits.open("updates")

func _on_overlay_closed() -> void:
	_restore_focus.call_deferred()

func _restore_focus() -> void:
	for cid in CaseRules.DEFAULT_ORDER:
		if _case_buttons.has(cid) and SaveGame.is_case_unlocked(cid):
			(_case_buttons[cid] as Button).grab_focus.call_deferred()
			return

func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		if _compendium.visible or _credits.visible:
			return
		get_viewport().set_input_as_handled()
		_go_title()


## 사건 카드 썸네일 — 사건별 실험 도구 코드 벡터 그림
class CaseThumb:
	extends Control
	var case_index: int = 1
	var locked: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 16.0 or h < 16.0:
			return
		# 배경 패널 (밤 실험대)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("11162f")
		sb.border_color = Color("3a4370")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(14)
		draw_style_box(sb, Rect2(0, 0, w, h))
		# 별
		for i in range(12):
			var sx: float = 14.0 + float((i * 53) % int(maxf(40.0, w - 28.0)))
			var sy: float = 12.0 + float((i * 29) % 56)
			draw_circle(Vector2(sx, sy), 1.6, Color(1, 0.95, 0.8, 0.5))
		# 실험대
		draw_rect(Rect2(0, h - 34, w, 34), Color("232a55"))
		draw_line(Vector2(0, h - 34), Vector2(w, h - 34), Color("c9b48a"), 4.0)
		var cx: float = w * 0.5
		var base_y: float = h - 36.0
		if locked:
			# 잠금 자물쇠
			var c := Vector2(cx, h * 0.5)
			draw_circle(c, 30.0, Color(0.16, 0.18, 0.34, 0.9))
			draw_rect(Rect2(c.x - 16, c.y - 4, 32, 26), Color("6f76a0"))
			draw_arc(Vector2(c.x, c.y - 4), 11.0, PI, TAU, 14, Color("6f76a0"), 5.0, true)
			draw_circle(Vector2(c.x, c.y + 8), 4.0, Color("232849"))
			return
		match case_index:
			1:
				# 루비 플라스크 + 초록 비커
				_draw_flask(cx + 42, base_y, Color("e05252"))
				_draw_beaker(cx - 58, base_y, Color("8fe8c0"))
				for i in range(4):
					draw_circle(Vector2(cx + 30 + i * 9, base_y - 46 - (i % 2) * 8), 4.0, Color(1, 0.8, 0.8, 0.7))
			2:
				# 달걀이 뜬 비커 + 구슬
				draw_rect(Rect2(cx - 58, base_y - 74, 78, 74), Color(0.86, 0.93, 1.0, 0.16))
				draw_rect(Rect2(cx - 53, base_y - 44, 68, 40), Color(0.55, 0.82, 0.97, 0.75))
				draw_colored_polygon(_ellipse(Vector2(cx - 19, base_y - 56), 15, 19), Color("fff1d6"))
				draw_arc(Vector2(cx - 19, base_y - 56), 18.0, 0.0, TAU, 20, Color("c9a77a"), 2.2, true)
				draw_line(Vector2(cx - 64, base_y - 74), Vector2(cx + 26, base_y - 74), Color("d6d9ef"), 4.0, true)
				draw_polyline(PackedVector2Array([Vector2(cx - 58, base_y - 74), Vector2(cx - 58, base_y - 6), Vector2(cx - 52, base_y), Vector2(cx + 14, base_y), Vector2(cx + 20, base_y - 6), Vector2(cx + 20, base_y - 74)]), Color("d6d9ef"), 3.0, true)
				for i in range(3):
					draw_circle(Vector2(cx + 52 + (i % 2) * 16, base_y - 12 - (i / 2) * 14), 7.0, Color("8f7bf0"))
				draw_circle(Vector2(cx + 68, base_y - 52), 7.0, Color("ffcf5c"))
			3:
				# 빨강·보라·초록 세 병
				_draw_bottle(cx - 74, base_y, Color("e05252"))
				_draw_bottle(cx, base_y, Color("a98bff"))
				_draw_bottle(cx + 74, base_y, Color("3fd08a"))
				draw_circle(Vector2(cx + 74, base_y - 36), 26.0, Color(0.25, 0.82, 0.54, 0.12))

	func _ellipse(c: Vector2, rx: float, ry: float, count: int = 22) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(count):
			var a: float = float(i) / float(count) * TAU
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _draw_flask(cx: float, base_y: float, liquid: Color) -> void:
		draw_rect(Rect2(cx - 12, base_y - 100, 24, 34), Color(0.86, 0.93, 1.0, 0.2))
		draw_rect(Rect2(cx - 18, base_y - 104, 36, 8), Color("d6d9ef"))
		var body := PackedVector2Array([
			Vector2(cx - 12, base_y - 68), Vector2(cx + 12, base_y - 68), Vector2(cx + 22, base_y - 48),
			Vector2(cx + 50, base_y - 12), Vector2(cx + 42, base_y), Vector2(cx - 42, base_y),
			Vector2(cx - 50, base_y - 12), Vector2(cx - 22, base_y - 48),
		])
		draw_colored_polygon(body, Color(0.86, 0.92, 1.0, 0.18))
		var liq := PackedVector2Array([
			Vector2(cx - 28, base_y - 34), Vector2(cx + 28, base_y - 34), Vector2(cx + 46, base_y - 10),
			Vector2(cx + 40, base_y - 2), Vector2(cx - 40, base_y - 2), Vector2(cx - 46, base_y - 10),
		])
		draw_colored_polygon(liq, Color(liquid.r, liquid.g, liquid.b, 0.92))
		draw_polyline(body, Color("d6d9ef"), 3.2, true)

	func _draw_beaker(cx: float, base_y: float, liquid: Color) -> void:
		draw_rect(Rect2(cx - 34, base_y - 66, 68, 66), Color(0.86, 0.93, 1.0, 0.14))
		draw_rect(Rect2(cx - 30, base_y - 38, 60, 34), Color(liquid.r, liquid.g, liquid.b, 0.85))
		draw_line(Vector2(cx - 38, base_y - 66), Vector2(cx + 38, base_y - 66), Color("d6d9ef"), 4.0, true)
		draw_polyline(PackedVector2Array([Vector2(cx - 34, base_y - 66), Vector2(cx - 34, base_y - 6), Vector2(cx - 28, base_y), Vector2(cx + 28, base_y), Vector2(cx + 34, base_y - 6), Vector2(cx + 34, base_y - 66)]), Color("d6d9ef"), 3.0, true)

	func _draw_bottle(cx: float, base_y: float, liquid: Color) -> void:
		draw_circle(Vector2(cx, base_y - 46), 40.0, Color(liquid.r, liquid.g, liquid.b, 0.12))
		draw_rect(Rect2(cx - 9, base_y - 96, 18, 22), Color(0.86, 0.93, 1.0, 0.24))
		var pts := PackedVector2Array([
			Vector2(cx - 9, base_y - 74), Vector2(cx + 9, base_y - 74), Vector2(cx + 26, base_y - 58),
			Vector2(cx + 26, base_y - 6), Vector2(cx + 20, base_y), Vector2(cx - 20, base_y),
			Vector2(cx - 26, base_y - 6), Vector2(cx - 26, base_y - 58),
		])
		draw_colored_polygon(pts, Color(0.86, 0.93, 1.0, 0.18))
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 22, base_y - 46), Vector2(cx + 22, base_y - 46), Vector2(cx + 22, base_y - 6),
			Vector2(cx + 18, base_y - 2), Vector2(cx - 18, base_y - 2), Vector2(cx - 22, base_y - 6),
		]), Color(liquid.r, liquid.g, liquid.b, 0.9))
		draw_rect(Rect2(cx - 20, base_y - 36, 40, 16), Color(1.0, 0.96, 0.84, 0.92))
		draw_polyline(pts, Color("d6d9ef"), 3.0, true)
