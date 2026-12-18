class_name CaseStateChart
extends Node
## Godot State Charts 어댑터 — CaseFlow의 상태 전이를 선언적 StateChart로 거울처럼 반영한다.
## CaseFlow(순수 규칙·상태)는 headless로 테스트하고, 화면은 이 차트의 state_entered 신호로
## 현재 단계 HUD·루페 반응을 갱신한다.
## 상태: briefing → investigating ⇄ accusing → ending → result (+ 어디서나 restart → briefing)

signal state_entered(state_key: String)

const KEYS := ["BRIEFING", "INVESTIGATING", "ACCUSING", "ENDING", "RESULT"]
const TRANSITIONS := {
	"BRIEFING>INVESTIGATING": "finish_briefing",
	"INVESTIGATING>ACCUSING": "begin_accusation",
	"ACCUSING>INVESTIGATING": "back_to_investigating",
	"ACCUSING>ENDING": "solve_found",
	"ENDING>RESULT": "finish_ending",
}

var chart: StateChart
var _states: Dictionary = {}
var _current: String = ""
var _built: bool = false

func _init() -> void:
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	chart = StateChart.new()
	chart.name = "StateChart"
	chart.warn_on_sending_unknown_events = false
	var root_state := CompoundState.new()
	root_state.name = "root"
	chart.add_child(root_state)
	for key in KEYS:
		var st := AtomicState.new()
		st.name = key.to_lower()
		root_state.add_child(st)
		_states[key] = st
		st.state_entered.connect(_on_state_entered.bind(key))
	root_state.initial_state = NodePath("briefing")
	_add_transition("BRIEFING", "finish_briefing", "INVESTIGATING")
	_add_transition("INVESTIGATING", "begin_accusation", "ACCUSING")
	_add_transition("INVESTIGATING", "restart", "BRIEFING")
	_add_transition("ACCUSING", "back_to_investigating", "INVESTIGATING")
	_add_transition("ACCUSING", "solve_found", "ENDING")
	_add_transition("ACCUSING", "restart", "BRIEFING")
	_add_transition("ENDING", "finish_ending", "RESULT")
	_add_transition("ENDING", "restart", "BRIEFING")
	_add_transition("RESULT", "restart", "BRIEFING")
	add_child(chart)

func _add_transition(from_key: String, event: String, to_key: String) -> void:
	var from_state: StateChartState = _states[from_key]
	var to_state: StateChartState = _states[to_key]
	var t := Transition.new()
	t.name = "to_%s_%s" % [to_key.to_lower(), event]
	t.event = StringName(event)
	from_state.add_child(t)
	t.to = t.get_path_to(to_state)

func _on_state_entered(key: String) -> void:
	_current = key
	state_entered.emit(key)

func current_state() -> String:
	return _current

## CaseFlow.state_changed(prev_key, next_key)에 연결한다.
func notify(from_key: String, to_key: String) -> bool:
	if not is_inside_tree() or chart == null or not chart.is_node_ready():
		return false
	if to_key == "BRIEFING":
		if _current == "BRIEFING" or _current.is_empty():
			return false
		chart.send_event(&"restart")
		return true
	var ev: String = str(TRANSITIONS.get(from_key + ">" + to_key, ""))
	if ev.is_empty():
		return false
	chart.send_event(StringName(ev))
	return true

func is_state_active(key: String) -> bool:
	if not _states.has(key):
		return false
	return bool((_states[key] as StateChartState).active)
