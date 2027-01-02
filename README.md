# Infinite Cigarette & Hands-Free Mouth (GTA VI — VISE Luau)

**Version:** 1.1.3 (Hotfix)  
**Target Build:** GTA VI 1.0.2.1  
**Requirement:** VISE (VI Script Extender) with `vise-luau` enabled

## Features
- **All GTA VI Smokeables Supported:** Works seamlessly with **Cigarettes**, **Macizo Cigar**, **Joint**, and **Driip Vape** (strictly scoped to smokeables — never interferes with food, drinks, or medicine).
- **Infinite Duration + Long-Puff Buffs Preserved:** Never burns out or auto-discards (even when holding `SMOKE` continuously, or lighting a second smokeable while one is already in your mouth). Every long puff still grants the item's buff (Focus / Health / Stamina) natively and consistently, while manual `DROP` works normally.
- **Hands-Free Mouth Mode:** Press **`D-Pad Left`** (Controller) or **`C`** (Keyboard) once lit/ready to hold your cigarette, cigar, joint, or vape in your character's mouth while freeing both hands. Cigarettes, cigars, and joints feature a subtle ember glow on the tip (automatically disabled for Driip Vape). Press again to drop naturally onto the ground with physics.
- **Per-Item Mouth Pose & Orbital Face Camera (`End`):** Opens cleanly with **no background blur** and adaptive Keyboard/Mouse ↔ Controller prompts. Selecting **Adjust Mouth Position** smoothly zooms the camera close to your character's face so you can orbit around the head (`Mouse` / `WASD` / `Right Stick`) and zoom (`Z`/`X` or `LT`/`RT`) while tweaking offsets and true-degree rotations live with Left/Right arrows. Each smokeable (`cigarette`, `cigar`, `joint`, `vape`) saves its own mouth pose per character.
- **15 Languages (Auto-Detected):** Automatically matches the in-game language (`LOCALIZATION::GET_CURRENT_LANGUAGE`): English, Portuguese, Spanish, French, German, Italian, Polish, Russian, Japanese, Korean, Simplified Chinese, Traditional Chinese, Turkish, Arabic, and Vietnamese.
- **Live Keyboard/Mouse ↔ Controller HUD & Menu:** Dynamically switches between native-style key caps and directional highlighted D-Pad / controller icons as you play.

## Changelog

### v1.1.3 (Interaction safety)
Only the four built-in item IDs can trigger refills. The mod waits for a valid task object and usage counters, ignores legacy learned IDs and stops clearing the task when the item changes. Unsupported models may receive no refill. Keep your settings and saved poses.

### v1.1.2 (Stability hotfix)
Removed a native object lookup that failed when the game had a held prop but no item ID. The mod now waits for the game to identify the item before reading usage counters. Unrelated interactions skip those counters entirely.

### v1.1.1 (Hotfix)
- Fixed mouth attachment orientation for **Cigarettes**, **Macizo Cigar**, and **Joint** (rotated 180° on Yaw so the orange filter / mouthpiece sits inside the mouth and the burning tip points outward, with adjusted depth and tip smoke offset).

### v1.1
- Expanded full support to **all GTA VI smokeables**: **Cigarettes**, **Macizo Cigar**, **Joint**, and **Driip Vape** (no longer triggers on coffee/food/drinks).
- Preserved and guaranteed **long-puff item buffs** (Focus / Health / Stamina) on every long drag without auto-discarding.
- Added **per-item default mouth poses & storage** (including dedicated Driip Vape mouthpiece alignment with no orange ember light).
- Fixed `ENTITY::ATTACH_ENTITY_TO_ENTITY` angle conversion to radians (`math.rad`) so `Mouth Position` rotation sliders now rotate smoothly in true degrees (`2°` per step).
- Updated HUD drop prompt across all 15 languages (`DROP FROM MOUTH` / `DESCARTAR DA BOCA`, etc.) to fit all smokeables.

### v1.0
- Initial release with infinite cigarettes, hands-free mouth mode, orbital face calibration camera, no-blur menu, adaptive KBM/Controller prompts, 15 languages, and universal VISE launcher compatibility.

---

## Launcher Compatibility & Installation

Copy `scripts/infinite_cigarette.luau` into your VISE `scripts/` directory. No extra dependencies are required (if `scripts/lib/ui_kit*.luau` is present, the full native-style HUD and `End` menu are enabled automatically; if absent, the mod still runs cleanly with native hint fallbacks).

| Launcher / Runner | Compatible? | Where to Install | Notes |
| :--- | :---: | :--- | :--- |
| **Vodka** | Yes | `<vodka_dir>\scripts\infinite_cigarette.luau` | Manage VISE under **Mods → VISE**. Keep `enable_luau_watch = true` in `vise.ini` for hot-reload. |
| **Vodka Continued** | Yes | `<vodka_dir>\scripts\infinite_cigarette.luau` | Same VISE layout as Vodka. |
| **AmericasLauncher** | Yes | `<selected_runner>\scripts\infinite_cigarette.luau` | Works across any runner managed by AmericasLauncher with VISE installed. |
| **larp-more-better (LMB)** | Yes | `<runner_dir>\scripts\infinite_cigarette.luau` | Requires VISE installed in the runner folder. |
| **VIctory-Bogdy** | Yes | `<runner_dir>\scripts\infinite_cigarette.luau` | Disable bundled **Bogdy Menu** in the launcher's Mods tab so VISE's `ViceHook.dll` bridge does not conflict. |
| **Suspect / Larpcity / Tequila** | Yes | `<runner_dir>\scripts\infinite_cigarette.luau` | Requires VISE (`vise_core.dll` + `plugins/vise-luau.asi`) in the runner folder. |
| **PengVIn (Linux / Proton)** | Yes | `<runner_dir>/scripts/infinite_cigarette.luau` | No Windows-only paths; works on both Proton Windows bundle and native ELF VISE bundle. |
