class_name Corpse
extends Node2D

## A fallen enemy, waiting to be raised. Tapping it (while the
## necromancer has the souls) raises a minion of the selected kind
## right where it fell. It fades after CK.CORPSE_FADE seconds if
## nobody claims it — the dead do not wait forever. The pulsing
## green ring is the "raise me" signal.

var main: Node = null
var fade_time: float = 12.0
var body_color: Color = Color(0.62, 0.5, 0.35)
var pulse: float = 0.0
var expired: bool = false


func setup(p_main: Node, p_pos: Vector2, p_color: Color) -> void:
	main = p_main
	position = p_pos
	body_color = p_color
	fade_time = CK.CORPSE_FADE
	pulse = randf() * TAU


func _process(delta: float) -> void:
	if main != null and main.paused:
		return
	if expired:
		return
	fade_time -= delta
	pulse += delta * 4.0
	queue_redraw()
	if fade_time <= 0.0:
		expired = true
		main.on_corpse_expired(self)


func _draw() -> void:
	var a := 1.0
	if fade_time < 3.0:
		a = maxf(0.0, fade_time / 3.0)
	# The "raise me" ring, pulsing green.
	var ring_r := 26.0 + sin(pulse) * 3.0
	draw_arc(Vector2.ZERO, ring_r, 0, TAU, 24, Color(0.45, 0.95, 0.45, 0.55 * a), 2.0)
	# The fallen body, lying flat.
	var c := body_color
	c.a = a
	draw_rect(Rect2(-14, -5, 28, 10), c)
	draw_circle(Vector2(-16, 0), 6.0, Color(0.9, 0.78, 0.62, a))
	# A soul wisp bobbing above it.
	var wisp_y := -14.0 + sin(pulse * 0.7) * 3.0
	draw_circle(Vector2(8, wisp_y), 4.0, Color(0.65, 0.95, 0.85, 0.85 * a))
	draw_circle(Vector2(8, wisp_y), 7.0, Color(0.65, 0.95, 0.85, 0.25 * a))
