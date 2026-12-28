# Fluid Glass Desktop Rice Plan

## Goal

Bring the Hyprland desktop closer to the supplied Quickshell references: a calm, wallpaper-led glass look with a compact top bar, a unified command center, an animated wallpaper browser, and matching lock and login screens. Keep the setup practical, readable, keyboard-friendly, and installable through this repository's existing scripts.

Keep the desktop and Veyra installation resource-conscious as well. Treat idle RAM and CPU use, background polling, startup services, installed package footprint, and ISO size/build complexity as explicit design constraints. Prefer optional or on-demand features where they do not need to run continuously.

The references suggest a dark translucent base with soft blur, rounded layered surfaces, thin bright edges, restrained highlights, and accents sampled from the wallpaper. The warm dashboard reference is useful for layout ideas; the overall palette should still follow the selected wallpaper rather than hard-code that image's colors.

## Current repository starting point

- Quickshell already has shared appearance and color singletons, reusable glass components, a bar, launcher, notifications, power menu, control center, and wallpaper picker.
- The control center currently presents Settings rows, but opening Wi-Fi, Bluetooth, or System Monitor closes it and opens a separate floating window. The intended experience is one panel whose content changes to a detail page, with a back action and a short transition.
- The wallpaper picker currently uses a thumbnail grid. The reference's centered, perspective/tilted carousel with pointer-driven movement is the target interaction to investigate.
- Hyprlock and an SDDM theme already exist. The SDDM theme uses Qt Quick 2.15 imports; its Qt version and the installed SDDM build need to be checked before choosing a Qt 6-only path.
- GTK 4 has local CSS overrides. GTK and Qt cannot share identical rendering, but their palette, typography, corner shapes, and dark appearance can be aligned.
- There are existing uncommitted changes in the worktree, including Quickshell UI/state files. Preserve and review those changes as the implementation proceeds.

## Desired experience

### Shared visual language

- Use one coherent token set for wallpaper-derived colors, text contrast, translucent surfaces, borders, corner radii, spacing, shadows, and animation timing.
- Establish clear surface depth: a readable tinted base, restrained blur where the compositor/toolkit supports it, a subtle top edge highlight, and a soft shadow. Avoid relying on transparency alone for legibility.
- Keep the bar compact and quiet. Let the larger panels carry the glass effect without reducing text or control contrast.
- Use the same type and icon choices across Quickshell, Hyprlock, SDDM, GTK, and Qt apps wherever the platform allows.

### Command center

- Keep overview content (quick toggles, essential controls, and settings destinations) in a single command-center window.
- Selecting Wi-Fi, Bluetooth, or System Monitor replaces the overview body with that destination inside the same panel. Provide a clear back control and animate the page transition.
- Preserve working network scanning/connection, Bluetooth device controls, audio/brightness controls, and live system statistics while integrating the pages.
- Handle unavailable devices and services with explicit empty/error states instead of blank panels.

### Wallpaper browser

- Evolve the existing picker toward the supplied coverflow reference: a centered active wallpaper, angled neighboring cards, depth, and pointer movement that shifts the carousel naturally. Keep a compact thumbnail grid available as a second browsing mode.
- Keep search/filtering, clear filenames, keyboard navigation, selection feedback, and the existing wallpaper application and Wallust path.
- Use an opening/closing transition that feels related to the wallpaper transition without making selection slow or disorienting.

### Lock and login

- Bring Hyprlock and SDDM into the same palette and glass language as Quickshell, including a blurred/dimmed wallpaper, centered readable controls, consistent typography, and restrained motion where supported.
- Check the exact SDDM package/build and theme engine available on the target system before deciding whether the theme can use Qt 6 directly. If Qt 6 is viable, update theme imports and dependencies together; otherwise document the compatible path rather than assuming Qt 6 support.
- Keep session actions and authentication usable with keyboard and across the expected display resolutions.

### GTK and Qt applications

- Set a consistent dark preference, font, icon theme, and accent/palette for both toolkits.
- Align GTK/libadwaita CSS and Qt theme configuration with the shared colors and typography. Treat exact visual parity as a goal, while respecting toolkit-specific rendering and theming limits.
- Identify the required Qt 6 platform style/theme packages and environment variables for the target desktop, and remove Qt 5 packages only after confirming no configured application or SDDM component needs them.

## Quickshell 0.3.2 documentation to attach

The supplied module list is for Quickshell 0.3.2. Verify the APIs against these versioned docs before changing QML that depends on them. Use only the modules needed by a feature; this is the complete available-module inventory, not a requirement to add imports for everything.

| Module / API | Quickshell 0.3.2 documentation | Planned relevance |
| --- | --- | --- |
| Quickshell | [Core Quickshell types](https://quickshell.org/docs/v0.3.2/types/Quickshell) | Shell root, windows, shared runtime |
| Quickshell.Bluetooth | [Bluetooth API](https://quickshell.org/docs/v0.3.2/types/Quickshell.Bluetooth) | Bluetooth controls and device states |
| Quickshell.DBusMenu | [DBusMenu types](https://quickshell.org/docs/v0.3.2/types/Quickshell.DBusMenu) | System tray menu integration |
| Quickshell.Hyprland | [Hyprland types](https://quickshell.org/docs/v0.3.2/types/Quickshell.Hyprland) | Hyprland integration and wallpaper focus behavior |
| Quickshell.I3 | [I3 types](https://quickshell.org/docs/v0.3.2/types/Quickshell.I3) | Available alternative WM integration; not a current target |
| Quickshell.Io | [Io types](https://quickshell.org/docs/v0.3.2/types/Quickshell.Io) | Processes, files, and existing shell service helpers |
| Quickshell.Networking | [Network API](https://quickshell.org/docs/v0.3.2/types/Quickshell.Networking) | Wi-Fi scan, connection, and status page |
| Quickshell.Services.Greetd | [Greetd integration](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Greetd) | Future Veyra greeter feasibility investigation |
| Quickshell.Services.Mpris | [Mpris service](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Mpris) | Bar media controls and status |
| Quickshell.Services.Notifications | [Notification daemon types](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Notifications) | Notification surface and daemon integration |
| Quickshell.Services.Pam | [Pam authentication](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pam) | Future greeter authentication feasibility investigation |
| Quickshell.Services.Pipewire | [Pipewire API](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire) | Audio controls and status |
| Quickshell.Services.Polkit | [Polkit agent](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Polkit) | Privileged desktop authentication prompts |
| Quickshell.Services.SystemTray | [System tray types](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.SystemTray) | Bar tray items and menus |
| Quickshell.Services.UPower | [UPower service](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.UPower) | Battery status and power information |
| Quickshell.Wayland | [Wayland types](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland) | Layer-shell surfaces, focus, and compositor integration |
| Quickshell.Widgets | [Bundled widgets](https://quickshell.org/docs/v0.3.2/types/Quickshell.Widgets) | Check for reusable built-in controls before duplicating them |
| Quickshell.WindowManager | [Window manager interface](https://quickshell.org/docs/v0.3.2/types/Quickshell.WindowManager) | Keep WM integration separable from shell UI where useful |

Record the output of `quickshell --version` (or the installed command's equivalent) during the compatibility inventory. The user reports version 0.3.2; verify on the target session before implementation.

## Work sequence

1. **Documentation, compatibility, and resource inventory** — consult relevant supplied 0.3.2 module docs; inspect the current QML, installed command versions, SDDM engine, Qt/GTK theme capabilities, and package names for the target distribution. Record a quiet-session baseline (process RSS, idle CPU, and total memory) and identify recurring polls, daemons, and expensive visual effects before optimizing.
2. **Shared theme foundation** — consolidate visual tokens and wallpaper palette flow; align Quickshell components, Hyprlock, SDDM, GTK, and Qt settings around those tokens.
3. **Command-center navigation** — replace separate detail windows with an animated in-panel page stack, retaining functional service controls and adding empty/error states.
4. **Wallpaper coverflow** — build the perspective carousel and pointer/keyboard interaction on top of the current wallpaper listing/application path.
5. **Login and lock refinement** — complete matching backgrounds, surfaces, typography, controls, and resolution behavior after the target SDDM/Qt path is confirmed.
6. **Resource and install-flow review** — measure Quickshell and desktop idle costs, reduce unnecessary polling or always-running helpers, and make nonessential dashboard/visualizer features on-demand or configurable where practical. Review package groups so the desktop essentials are distinct from development tools and optional extras. Inspect Veyra's actual ISO build and install flow for duplicated package work, multi-profile cache/ISO size costs, first-boot tasks, and package-source choices; preserve reliable offline installation while improving the size, time, or installed footprint where evidence supports it.
7. **Install and handoff integration** — update package and setup/sync documentation as needed; ensure the existing install flow applies the complete theme consistently and explain the minimal/optional package choices.

## Later Veyra OS integration

The user is building Veyra OS, an Arch-based installation that uses this dotfiles repository. The Veyra source/ISO tree will be supplied after this plan update. Finish and review the rice first; then inspect Veyra's actual build and install flow before making OS-level changes.

Planned follow-up topics from the user (not yet investigated or implemented):

- Give Veyra its own boot/OS identity assets, including replacing the default Arch Linux icon where appropriate.
- Resolve missing ISO utilities such as `bsdtar`, locale configuration, and other installation details against the supplied profile and logs.
- Decide how AUR-sourced packages should be delivered and installed. Evaluate package-source and offline/cache constraints from the real ISO build; do not assume the live ISO contains a reusable pacstrap cache.
- Veyra will use greetd with the AUR `quickshell-greetd` package. The session lock and login theme share `LockSurface.qml`; the session lock keeps its PAM `LockContext`, while the prepared greetd theme swaps in the package's greetd-backed context. First-login AUR setup prepares the theme, syncs wallpaper/palette data for the greeter user, enables greetd, and disables SDDM for later boots. The user's CachyOS machine keeps its existing SDDM path.
- Make Veyra's installed system and build/install method leaner without losing its offline-capable install path. Compare profile-specific package archives and current cache duplication, separate the base desktop from development packages, and identify which services should be enabled by default. Measure both ISO size/build time and installed idle resource use before choosing changes.

The selected greetd path is wired into the Veyra first-login flow. The active Quickshell 0.3.2 Greetd API and the AUR package's theme adapter were checked against their current docs/source; a real greeter boot still needs an installed-system review.

## Review checkpoints

- Each stage should be inspectable before moving to the next, with existing user edits preserved.
- Check QML with the installed Quickshell version and inspect the actual running desktop at the intended display scale; a successful parse/build alone does not establish that composition or animation looks right.
- Check GTK and Qt applications, Hyprlock, and the SDDM greeter separately. Validate the selected SDDM path in the installed environment before describing Qt 6 compatibility as complete.
- Check wallpaper changes end to end: selection, transition, palette regeneration, and propagation to the shell/lock/login themes.
- Keep dependency removal as a final cleanup after all configured consumers have been accounted for.

## Current status and pause point (2026-10-31)

The user added the inspiration repository at `../prism-shell`. Its bar and wallpaper approach have now been reviewed. Carry over the clear capsule hierarchy, restrained animation, and wallpaper-derived color accents as design cues; keep this repository's own identity and darker wallpaper collection, and do not import the reference's bright wallpaper assets. Keep changes in this dotfiles checkout unless the user asks to edit the reference repository.

The earlier plan stages have been implemented across the dotfiles: wallpaper-derived colors flow through Quickshell, Hyprlock, GTK 4, Qt 6, Kitty, and SDDM; the SDDM theme uses its Qt 6 greeter path and `qt6-5compat`; and setup installs toolkit preferences and generates an initial palette. The current Quickshell control center keeps Wi-Fi, Bluetooth, and System Monitor in the same panel. The latest navigation fix moved the selected page from a global singleton into each panel instance, so opening/closing a panel on another monitor cannot reset the page. A short Loader transition is retained. The wallpaper picker now has a compact thumbnail grid and a perspective shelf, plus search, keyboard browsing, filenames, and the existing wallpaper application path.

### Resume here

1. Inspect the rebuilt control center in a live session at the active display scale; verify the anchored title/date header stays clear of the Home cards and check wallpaper-derived contrast.
2. Exercise each dashboard destination (Home, Wi-Fi, Bluetooth, System Monitor), the page transitions, and closing/reopening the panel.
3. Check launcher search, result descriptions, recent apps, keyboard navigation, launch, and close behavior.
4. Review the wallpaper shelf and grid; confirm the active card, Apply button, and selection path work with the existing wallpaper script.
5. Confirm the Cava visualizer bars rise from a shared bottom baseline and inspect Quickshell startup logs for the Bluetooth null-device warning and any new QML errors.
6. Review and tune the unified top-bar capsule in a live session, especially on smaller displays.
7. Close the remaining review items, then update this status before moving to Veyra OS integration.

The top bar now uses one dark, high-contrast capsule with workspace navigation on the left, media and clock in the middle, and compact device/tray controls on the right. CPU and memory readouts no longer crowd the bar; live system statistics remain available in the control center. The control center now follows a wide dashboard pattern with a persistent navigation rail, overview cards, and dedicated Wi-Fi, Bluetooth, and system pages. The launcher now has a wider result list with application descriptions and improved keyboard cues. The wallpaper picker uses a larger active preview with a clear Apply action and dimmed backdrop. Cava bars are bottom-aligned so they grow upward, and Bluetooth's unavailable-adapter path no longer reads `devices` from null. These changes still need live-session review before calling the rice complete.

### Resource and install-flow concern (2026-11-07)

The user's process snapshot shows Quickshell at about 370 MiB RSS and Hyprland at about 193 MiB RSS shortly after login; `auto-cpufreq` and `bpftune` are also running. This is an initial signal, not yet a stable idle baseline. Inspect Quickshell's own recurring processes first: `SysMonitor.qml` launches a shell script every two seconds, Cava runs continuously when game mode is off, and the wallpaper daemon and shell start with the session. Measure their actual idle CPU/RAM impact and determine whether Cava, detailed statistics, and costly blur/animation effects can be suspended when hidden or disabled in a low-resource profile.

The Veyra checkout is now present at `../Veyra` and should be inspected directly. Its current build stages generic, v3, v4, and znver4 package caches by default; the installer supports cache/network choices and installs the full `BASE_PACKAGES` set. Review archive duplication across profiles, ISO size/build time, baseline versus development packages, and enabled services. Do not remove offline cache support or make broad service changes until their install-time and runtime effects are measured.

### Validation already recorded

Local inventory: Quickshell 0.3.2, Qt 6.12, SDDM 0.21.0, GTK 4.24.1. The `sddm --version` invocation aborts on this machine, so the package database and Qt 6 linkage were used as evidence. Earlier `qmllint`, shell/Lua/Python syntax checks, `git diff --check`, isolated Wallust palette generation, Quickshell runtime loading, and an SDDM Qt 6 staged-theme preview passed. The recent Quickshell navigation and wallpaper picker QML also passed `qmllint`. Authentication and a real display-manager session were not exercised; GTK/Qt app windows and Hyprlock were not launched for visual review. Existing worktree edits remain uncommitted and must be preserved. Review and install this rice before making OS-level changes in Veyra.

### Current implementation pass

- Fish startup now sources a wallpaper-generated color palette, while retaining a Catppuccin fallback. The shell prompt and generated Starship theme follow the active wallpaper palette. Utility functions have argument guards and clearer failure behavior.
- Idle sampling has been lowered across bar widgets, system analytics, and Game Mode detection. Cava now runs only while a media player is playing and outside Game Mode. Game Mode restores the currently selected persistent wallpaper instead of resetting it to the default.
- Hyprland glass blur uses a lighter 8-size/3-pass setting, preserving the layered look with a lower compositor cost.
- Existing QML/live-session review items remain; this pass is not a substitute for visual validation in the active Hyprland session.

### Audio and resource follow-up

- MPRIS position and duration are now treated as seconds (the 0:00/0:00 issue was an incorrect microsecond conversion). The Audio page emits position updates every 250 ms while playing so the seek bar and timestamps follow playback.
- Cava now starts from the MPRIS `isPlaying` state rather than the playback enum and only while outside Game Mode.
- Desktop clock, CPU/RAM/disk widgets, and the desktop app launcher are removed from the shell; system sampling is enabled only while the control-center panel is open.
- The control-center header date/time updates once per second while open.
- Game Mode uses a runtime marker and config reload to omit the custom screen shader, in addition to disabling blur, shadow, rounding, animation, and wallpaper effects.

### Wallpaper gallery follow-up

- The shelf now smooths scale and opacity changes between cards and supports mouse/touchpad wheel navigation.
- Search reset restores selection to the first filtered wallpaper.
- Switching between shelf and grid moves keyboard focus to the active view.
- Grid view supports arrow and Enter navigation; clicking selects, double-clicking applies, and Apply remains available from the footer.
- Wallpaper application exposes a short “Applying…” state before closing the gallery.

### Modern shell integration follow-up

- Game Mode now supports automatic detection and a manual control from the control center or Settings, with IPC actions for enable, disable, toggle, and reset.
- The control-center home page includes direct access to the wallpaper gallery.
- Package setup explicitly includes the networking, Bluetooth, PipeWire, brightness, notification, wallpaper daemon, Game Mode, SDDM, and desktop portal dependencies used by the rice.
- Launcher PanelWindow sizing uses `implicitWidth`/`implicitHeight`. Qt Labs Settings remains in use until the QtCore API on this installed Qt build is confirmed compatible.
