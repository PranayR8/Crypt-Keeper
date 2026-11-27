class_name Main
extends Node2D

## Crypt Keeper — a necromancy tower defence.
##
## The crypt sits at the right; attackers march in from the left
## along three lanes. The necromancer looses a soul bolt at the
## nearest attacker. When an attacker dies it leaves a corpse, and
## tapping the corpse raises a minion of the selected kind right
## where it fell — paid for with the souls the dead drop. Between
## waves the player spends souls on upgrades and starts the next
## wave. If the crypt's HP reaches zero, the game is over.

const SAVE_PATH := "user://crypt_keeper_save.json"

# State.
var paused: bool = false
var game_over: bool = false
var wave: int = 0
var wave_active: bool = false
var souls: int = CK.START_SOULS
var crypt_hp: int = CK.CRYPT_MAX_HP
var kills: int = 0
var selected_raise: int = 0
var hp_level: int = 0
var dmg_level: int = 0
var bolt_level: int = 0
var best_wave: int = 0
var best_kills: int = 0

var enemies: Array[Enemy] = []
var minions: Array[Minion] = []
var corpses: Array[Corpse] = []
var effects: Array[Dictionary] = []

var spawn_queue: Array[Dictionary] = []
var spawn_timer: float = 0.0
var bolt_timer: float = 0.0
var wave_enemies_total: int = 0
var time: float = 0.0

# Decorations (precomputed so they are stable).
var tombstones: Array[Vector2] = []
var trees: Array[Vector2] = []

# UI.
var ui: CanvasLayer
var wave_label: Label
var souls_label: Label
var crypt_label: Label
var kills_label: Label
var status_label: Label
var hint_label: Label
var banner_label: Label
var pause_button: Button
var raise_buttons: Array[Button] = []
var between_panel: Panel
var between_title: Label
var between_souls: Label
var upgrade_buttons: Array[Button] = []
var start_wave_button: Button
var gameover_panel: Panel
var gameover_text: Label
var banner_timer: float = 0.0
var banner_max: float = 2.0
var hint_timer: float = 0.0


func hp_bonus() -> int:
	return hp_level * 2


func dmg_bonus() -> int:
	return dmg_level


func bolt_dmg() -> int:
	return 1 + bolt_level


func _ready() -> void:
	load_save()
	_build_decorations()
	_build_ui()
	_spawn_start_skeletons()
	_show_between_panel()
	refresh_hud()
	refresh_raise_buttons()


func _process(delta: float) -> void:
	if paused or game_over:
		_update_banner(delta)
		_update_hint(delta)
		return
	time += delta
	# Spawn from the queue.
	if wave_active and not spawn_queue.is_empty():
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = 0.9
			var entry: Dictionary = spawn_queue.pop_front()
			spawn_enemy(int(entry["kind"]), float(entry["lane"]))
	# Necromancer bolt.
	bolt_timer -= delta
	if bolt_timer <= 0.0:
		bolt_timer = CK.BOLT_INTERVAL
		var target := _nearest_enemy_to(CK.NECRO_POS, CK.BOLT_RANGE)
		if target != null:
			fire_projectile(CK.NECRO_POS + Vector2(0, -20), target, bolt_dmg(), Color(0.7, 0.4, 1.0))
	# Wave complete?
	if wave_active and spawn_queue.is_empty() and enemies.is_empty():
		wave_active = false
		souls += CK.WAVE_CLEAR_BONUS + wave
		_show_hint("Wave %d cleared! +%d souls" % [wave, CK.WAVE_CLEAR_BONUS + wave])
		_show_between_panel()
	# Effects.
	for i in range(effects.size() - 1, -1, -1):
		var ef: Dictionary = effects[i]
		ef["t"] = float(ef["t"]) - delta
		if float(ef["t"]) <= 0.0:
			effects.remove_at(i)
	_update_banner(delta)
	_update_hint(delta)
	refresh_hud()
	queue_redraw()


func _draw() -> void:
	# Ground.
	draw_rect(Rect2(0, CK.TOP_BAR_H, 720, CK.TOOLBAR_Y - CK.TOP_BAR_H), Color(0.12, 0.16, 0.11))
	# Lanes: dirt bands with a dashed centre line.
	for y in CK.LANES_Y:
		draw_rect(Rect2(0, y - CK.LANE_HALF, CK.CRYPT_X, CK.LANE_HALF * 2.0), Color(0.23, 0.19, 0.13))
		var x := 10.0
		while x < CK.CRYPT_X - 10.0:
			draw_rect(Rect2(x, y - 2, 16, 4), Color(0.35, 0.3, 0.2))
			x += 34.0
	# Tombstones.
	for p in tombstones:
		draw_rect(Rect2(p.x - 8, p.y - 12, 16, 22), Color(0.45, 0.45, 0.48))
		draw_circle(Vector2(p.x, p.y - 12), 8.0, Color(0.45, 0.45, 0.48))
		draw_line(Vector2(p.x - 4, p.y - 4), Vector2(p.x + 4, p.y - 4), Color(0.3, 0.3, 0.32), 1.5)
	# Dead trees.
	for p in trees:
		draw_line(Vector2(p.x, p.y), Vector2(p.x, p.y - 46), Color(0.25, 0.18, 0.12), 4.0)
		draw_line(Vector2(p.x, p.y - 30), Vector2(p.x - 18, p.y - 52), Color(0.25, 0.18, 0.12), 2.5)
		draw_line(Vector2(p.x, p.y - 36), Vector2(p.x + 16, p.y - 56), Color(0.25, 0.18, 0.12), 2.5)
	_draw_crypt()
	_draw_necromancer()
	_draw_effects()


func _draw_crypt() -> void:
	# Stone body.
	draw_rect(Rect2(CK.CRYPT_X, 300, 120, 640), Color(0.32, 0.32, 0.36))
	# Roof.
	var roof := PackedVector2Array([Vector2(CK.CRYPT_X - 8, 300), Vector2(660, 240), Vector2(728, 300)])
	draw_colored_polygon(roof, Color(0.25, 0.25, 0.3))
	# Door (rect + arched top).
	draw_rect(Rect2(648, 820, 44, 120), Color(0.1, 0.08, 0.1))
	draw_circle(Vector2(670, 820), 22.0, Color(0.1, 0.08, 0.1))
	# A skull above the door.
	draw_circle(Vector2(670, 760), 14.0, Color(0.85, 0.85, 0.8))
	draw_circle(Vector2(665, 758), 3.0, Color(0.1, 0.1, 0.1))
	draw_circle(Vector2(675, 758), 3.0, Color(0.1, 0.1, 0.1))
	# Torches flanking the door, flames flickering.
	var flick := 1.0 + sin(time * 7.0) * 0.15
	draw_circle(Vector2(624, 800), 7.0 * flick, Color(1.0, 0.6, 0.15))
	draw_circle(Vector2(716, 800), 7.0 * flick, Color(1.0, 0.6, 0.15))
	draw_line(Vector2(624, 806), Vector2(624, 830), Color(0.4, 0.3, 0.2), 3.0)
	draw_line(Vector2(716, 806), Vector2(716, 830), Color(0.4, 0.3, 0.2), 3.0)
	# Cracks.
	draw_line(Vector2(620, 400), Vector2(640, 460), Color(0.2, 0.2, 0.22), 2.0)
	draw_line(Vector2(640, 460), Vector2(630, 520), Color(0.2, 0.2, 0.22), 2.0)
	draw_line(Vector2(700, 500), Vector2(690, 560), Color(0.2, 0.2, 0.22), 2.0)
	# HP bar above the roof, only once damaged.
	if crypt_hp < CK.CRYPT_MAX_HP:
		var w := 100.0
		draw_rect(Rect2(620, 222, w, 8), Color(0.15, 0.05, 0.05))
		draw_rect(Rect2(620, 222, w * float(crypt_hp) / float(CK.CRYPT_MAX_HP), 8), Color(0.85, 0.3, 0.3))


func _draw_necromancer() -> void:
	var p := CK.NECRO_POS
	var pulse := 1.0 + sin(time * 3.0) * 0.12
	# Robe.
	var robe := PackedVector2Array([Vector2(p.x - 16, p.y + 16), Vector2(p.x + 16, p.y + 16), Vector2(p.x + 9, p.y - 14), Vector2(p.x - 9, p.y - 14)])
	draw_colored_polygon(robe, Color(0.16, 0.1, 0.28))
	# Hood and glowing eyes.
	draw_circle(Vector2(p.x, p.y - 20), 11.0, Color(0.12, 0.08, 0.22))
	draw_circle(Vector2(p.x - 4, p.y - 21), 2.0, Color(0.5, 0.95, 0.9))
	draw_circle(Vector2(p.x + 4, p.y - 21), 2.0, Color(0.5, 0.95, 0.9))
	# Staff with a pulsing orb.
	draw_line(Vector2(p.x + 18, p.y + 14), Vector2(p.x + 18, p.y - 34), Color(0.35, 0.25, 0.15), 3.0)
	draw_circle(Vector2(p.x + 18, p.y - 38), 7.0 * pulse, Color(0.7, 0.4, 1.0))
	draw_circle(Vector2(p.x + 18, p.y - 38), 11.0 * pulse, Color(0.7, 0.4, 1.0, 0.3))


func _draw_effects() -> void:
	for ef in effects:
		var kind: String = ef["kind"]
		var t: float = float(ef["t"])
		var max_t: float = float(ef["max"])
		var frac := clampf(t / max_t, 0.0, 1.0)
		var pos: Vector2 = ef["pos"]
		if kind == "raise":
			var r := 12.0 + (1.0 - frac) * 30.0
			draw_arc(pos, r, 0, TAU, 24, Color(0.45, 0.95, 0.45, 0.8 * frac), 3.0)
		elif kind == "soul":
			var p := pos + Vector2(0, -(1.0 - frac) * 40.0)
			draw_circle(p, 4.0, Color(0.65, 0.95, 0.85, 0.9 * frac))
		elif kind == "hit":
			draw_circle(pos, 8.0 * frac + 2.0, Color(1.0, 0.9, 0.4, 0.8 * frac))
		elif kind == "poof":
			draw_circle(pos, 10.0 * (1.0 - frac) + 4.0, Color(0.7, 0.7, 0.7, 0.5 * frac))


# --- Input: tap a corpse to raise it. ---


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	var pos := Vector2.ZERO
	var tapped := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			pos = t.position
			tapped = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pos = mb.position
			tapped = true
	if tapped:
		_handle_tap(pos)


func _handle_tap(pos: Vector2) -> void:
	if paused:
		return
	var best: Corpse = null
	var best_d := 44.0
	for c in corpses:
		if c.expired:
			continue
		var d := pos.distance_to(c.global_position)
		if d <= best_d:
			best_d = d
			best = c
	if best == null:
		return
	_raise_at(best)


func _raise_at(corpse: Corpse) -> void:
	var unlock_wave: int = int(CK.RAISE_UNLOCK_WAVE[selected_raise])
	if wave < unlock_wave:
		_show_hint("%s unlocks at wave %d" % [String(CK.RAISE_NAMES[selected_raise]), unlock_wave])
		return
	var cost: int = int(CK.RAISE_COSTS[selected_raise])
	if souls < cost:
		_show_hint("Not enough souls — need %d" % cost)
		return
	souls -= cost
	var m := Minion.new()
	add_child(m)
	m.setup(selected_raise, hp_bonus(), dmg_bonus(), self, corpse.global_position)
	minions.append(m)
	_remove_corpse(corpse)
	add_effect(corpse.global_position, "raise")
	_show_hint("%s rises!" % String(CK.RAISE_NAMES[selected_raise]))
	refresh_hud()
	refresh_raise_buttons()


# --- Waves. ---


func build_wave(n: int) -> Array[Dictionary]:
	var queue: Array[Dictionary] = []
	var count := 4 + 2 * n
	var knights := 0
	var priests := 0
	if n >= 2:
		knights = mini(n, 4)
	if n >= 3:
		priests = mini(n - 1, 3)
	var villagers := count - knights - priests
	for i in villagers:
		queue.append({"kind": Enemy.Kind.VILLAGER, "lane": CK.LANES_Y[randi() % 3]})
	for i in knights:
		queue.append({"kind": Enemy.Kind.KNIGHT, "lane": CK.LANES_Y[randi() % 3]})
	for i in priests:
		queue.append({"kind": Enemy.Kind.PRIEST, "lane": CK.LANES_Y[randi() % 3]})
	if n % 5 == 0:
		queue.append({"kind": Enemy.Kind.PALADIN, "lane": CK.LANES_Y[randi() % 3]})
	queue.shuffle()
	return queue


func start_wave() -> void:
	if game_over or wave_active:
		return
	wave += 1
	wave_active = true
	spawn_queue = build_wave(wave)
	wave_enemies_total = spawn_queue.size()
	spawn_timer = 1.0
	between_panel.visible = false
	_show_banner("Wave %d" % wave)
	refresh_hud()
	refresh_raise_buttons()


func spawn_enemy(kind: int, lane_y: float) -> void:
	var e := Enemy.new()
	add_child(e)
	e.setup(kind, lane_y, self)
	enemies.append(e)


func _spawn_start_skeletons() -> void:
	for p in CK.START_SKELETONS:
		var m := Minion.new()
		add_child(m)
		m.setup(Minion.Kind.SKELETON, hp_bonus(), dmg_bonus(), self, p)
		minions.append(m)


func _nearest_enemy_to(pos: Vector2, max_range: float) -> Enemy:
	var best: Enemy = null
	var best_d := max_range
	for e in enemies:
		if e.dead:
			continue
		var d := pos.distance_to(e.global_position)
		if d <= best_d:
			best_d = d
			best = e
	return best


# --- Combat events (called by the entities). ---


func on_enemy_died(e: Enemy) -> void:
	enemies.erase(e)
	souls += e.soul_value
	kills += 1
	var c := Corpse.new()
	add_child(c)
	c.setup(self, e.global_position, e.body_color)
	corpses.append(c)
	add_effect(e.global_position, "soul")
	e.queue_free()
	refresh_hud()
	refresh_raise_buttons()


func on_minion_died(m: Minion) -> void:
	minions.erase(m)
	add_effect(m.global_position, "poof")
	m.queue_free()


func on_corpse_expired(c: Corpse) -> void:
	corpses.erase(c)
	c.queue_free()


func damage_crypt(n: int) -> void:
	if game_over:
		return
	crypt_hp = maxi(0, crypt_hp - n)
	refresh_hud()
	if crypt_hp <= 0:
		_game_over()


func _game_over() -> void:
	game_over = true
	wave_active = false
	paused = true
	if wave > best_wave:
		best_wave = wave
	if kills > best_kills:
		best_kills = kills
	save_best()
	gameover_text.text = "You survived %d wave%s · %d kills\nBest: %d waves" % [wave, "" if wave == 1 else "s", kills, best_wave]
	gameover_panel.visible = true
	between_panel.visible = false


func restart() -> void:
	for e in enemies:
		e.queue_free()
	for m in minions:
		m.queue_free()
	for c in corpses:
		c.queue_free()
	for ch in get_children():
		if ch is Projectile:
			ch.queue_free()
	enemies.clear()
	minions.clear()
	corpses.clear()
	effects.clear()
	spawn_queue.clear()
	wave = 0
	wave_active = false
	souls = CK.START_SOULS
	crypt_hp = CK.CRYPT_MAX_HP
	kills = 0
	hp_level = 0
	dmg_level = 0
	bolt_level = 0
	selected_raise = 0
	game_over = false
	paused = false
	pause_button.text = "Pause"
	spawn_timer = 0.0
	bolt_timer = 0.0
	_spawn_start_skeletons()
	gameover_panel.visible = false
	_show_between_panel()
	refresh_hud()
	refresh_raise_buttons()


func _remove_corpse(c: Corpse) -> void:
	corpses.erase(c)
	c.queue_free()


func fire_projectile(from_pos: Vector2, target_node: Node2D, damage: int, color: Color, target_pos_override: Vector2 = Vector2.ZERO) -> void:
	var p := Projectile.new()
	add_child(p)
	var on_hit: Callable
	var tp := target_pos_override
	if target_node != null:
		on_hit = Callable(target_node, "take_damage")
		tp = target_node.global_position
	else:
		on_hit = Callable(self, "damage_crypt")
		tp = target_pos_override
	p.setup(self, from_pos, target_node, tp, damage, color, on_hit)


func add_effect(pos: Vector2, kind: String) -> void:
	var max_t := 0.6
	if kind == "soul":
		max_t = 0.8
	elif kind == "hit":
		max_t = 0.25
	elif kind == "poof":
		max_t = 0.5
	effects.append({"pos": pos, "kind": kind, "t": max_t, "max": max_t})


# --- Upgrades. ---


func buy_upgrade(kind: int) -> void:
	match kind:
		0:
			if hp_level >= CK.UPGRADE_HP_MAX or souls < CK.UPGRADE_HP_COST:
				return
			souls -= CK.UPGRADE_HP_COST
			hp_level += 1
			for m in minions:
				m.max_hp += 2
				m.hp = mini(m.max_hp, m.hp + 2)
		1:
			if dmg_level >= CK.UPGRADE_DMG_MAX or souls < CK.UPGRADE_DMG_COST:
				return
			souls -= CK.UPGRADE_DMG_COST
			dmg_level += 1
			for m in minions:
				m.dmg += 1
		2:
			if crypt_hp >= CK.CRYPT_MAX_HP or souls < CK.UPGRADE_REPAIR_COST:
				return
			souls -= CK.UPGRADE_REPAIR_COST
			crypt_hp = mini(CK.CRYPT_MAX_HP, crypt_hp + CK.UPGRADE_REPAIR_AMOUNT)
		3:
			if bolt_level >= CK.UPGRADE_BOLT_MAX or souls < CK.UPGRADE_BOLT_COST:
				return
			souls -= CK.UPGRADE_BOLT_COST
			bolt_level += 1
	_show_hint("Upgrade bought!")
	refresh_upgrade_buttons()
	refresh_hud()


func select_raise(i: int) -> void:
	var unlock_wave: int = int(CK.RAISE_UNLOCK_WAVE[i])
	if wave < unlock_wave:
		_show_hint("%s unlocks at wave %d" % [String(CK.RAISE_NAMES[i]), unlock_wave])
		return
	selected_raise = i
	refresh_raise_buttons()


func toggle_pause() -> void:
	if game_over:
		return
	paused = not paused
	pause_button.text = "Resume" if paused else "Pause"
	if paused:
		_show_hint("Paused")


# --- HUD and panels. ---


func refresh_hud() -> void:
	wave_label.text = "Wave %d" % wave
	souls_label.text = "Souls %d" % souls
	crypt_label.text = "Crypt %d/%d" % [crypt_hp, CK.CRYPT_MAX_HP]
	kills_label.text = "Kills %d" % kills
	if wave_active:
		status_label.text = "Wave %d — %d enemies left" % [wave, spawn_queue.size() + enemies.size()]
	else:
		status_label.text = "Tap a corpse to raise the dead"


func refresh_raise_buttons() -> void:
	for i in 3:
		var b := raise_buttons[i]
		var cost: int = int(CK.RAISE_COSTS[i])
		var unlock_wave: int = int(CK.RAISE_UNLOCK_WAVE[i])
		var nm := String(CK.RAISE_NAMES[i])
		if wave < unlock_wave:
			b.text = "%s · W%d" % [nm, unlock_wave]
			b.modulate = Color(0.55, 0.55, 0.55)
		else:
			b.text = "%s %d" % [nm, cost]
			if i == selected_raise:
				b.modulate = Color(0.6, 1.0, 0.6)
			elif souls < cost:
				b.modulate = Color(0.75, 0.75, 0.75)
			else:
				b.modulate = Color(1, 1, 1)


func refresh_upgrade_buttons() -> void:
	var hp_btn := upgrade_buttons[0]
	hp_btn.text = "Skeleton HP +2  (%d souls)  Lv %d/%d" % [CK.UPGRADE_HP_COST, hp_level, CK.UPGRADE_HP_MAX]
	hp_btn.disabled = hp_level >= CK.UPGRADE_HP_MAX or souls < CK.UPGRADE_HP_COST
	var dmg_btn := upgrade_buttons[1]
	dmg_btn.text = "Skeleton DMG +1  (%d souls)  Lv %d/%d" % [CK.UPGRADE_DMG_COST, dmg_level, CK.UPGRADE_DMG_MAX]
	dmg_btn.disabled = dmg_level >= CK.UPGRADE_DMG_MAX or souls < CK.UPGRADE_DMG_COST
	var rep_btn := upgrade_buttons[2]
	rep_btn.text = "Repair Crypt +10  (%d souls)" % CK.UPGRADE_REPAIR_COST
	rep_btn.disabled = crypt_hp >= CK.CRYPT_MAX_HP or souls < CK.UPGRADE_REPAIR_COST
	var bolt_btn := upgrade_buttons[3]
	bolt_btn.text = "Necro Bolt +1  (%d souls)  Lv %d/%d" % [CK.UPGRADE_BOLT_COST, bolt_level, CK.UPGRADE_BOLT_MAX]
	bolt_btn.disabled = bolt_level >= CK.UPGRADE_BOLT_MAX or souls < CK.UPGRADE_BOLT_COST


func _show_between_panel() -> void:
	if wave == 0:
		between_title.text = "The crypt awaits"
	else:
		between_title.text = "Wave %d complete!" % wave
	between_souls.text = "Souls: %d" % souls
	start_wave_button.text = "Start Wave %d" % (wave + 1)
	refresh_upgrade_buttons()
	between_panel.visible = true


func _show_banner(text: String) -> void:
	banner_label.text = text
	banner_timer = banner_max
	banner_label.modulate.a = 0.0


func _update_banner(delta: float) -> void:
	if banner_timer <= 0.0:
		return
	banner_timer -= delta
	var elapsed := banner_max - banner_timer
	var a := 1.0
	if elapsed < 0.3:
		a = elapsed / 0.3
	elif banner_timer < 0.8:
		a = banner_timer / 0.8
	banner_label.modulate.a = clampf(a, 0.0, 1.0)
	if banner_timer <= 0.0:
		banner_label.modulate.a = 0.0


func _show_hint(text: String) -> void:
	hint_label.text = text
	hint_timer = 2.0
	hint_label.modulate.a = 1.0


func _update_hint(delta: float) -> void:
	if hint_timer <= 0.0:
		return
	hint_timer -= delta
	if hint_timer <= 0.0:
		hint_label.modulate.a = 0.0


# --- UI construction. ---


func _panel_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = 8
	s.corner_radius_top_right = 8
	s.corner_radius_bottom_left = 8
	s.corner_radius_bottom_right = 8
	return s


func _make_label(text: String, pos: Vector2, size: Vector2, font_size: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _make_button(text: String, pos: Vector2, size: Vector2, font_size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", font_size)
	return b


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	# Top bar.
	var top := Panel.new()
	top.position = Vector2(0, 0)
	top.size = Vector2(720, CK.TOP_BAR_H)
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.08, 0.12, 0.95)))
	ui.add_child(top)
	wave_label = _make_label("Wave 0", Vector2(12, 8), Vector2(100, 48), 22)
	ui.add_child(wave_label)
	souls_label = _make_label("Souls 0", Vector2(118, 8), Vector2(120, 48), 22)
	ui.add_child(souls_label)
	crypt_label = _make_label("Crypt 0/0", Vector2(244, 8), Vector2(150, 48), 22)
	ui.add_child(crypt_label)
	kills_label = _make_label("Kills 0", Vector2(400, 8), Vector2(110, 48), 22)
	ui.add_child(kills_label)
	pause_button = _make_button("Pause", Vector2(620, 8), Vector2(88, 48), 20)
	pause_button.pressed.connect(toggle_pause)
	ui.add_child(pause_button)
	# Hint label (above the toolbar).
	hint_label = _make_label("", Vector2(0, 1052), Vector2(720, 40), 18, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.modulate.a = 0.0
	ui.add_child(hint_label)
	# Toolbar.
	var bar := Panel.new()
	bar.position = Vector2(0, CK.TOOLBAR_Y)
	bar.size = Vector2(720, 180)
	bar.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.08, 0.12, 0.95)))
	ui.add_child(bar)
	for i in 3:
		var b := _make_button("", Vector2(8 + i * 232, 1112), Vector2(224, 56), 20)
		b.pressed.connect(select_raise.bind(i))
		ui.add_child(b)
		raise_buttons.append(b)
	status_label = _make_label("", Vector2(0, 1176), Vector2(720, 48), 18, HORIZONTAL_ALIGNMENT_CENTER)
	ui.add_child(status_label)
	# Banner.
	banner_label = _make_label("", Vector2(0, 280), Vector2(720, 80), 56, HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.modulate.a = 0.0
	ui.add_child(banner_label)
	_build_between_panel()
	_build_gameover_panel()


func _build_between_panel() -> void:
	between_panel = Panel.new()
	between_panel.position = Vector2(60, 380)
	between_panel.size = Vector2(600, 420)
	between_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.1, 0.08, 0.14, 0.97)))
	# Ignore mouse itself so corpses under the panel's empty areas
	# stay tappable; the buttons inside still take their own taps.
	between_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(between_panel)
	between_title = _make_label("The crypt awaits", Vector2(20, 16), Vector2(560, 40), 28, HORIZONTAL_ALIGNMENT_CENTER)
	between_panel.add_child(between_title)
	between_souls = _make_label("Souls: 0", Vector2(20, 64), Vector2(560, 30), 20, HORIZONTAL_ALIGNMENT_CENTER)
	between_panel.add_child(between_souls)
	var upgrade_names: Array[String] = ["Skeleton HP +2", "Skeleton DMG +1", "Repair Crypt +10", "Necro Bolt +1"]
	for i in 4:
		var b := _make_button(upgrade_names[i], Vector2(20, 110 + i * 52), Vector2(560, 44), 18)
		b.pressed.connect(buy_upgrade.bind(i))
		between_panel.add_child(b)
		upgrade_buttons.append(b)
	start_wave_button = _make_button("Start Wave 1", Vector2(20, 330), Vector2(560, 56), 24)
	start_wave_button.pressed.connect(start_wave)
	between_panel.add_child(start_wave_button)


func _build_gameover_panel() -> void:
	gameover_panel = Panel.new()
	gameover_panel.position = Vector2(80, 420)
	gameover_panel.size = Vector2(560, 320)
	gameover_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.14, 0.06, 0.08, 0.97)))
	gameover_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(gameover_panel)
	var title := _make_label("The crypt has fallen!", Vector2(20, 20), Vector2(520, 44), 28, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
	gameover_panel.add_child(title)
	gameover_text = _make_label("", Vector2(20, 80), Vector2(520, 80), 20, HORIZONTAL_ALIGNMENT_CENTER)
	gameover_panel.add_child(gameover_text)
	var again := _make_button("Play Again", Vector2(20, 200), Vector2(520, 56), 24)
	again.pressed.connect(restart)
	gameover_panel.add_child(again)
	gameover_panel.visible = false


func _build_decorations() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	# Tombstones in the bands between the lanes (and above/below them).
	for i in 16:
		var x := rng.randf_range(20.0, 580.0)
		var y := 0.0
		var band := rng.randi_range(0, 3)
		if band == 0:
			y = rng.randf_range(90.0, 320.0)
		elif band == 1:
			y = rng.randf_range(480.0, 560.0)
		elif band == 2:
			y = rng.randf_range(720.0, 800.0)
		else:
			y = rng.randf_range(960.0, 1060.0)
		tombstones.append(Vector2(x, y))
	trees.append(Vector2(60, 200))
	trees.append(Vector2(540, 1000))
	trees.append(Vector2(80, 980))


# --- Save. ---


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		best_wave = int(data.get("best_wave", 0))
		best_kills = int(data.get("best_kills", 0))


func save_best() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"best_wave": best_wave, "best_kills": best_kills}))
