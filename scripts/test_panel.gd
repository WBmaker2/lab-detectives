class_name TestPanel
extends Control
## 시험 패널 — 4종 시험 선택(1~4 단축키) → 시험 연출(TestFx) → 결과 문장(MarkdownLabel) → 증거 카드 획득
## tests_left == 0이면 버튼 비활성 + '결정적 증거 미확보' 안내와 '사건 다시 하기' 버튼을 보여 준다.

signal closed
signal test_finished(result: Dictionary)
signal restart_requested

const FX_TIPS := {
	"iodine": "녹말이면 청람색으로 변해요",
	"water": "녹는지, 미끌거리는지 봐요",
	"magnet": "철이면 자석에 붙어요",
	"fizz": "산과 만나면 거품이 나요",
	"bead": "구슬보다 가벼우면 뜬다",
	"egg": "달걀보다 무거우면 뜬다",
	"weight": "같은 부피의 무게를 비교",
	"layer": "기름은 물과 층이 생겨요",
	"litmus": "산은 빨강, 염기는 파랑",
	"color": "색표와 대조해요",
}

var _case_data: Dictionary = {}
var _flow: CaseFlow
var _panel: PanelContainer
var _title_lbl: Label
var _dots_lbl: Label
var _sub_lbl: Label
var _choose_box: VBoxContainer
var _choose_note: Label
var _option_box: GridContainer
var _option_buttons: Array = []
var _result_box: VBoxContainer
var _fx: TestFx
var _result_md: RichTextLabel
var _unlock_row: HBoxContainer
var _unlock_title: Label
var _unlock_card: Button
var _result_note: Label
var _restart_btn: Button
var _retry_btn: Button
var _close_btn: Button
var _step: String = "choose"
var _busy: bool = false
var _built: bool = false
var _last_option_fx: String = "fizz"

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	UiKit.add_backdrop(self, "Dim", 0.72)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 24, true)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -470.0
	_panel.offset_right = 470.0
	_panel.offset_top = -316.0
	_panel.offset_bottom = 316.0
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	margin.add_child(root_box)

	# 헤더
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_box.add_child(head)
	_title_lbl = UiKit.make_label("시험", 28, UiKit.GOLD)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title_lbl)
	_dots_lbl = UiKit.make_label("남은 시험 ●●●", 20, UiKit.GOLD_SOFT)
	_dots_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_dots_lbl)
	var x_btn := UiKit.make_button("×", "ghost", 18, Vector2(44, 40))
	x_btn.name = "CloseX"
	x_btn.pressed.connect(_on_close)
	head.add_child(x_btn)
	_sub_lbl = UiKit.make_wrapped_label("", 18, UiKit.SOFT_TEXT)
	root_box.add_child(_sub_lbl)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.08)
	line.custom_minimum_size = Vector2(0, 2)
	root_box.add_child(line)

	# 선택 단계
	_choose_box = VBoxContainer.new()
	_choose_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choose_box.add_theme_constant_override("separation", 12)
	root_box.add_child(_choose_box)
	_option_box = GridContainer.new()
	_option_box.columns = 2
	_option_box.add_theme_constant_override("h_separation", 14)
	_option_box.add_theme_constant_override("v_separation", 14)
	_option_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choose_box.add_child(_option_box)
	_choose_note = UiKit.make_wrapped_label("", 18, UiKit.CORAL)
	_choose_box.add_child(_choose_note)

	# 결과 단계
	_result_box = VBoxContainer.new()
	_result_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_box.add_theme_constant_override("separation", 10)
	_result_box.visible = false
	root_box.add_child(_result_box)
	_fx = TestFx.new()
	_fx.custom_minimum_size = Vector2(320, 150)
	_fx.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_result_box.add_child(_fx)
	var res_panel := UiKit.make_panel(12, UiKit.PANEL_DARK, Color("3a4370"), 1, 16)
	res_panel.custom_minimum_size = Vector2(0, 138)
	_result_box.add_child(res_panel)
	var res_body := UiKit.panel_body(res_panel)
	res_body.add_theme_constant_override("margin_left", 14)
	res_body.add_theme_constant_override("margin_right", 14)
	var res_scroll := ScrollContainer.new()
	res_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	res_body.add_child(res_scroll)
	var res_holder := VBoxContainer.new()
	res_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_scroll.add_child(res_holder)
	_result_md = UiKit.make_markdown("", 20, UiKit.CREAM)
	_result_md.custom_minimum_size = Vector2(780, 0)
	_result_md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_holder.add_child(_result_md)
	_unlock_row = HBoxContainer.new()
	_unlock_row.add_theme_constant_override("separation", 12)
	_result_box.add_child(_unlock_row)
	_unlock_title = UiKit.make_label("새 증거 카드!", 19, UiKit.MINT)
	_unlock_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_unlock_title.custom_minimum_size = Vector2(150, 0)
	_unlock_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_unlock_row.add_child(_unlock_title)
	_unlock_card = Button.new()
	_unlock_card.custom_minimum_size = Vector2(330, 46)
	_unlock_card.disabled = true
	_unlock_card.focus_mode = Control.FOCUS_NONE
	_unlock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_button(_unlock_card, "secondary", 18)
	_unlock_row.add_child(_unlock_card)
	_result_note = UiKit.make_wrapped_label("", 17, UiKit.CORAL)
	_result_box.add_child(_result_note)

	# 푸터
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	root_box.add_child(footer)
	_restart_btn = UiKit.make_button("사건 다시 하기", "danger", 19, Vector2(210, 48))
	_restart_btn.name = "RestartButton"
	_restart_btn.pressed.connect(_on_restart)
	footer.add_child(_restart_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(sp)
	_retry_btn = UiKit.make_button("다시 시험하기", "secondary", 19, Vector2(220, 48))
	_retry_btn.name = "RetryButton"
	_retry_btn.pressed.connect(_on_retry)
	footer.add_child(_retry_btn)
	_close_btn = UiKit.make_button("닫기", "primary", 20, Vector2(170, 48))
	_close_btn.name = "CloseButton"
	_close_btn.pressed.connect(_on_close)
	footer.add_child(_close_btn)
	UiKit.add_pulse(_close_btn)

	_build_option_buttons()

func _build_option_buttons() -> void:
	for c in _option_box.get_children():
		c.queue_free()
	_option_buttons.clear()
	var options: Array = _case_data.get("tests", {}).get("options", [])
	if options.is_empty():
		return
	for i in range(options.size()):
		var b := _make_option_button(i, options[i])
		_option_box.add_child(b)
		_option_buttons.append(b)

func _make_option_button(index: int, option: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Option%d" % (index + 1)
	b.custom_minimum_size = Vector2(438, 112)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiKit.style_button(b, "secondary", 20)
	b.pressed.connect(_on_option.bind(index))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.offset_top = 12
	row.offset_bottom = -12
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var key_cap := PanelContainer.new()
	key_cap.custom_minimum_size = Vector2(46, 46)
	key_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.GOLD
	sb.set_corner_radius_all(12)
	key_cap.add_theme_stylebox_override("panel", sb)
	key_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(key_cap)
	var kl := UiKit.make_label(str(index + 1), 24, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_cap.add_child(kl)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var name_lbl := UiKit.make_label(str(option.get("name", "시험")), 22, UiKit.CREAM)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_lbl)
	var fx: String = str(option.get("fx", ""))
	var tip: String = str(FX_TIPS.get(fx, "성질을 확인해요"))
	var tip_lbl := UiKit.make_label(tip, 15, UiKit.MUTED)
	tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(tip_lbl)
	return b

func open(case_data: Dictionary, flow: CaseFlow) -> void:
	_case_data = case_data
	_flow = flow
	if _option_buttons.is_empty() or _option_box.get_child_count() == 0:
		_build_option_buttons()
	_step = "choose"
	_busy = false
	visible = true
	refresh()
	_show_choose()

func refresh() -> void:
	if _flow == null:
		return
	var tests: Dictionary = _case_data.get("tests", {})
	var limit: int = int(_case_data.get("tests_limit", 3))
	var left: int = _flow.tests_left
	_title_lbl.text = "시험 — %s" % str(tests.get("target_name", ""))
	_dots_lbl.text = "남은 시험 %s%s  (%d/%d)" % ["●".repeat(maxi(0, left)), "○".repeat(maxi(0, limit - left)), _flow.tests_used, limit]
	if left <= 0:
		_dots_lbl.add_theme_color_override("font_color", UiKit.CORAL)
	elif left == 1:
		_dots_lbl.add_theme_color_override("font_color", UiKit.RUBY.lightened(0.25))
	else:
		_dots_lbl.add_theme_color_override("font_color", UiKit.GOLD_SOFT)
	if left <= 0:
		_sub_lbl.text = "시험을 다 썼어요. 가진 증거로 추리해요."
	elif left == 1:
		_sub_lbl.text = "시험이 한 번 남았어요! 물질의 성질을 떠올려 결정적인 시험을 골라!"
	else:
		_sub_lbl.text = "후보 물질의 성질을 떠올려 결정적인 시험을 골라 봐. 시험은 %d번까지야." % limit
	for i in range(_option_buttons.size()):
		var b: Button = _option_buttons[i]
		b.disabled = left <= 0
		b.modulate = Color(1, 1, 1, 1.0 if left > 0 else 0.55)
	var check: Dictionary = _flow.checklist()
	var need_restart: bool = left <= 0 and not bool(check.get("test", false))
	_restart_btn.visible = need_restart and _step == "choose"
	if need_restart:
		_choose_note.text = "결정적 증거를 얻지 못했어요 — '사건 다시 하기'로 다시 도전할 수 있어요."
		_choose_note.visible = true
	else:
		_choose_note.text = ""
		_choose_note.visible = false

func _show_choose() -> void:
	_step = "choose"
	_choose_box.visible = true
	_result_box.visible = false
	_close_btn.text = "닫기"
	_retry_btn.visible = false
	refresh()
	_focus_first()

func _focus_first() -> void:
	for b in _option_buttons:
		if b is Button and not (b as Button).disabled:
			(b as Button).grab_focus.call_deferred()
			return
	_close_btn.grab_focus.call_deferred()

func _on_option(index: int) -> void:
	if _busy or _flow == null or _step != "choose":
		return
	var options: Array = _case_data.get("tests", {}).get("options", [])
	if index < 0 or index >= options.size():
		return
	var option: Dictionary = options[index]
	Feel.sfx(&"button_click", -6.0)
	var result: Dictionary = _flow.run_test(str(option.get("id", "")))
	if not bool(result.get("ok", false)):
		refresh()
		_sub_lbl.text = str(result.get("message", "지금은 시험할 수 없어요."))
		return
	_show_result(result)

func _show_result(result: Dictionary) -> void:
	_step = "result"
	_choose_box.visible = false
	_result_box.visible = true
	_retry_btn.visible = false
	_close_btn.text = "확인"
	var option: Dictionary = result.get("option", {})
	_last_option_fx = str(option.get("fx", "fizz"))
	_fx.play(_last_option_fx)
	UiKit.set_markdown(_result_md, str(result.get("result_md", "")))
	var raw_unlocks: Variant = result.get("unlocks", "")
	var unlocks: String = "" if raw_unlocks == null else str(raw_unlocks)
	var newly: bool = bool(result.get("newly_unlocked", false))
	if not unlocks.is_empty():
		var ev: Dictionary = CaseDB.evidence_by_id(_case_data, unlocks)
		_unlock_row.visible = true
		if newly:
			_unlock_title.text = "새 증거 카드!"
			_unlock_title.add_theme_color_override("font_color", UiKit.MINT)
			_unlock_card.text = "  [%s]  %s" % [UiKit.kind_label(str(ev.get("kind", ""))), str(ev.get("title", ""))]
			_unlock_card.modulate = Color(1, 1, 1, 1)
		else:
			_unlock_title.text = "이미 가진 증거 카드"
			_unlock_title.add_theme_color_override("font_color", UiKit.MUTED)
			_unlock_card.text = "  %s" % str(ev.get("title", ""))
			_unlock_card.modulate = Color(1, 1, 1, 0.7)
	else:
		_unlock_row.visible = false
	var check: Dictionary = _flow.checklist()
	var no_ev: bool = _flow.tests_left <= 0 and not bool(check.get("test", false))
	if no_ev:
		_result_note.text = "결정적 증거를 얻지 못했어요 — '사건 다시 하기'로 다시 도전할 수 있어요."
		_result_note.visible = true
	elif _flow.tests_left <= 0:
		_result_note.text = "시험을 다 썼어요. 이제 가진 증거로 추리해요."
		_result_note.add_theme_color_override("font_color", UiKit.GOLD_SOFT)
		_result_note.visible = true
	else:
		_result_note.visible = false
	_restart_btn.visible = no_ev
	_retry_btn.visible = _flow.tests_left > 0
	_retry_btn.text = "다시 시험하기 (%d회 남음)" % _flow.tests_left
	refresh()
	test_finished.emit(result)
	_close_btn.grab_focus.call_deferred()

func _on_retry() -> void:
	_show_choose()

func _on_restart() -> void:
	close()
	restart_requested.emit()

func _on_close() -> void:
	close()

func close() -> void:
	if not visible:
		return
	visible = false
	if _fx != null:
		_fx.stop()
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible or _flow == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if k == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_close()
			return
		if _step == "choose":
			var idx := -1
			if k == KEY_1 or k == KEY_KP_1:
				idx = 0
			elif k == KEY_2 or k == KEY_KP_2:
				idx = 1
			elif k == KEY_3 or k == KEY_KP_3:
				idx = 2
			elif k == KEY_4 or k == KEY_KP_4:
				idx = 3
			if idx >= 0:
				get_viewport().set_input_as_handled()
				_on_option(idx)


## 시험 연출 — 플라스크/비커 코드 벡터 애니메이션 (fx별 거품·자석·색 변화·뜨고 가라앉기·저울·층 분리)
class TestFx:
	extends Control
	const INK := Color("2a2340")
	var fx: String = "fizz"
	var _t: float = 0.0
	var _progress: float = 1.0
	var _playing: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func play(new_fx: String) -> void:
		fx = new_fx
		_t = 0.0
		if SettingsData.reduced_motion:
			_progress = 1.0
			_playing = false
			set_process(false)
		else:
			_progress = 0.0
			_playing = true
			set_process(true)
		queue_redraw()

	func stop() -> void:
		_playing = false
		set_process(false)

	func _process(delta: float) -> void:
		if not _playing:
			return
		_t += delta
		_progress = clampf(_t / 1.0, 0.0, 1.0)
		if _progress >= 1.0:
			_playing = false
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5
		var base_y: float = h - 18.0
		var pulse: float = 0.5 + 0.5 * sin(_t * 6.0)
		# 받침 그림자
		draw_colored_polygon(_ellipse(Vector2(cx, base_y + 3), 92, 12), Color(0.02, 0.02, 0.08, 0.45))
		match fx:
			"bead", "egg":
				_draw_three_beakers(cx, base_y)
			"weight":
				_draw_balance(cx, base_y)
			"litmus", "color":
				_draw_strips(cx, base_y)
			"magnet":
				_draw_flask(cx, base_y, Color(0.86, 0.92, 1.0, 0.22), false)
				_draw_magnet(cx + 76, base_y - 44)
			"layer":
				_draw_layered(cx, base_y)
			"iodine":
				var col: Color = Color("cfeaf5").lerp(Color("3d3a8f"), clampf(_progress * 1.4, 0.0, 1.0))
				_draw_flask(cx, base_y, col, true)
				_draw_dropper(cx + 40, base_y - 116)
			"water":
				_draw_flask(cx, base_y, Color("bfe9ff"), true)
				for i in range(8):
					var a: float = _t * 1.8 + float(i) * 0.8
					var rr: float = 14.0 + 16.0 * _progress
					var p := Vector2(cx + cos(a) * rr, base_y - 36 + sin(a * 1.3) * 10.0)
					draw_circle(p, 3.4, Color(1, 1, 1, 0.75))
			_:
				_draw_flask(cx, base_y, Color("8fe8c0"), true)
				# 부글부글 거품
				for i in range(9):
					var ph: float = fposmod(_t * 1.4 + float(i) * 0.37, 1.0)
					var bx: float = cx - 26.0 + float((i * 37) % 56)
					var by: float = base_y - 18.0 - ph * 58.0
					var br: float = 3.0 + 3.5 * (i % 3) * 0.5 + 1.5 * sin(ph * PI)
					draw_circle(Vector2(bx, by), br, Color(0.86, 1.0, 0.94, 0.85 * (1.0 - ph * 0.5)))
				for i in range(4):
					var fx0: float = cx - 30.0 + float(i) * 20.0
					draw_circle(Vector2(fx0, base_y - 46.0 - 4.0 * pulse), 5.0 + 2.0 * pulse, Color(1, 1, 1, 0.7))
			# 기본
		if fx == "fizz":
			for i in range(6):
				var ph2: float = fposmod(_t * 1.1 + float(i) * 0.19, 1.0)
				var ang: float = -PI * 0.5 + (float(i) - 2.5) * 0.28
				var p2 := Vector2(cx, base_y - 60) + Vector2(cos(ang), sin(ang)) * (18.0 + 66.0 * ph2)
				draw_circle(p2, 4.2 * (1.0 - ph2 * 0.5), Color(0.8, 1.0, 0.9, 0.8 * (1.0 - ph2)))

	func _ellipse(c: Vector2, rx: float, ry: float, count: int = 24) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(count):
			var a: float = float(i) / float(count) * TAU
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _draw_flask(cx: float, base_y: float, liquid: Color, bob: bool) -> void:
		var hw: float = 44.0
		var top: float = base_y - 92.0
		var liq_top: float = base_y - 50.0 - (2.0 * sin(_t * 6.0) if bob and not SettingsData.reduced_motion else 0.0)
		# 유리
		draw_rect(Rect2(cx - hw, top, hw * 2.0, 92.0), Color(0.86, 0.93, 1.0, 0.14))
		# 액체
		draw_rect(Rect2(cx - hw + 4, liq_top, hw * 2.0 - 8, base_y - 4 - liq_top), Color(liquid.r, liquid.g, liquid.b, 0.9))
		draw_rect(Rect2(cx - hw + 4, liq_top, hw * 2.0 - 8, 4), liquid.lightened(0.4))
		# 테두리
		draw_line(Vector2(cx - hw - 6, top), Vector2(cx + hw + 6, top), Color("d6d9ef"), 5.0, true)
		draw_polyline(PackedVector2Array([Vector2(cx - hw, top), Vector2(cx - hw, base_y - 8), Vector2(cx - hw + 8, base_y), Vector2(cx + hw - 8, base_y), Vector2(cx + hw, base_y - 8), Vector2(cx + hw, top)]), Color("d6d9ef"), 3.2, true)
		draw_line(Vector2(cx - hw + 9, top + 10), Vector2(cx - hw + 9, base_y - 18), Color(1, 1, 1, 0.35), 3.0, true)
		for i in range(3):
			var yy: float = top + 22 + i * 22
			draw_line(Vector2(cx + hw - 16, yy), Vector2(cx + hw - 2, yy), Color(1, 1, 1, 0.5), 2.2)

	func _draw_dropper(x: float, y: float) -> void:
		var drop_ph: float = fposmod(_t * 1.6, 1.0)
		draw_rect(Rect2(x - 8, y - 30, 16, 36), Color("d6d9ef"))
		draw_rect(Rect2(x - 12, y - 36, 24, 10), Color("8f7bf0"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y + 6), Vector2(x + 5, y + 6), Vector2(x, y + 16)]), Color("d6d9ef"))
		draw_circle(Vector2(x, y + 22 + drop_ph * 44), 5.0, Color("b07a1f"))
		draw_circle(Vector2(x, y + 22 + drop_ph * 44), 2.2, Color(1, 0.9, 0.6, 0.8))

	func _draw_magnet(x: float, y: float) -> void:
		var ink := Color("ff8f7a")
		draw_arc(Vector2(x, y), 22.0, 0.0, PI, 18, ink, 9.0, true)
		draw_line(Vector2(x - 22, y), Vector2(x - 22, y - 20), ink, 9.0, true)
		draw_line(Vector2(x + 22, y), Vector2(x + 22, y - 20), ink, 9.0, true)
		draw_line(Vector2(x - 22, y - 20), Vector2(x - 22, y - 30), Color("fff4d6"), 9.0, true)
		draw_line(Vector2(x + 22, y - 20), Vector2(x + 22, y - 30), Color("fff4d6"), 9.0, true)
		for i in range(6):
			var a: float = -2.6 + float(i) * 0.24
			var d: float = 40.0 - 10.0 * _progress - float(i % 2) * 8.0
			var p := Vector2(x, y) + Vector2(cos(a), sin(a)) * d
			draw_circle(p, 2.6, Color("9aa0c0"))

	func _draw_layered(cx: float, base_y: float) -> void:
		var hw: float = 34.0
		var top: float = base_y - 108.0
		draw_rect(Rect2(cx - hw, top, hw * 2.0, 108.0), Color(0.86, 0.93, 1.0, 0.14))
		var split: float = base_y - 40.0
		draw_rect(Rect2(cx - hw + 4, split, hw * 2.0 - 8, 40.0 - 4.0), Color(0.5, 0.82, 0.97, 0.88))
		draw_rect(Rect2(cx - hw + 4, base_y - 76.0, hw * 2.0 - 8, 38.0), Color(1.0, 0.86, 0.45, 0.9))
		draw_line(Vector2(cx - hw + 4, base_y - 39.0), Vector2(cx + hw - 4, base_y - 39.0), Color(1, 1, 1, 0.6), 3.0)
		draw_line(Vector2(cx - hw - 6, top), Vector2(cx + hw + 6, top), Color("d6d9ef"), 5.0, true)
		draw_polyline(PackedVector2Array([Vector2(cx - hw, top), Vector2(cx - hw, base_y - 8), Vector2(cx - hw + 8, base_y), Vector2(cx + hw - 8, base_y), Vector2(cx + hw, base_y - 8), Vector2(cx + hw, top)]), Color("d6d9ef"), 3.0, true)
		draw_line(Vector2(cx + hw, base_y - 8), Vector2(cx + hw, top), Color("d6d9ef"), 3.2, true)
		draw_line(Vector2(cx - hw + 8, top + 10), Vector2(cx - hw + 8, base_y - 16), Color(1, 1, 1, 0.35), 3.0, true)

	func _draw_three_beakers(cx: float, base_y: float) -> void:
		var is_egg: bool = fx == "egg"
		var names := ["A", "B", "C"]
		var floats := [true, false, true] if not is_egg else [false, false, true]
		if not is_egg:
			floats = [false, false, true]  # 구슬: A 가라앉고 B·C 뜸 → 그리기 편하게 A만 가라앉음으로 단순화하지 않고 아래에서 색으로 표시
			floats = [true, true, true]
		for i in range(3):
			var bx: float = cx - 96.0 + float(i) * 96.0
			var top: float = base_y - 74.0
			draw_rect(Rect2(bx - 30, top, 60, 74), Color(0.86, 0.93, 1.0, 0.14))
			draw_rect(Rect2(bx - 26, base_y - 46, 52, 42), Color(0.78, 0.91, 0.97, 0.55))
			draw_line(Vector2(bx - 34, top), Vector2(bx + 34, top), Color("d6d9ef"), 4.0, true)
			draw_polyline(PackedVector2Array([Vector2(bx - 30, top), Vector2(bx - 30, base_y - 6), Vector2(bx - 24, base_y), Vector2(bx + 24, base_y), Vector2(bx + 30, base_y - 6), Vector2(bx + 30, top)]), Color("d6d9ef"), 2.6, true)
			var floating: bool = bool(floats[i])
			if is_egg:
				# 달걀: A·B 가라앉고 C만 뜬다
				floating = (i == 2)
				var ey: float = base_y - (58.0 if floating else 18.0)
				draw_colored_polygon(_ellipse(Vector2(bx, ey), 11.0, 14.0, 16), Color("fff1d6"))
				draw_arc(Vector2(bx, ey), 13.0, 0.0, TAU, 18, Color("c9a77a"), 2.0, true)
			else:
				# 구슬: A 가라앉고 B·C 뜬다
				floating = (i != 0)
				var by: float = base_y - (54.0 if floating else 14.0)
				draw_circle(Vector2(bx, by), 8.0, Color("8f7bf0"))
				draw_circle(Vector2(bx - 2.5, by - 2.5), 2.6, Color(1, 1, 1, 0.6))
			var nl := UiKit.make_label("", 10, Color.WHITE)
			draw_string(ThemeDB.fallback_font, Vector2(bx - 4, base_y + 14), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.96, 0.86, 0.85))

	func _draw_balance(cx: float, base_y: float) -> void:
		var tilt: float = sin(_t * 2.2) * 0.10 if not SettingsData.reduced_motion else 0.08
		var pivot := Vector2(cx, base_y - 96.0)
		draw_line(Vector2(cx, base_y), pivot, Color("d6d9ef"), 6.0, true)
		draw_line(pivot + Vector2(-74, 0).rotated(-tilt), pivot + Vector2(74, 0).rotated(-tilt), Color("d6d9ef"), 6.0, true)
		draw_circle(pivot, 8.0, Color("ffcf5c"))
		for s in [-1.0, 1.0]:
			var end: Vector2 = pivot + Vector2(74.0 * s, 0).rotated(-tilt)
			draw_line(end, end + Vector2(0, 26), Color("9aa0c0"), 2.6, true)
			var pan := end + Vector2(0, 30)
			draw_arc(pan, 22.0, 0.0, PI, 14, Color("d6d9ef"), 4.0, true)
			draw_rect(Rect2(pan.x - 14, pan.y - 10, 28, 12), Color([Color("ffe08a"), Color("bfe9ff")][0 if s < 0 else 1]))
		draw_rect(Rect2(cx - 34, base_y - 4, 68, 8), Color("d6d9ef"))

	func _draw_strips(cx: float, base_y: float) -> void:
		var cols := [Color("e05252"), Color("8f6fe0"), Color("2fa866")]
		var labels := ["A", "B", "C"]
		for i in range(3):
			var sx: float = cx - 80.0 + float(i) * 80.0
			var appear: float = clampf((_progress - float(i) * 0.18) / 0.35, 0.0, 1.0)
			var top: float = base_y - 84.0 + (1.0 - appear) * 22.0
			draw_rect(Rect2(sx - 20, top, 40, 76), Color("fff4d6"))
			draw_rect(Rect2(sx - 20, top, 40, 76), Color(0.2, 0.17, 0.3, 0.8), false, 2.0)
			var c: Color = Color(0.86, 0.86, 0.9).lerp(cols[i], appear)
			draw_rect(Rect2(sx - 15, top + 10, 30, 30), c)
			draw_string(ThemeDB.fallback_font, Vector2(sx - 4, base_y + 10), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.96, 0.86, 0.85))
