# Personal configuration

Keep user choices here or in ignored local overlays. Do not put usernames,
private paths, monitor serials, IP addresses, credentials or application
histories in the portable configuration.

`preferences.json` is the small portable preference surface for the shell:
background set, bar density, motion and visibility choices. The development
launcher passes it through `AFTER_HOURS_PREFERENCES`; an installed shell gets a
copy beside `shell.qml`. A future settings UI can edit this file without
duplicating values in QML, Lua or wallpaper scripts.
