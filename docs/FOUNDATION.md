# English World — FOUNDATION

## Product decisions
- Android-first, offline-first 3D adventure for learning English from absolute beginner level.
- Godot 4.x, GDScript, GL Compatibility renderer for broad Android support.
- Free product: no ads, subscriptions, or mandatory purchases.
- Russian UI initially; English learning content is progressively introduced.
- Core learning content, audio, and speech recognition assets must be bundled for offline use.

## Current prototype
- Main menu.
- First 3D scene: Beginner Village blockout.
- Basic keyboard movement for desktop smoke testing.
- Temporary primitive geometry only; final art and mobile controls are later milestones.

## Architecture direction
- `scenes/`: game scenes and UI.
- `scripts/`: gameplay and application logic.
- `data/`: versioned learning content (vocabulary, grammar, dialogue, quests).
- `assets/`: models, textures, animation, sound, and voice.
- `tests/`: automated checks and test data.

## Non-functional requirements
- Local save data; no account required.
- Offline lessons and audio.
- On-device speech recognition; Android's network-backed recognizer alone is not sufficient.
- Target 30 FPS on supported entry-level devices, with scalable quality settings.
- Never claim pronunciation scoring is perfect; report confidence and allow retries.

## Branch policy
- `main`: stable release line; no direct feature work.
- `develop`: integration branch for project implementation.
- `feature/*`: isolated features; merge through review into develop.
- `fix/*`: isolated fixes.
- Release builds are tagged from a reviewed stable state.

## FOUNDATION acceptance
- Project opens in the pinned Godot 4.x editor.
- Main menu and first 3D blockout scene load.
- Project imports and parses without script errors.
- Android export workflow is configured; APK is published only after a successful export.
