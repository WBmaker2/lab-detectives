class_name SaveData
extends RefCounted
## 저장 데이터 모델 — ForgeJSONGD로 JSON 직렬화되는 순수 데이터 클래스
## version: 1 / cases: 사건별 기록 / unlocked_cases: 해금된 사건 id / compendium: 사건별 수집 증거 id

var version: int = 1
var cases: Dictionary = {}
var unlocked_cases: Array = []
var compendium: Dictionary = {}
