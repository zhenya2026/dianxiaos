# AI Collaboration Protocol — Hutong 1982

This repository is developed with more than one AI coding assistant. Treat this file as the shared hand-off agreement.

## Canonical development line

- Repository: `zhenya2026/dianxiaos`
- Current integration branch: `reference-art-rebuild`
- Do not push experimental work directly to `main`.
- Before editing, fetch the latest branch head and inspect the newest commits. Never assume a previous conversation's SHA is still current.
- If working on a separate branch, keep it focused and open a pull request against `reference-art-rebuild`. Do not force-push or reset shared branches.
- If another contributor has advanced the target branch, rebase/merge locally only after reviewing the changed files. Never overwrite their work with a stale whole-file replacement.

## Work ownership and boundaries

To reduce merge conflicts, prefer these boundaries unless a task requires otherwise:

- World presentation, scene composition, sprite placement, environmental animation: scene/art-focused changes.
- Player movement, collision, route following, transitions: `game/scripts/player.gd` and narrowly scoped world integration in `game/scripts/main.gd`.
- NPC schedules and daily behavior: `game/scripts/npc_schedule.gd` and NPC data.
- Reusable gameplay rules: `scripts/systems/` and `game/data/` where practical.
- Runtime and regression coverage: `game/tests/`.
- Build and CI: `.github/workflows/`.

`game/scripts/main.gd` is currently a high-conflict integration file. Avoid broad formatting, wholesale rewrites, or unrelated edits there. Prefer small, isolated functions and add tests alongside behavior changes.

## Required hand-off with every change

Every contributor should make commits small and descriptive. Commit messages should say what changed, not merely "update".

Before handing work off, report in the commit/PR description or the shared progress document:

1. Files changed and the intended behavior.
2. Any assumptions or known limitations.
3. Tests actually run, with pass/fail results. Never report an unrun test as passing.
4. Whether screenshots or an APK were produced, and the exact artifact/run link when available.

When touching a shared system, inspect recent commits first and explicitly call out possible interactions with other contributors' work.

## Acceptance checks

- Keep the 1982 northern Chinese small-town setting and the supplied reference pixel-art style consistent.
- Preserve landscape mobile controls, readable icon-led UI, distinct NPC silhouettes, and believable character scale.
- No player/NPC clipping through walls, poles, signs, counters, or roofs; route navigation must walk rather than teleport.
- Environmental animation must not create duplicate baked-in people, flags, bicycles, or props.
- Save/load, time progression, quests, NPC schedules, relationships, and inventory must remain coherent.
- A successful APK export alone is not proof of gameplay or visual quality. Validate the running game and inspect real screenshots where possible.

## Current integration note

The latest known integration branch has recent work on NPC activity-label overlap, character contact shadows, market cyclist placement, and walk-based map travel. The GitHub Actions run for commit `561235e54ca7d178fd0f628dee6b4a9972524b9f` failed before exposing usable job steps/logs. Treat the cause as unknown until a run provides diagnostics; do not assume the gameplay code is responsible or repeatedly rerun without new evidence.
