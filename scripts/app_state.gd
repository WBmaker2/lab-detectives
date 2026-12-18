extends Node
## AppState — 씬 사이에 넘기는 임시 상태 (자동 로드)
## 사건 선택 → 수사 화면으로 어떤 사건을 시작할지, 설정/크레딧에서 돌아갈 곳.

var pending_case_id: String = "case-1"
var restart_case: bool = false
var return_scene: String = "res://scenes/title.tscn"
## 타이틀에서 사건 선택을 건너뛰고 바로 시작할지
var start_case_directly: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func open_case(case_id: String, restart: bool = false) -> void:
	pending_case_id = case_id
	restart_case = restart
