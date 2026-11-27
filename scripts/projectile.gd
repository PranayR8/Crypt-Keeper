class_name Projectile
extends Node2D

## A single shot in flight: an archer's arrow, the necromancer's
## soul bolt, or a priest's holy bolt. Homes to its target's current
## position; when it arrives it calls the on_hit Callable with the
## damage. If the target dies first, the shot fizzles. A null target
## means a fixed point (the crypt front) instead.

var main: Node = null
var target_node: Node2D = null
var target_pos: Vector2 = Vector2.ZERO
var on_hit: Callable = Callable()
var damage: int = 1
var speed: float = 420.0
var color: Color = Color(1, 1, 1)
var done: bool = false


func setup(p_main: Node, p_from: Vector2, p_target_node: Node2D, p_target_pos: Vector2, p_damage: int, p_color: Color, p_on_hit: Callable) -> void:
	main = p_main
	position = p_from
	target_node = p_target_node
	target_pos = p_target_pos
	damage = p_damage
	color = p_color
	on_hit = p_on_hit


func _process(delta: float) -> void:
	if done:
		return
	if main != null and main.paused:
		return
	if target_node != null:
		if not is_instance_valid(target_node):
			done = true
			queue_free()
			return
		# The target fell before the shot landed — fizzle.
		if target_node.get("dead") == true:
			done = true
			queue_free()
			return
		target_pos = target_node.global_position
	var to := target_pos - global_position
	var dist := to.length()
	if dist <= 14.0:
		if on_hit.is_valid():
			on_hit.call(damage)
		done = true
		queue_free()
		return
	global_position += to.normalized() * speed * delta
	rotation = to.angle()
	queue_redraw()


func _draw() -> void:
	# A glowing head with a short trail behind it.
	draw_circle(Vector2.ZERO, 4.0, color)
	draw_circle(Vector2.ZERO, 7.0, Color(color.r, color.g, color.b, 0.3))
	draw_line(Vector2(-12, 0), Vector2(-3, 0), Color(color.r, color.g, color.b, 0.6), 2.0)
