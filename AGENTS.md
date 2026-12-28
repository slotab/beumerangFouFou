# AGENTS.md

## Project overview

- Godot 4.8 game titled **Beumerang Foufou**.
- Uses the **GL Compatibility** renderer, with Direct3D 12 configured for Windows.
- Jolt Physics is configured for 3D physics.
- The prototype includes a top-down arena, player movement, an automatically returning boomerang, targets, score, and waves.
- Gameplay code is in `scripts/` and `server/`; the main menu is `scenes/main_menu.tscn`, the solo scene is `scenes/main.tscn`, and `tests/smoke_test.gd` covers the solo loop.

## Working guidelines

- Use Godot 4 APIs and GDScript for gameplay code unless the task requires another approach.
- The dedicated server and online clients exchange RPCs through `WebSocketMultiplayerPeer`. Keep their RPC node paths identical (`OnlineGame/NetworkClient`); Godot routes RPCs by node path.
- Inspect relevant files and existing usage patterns before making changes.
- Keep changes scoped to the requested task and avoid introducing architecture before the project needs it.
- Follow Godot resource conventions and preserve existing resource settings and UIDs when editing scenes or scripts.
- Avoid unnecessary changes to `project.godot`; prefer the Godot editor for settings that are safer to change through its UI.
- Treat `.godot/` as generated, editor-owned output. Do not edit or commit its contents.
- Use UTF-8 source files and LF line endings, consistent with `.editorconfig` and `.gitattributes`.
- When Godot is available, validate script or scene changes with a headless Godot import/check and report any validation limitations.
- AWS deployment files target EC2 + Docker Compose. Do not run `terraform apply` or create AWS resources without explicit user authorization.
