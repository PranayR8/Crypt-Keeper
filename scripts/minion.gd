class_name Minion
extends Node2D

## One of the necromancer's risen dead. Stands where it was raised
## and attacks the nearest enemy in range — a Skeleton or Zombie
## swings in melee, an Archer looses arrows from a distance. When
## it falls, it is gone for good (the corpse is spent).

enum Kind { SKELETON, ZOMBIE, ARCHER }

var main: Node = null
var kind: int = Kind.SKELETON
var hp: int = 5
var max_hp: int = 5
var dmg: int = 1
var attack_range: float = 56.0
var attack_interval: float = 1.0
var is_ranged: bool = false
var body_color: Color = Color(0.92, 0.92, 0.86)
var attack_timer: float = 0.0
var flash_timer: float = 0.0
var dead: bool = false
var bob_phase: float = 0.0


func setup(p_kind: int, p_hp_bonus: int, p_dmg_bonus: int, p_main: Node, p_pos: Vector2) -> void:
	kind = p_kind
	main = p_main
	position = p_pos
	match kind:
		Kind.SKELETON:
			max_hp = 5 + p_hp_bonus
			dmg = 1 + p_dmg_bonus
			attack_range = 56.0
			attack_interval = 1.0
			is_ranged = false
			body_color = Color(0.92, 0.92, 0.86)
		Kind.ZOMBIE:
			max_hp = 12 + p_hp_bonus
			dmg = 1 + p_dmg_bonus
			attack_range = 56.0
			attack_interval = 1.5
			is_ranged = false
			body_color = Color(0.45, 0.75, 0.35)
		Kind.ARCHER:
			max_hp = 3 + p_hp_bonus
			dmg = 1 + p_dmg_bonus
			attack_range = 230.0
			attack_interval = 1.2
			is_ranged = true
			body_color = Color(0.85, 0.85, 0.8)
	hp = max_hp
	attack_timer = 0.3
	bob_phase = randf() * TAU


func _process(delta: float) -> void:
	if main != null and main.paused:
		return
	if dead:
		return
	bob_phase += delta * 3.0
	queue_redraw()
	if flash_timer > 0.0:
		flash_timer -= delta
	attack_timer -= delta
	var target: Enemy = _nearest_enemy_in_range()
	if target == null:
		return
	if attack_timer <= 0.0:
		attack_timer = attack_interval
		if is_ranged:
			main.fire_projectile(global_position, target, dmg, Color(0.75, 0.95, 0.55))
		else:
			target.take_damage(dmg)
			main.add_effect(target.global_position, "hit")


func _nearest_enemy_in_range() -> Enemy:
	var best: Enemy = null
	var best_d := attack_range
	for e in main.enemies:
		if e == null:
			continue
		var ee := e as Enemy
		if ee == null or ee.dead:
			continue
		var d := global_position.distance_to(ee.global_position)
		if d <= best_d:
			best_d = d
			best = ee
	return best


func take_damage(n: int) -> void:
	if dead:
		return
	hp -= n
	flash_timer = 0.12
	queue_redraw()
	if hp <= 0:
		dead = true
		main.on_minion_died(self)


func _draw() -> void:
	var bob := sin(bob_phase) * 1.5
	# Shadow.
	draw_set_transform(Vector2(0, 14), 0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var flash := flash_timer > 0.0
	var body := Color(1, 1, 1) if flash else body_color
	if kind == Kind.ZOMBIE:
		# A shambling green body, arms out.
		draw_rect(Rect2(-8, -8 + bob, 16, 22), body)
		draw_circle(Vector2(0, -14 + bob), 8.0, Color(0.55, 0.8, 0.4) if not flash else Color(1, 1, 1))
		draw_line(Vector2(-8, -4 + bob), Vector2(-16, -4 + bob), body, 3.0)
		draw_line(Vector2(8, -4 + bob), Vector2(16, -4 + bob), body, 3.0)
		draw_circle(Vector2(-3, -15 + bob), 1.5, Color(0.1, 0.1, 0.1))
		draw_circle(Vector2(3, -15 + bob), 1.5, Color(0.1, 0.1, 0.1))
	else:
		# A skeleton: skull, ribs, and legs.
		draw_circle(Vector2(0, -14 + bob), 8.0, body)
		draw_circle(Vector2(-3, -15 + bob), 1.6, Color(0.1, 0.1, 0.1))
		draw_circle(Vector2(3, -15 + bob), 1.6, Color(0.1, 0.1, 0.1))
		for i in 3:
			var y := -6.0 + float(i) * 5.0 + bob
			draw_line(Vector2(-6, y), Vector2(6, y), body, 2.0)
		draw_line(Vector2(-4, 0 + bob), Vector2(-4, 13), body, 2.0)
		draw_line(Vector2(4, 0 + bob), Vector2(4, 13), body, 2.0)
		if kind == Kind.ARCHER:
			# A bow, drawn as an arc on the right side.
			draw_arc(Vector2(12, -4 + bob), 12.0, -PI * 0.45, PI * 0.45, 8, Color(0.5, 0.38, 0.22), 2.0)
			draw_line(Vector2(12, -16 + bob), Vector2(12, 8 + bob), Color(0.9, 0.9, 0.9), 1.0)
	# HP bar, only once damaged.
	if hp < max_hp:
		var w := 26.0
		draw_rect(Rect2(-w / 2.0, -28 + bob, w, 4.0), Color(0.15, 0.05, 0.05))
		draw_rect(Rect2(-w / 2.0, -28 + bob, w * float(hp) / float(max_hp), 4.0), Color(0.4, 0.9, 0.4))
