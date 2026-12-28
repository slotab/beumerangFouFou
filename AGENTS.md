# AGENTS.md

## Project overview

- Godot 4.8 game titled **Beumerang Foufou**.
- Uses the **GL Compatibility** renderer, with Direct3D 12 configured for Windows.
- Jolt Physics is configured for 3D physics.
- The prototype includes a top-down arena, player movement, an automatically returning boomerang, targets, score, and waves.
- Gameplay code is in `scripts/`; the main scene is `scenes/main.tscn`, and `tests/smoke_test.gd` covers the core loop.

## Working guidelines

- Use Godot 4 APIs and GDScript for gameplay code unless the task requires another approach.
- Inspect relevant files and existing usage patterns before making changes.
- Keep changes scoped to the requested task and avoid introducing architecture before the project needs it.
- Follow Godot resource conventions and preserve existing resource settings and UIDs when editing scenes or scripts.
- Avoid unnecessary changes to `project.godot`; prefer the Godot editor for settings that are safer to change through its UI.
- Treat `.godot/` as generated, editor-owned output. Do not edit or commit its contents.
- Use UTF-8 source files and LF line endings, consistent with `.editorconfig` and `.gitattributes`.
- When Godot is available, validate script or scene changes with a headless Godot import/check and report any validation limitations.
