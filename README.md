# Infinite Cigarette & Hands-Free Mouth (GTA VI — VISE Luau)

**Version:** 1.0 (Release)  
**Target Build:** GTA VI 1.0.2.1  
**Requirement:** VISE (VI Script Extender) with `vise-luau` enabled

## Features
- **Infinite Cigarette Duration:** Never burns out or auto-discards (even when holding `SMOKE` continuously, or lighting a second cigarette while one is in your mouth). Native manual `DROP` works normally.
- **Hands-Free Lit Cigarette in Mouth:** Press **`D-Pad Left`** (Controller) or **`C`** (Keyboard) once the cigarette is lit to keep it in your mouth with a subtle ember glow while freeing your hands. Press again to drop it naturally onto the ground with physics.
- **15 Languages (Auto-Detected):** Automatically matches the in-game language (`LOCALIZATION::GET_CURRENT_LANGUAGE`): English, Portuguese, Spanish, French, German, Italian, Polish, Russian, Japanese, Korean, Simplified Chinese, Traditional Chinese, Turkish, Arabic, and Vietnamese.
- **Live Keyboard/Mouse ↔ Controller HUD:** Dynamically switches between native-style key cap and directional highlighted D-Pad icon as you play.
- **Live Calibration Menu (`End`) & Orbital Face Camera:** Opens cleanly with no background blur and adaptive Keyboard/Mouse ↔ Controller prompts. Selecting **Adjust Mouth Position** smoothly moves the camera close to your character's face so you can orbit around the head (`Mouse` / `WASD` / `Right Stick`) and zoom (`Z`/`X` or `LT`/`RT`) while tweaking offsets and rotations live with Left/Right arrows (saved automatically per character).

---

## Launcher Compatibility & Installation

Copy `infinite_cigarette.luau` into your VISE `scripts/` directory. No extra dependencies are required (if `scripts/lib/ui_kit*.luau` is present, the full native-style HUD and `End` menu are enabled automatically; if absent, the mod still runs cleanly with native hint fallbacks).

| Launcher / Runner | Compatible? | Where to Install | Notes |
| :--- | :---: | :--- | :--- |
| **Vodka** | Yes | `<vodka_dir>\scripts\infinite_cigarette.luau` | Manage VISE under **Mods → VISE**. Keep `enable_luau_watch = true` in `vise.ini` for hot-reload. |
| **Vodka Continued** | Yes | `<vodka_dir>\scripts\infinite_cigarette.luau` | Same VISE layout as Vodka. |
| **AmericasLauncher** | Yes | `<selected_runner>\scripts\infinite_cigarette.luau` | Works across any runner managed by AmericasLauncher with VISE installed. |
| **larp-more-better (LMB)** | Yes | `<runner_dir>\scripts\infinite_cigarette.luau` | Requires VISE installed in the runner folder. |
| **VIctory-Bogdy** | Yes | `<runner_dir>\scripts\infinite_cigarette.luau` | Disable bundled **Bogdy Menu** in the launcher's Mods tab so VISE's `ViceHook.dll` bridge does not conflict. |
| **Suspect / Larpcity / Tequila** | Yes | `<runner_dir>\scripts\infinite_cigarette.luau` | Requires VISE (`vise_core.dll` + `plugins/vise-luau.asi`) in the runner folder. |
| **PengVIn (Linux / Proton)** | Yes | `<runner_dir>/scripts/infinite_cigarette.luau` | No Windows-only paths; works on both Proton Windows bundle and native ELF VISE bundle. |
