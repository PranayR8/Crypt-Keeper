class_name Enemy
extends Node2D

## One attacker marching on the crypt. Walks right along its lane,
## stops to fight any minion in range, and batters the crypt when it
## gets there. A Priest is ranged — it shoots a holy bolt from a
## distance instead of closing in. When it dies, main turns it into
## a corpse (and souls) for the necromancer to raise.

enum Kind { VILLAGER, KNIGHT, PRIEST, PALADIN }

var main: Node = null
var kind: int = Kind.VILLAGER
var hp: int = 3
var max_hp: int = 3
var dmg: int = 1
var speed: float = 42.0
var soul_value: int = 1
var is_ranged: bool = false
var attack_range: float = 48.0
var body_color: Color = Color(0.62, 0.5, 0.35)
var size_mult: float = 1.0
var lane_y: float = 640.0
var attack_timer: float = 0.0
var flash_timer: float = 0.0
var dead: bool = false


func setup(p_kind: int, p_lane_y: float, p_main: Node) -> void:
	kind = p_kind
	lane_y = p_lane_y
	main = p_main
	match kind:
		Kind.VILLAGER:
			max_hp = 2
			dmg = 1
			speed = 42.0
			soul_value = 1
			is_ranged = false
			attack_range = 48.0
			body_color = Color(0.62, 0.5, 0.35)
			size_mult = 1.0
		Kind.KNIGHT:
			max_hp = 9
			dmg = 2
			speed = 30.0
			soul_value = 3
			is_ranged = false
			attack_range = 48.0
			body_color = Color(0.55, 0.62, 0.75)
			size_mult = 1.1
		Kind.PRIEST:
			max_hp = 4
			dmg = 1
			speed = 36.0
			soul_value = 3
			is_ranged = true
			attack_range = 180.0
			body_color = Color(0.92, 0.88, 0.7)
			size_mult = 1.0
		Kind.PALADIN:
			max_hp = 42
			dmg = 3
			speed = 24.0
			soul_value = 10
			is_ranged = false
			attack_range = 52.0
			body_color = Color(0.95, 0.78, 0.25)
			size_mult = 1.5
	hp = max_hp
	position = Vector2(CK.SPAWN_X, lane_y)


func _process(delta: float) -> void:
	if main != null and main.paused:
		return
	if dead:
		return
	if flash_timer > 0.0:
		flash_timer -= delta
		queue_redraw()
	attack_timer -= delta
	# A minion in range comes first — stop and fight it.
	var target: Minion = _nearest_minion_in_range()
	if target != null:
		if attack_timer <= 0.0:
			attack_timer = 1.2
			if is_ranged:
				main.fire_projectile(global_position, target, dmg, Color(1.0, 0.9, 0.4))
			else:
				target.take_damage(dmg)
				main.add_effect(target.global_position, "hit")
		return
	# No minion in range — head for the crypt.
	var dist_crypt := global_position.distance_to(CK.CRYPT_FRONT)
	if is_ranged and dist_crypt <= attack_range:
		if attack_timer <= 0.0:
			attack_timer = 1.8
			main.fire_projectile(global_position, null, dmg, Color(1.0, 0.9, 0.4), CK.CRYPT_FRONT)
		return
	if global_position.x >= CK.CRYPT_X - 12.0:
		if attack_timer <= 0.0:
			attack_timer = 1.2
			main.damage_crypt(dmg)
			main.add_effect(Vector2(CK.CRYPT_X, lane_y), "hit")
		return
	global_position.x += speed * delta


func _nearest_minion_in_range() -> Minion:
	var best: Minion = null
	var best_d := attack_range
	for m in main.minions:
		if m == null:
			continue
		var mm := m as Minion
		if mm == null or mm.dead:
			continue
		var d := global_position.distance_to(mm.global_position)
		if d <= best_d:
			best_d = d
			best = mm
	return best


func take_damage(n: int) -> void:
	if dead:
		return
	hp -= n
	flash_timer = 0.12
	queue_redraw()
	if hp <= 0:
		dead = true
		main.on_enemy_died(self)


func _draw() -> void:
	var s := size_mult
	# Shadow (a squashed circle).
	draw_set_transform(Vector2(0, 14 * s), 0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 12 * s, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var flash := flash_timer > 0.0
	var body := Color(1, 1, 1) if flash else body_color
	# Body.
	draw_rect(Rect2(-8 * s, -8 * s, 16 * s, 22 * s), body)
	# Head.
	var skin := Color(0.9, 0.78, 0.62) if not flash else Color(1, 1, 1)
	draw_circle(Vector2(0, -14 * s), 8 * s, skin)
	# Weapon: a sword for knights/paladins, a staff for priests,
	# a pitchfork for villagers.
	var weapon := Color(0.8, 0.8, 0.85)
	if kind == Kind.PRIEST:
		draw_line(Vector2(10 * s, -22 * s), Vector2(10 * s, 8 * s), Color(0.85, 0.7, 0.3), 2.0)
		draw_circle(Vector2(10 * s, -24 * s), 3.5 * s, Color(1.0, 0.9, 0.4))
	elif kind == Kind.VILLAGER:
		draw_line(Vector2(10 * s, -20 * s), Vector2(10 * s, 10 * s), Color(0.5, 0.38, 0.22), 2.0)
		draw_line(Vector2(6 * s, -20 * s), Vector2(14 * s, -20 * s), weapon, 2.0)
	else:
		draw_line(Vector2(10 * s, -18 * s), Vector2(10 * s, 10 * s), weapon, 2.5)
	# Paladin: a gold crown.
	if kind == Kind.PALADIN:
		draw_rect(Rect2(-7 * s, -24 * s, 14 * s, 5 * s), Color(1.0, 0.85, 0.3))
	# HP bar, only once damaged.
	if hp < max_hp:
		var w := 28.0 * s
		draw_rect(Rect2(-w / 2.0, -30 * s, w, 4.0), Color(0.15, 0.05, 0.05))
		draw_rect(Rect2(-w / 2.0, -30 * s, w * float(hp) / float(max_hp), 4.0), Color(0.3, 0.85, 0.3))
