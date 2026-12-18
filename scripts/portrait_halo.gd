extends Control
## 초상화 뒤 은은한 원형 조명 (대화 패널·심문 패널 공용)

var tint: Color = Color("ffcf5c")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.46
	draw_circle(c, r, Color(tint.r, tint.g, tint.b, 0.10))
	draw_circle(c, r * 0.78, Color(tint.r, tint.g, tint.b, 0.10))
	draw_arc(c, r, 0.0, TAU, 36, Color(tint.r, tint.g, tint.b, 0.35), 2.4, true)
