# Crypt Keeper — a necromancy tower defence

A tower-defence game where you play a necromancer holding a crypt
against waves of villagers, knights and priests. When an attacker
dies it leaves a corpse — tap it to raise a Skeleton, Zombie or
Skeleton Archer right where it fell, paid for with the souls the
dead drop. Between waves, spend souls on upgrades (skeleton HP/DMG,
crypt repair, necromancer bolt) and start the next wave. A Paladin
boss every 5th wave. Endless; game over when the crypt falls, best
wave saved locally.

## Status

- **v1 built, tested and visually verified Nov 27, 2026** (Godot 4.3+,
  GDScript, portrait 720×1280, web export). 36 headless checks green
  (combat 5, raise 8, waves 7, game over 6, upgrades 10). Live browser
  playthrough: Wave 1 plays out, corpses show the green "raise me"
  ring, tap-to-raise works (souls 34 → 24 for a Skeleton), zero errors.
- **DEPLOY BLOCKED Nov 27, 2026:** the repo github.com/PranayR8/Crypt-Keeper
  EXISTS (created via the API) but is empty, and the fine-grained PAT
  (custom.github) is scoped to the God-Simulator repo only — the seed
  commit via the Contents API returns 403 "Resource not accessible by
  personal access token". Fix: Pranay adds Crypt-Keeper to the token's
  Repository access (GitHub → Settings → Developer settings → Personal
  access tokens → Fine-grained tokens → the token → Repository access →
  add Crypt-Keeper, Contents: Read and write). Then re-run:
  `python3 ~/workspace/custom-connectors/custom.github/bin/crypt_keeper_deploy.py deploy`.
  Live URL will be https://pranayr8.github.io/Crypt-Keeper/ (pck 38,360 bytes).
- Staging: `~/workspace/crypt-keeper-github/` (committed, main 3770453 +
  .gitignore). Deploy helper: `~/workspace/custom-connectors/custom.github/bin/crypt_keeper_deploy.py`
  (a copy of the God Simulator helper with REPO/STAGING repointed).
  Local server for testing: port 8932 (`web-export/`).
  Do NOT deploy into the God-Simulator repo's docs/ — its helper does a
  full-tree push from staging files only, so a later God Simulator deploy
  would wipe a crypt-keeper subfolder.

## Balance (v1, tuned Nov 27)

- Villager HP 2 (was 3 — wave 1 was unwinnable: 4 villagers reached
  the crypt and destroyed it while the skeletons only killed 2).
  3 starting skeletons, one per lane at x=250 (was 2). Wave 1 now
  completes with 6 kills and 42 souls (30 + 6 kills + 6 bonus).
- Skeleton 5 HP / 1 dmg / 56 range / 1.0s, cost 10. Zombie 12 HP /
  1 dmg / 56 / 1.5s, cost 20, unlocks wave 2. Archer 3 HP / 1 dmg /
  230 range / 1.2s, cost 25, unlocks wave 3. Skeleton unlock is wave 0
  (available before wave 1 — the first version had it at wave 1 and
  the player could not raise before the first wave started).
- Knight 9 HP / 2 dmg / 3 souls. Priest 4 HP / 1 dmg ranged (180) /
  3 souls. Paladin 42 HP / 3 dmg / 10 souls, every 5th wave.
  Crypt 30 HP. Necromancer bolt 1 dmg / 2.0s / range 260.
  Corpses fade after 12s. Wave N: 4 + 2N attackers (knights from wave 2,
  capped 4; priests from wave 3, capped 3); wave-clear bonus 5 + N souls.
- Upgrades: Skeleton HP +2 (15, max 5, applies to standing minions too),
  Skeleton DMG +1 (20, max 3), Repair Crypt +10 (15), Necro Bolt +1 (25, max 3).

## Files

- Project: `~/workspace/crypt-keeper-godot/` (project.godot, main.tscn,
  scripts: main.gd, enemy.gd, minion.gd, corpse.gd, projectile.gd, defs.gd/CK).
- Tests: `~/workspace/crypt-keeper-checks/test_{combat,raise,wave,gameover,upgrades}.gd`
  (run headless with `--path . -s <file>`; each deletes the save first,
  sets process_mode DISABLED, and drives _process manually).
- Visual checks: `visual-check-v1.py` (start + battle), `visual-check-v1b.py`
  (tap a corpse by its green ring — clusters the green pixels by lane
  so two corpses do not average into the gap between them).
- Gotchas: the web-export dir must exist before `--export-release` or the
  export fails ("Target folder does not exist"). A Projectile needs a
  `done` flag or it double-hits when _process is driven manually in tests
  (queue_free only lands when the tree iterates). The between-wave panel
  and game-over panel use mouse_filter IGNORE so corpses under their empty
  areas stay tappable; their buttons still take taps. Labels are
  mouse_filter IGNORE so they never block a corpse tap.
