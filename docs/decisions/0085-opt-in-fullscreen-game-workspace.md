# Opt-in dedicated workspace for selected true-fullscreen games

## Status

Functional in nested synthetic review; disabled by default. Physical game
validation and owner selection of exact application classes remain pending.

## Decision

Add `config/hypr/game-workspace.lua`, loaded by the portable Hyprland config.
It registers `window.open` and `window.fullscreen` Lua event handlers only when
the policy is explicitly enabled. The policy matches exact lowercased client
classes from an editable allowlist. It requires `fullscreen == 2`, a normal
workspace, a PID and address, and a current monitor identity. Unlisted clients,
including videos and browsers, are not moved. No client is minimized.

The destination is the lowest-numbered existing empty normal workspace on the
same monitor. When Hyprland has already removed transient empty workspaces, the
module chooses the first globally unused numeric workspace ID; the move creates
it on the game’s current monitor. The handler verifies the address/PID,
workspace, monitor and true-fullscreen state after the move. If verification
fails, it attempts to restore the original workspace and fullscreen state. The
user remains on the original workspace and receives a notification with the
destination and a `Super+<origin>` return route.

The default config sets `enabled = false` and an empty allowlist. Comments show
examples such as `gamescope`, `steam_app_123456` and `rocketleague.exe`; these
are examples only and must be replaced with exact classes observed from
`hyprctl clients -j` before opting in. The module does not claim that any of
those classes match the owner’s installed games.

## Recovery messaging

The start and release activation paths now name the operation that is blocked
when recovery records remain. Restore records from another compositor include
the `after-hours.py recover` route. The stale recovery liveness checks remain
conservative: a live or ambiguous compositor identity still preserves markers
and refuses cleanup. PID reuse, missing socket peers and incomplete identity
data are reasons to refuse destructive cleanup, not reasons to weaken the
guard.

## Alternatives

- Minimizing fullscreen games was rejected because DXVK/Vulkan, VRR and
  special-workspace behavior are not safe to infer from a synthetic client.
- A broad fullscreen rule was rejected because it could move browsers,
  documents or video playback.
- A compositor window rule is not sufficient for choosing the first free
  workspace on the current monitor while preserving true fullscreen and
  verifying identity after the move. The Lua event API provides the needed
  runtime checks without a native patch.
- The empty-workspace-only approach was insufficient in review because Hyprland
  removes a non-persistent workspace once focus leaves it. A globally unused
  numeric ID is therefore the fallback, and post-move monitor identity is
  checked before the operation is accepted.

## Validation and limitations

- Unit test uses only temporary synthetic profile records for start, release
  update/activation, auxiliary recovery and foreign compositor diagnostics.
- Nested Hyprland 0.57.2 with synthetic Review-A at `[-1920,0]` and Review-B at
  `[0,0]`: disabled allowlist leaves a true-fullscreen XWayland client on its
  original workspace; enabling exact class `SyntheticX11` moves the client to
  workspace 2 on Review-A, retains `fullscreen: 2`, does not follow, and leaves
  Review-B’s active workspace unchanged. An unlisted native GTK fullscreen
  client remains on workspace 1.
- This does not validate game launchers, games, anticheat, DXVK/Vulkan,
  physical VRR, owner-specific classes or physical display behavior. The
  feature remains opt-in and awaits the owner’s non-game synthetic config
  review before any real game trial.

## Rollback

Revert this phase’s local commit to remove the module, its include and its
synthetic test. Until then, rollback for an opted-in class is to set
`enabled = false` or remove that class from the allowlist. No release pointer
or profile recovery marker is changed by the module.
