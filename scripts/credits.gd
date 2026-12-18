extends Control
## 크레딧·라이선스·업데이트 내역 화면 (credits.tscn) — 닫으면 타이틀로 돌아간다.

var _panel: CreditsPanel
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
	_panel = CreditsPanel.new()
	_panel.name = "Credits"
	add_child(_panel)
	_panel.closed.connect(_on_closed)
	_panel.open("credits")

func _on_closed() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	_leaving = true
	SceneTransition.change_scene("res://scenes/title.tscn")
