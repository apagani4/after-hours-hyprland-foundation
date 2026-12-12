# ADR 0042 — STUDIO composable personalization

## Status

Functional / Experimental. The owner has requested the direction, but no visual
composition is accepted as the permanent After Hours identity.

## Context

The previous STUDIO panel combined one palette and one wallpaper into a single
appearance action. It was useful as an appearance picker, but it encouraged
complete theme thinking and could not express a personal combination such as a
Viaduct palette with an Observatory background and a side dock. Native Noctalia
Settings already owns the persistent configuration and the runtime exposes a
validated `config-set` IPC action that writes `settings.toml` and reloads the
configuration.

## Decision

Turn STUDIO into a bounded composition layer with three independent choices:

1. Palette and light/dark mode.
2. Wallpaper, selected for the detected outputs.
3. Bar/dock arrangement, restricted to visual geometry and material fields.

The panel uses Noctalia's native `theme-mode-set`, `color-scheme-set`,
`wallpaper-set` and `config-set` actions. It never writes favorites, widget
placement, widget settings, bar membership, plugin settings or a second profile
file. Arrangement fields are allowlisted in the plugin and resolved against the
currently active bar name from `bar.order[0]`; unknown names fall back to the
known Observatory seed.

Every apply sequence snapshots the effective appearance and bounded layout.
Failure restores the snapshot through the same native actions. The last
successful operation can also be undone from the panel. The explicit `Apply
selected mix` action composes all three selections, while category actions keep
their scope visible in the UI.

The component definitions remain in the plugin because Noctalia 5.6's plugin
API does not provide a general repository manifest loader. The companion
`integrations/noctalia/compositions/README.md` defines the portable contract
and prevents the table from becoming an undocumented second configuration
system.

## Alternatives considered

- **Keep complete theme profiles:** simple to seed, but overwrites too much and
  prevents personal combinations.
- **Build a parallel JSON/TOML writer:** more flexible, but competes with
  native Settings and recreates the persistence and validation boundary.
- **Patch the runtime with a composition service:** unnecessary for this first
  slice because Noctalia already validates and persists the required fields.
- **Only improve the existing palette cards:** safer, but leaves STUDIO as a
  conventional picker rather than a real composition tool.

## Scope and limitations

Applying an arrangement changes only the active bar's geometry/material subset
and global dock geometry/material subset. It does not change per-monitor
overrides, module order, desktop widget placement, fonts, icon themes, window
decoration or the session mode overlay. Those are explicit future components.
The live plugin executes in the isolated private-alpha profile only.

No runtime patch was added for this ADR. The official runtime remains intact,
and the patched runtime remains an opt-in recovery/development choice.

## Validation plan

- Validate the plugin manifest and Lua against the real Noctalia 5.6 runtime.
- Open STUDIO in the nested compositor with synthetic clients only.
- Stage each category and apply palette, wallpaper and arrangement separately.
- Apply a mixed Viaduct/Observatory/Side rail combination.
- Verify favorites and widget settings remain unchanged in the exported config.
- Restart the isolated runtime and reopen STUDIO to verify persistence.
- Exercise rollback after a deliberately invalid local test asset without
  touching the personal compositor.
- Repeat the existing dock thumbnail lifecycle on the final configuration.

## Reversal

Restore the previous repository commit or remove the composable STUDIO plugin
revision. During a live isolated session use `scripts/noctalia-session.sh
restore`; the official runtime, historical Quickshell and Waybar remain
available. STUDIO's `Undo last` restores the last successful in-session
appearance and arrangement change.
