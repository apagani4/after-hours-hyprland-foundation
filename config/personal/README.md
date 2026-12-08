# Personal configuration

Keep user choices here or in ignored local overlays. Do not put usernames,
private paths, monitor serials, IP addresses, credentials or application
histories in the portable configuration.

`preferences.example.json` is the distributable default and schema example.
The live `preferences.json` is created outside Git under the user's XDG config
directory by `scripts/shell-mode.sh` or the installer. Personalization Studio
edits that local file through a versioned schema; portable exports remove
machine-local image paths before writing a profile.

Schema 7 adds `integration.applicationTheme`, limited to `dark` or `system`.
It is consumed by the optional application-profile helper and does not contain
commands, paths or per-host application history.
