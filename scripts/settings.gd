extends Control
## 설정 화면 (settings.tscn) — 타이틀에서 진입, SettingsPanel을 열고 닫으면 타이틀로 돌아간다.

var _panel: SettingsPanel
var _leaving: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.play_music(Audio.TITLE_MUSIC, true, -11.0)
	var bg := TitleBackdrop.new()
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.12, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = SettingsPanel.new()
	_panel.name = "Settings"
	add_child(_panel)
	_panel.closed.connect(_on_closed)
	_panel.open()

func _on_closed() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	_leaving = true
	SceneTransition.change_scene("res://scenes/title.tscn")
