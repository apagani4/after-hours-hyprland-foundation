# Persistent visual evidence

Visual evidence is not stored in `/tmp`, because that directory is not
surviving storage. For a mission, use:

```sh
evidence_root="${XDG_STATE_HOME:-$HOME/.local/state}/after-hours/previews"
mission_dir="$evidence_root/<intervention>/<commit>"
mkdir -p "$mission_dir"
```

The current review may be reached through a `latest` symlink or directory
inside `evidence_root`. Screenshots remain outside Git and must contain only
synthetic or authorized content. The report records the commit, runtime,
configuration and whether an image was regenerated after a reboot.

For Noctalia live evidence, start the isolated session from the experimental
worktree, capture with `grim`, stop it through the session script, and verify
the historical shell state afterward. Do not copy private screenshots into
the repository and do not treat a regenerated capture as the lost original.
