---
name: hutong-1982-production
description: Project-specific production rules for the Godot 4.7.2 top-down 1982 Chinese small-town life simulation.
---

# Hutong 1982 Production Skill

## Project contract
- Current migration target: Godot 4.7.2 stable. Do not use Godot 4.8 release candidates in production.
- Engine: Godot 4.7.2, GDScript, 2D top-down, Android landscape, GL Compatibility. Never silently upgrade the engine or copy 4.7-only APIs.
- Preserve the 1982 northern-China setting and the user's supplied hand-painted pixel-art reference as the single visual authority.
- Core experience: everyday life, work, relationships, growth, and cherishing people. Do not turn it into a checklist-heavy quest game.
- Existing working systems and user-authored assets are production value. Trace dependencies before rewriting or deleting.
- APK export is not gameplay or art approval.

## Mandatory workflow
1. Read project.godot, the active scene, owning scripts, relevant tests, and project docs before editing.
2. Identify the player-visible behavior and its owning system. Make the smallest complete vertical change; do not add a parallel implementation.
3. Confirm exact Godot 4.7.2 API compatibility. Later-version skills are principles, not permission to upgrade.
4. Preserve resource paths, input actions, save compatibility, mobile controls, and art direction.
5. Add or update focused regression tests for changed gameplay rules.
6. Run import/parse checks, project tests, runtime smoke tests, and screenshot capture where available. Report each separately.
7. Record changed files, commit, test evidence, and remaining device-only checks.

## Engineering rules
- Top-down CharacterBody2D actors use MOTION_MODE_FLOATING. Move in _physics_process, assign velocity in pixels/second, and call move_and_slide() once.
- Name collision layers and masks. Keep world blockers, player, NPC bodies, triggers, and interaction areas conceptually separate.
- Collision geometry is independent from artwork. Test entrances, roof edges, poles, signs, props, and map exits; avoid oversized rectangles that close valid paths.
- Actor depth follows foot position. Shadows stay soft and anchored to feet; scale is judged against doors, windows, bicycles, and furniture.
- Locomotion animation follows actual displacement, not input. Blocked actors must not skate. Environmental motion must be a real overlay or shader deformation.
- NPC schedules produce valid destinations and paths in the current region. Schedule decisions and movement execution remain separate.
- Prefer stable IDs and data-driven definitions for NPCs, items, dialogue, recipes, quests, and activities.
- Persistent data requires schema versioning, safe defaults, validation, atomic writes, and migration. Never silently discard an older save.
- UI fits landscape phones, respects safe areas, keeps exploration visible, uses touch-sized controls, and provides understandable labels/tooltips.

## Art acceptance
- Match palette, pixel density, outlines, texture detail, lighting direction, and shadow softness across assets.
- NPCs need distinct silhouettes, clothing, age cues, poses, and animation; no generic color-block placeholders.
- Separate background, walkable ground, blockers, interactive props, actors, foreground occluders, and ambient animation wherever possible.
- Capture runtime screenshots and compare framing against the user's reference before expanding locations.

## Acceptance gates
- Static: no broken resource paths, parse errors, or invalid data.
- Behavioral: repeatable tests cover movement, collision, schedule, interaction, save/load, and affected failure/recovery paths.
- Visual: real runtime screenshots confirm scale, layering, palette, UI legibility, and animation.
- Device: Android landscape touch controls, performance, lifecycle, and save persistence are checked on a real phone before release claims.