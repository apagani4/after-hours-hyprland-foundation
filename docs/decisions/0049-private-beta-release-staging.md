# ADR 0049 — Private release staging

Status · Implemented and exercised in a disposable Hyprland session.

The private release has two identities. An audited Noctalia artifact records
the upstream revision, patch digests, build options, development headers,
linked dependencies, asset digests and executable hash. A staged release
adds the After Hours revision. One binary can serve several configuration
revisions if their patch series matches byte for byte.

Keep releases in XDG data and an opt-in shared private profile in XDG state.
The installer checks a local audited build, records installed files and
stages from Git. Activation changes the selected release and backs up the
profile. The existing session supervisor still owns startup, leases and
restoration. A release lock prevents an update while that supervisor is
running. Explicit removal checks the manifest, current and previous links
and known active asset references. Rollback switches release pointers and
keeps native Settings changes.

Reusing only the existing experimental registration would still couple
launch to a mutable source tree and an ambiguous executable path. Installing
a system package would require distribution and system-level authorization.
A complete self-contained bundle would multiply the library and license
surface before other distributions have been tested. Local staging keeps the
current dynamic linking requirements visible and preserves the official
CachyOS package and historical shell.

The shared profile uses the current v5.6 native configuration schema.
Studio's separate intent journal covers its own writes. It can recover a
partial apply without treating inherited values as a second configuration
authority. A future schema change needs an explicit compatibility gate and
its own migration and reverse-migration procedure. Removing all private
releases is best handled by archiving the profile and prefix together when
wallpapers and journal records still refer to files in the release tree.
See [local staging](../development/beta-stage.md).
