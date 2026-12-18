class_name PauseOverlay
extends Control
## 일시정지 오버레이 — 계속하기 · 사건 다시 하기(한 번 더 확인) · 설정(임베드) · 사건 선택 · 타이틀
## tree.paused = true로 게임을 멈추고, 이 노드는 PROCESS_MODE_ALWAYS로 동작한다.

signal resumed
signal restart_requested
signal case_select_requested
signal title_requested

var _panel: PanelContainer
var _menu_box: VBoxContainer
var _case_lbl: Label
var _resume_btn: Button
var _restart_btn: Button
var _settings_btn: Button
var _select_btn: Button
var _title_btn: Button
var _settings_panel: SettingsPanel
var _confirm_armed: bool = false
var _confirm_token: int = 0
var _built: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	UiKit.add_backdrop(self, "Dim", 0.74)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 24, true)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -250.0
	_panel.offset_right = 250.0
	_panel.offset_top = -272.0
	_panel.offset_bottom = 272.0
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	margin.add_child(_menu_box)
	var title := UiKit.make_label("일시정지", 32, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_menu_box.add_child(title)
	_case_lbl = UiKit.make_label("", 17, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_case_lbl.clip_text = true
	_menu_box.add_child(_case_lbl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_menu_box.add_child(gap)

	_resume_btn = UiKit.make_button("계속하기", "primary", 21, Vector2(0, 52))
	_resume_btn.name = "ResumeButton"
	_resume_btn.pressed.connect(_resume)
	UiKit.add_pulse(_resume_btn)
	_menu_box.add_child(_resume_btn)
	_settings_btn = UiKit.make_button("설정", "secondary", 20, Vector2(0, 50))
	_settings_btn.name = "SettingsButton"
	_settings_btn.pressed.connect(_open_settings)
	_menu_box.add_child(_settings_btn)
	_restart_btn = UiKit.make_button("사건 다시 하기", "secondary", 20, Vector2(0, 50))
	_restart_btn.name = "RestartButton"
	_restart_btn.pressed.connect(_on_restart_pressed)
	_menu_box.add_child(_restart_btn)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 4)
	_menu_box.add_child(gap2)
	_select_btn = UiKit.make_button("사건 선택", "ghost", 19, Vector2(0, 48))
	_select_btn.name = "CaseSelectButton"
	_select_btn.pressed.connect(_on_select)
	_menu_box.add_child(_select_btn)
	_title_btn = UiKit.make_button("타이틀", "ghost", 19, Vector2(0, 48))
	_title_btn.name = "TitleButton"
	_title_btn.pressed.connect(_on_title)
	_menu_box.add_child(_title_btn)
	var note := UiKit.make_label("Esc: 계속하기  ·  M: 음소거", 15, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_menu_box.add_child(note)

	_settings_panel = SettingsPanel.new()
	_settings_panel.name = "SettingsOverlay"
	_settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_settings_panel)
	_settings_panel.closed.connect(_on_settings_closed)

func open(case_title: String = "") -> void:
	_case_lbl.text = case_title
	_reset_confirm()
	_menu_box.visible = true
	_settings_panel.visible = false
	visible = true
	if is_inside_tree():
		get_tree().paused = true
	_resume_btn.grab_focus.call_deferred()

func _reset_confirm() -> void:
	_confirm_armed = false
	_restart_btn.text = "사건 다시 하기"
	UiKit.style_button(_restart_btn, "secondary", 20)

func _resume() -> void:
	if not visible:
		return
	visible = false
	if is_inside_tree():
		get_tree().paused = false
	SettingsData.apply_text_scale.call_deferred()
	resumed.emit()

func _open_settings() -> void:
	_settings_panel.open()

func _on_settings_closed() -> void:
	if visible:
		_menu_box.visible = true
		_settings_btn.grab_focus.call_deferred()
		if is_inside_tree() and not get_tree().paused:
			get_tree().paused = true

func _on_restart_pressed() -> void:
	if not _confirm_armed:
		_confirm_armed = true
		_restart_btn.text = "정말 다시 할까요? (한 번 더 누르기)"
		UiKit.style_button(_restart_btn, "danger", 18)
		_confirm_token += 1
		var token: int = _confirm_token
		if is_inside_tree():
			await get_tree().create_timer(2.8, true, false, true).timeout
		if token == _confirm_token and _confirm_armed and visible:
			_reset_confirm()
		return
	visible = false
	if is_inside_tree():
		get_tree().paused = false
	restart_requested.emit()

func _on_select() -> void:
	visible = false
	if is_inside_tree():
		get_tree().paused = false
	case_select_requested.emit()

func _on_title() -> void:
	visible = false
	if is_inside_tree():
		get_tree().paused = false
	title_requested.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _settings_panel != null and _settings_panel.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _confirm_armed:
			_reset_confirm()
		else:
			_resume()
