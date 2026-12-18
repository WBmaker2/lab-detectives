class_name SettingsPanel
extends Control
## 설정 패널 — 소리(볼륨·음소거) · 접근성(움직임 줄이기·고대비·글자 크기 3단계·타자기 속도 4단계) · 화면(전체화면·VSync)
## 타이틀의 settings.tscn과 일시정지 메뉴에서 공용. 설정은 이 기기에만 저장된다.

signal closed

const BUSES := [["Master", "전체 음량"], ["Music", "배경 음악"], ["SFX", "효과음"]]

var _panel: PanelContainer
var _back_btn: Button
var _syncing: bool = false
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _mute_btn: Button
var _motion_btn: Button
var _contrast_btn: Button
var _fullscreen_btn: Button
var _vsync_btn: Button
var _text_buttons: Array = []
var _type_buttons: Array = []
var _built: bool = false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _toggle_label_text(on: bool) -> String:
	return "켜짐" if on else "꺼짐"

func _make_toggle() -> Button:
	var b := UiKit.make_button("꺼짐", "secondary", 18, Vector2(112, 44))
	b.focus_mode = Control.FOCUS_ALL
	return b

func _apply_toggle(btn: Button, on: bool) -> void:
	btn.text = _toggle_label_text(on)
	UiKit.style_button(btn, "primary" if on else "secondary", 18)

func _make_segment(labels: Array, buttons_out: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for i in range(labels.size()):
		var txt: String = str(labels[i])
		var b := UiKit.make_button(txt, "secondary", 18, Vector2(104, 44))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		buttons_out.append(b)
	return row

func _apply_segment(buttons: Array, selected: int) -> void:
	for i in range(buttons.size()):
		UiKit.style_button(buttons[i] as Button, "primary" if i == selected else "secondary", 18)

func _section(text: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var l := UiKit.make_label(text, 21, UiKit.GOLD)
	box.add_child(l)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.81, 0.36, 0.28)
	line.custom_minimum_size = Vector2(0, 2)
	box.add_child(line)
	return box

func _row(label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UiKit.make_label(label_text, 19, UiKit.CREAM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	row.add_child(control)
	return row

func _build() -> void:
	if _built:
		return
	_built = true
	UiKit.add_backdrop(self, "Dim", 0.82)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 24, true)
	_panel.name = "SettingsPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -450.0
	_panel.offset_right = 450.0
	_panel.offset_top = -334.0
	_panel.offset_bottom = 334.0
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)

	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := UiKit.make_label("설정", 30, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var note := UiKit.make_label("설정은 이 기기에만 저장됩니다", 15, UiKit.MUTED)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(note)

	var content_panel := UiKit.make_panel(12, UiKit.PANEL_DARK, Color("3a4370"), 1, 16)
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(content_panel)
	var cbody := UiKit.panel_body(content_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cbody.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	# --- 소리 ---
	col.add_child(_section("소리"))
	for entry in BUSES:
		var bus_name: String = str(entry[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var l := UiKit.make_label(str(entry[1]), 19, UiKit.CREAM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.custom_minimum_size = Vector2(300, 36)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(_on_volume_changed.bind(bus_name))
		row.add_child(slider)
		var val := UiKit.make_label("100%", 18, UiKit.GOLD_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
		val.custom_minimum_size = Vector2(64, 0)
		val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(val)
		col.add_child(row)
		_sliders[bus_name] = slider
		_value_labels[bus_name] = val
	_mute_btn = _make_toggle()
	_mute_btn.name = "MuteToggle"
	_mute_btn.pressed.connect(_on_mute_pressed)
	col.add_child(_row("음소거 (M)", _mute_btn))

	# --- 접근성 ---
	col.add_child(_section("접근성"))
	_motion_btn = _make_toggle()
	_motion_btn.name = "ReducedMotionToggle"
	_motion_btn.pressed.connect(_on_motion_pressed)
	col.add_child(_row("움직임 줄이기 (흔들림·파티클·플래시 끄기)", _motion_btn))
	_contrast_btn = _make_toggle()
	_contrast_btn.name = "HighContrastToggle"
	_contrast_btn.pressed.connect(_on_contrast_pressed)
	col.add_child(_row("고대비 테마", _contrast_btn))
	var text_row := HBoxContainer.new()
	text_row.add_theme_constant_override("separation", 10)
	var tl := UiKit.make_label("글자 크기", 19, UiKit.CREAM)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_row.add_child(tl)
	var seg_holder := HBoxContainer.new()
	seg_holder.custom_minimum_size = Vector2(340, 0)
	var seg := _make_segment(SettingsData.TEXT_SCALE_LABELS, _text_buttons)
	seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seg_holder.add_child(seg)
	text_row.add_child(seg_holder)
	for i in range(_text_buttons.size()):
		(_text_buttons[i] as Button).pressed.connect(_on_text_scale_pressed.bind(i))
	col.add_child(text_row)
	var type_row := HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 10)
	var yl := UiKit.make_label("타자기 속도", 19, UiKit.CREAM)
	yl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	type_row.add_child(yl)
	var type_holder := HBoxContainer.new()
	type_holder.custom_minimum_size = Vector2(452, 0)
	var seg2 := _make_segment(SettingsData.TYPE_SPEED_LABELS, _type_buttons)
	seg2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	type_holder.add_child(seg2)
	type_row.add_child(type_holder)
	for i in range(_type_buttons.size()):
		(_type_buttons[i] as Button).pressed.connect(_on_type_speed_pressed.bind(i))
	col.add_child(type_row)
	var pv := UiKit.make_label("타자기 속도는 브리핑·심문·대화의 글자가 나타나는 빠르기예요. '즉시'면 한 번에 보여요.", 15, UiKit.MUTED)
	pv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(pv)

	# --- 화면 ---
	col.add_child(_section("화면"))
	_fullscreen_btn = _make_toggle()
	_fullscreen_btn.name = "FullscreenToggle"
	_fullscreen_btn.pressed.connect(_on_fullscreen_pressed)
	col.add_child(_row("전체화면", _fullscreen_btn))
	_vsync_btn = _make_toggle()
	_vsync_btn.name = "VsyncToggle"
	_vsync_btn.pressed.connect(_on_vsync_pressed)
	col.add_child(_row("수직 동기화 (VSync)", _vsync_btn))

	# --- 푸터 ---
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	outer.add_child(bottom)
	_back_btn = UiKit.make_button("뒤로", "primary", 20, Vector2(190, 48))
	_back_btn.name = "BackButton"
	_back_btn.pressed.connect(_on_back)
	bottom.add_child(_back_btn)
	UiKit.add_pulse(_back_btn)

func open() -> void:
	visible = true
	_sync()
	_back_btn.grab_focus.call_deferred()

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _sync() -> void:
	if _syncing:
		return
	_syncing = true
	for entry in BUSES:
		var bus_name: String = str(entry[0])
		var vol: float = 1.0
		if has_node("/root/SettingsManager"):
			vol = clampf(float(SettingsManager.get_volume(bus_name)), 0.0, 1.0)
		else:
			var idx: int = AudioServer.get_bus_index(bus_name)
			if idx >= 0:
				vol = clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)
		var slider: HSlider = _sliders[bus_name]
		slider.set_value_no_signal(round(vol * 100.0))
		(_value_labels[bus_name] as Label).text = "%d%%" % int(round(vol * 100.0))
	_apply_toggle(_mute_btn, SettingsData.muted)
	_apply_toggle(_motion_btn, SettingsData.reduced_motion)
	_apply_toggle(_contrast_btn, SettingsData.high_contrast)
	_apply_segment(_text_buttons, SettingsData.text_scale_level)
	_apply_segment(_type_buttons, SettingsData.typewriter_speed_level)
	var fs: bool = false
	var vs: bool = false
	if has_node("/root/SettingsManager"):
		fs = bool(SettingsManager.is_fullscreen())
		vs = bool(SettingsManager.is_vsync_enabled())
	_apply_toggle(_fullscreen_btn, fs)
	_apply_toggle(_vsync_btn, vs)
	_syncing = false

func refresh_after_external_change() -> void:
	_sync()

func _on_volume_changed(value: float, bus_name: String) -> void:
	if _syncing:
		return
	var linear: float = clampf(value / 100.0, 0.0, 1.0)
	if has_node("/root/SettingsManager"):
		SettingsManager.set_volume(bus_name, linear)
		SettingsManager.save_settings()
	(_value_labels[bus_name] as Label).text = "%d%%" % int(round(value))
	SettingsData.apply_mute()
	Feel.sfx(&"button_click", -12.0)

func _on_mute_pressed() -> void:
	var want_mute: bool = _mute_btn.text != "켜짐"
	if SettingsData.muted != want_mute:
		SettingsData.toggle_mute()
	_sync()

func _on_motion_pressed() -> void:
	SettingsData.set_reduced_motion(_motion_btn.text != "켜짐")
	_sync()

func _on_contrast_pressed() -> void:
	SettingsData.set_high_contrast(_contrast_btn.text != "켜짐")
	_sync()

func _on_text_scale_pressed(index: int) -> void:
	SettingsData.set_text_scale_level(index)
	if is_inside_tree():
		SettingsData.apply_text_scale(get_tree().current_scene)
	_sync()

func _on_type_speed_pressed(index: int) -> void:
	SettingsData.set_typewriter_speed(index)
	_sync()
	Feel.blip(1.0, 0.25)
	await get_tree().create_timer(0.12).timeout
	if is_inside_tree():
		Feel.blip(1.15, 0.25)

func _on_fullscreen_pressed() -> void:
	if has_node("/root/SettingsManager"):
		var want: bool = _fullscreen_btn.text != "켜짐"
		SettingsManager.set_fullscreen(want)
		SettingsManager.save_settings()
	_sync()

func _on_vsync_pressed() -> void:
	if has_node("/root/SettingsManager"):
		var want: bool = _vsync_btn.text != "켜짐"
		SettingsManager.set_vsync(want)
		SettingsManager.save_settings()
	_sync()

func _on_back() -> void:
	close()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
