# Reconstruction studies

These are isolated, high-fidelity visual studies for the reconstruction
mission. They are not imported by `components/quickshell/shell.qml` and do not
call Hyprland IPC. Their purpose is to let the owner compare three different
desktop compositions before selecting a direction to implement.

## Run

From this worktree, use the installed Quickshell 0.3.2:

```sh
cd prototypes/reconstruction
export AFTER_HOURS_ASSET_ROOT="$PWD/../../assets"
AFTER_HOURS_RECON_MODE=lumen AFTER_HOURS_RECON_SCENARIO=empty qs -n -p reconstruction.qml
```

The modes are:

- `lumen`: warm nocturnal light, a compact upper index and a small working
  shelf.
- `orrery`: a vertical spatial instrument where the application field and
  workspaces share one axis.
- `margin`: a light editorial working surface with a right-hand application
  rail.

Scenarios are `empty`, `apps`, `launcher` and `controls`. Press `Esc` to close
an open study surface. The buttons at the lower right switch scenarios without
changing the compositor or the active shell.

The studies contain synthetic windows and labels so they can be compared
without private application content. They are visual prototypes, not claims
that the corresponding live interactions already exist.
