# ADR 0028 — Consolidate an isolated Noctalia foundation session

Date: 2026-12-10

Status: Accepted for a reversible experimental branch; not approved as the
default shell.

## Context

The three native Noctalia compositions proved that the extracted CachyOS
5.6.0 runtime can render real bars, docks, widgets, launcher, Settings,
control-center surfaces and wallpapers. A sequence of disposable previews was
useful for visual comparison, but it did not provide a repeatable way to use
the experimental shell or to make service ownership explicit.

The owner asked for a usable foundation without installing packages,
enabling login autostart, or allowing the old Quickshell/SwayNC/Hyprpaper
stack to run beside Noctalia. Native Noctalia Settings must remain usable
without an adapter silently overwriting it.

## Alternatives considered

1. Keep using the temporary preview. This has the smallest surface area, but
   it makes recovery and persistent native Settings awkward and leaves service
   ownership implicit.
2. Install Noctalia and replace the session services. This would test a more
   permanent path, but would add package and login risk before owner approval.
3. Keep the old shell and add another independent notification/tray stack.
   This preserves familiar processes but creates duplicate D-Bus ownership and
   undermines a meaningful Noctalia evaluation.
4. Add a persistent-but-isolated launcher with explicit ownership, backups,
   native Settings authority and a local original plugin. This gives a
   repeatable real-session test while retaining the historical shell and
   Waybar as recovery.

## Decision

Use alternative 4 on `experiment/foundation-noctalia`.

`scripts/noctalia-session.sh`:

- accepts and validates the already inspected Noctalia 5.6.x runtime;
- stores configuration, state, data and cache under an isolated XDG tree;
- creates a seed profile only when absent and exposes explicit `theme NAME`,
  `backup`, `export` and `restore` operations;
- records which After Hours shell owners existed before launch;
- stops the recorded Quickshell/Waybar, Hyprpaper and SwayNC owners before
  Noctalia starts;
- enables Noctalia's notification daemon for the duration of this isolated
  session, so there is one notification owner;
- generates a runtime-only overlay that loads the original
  `after-hours/ambient-instrument` plugin and places one widget per detected
  output using output-local placement;
- applies the selected original wallpaper pair through Noctalia IPC;
- restores only the owners detected before launch, with a detached recovery
  path that does not inherit the session lock;
- never enables Noctalia at login and never modifies the usual XDG profile.

Native Noctalia Settings is the sole authority inside this experimental tree.
The JSON schema-11 adapter remains an explicit import tool and is not run
while native Settings is being used. Theme switching replaces only the seed
profile after creating a timestamped backup; it does not recreate or erase
native widget state.

The original plugin is intentionally small and lazy. It consumes Noctalia's
native MPRIS model, shows honest no-player state, exposes transport controls
only when a player exists, and accepts only local artwork paths. It is not a
replacement for Listening Room and does not create an auxiliary media process.

## Evidence and quality classification

The extracted official CachyOS package `5.6.0-2.1` was executed in the real
Wayland session without installation. Paper and Atelier were started through
the new launcher; the launcher applied original backgrounds, loaded the local
plugin, and logged Noctalia's notification service. Safe synthetic content was
used for the application capture. Launcher, audio control center, Settings and
the widget editor were opened through real Noctalia IPC and captured at full
resolution. Native export and theme backup/switch were also exercised.

The launcher is **Functional / Experimental**. The plugin is **Functional /
Experimental**. The visual compositions remain **Experimental**: they are
real and usable, but not polished or accepted, and IPC-driven openings do not
replace owner-led pointer and keyboard acceptance. No real MPRIS player,
fullscreen gaming session or hotplug cycle was claimed as validated.

The historical Qt warning remains visible for the restored Quickshell path:
the package was built against Qt 6.12.0 while the runtime is Qt 6.12.1. No
downgrade, partial upgrade or rebuild was performed.

## Reversal

Interrupt `scripts/noctalia-session.sh start ...`, verify that the recorded
Noctalia process is gone, and run the same script with `restore` if needed.
Confirm Quickshell, Hyprpaper and SwayNC are active. The experimental XDG
tree can remain for further testing or be removed manually after confirming it
contains no needed native Settings changes. Do not copy it into the normal
profile or enable Noctalia at login. The branch and all local plugin/config
files remain reversible with Git; the main shell worktree is unchanged.
