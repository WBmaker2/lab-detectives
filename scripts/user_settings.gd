extends Node
## SettingsData — 접근성·게임 환경 설정 (자동 로드)
## 볼륨·전체화면·VSync는 SettingsManager(user://settings.cfg),
## 나머지(움직임 줄이기·고대비·글자 크기·타자기 속도·음소거)는 user://lab_detectives_prefs.cfg에 저장한다.
## 선행 프로젝트 fractional-spire/scripts/user_settings.gd 패턴을 재사용·개조했다.

signal changed

const PREFS_PATH := "user://lab_detectives_prefs.cfg"
const TEXT_SCALES: Array[float] = [0.9, 1.0, 1.15]
const TEXT_SCALE_LABELS: Array[String] = ["작게", "보통", "크게"]
const DEFAULT_TEXT_LEVEL := 1
## 초/글자. 0이면 즉시 표시.
const TYPE_DELAYS: Array[float] = [0.052, 0.03, 0.016, 0.0]
const TYPE_SPEED_LABELS: Array[String] = ["느리게", "보통", "빠르게", "즉시"]
const DEFAULT_TYPE_SPEED := 1

var reduced_motion: bool = false
var high_contrast: bool = false
var text_scale_level: int = DEFAULT_TEXT_LEVEL
var muted: bool = false
var typewriter_speed_level: int = DEFAULT_TYPE_SPEED
var _loaded: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_prefs()
	apply_mute()
	if has_node("/root/SettingsManager"):
		var manager := get_node("/root/SettingsManager")
		if manager.has_signal("setting_changed") and not manager.setting_changed.is_connected(_on_manager_changed):
			manager.setting_changed.connect(_on_manager_changed)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		var focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if focus is LineEdit or focus is TextEdit:
			return
		toggle_mute()
		if is_inside_tree():
			get_viewport().set_input_as_handled()

func _on_manager_changed(section: String, _key: String, _value: Variant) -> void:
	if section == "audio":
		apply_mute()

func load_prefs() -> void:
	reduced_motion = false
	high_contrast = false
	text_scale_level = DEFAULT_TEXT_LEVEL
	muted = false
	typewriter_speed_level = DEFAULT_TYPE_SPEED
	var cfg := ConfigFile.new()
	if cfg.load(PREFS_PATH) == OK:
		reduced_motion = bool(cfg.get_value("accessibility", "reduced_motion", false))
		high_contrast = bool(cfg.get_value("accessibility", "high_contrast", false))
		text_scale_level = clampi(int(cfg.get_value("accessibility", "text_scale_level", DEFAULT_TEXT_LEVEL)), 0, TEXT_SCALES.size() - 1)
		typewriter_speed_level = clampi(int(cfg.get_value("accessibility", "typewriter_speed_level", DEFAULT_TYPE_SPEED)), 0, TYPE_DELAYS.size() - 1)
		muted = bool(cfg.get_value("audio", "muted", false))
	_loaded = true

func save_prefs() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("accessibility", "reduced_motion", reduced_motion)
	cfg.set_value("accessibility", "high_contrast", high_contrast)
	cfg.set_value("accessibility", "text_scale_level", text_scale_level)
	cfg.set_value("accessibility", "typewriter_speed_level", typewriter_speed_level)
	cfg.set_value("audio", "muted", muted)
	cfg.save(PREFS_PATH)

func get_text_scale() -> float:
	return float(TEXT_SCALES[clampi(text_scale_level, 0, TEXT_SCALES.size() - 1)])

func get_text_scale_label() -> String:
	return str(TEXT_SCALE_LABELS[clampi(text_scale_level, 0, TEXT_SCALE_LABELS.size() - 1)])

func set_reduced_motion(value: bool) -> void:
	if reduced_motion == value:
		return
	reduced_motion = value
	save_prefs()
	changed.emit()

func set_high_contrast(value: bool) -> void:
	if high_contrast == value:
		return
	high_contrast = value
	save_prefs()
	changed.emit()

func set_text_scale_level(level: int) -> void:
	var next := clampi(level, 0, TEXT_SCALES.size() - 1)
	if text_scale_level == next:
		return
	text_scale_level = next
	save_prefs()
	apply_text_scale()
	changed.emit()

func cycle_text_scale() -> int:
	set_text_scale_level((text_scale_level + 1) % TEXT_SCALES.size())
	return text_scale_level

# --- 타자기 속도 ---

func get_typewriter_label() -> String:
	return str(TYPE_SPEED_LABELS[clampi(typewriter_speed_level, 0, TYPE_SPEED_LABELS.size() - 1)])

func set_typewriter_speed(level: int) -> void:
	var next := clampi(level, 0, TYPE_DELAYS.size() - 1)
	if typewriter_speed_level == next:
		return
	typewriter_speed_level = next
	save_prefs()
	changed.emit()

func cycle_typewriter_speed() -> int:
	set_typewriter_speed((typewriter_speed_level + 1) % TYPE_DELAYS.size())
	return typewriter_speed_level

## 글자 하나당 지연(초). 0이면 즉시.
func char_delay() -> float:
	return float(TYPE_DELAYS[clampi(typewriter_speed_level, 0, TYPE_DELAYS.size() - 1)])

func is_instant_typewriter() -> bool:
	return char_delay() <= 0.0

## 문장 전체를 타이핑하는 데 걸리는 시간(초)
func typewriter_total(text: String) -> float:
	if is_instant_typewriter():
		return 0.0
	return clampf(float(text.length()) * char_delay() * 0.62, 0.12, 2.6)

# --- 음소거 ---

func toggle_mute() -> bool:
	muted = not muted
	apply_mute()
	save_prefs()
	changed.emit()
	return muted

func apply_mute() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx < 0:
		return
	var zero_volume := false
	if has_node("/root/SettingsManager"):
		zero_volume = float(get_node("/root/SettingsManager").get_volume("Master")) <= 0.0001
	AudioServer.set_bus_mute(idx, muted or zero_volume)

# --- 글자 크기(전역 배율) ---

func apply_text_scale(root: Node = null) -> void:
	if root == null:
		if not is_inside_tree():
			return
		root = get_tree().current_scene
	if root == null:
		return
	_scale_node(root)

func _scale_node(node: Node) -> void:
	if (node is Label or node is BaseButton or node is RichTextLabel) and node is Control:
		var control := node as Control
		if not control.has_meta("no_text_scale"):
			if not control.has_meta("_base_font_size"):
				control.set_meta("_base_font_size", control.get_theme_font_size("font_size"))
			var base := int(control.get_meta("_base_font_size"))
			control.add_theme_font_size_override("font_size", maxi(10, int(round(float(base) * get_text_scale()))))
	for child in node.get_children():
		_scale_node(child)
