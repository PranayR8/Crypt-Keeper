# Crypt Keeper — Roadmap

A necromancy tower defence, built Nov 27, 2026 at Pranay's request
(he picked it from four necromancy concepts: Crypt Keeper, Gravekeeper,
Soul Harvest, Raise 'Em Up). Same stack as the God Simulator
(Godot 4.3+, GDScript, portrait 720×1280, GitHub Pages).

## v1 — done (built, tested, visually verified Nov 27, 2026)

- **Player feels:** you are the necromancer. Attackers march on your
  crypt, your skeletons hold the lanes, and every corpse is a soldier
  waiting to be raised.
- **Build:** three lanes, the crypt at the right, the necromancer
  loosing a soul bolt at the nearest attacker. Attackers (Villager,
  Knight, Priest, Paladin boss every 5th wave) walk in, fight minions
  in range, and batter the crypt when they reach it. A kill leaves a
  corpse with a pulsing green ring; tapping it raises a Skeleton,
  Zombie or Skeleton Archer right there, paid in souls. Souls come
  from kills and a wave-clear bonus. Between waves: four upgrades
  (skeleton HP, skeleton damage, crypt repair, necromancer bolt) and
  the next wave. Endless; game over when the crypt falls, best wave
  saved locally, Play Again resets.
- **Done when:** a wave plays start to finish, a corpse raises on tap,
  the crypt can fall, and the best wave persists. Verified by 36
  headless checks and a live browser playthrough (Wave 1, tap-to-raise,
  zero errors).
- **Status:** built and verified; deploy blocked on GitHub token scope
  (see README.md) — the repo exists, the token needs Crypt-Keeper added
  to its Repository access.

## Ideas for later (not started)

- A 2x speed button (the God Simulator has one; waves run at real time now).
- More undead: Ghost (fast, flies), Skeleton Mage, a Bone Golem.
- More attackers: a Catapult, a Witch, a hero that resurrects.
- A graveyard that grows between waves (the Gravekeeper idea folded in).
- Sound (the God Simulator's Phase 14 is the same gap).
- A "raise all corpses" button for when the field is full of dead.
